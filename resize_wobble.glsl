#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform vec2 size_velocity;

// @settle 0.18
// @param 0.0 0.00005 0.000002 "Wobble"
const float WOBBLE = 0.000018;

// @param 0.0 0.05 0.001 "Max offset"
const float MAX_OFF = 0.02;

void main() {
    vec2 off = clamp(size_velocity * WOBBLE, vec2(-MAX_OFF), vec2(MAX_OFF));
    vec2 uv = v_texcoord + off * sin(v_texcoord.yx * 30.0) * 0.5;
    fragColor = texture(tex, clamp(uv, 0.0, 1.0));
}
