#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;

// @param 0.0 1.0 0.01 "Vignette"
const float VIGNETTE = 0.28;

void main() {
    vec4 src = texture(tex, v_texcoord);
    vec2 d = v_texcoord - 0.5;
    float v = 1.0 - VIGNETTE * smoothstep(0.12, 0.85, dot(d, d) * 2.0);
    fragColor = vec4(src.rgb * v, src.a);
}
