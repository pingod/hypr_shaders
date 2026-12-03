#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform vec2 velocity;

// @settle 0.20
// @param 0.0 0.00006 0.000002 "Smear"
const float SMEAR = 0.000018;

// @param 0.0 0.08 0.001 "Max offset"
const float MAX_OFF = 0.03;

void main() {
    vec2 off = clamp(vec2(velocity.x * SMEAR, 0.0),
                     vec2(-MAX_OFF, 0.0), vec2(MAX_OFF, 0.0));
    vec4 acc  = texture(tex, v_texcoord) * 0.55;
    acc += texture(tex, clamp(v_texcoord - off * 0.5, 0.0, 1.0)) * 0.25;
    acc += texture(tex, clamp(v_texcoord - off, 0.0, 1.0)) * 0.2;
    fragColor = acc;
}
