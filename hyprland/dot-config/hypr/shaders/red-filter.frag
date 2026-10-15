// Red monochrome + high-contrast screen filter for Hyprland.
// Toggled at runtime by the nox-menu action "display-red-filter".
#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

const float CONTRAST = 2.12; // [1, 3] 1.0 = unchanged, >1.0 = more contrast

void main() {
    vec4 pixColor = texture(tex, v_texcoord);

    // luminance of the original pixel
    float lum = dot(pixColor.rgb, vec3(0.2126, 0.7152, 0.0722));

    // push values away from mid-grey, then clamp
    lum = clamp((lum - 0.5) * CONTRAST + 0.5, 0.0, 1.0);

    // map luminance onto pure red
    fragColor = vec4(lum, 0.0, 0.0, pixColor.a);
}
