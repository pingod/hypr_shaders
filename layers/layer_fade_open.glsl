#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform float progress;

// @duration 0.24
void main() {
    float p = clamp(progress, 0.0, 1.0);
    float e = 1.0 - pow(1.0 - p, 3.0);
    vec2 uv = v_texcoord;
    uv.y += (1.0 - e) * 0.02;
    vec4 src = texture(tex, clamp(uv, 0.0, 1.0));
    fragColor = vec4(src.rgb * e, src.a * e);
}
