// CRT look: soft horizontal bleed, scanlines, aperture-grille phosphor mask, vignette.
// Color-only (no geometry distortion) so the hardware cursor stays aligned.
// Deliberately static: Hyprland only redraws damaged regions, so time-based
// flicker would render in patches.
#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

const float SCANLINE_PERIOD   = 1.84; // [1, 8] physical pixels per scanline
const float SCANLINE_STRENGTH = 0.685; // [0, 1] 0 = none, 1 = fully black lines
const float MASK_STRENGTH     = 0.220; // [0, 1] dimming of the two "off" phosphors
const float VIGNETTE          = 1.000; // [0, 1] darkening at the corners
const float GAIN              = 1.66; // [0.5, 2] compensate for the darkening above

void main() {
    vec2 size = vec2(textureSize(tex, 0));
    vec2 px   = v_texcoord * size;
    vec2 dx   = vec2(1.0 / size.x, 0.0);

    // slight horizontal bleed
    vec4 c = 0.25 * texture(tex, v_texcoord - dx)
           + 0.50 * texture(tex, v_texcoord)
           + 0.25 * texture(tex, v_texcoord + dx);

    // scanlines
    float wave = 0.5 + 0.5 * sin(px.y * 6.2831853 / SCANLINE_PERIOD);
    float scan = 1.0 - SCANLINE_STRENGTH * wave;

    // aperture grille: each pixel column favours one of R, G, B
    float col = mod(floor(px.x), 3.0);
    vec3 mask = vec3(1.0 - MASK_STRENGTH);
    if (col < 0.5)      mask.r = 1.0;
    else if (col < 1.5) mask.g = 1.0;
    else                mask.b = 1.0;

    // vignette
    float d   = distance(v_texcoord, vec2(0.5));
    float vig = 1.0 - VIGNETTE * smoothstep(0.35, 0.9, d);

    vec3 rgb = c.rgb * mask * scan * vig * GAIN;
    fragColor = vec4(clamp(rgb, 0.0, 1.0), c.a);
}
