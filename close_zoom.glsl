#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform float progress;

// @duration 0.30
// @param 1.0 1.3 0.01 "End scale"
const float END_SCALE = 1.08;

void main() {
    float p = clamp(progress, 0.0, 1.0);
    vec2 uv = (v_texcoord - 0.5) / mix(1.0, END_SCALE, p) + 0.5;
    vec4 src = texture(tex, clamp(uv, 0.0, 1.0));
    float a = 1.0 - smoothstep(0.0, 1.0, p);
    fragColor = vec4(src.rgb * a, src.a * a);
}
