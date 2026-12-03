#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform float progress;

// @duration 0.34
// @param 8.0 128.0 1.0 "Start blocks"
const float BLOCKS = 64.0;

void main() {
    float p = clamp(progress, 0.0, 1.0);
    float grid = mix(BLOCKS, 1.0, p * p);
    vec2 uv = (floor(v_texcoord * grid) + 0.5) / grid;
    vec4 src = texture(tex, uv);
    float a = smoothstep(0.0, 0.45, p);
    fragColor = vec4(src.rgb * a, src.a * a);
}
