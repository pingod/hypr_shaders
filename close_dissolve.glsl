#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform float progress;
uniform float seed;

// @duration 0.36
// @param 4.0 48.0 1.0 "Grain"
const float GRAIN = 22.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21) + seed);
    p += dot(p, p + 34.56);
    return fract(p.x * p.y);
}

void main() {
    vec4 src = texture(tex, v_texcoord);
    float n = hash21(floor(v_texcoord * GRAIN));
    float p = progress * 1.2 - 0.1;
    float m = 1.0 - smoothstep(n - 0.10, n + 0.10, p);
    fragColor = vec4(src.rgb * m, src.a * m);
}
