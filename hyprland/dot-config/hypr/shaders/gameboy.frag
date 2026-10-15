// Game Boy mode: chunky pixels, 4-shade green palette, ordered (Bayer) dithering.
#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

const float PIXEL = 2.58; // [1, 8] block size in physical pixels

// classic DMG palette, darkest to lightest
const vec3 P0 = vec3(0.059, 0.220, 0.059); // #0f380f
const vec3 P1 = vec3(0.188, 0.384, 0.188); // #306230
const vec3 P2 = vec3(0.545, 0.675, 0.059); // #8bac0f
const vec3 P3 = vec3(0.608, 0.737, 0.059); // #9bbc0f

// 2x2 Bayer matrix [[0,2],[3,1]], p in {0,1}^2
float bayer2(vec2 p) {
    return 2.0 * mod(p.x + p.y, 2.0) + p.y;
}

// 4x4 Bayer threshold in [0,1), p = integer block coordinates
float bayer4(vec2 p) {
    vec2 lo = mod(p, 2.0);
    vec2 hi = mod(floor(p / 2.0), 2.0);
    return (4.0 * bayer2(lo) + bayer2(hi)) / 16.0;
}

void main() {
    vec2 size  = vec2(textureSize(tex, 0));
    vec2 block = floor(v_texcoord * size / PIXEL);
    vec2 uv    = (block + 0.5) * PIXEL / size;

    vec4 c   = texture(tex, uv);
    float lum = dot(c.rgb, vec3(0.2126, 0.7152, 0.0722));

    // quantize to 4 levels with ordered dithering
    float level = clamp(floor(lum * 3.0 + bayer4(block)), 0.0, 3.0);

    vec3 rgb = level < 0.5 ? P0
             : level < 1.5 ? P1
             : level < 2.5 ? P2
             : P3;

    fragColor = vec4(rgb, c.a);
}
