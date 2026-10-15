// Red dither: red monochrome with a pronounced vignette, 6-shade quantization,
// slowly drifting Perlin noise on the two brightest shades, Bayer dithering.
//
// Pipeline:
//   1. luminance -> red, slight contrast
//   2. vignette (soft-light style: hits dark/mid tones, spares bright ones)
//   3. quantize to LEVELS
//   4. 3D Perlin noise (x, y, time) overlay on the brightest levels only
//   5. quantize to LEVELS again, this time with coarse Bayer dithering
//
// Uses the `time` uniform, so the picker disables damage tracking while active.
#version 300 es
precision highp float;
precision highp int;   // the gradient hash needs 32-bit ints; mediump (the ES default) breaks it

in vec2 v_texcoord;
uniform sampler2D tex;
uniform float time;
out vec4 fragColor;

const float LEVELS         = 6.60; // [2, 12] number of shades
const float CONTRAST       = 1.44; // [0.5, 3] 1.0 = unchanged
const float VIGNETTE       = 0.910; // [0, 1] max darkening at the corners
const float VIGNETTE_START = 0.795; // [0, 1] distance from center where falloff begins
const float VIGNETTE_END   = 1.06; // [0, 1.2] distance where it reaches full strength
const float BRIGHT_PROTECT = 0.985; // [0, 1] how much bright pixels resist the vignette (0..1)
const float DITHER_SIZE    = 4.0; // [1, 8] pixels per dither cell (1 = fine, 4 = coarse)
const float NOISE_LEVELS   = 4.47; // [0, 6] how many of the brightest levels get noise
const float NOISE_SCALE    = 329.4; // [8, 400] pixels per noise cell
const float NOISE_STRENGTH = 0.76; // [0, 2] amplitude in luminance units (1.0 = full range)
const float NOISE_SPEED    = 1.20; // [0, 5] noise cells per second along the time axis
const vec2  NOISE_DRIFT    = vec2(60.0, 30.0); // pixels per second
const vec3  RED            = vec3(1.0, 0.0, 0.0);

// ---- Bayer 4x4 ------------------------------------------------------------
float bayer2(vec2 p) {
    return 2.0 * mod(p.x + p.y, 2.0) + p.y;
}
float bayer4(vec2 p) {
    vec2 lo = mod(p, 2.0);
    vec2 hi = mod(floor(p / 2.0), 2.0);
    return (4.0 * bayer2(lo) + bayer2(hi)) / 16.0;
}

// ---- 3D Perlin (gradient) noise, z = time --------------------------------
vec3 grad(vec3 i) {
    uvec3 u = uvec3(ivec3(i));
    uint h = (u.x * 1664525u) ^ (u.y * 1013904223u) ^ (u.z * 2654435761u);
    h ^= h >> 16u; h *= 0x7feb352du; h ^= h >> 15u;
    float a = float(h & 0xffffu) / 65535.0 * 6.2831853;   // azimuth
    float z = float((h >> 16u) & 0xffffu) / 65535.0 * 2.0 - 1.0; // cos(polar)
    float r = sqrt(1.0 - z * z);
    return vec3(r * cos(a), r * sin(a), z);
}
float perlin(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    vec3 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    float n000 = dot(grad(i + vec3(0,0,0)), f - vec3(0,0,0));
    float n100 = dot(grad(i + vec3(1,0,0)), f - vec3(1,0,0));
    float n010 = dot(grad(i + vec3(0,1,0)), f - vec3(0,1,0));
    float n110 = dot(grad(i + vec3(1,1,0)), f - vec3(1,1,0));
    float n001 = dot(grad(i + vec3(0,0,1)), f - vec3(0,0,1));
    float n101 = dot(grad(i + vec3(1,0,1)), f - vec3(1,0,1));
    float n011 = dot(grad(i + vec3(0,1,1)), f - vec3(0,1,1));
    float n111 = dot(grad(i + vec3(1,1,1)), f - vec3(1,1,1));
    float nx00 = mix(n000, n100, u.x);
    float nx10 = mix(n010, n110, u.x);
    float nx01 = mix(n001, n101, u.x);
    float nx11 = mix(n011, n111, u.x);
    return mix(mix(nx00, nx10, u.y), mix(nx01, nx11, u.y), u.z); // roughly -0.7 .. 0.7
}

void main() {
    vec2 size = vec2(textureSize(tex, 0));
    vec2 px   = floor(v_texcoord * size);
    float steps = LEVELS - 1.0;

    // 1. red tint (luminance) + contrast
    vec4 c    = texture(tex, v_texcoord);
    float lum = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));
    lum = clamp((lum - 0.5) * CONTRAST + 0.5, 0.0, 1.0);

    // 2. vignette, weaker on bright pixels
    float d   = distance(v_texcoord, vec2(0.5));
    float vig = 1.0 - VIGNETTE * smoothstep(VIGNETTE_START, VIGNETTE_END, d);
    lum *= mix(vig, 1.0, lum * lum * BRIGHT_PROTECT);

    // 3. quantize
    float level = floor(lum * steps + 0.5);

    // 4. evolving + drifting Perlin noise on the brightest NOISE_LEVELS levels
    if (level > steps - NOISE_LEVELS) {
        float t = mod(time, 3600.0);
        vec3 p = vec3((px + NOISE_DRIFT * t) / NOISE_SCALE, t * NOISE_SPEED);
        lum = level / steps + perlin(p) * NOISE_STRENGTH;
    } else {
        lum = level / steps;
    }

    // 5. quantize again, dithered with coarse DITHER_SIZE cells
    level = clamp(floor(lum * steps + bayer4(floor(px / DITHER_SIZE))), 0.0, steps);

    fragColor = vec4(RED * (level / steps), c.a);
}
