#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform float progress;

// @duration 0.34
// @param 0.70 1.0 0.01 "Start scale"
const float START_SCALE = 0.92;

void main() {
    float p = clamp(progress, 0.0, 1.0);
    float e = 1.0 - pow(1.0 - p, 3.0);
    vec2 uv = (v_texcoord - 0.5) / mix(START_SCALE, 1.0, e) + 0.5;
    vec4 src = texture(tex, clamp(uv, 0.0, 1.0));
    float a = smoothstep(0.0, 0.35, p);
    fragColor = vec4(src.rgb * a, src.a * a);
}
