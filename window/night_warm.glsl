#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;

// @param 0.0 1.0 0.01 "Warmth"
const float WARM = 0.45;

// @param 0.5 1.0 0.01 "Brightness"
const float BRIGHT = 0.92;

void main() {
    vec4 src = texture(tex, v_texcoord);
    vec3 col = src.rgb * vec3(1.0, 1.0 - WARM * 0.20, 1.0 - WARM * 0.50) * BRIGHT;
    fragColor = vec4(min(col, vec3(src.a)), src.a);
}
