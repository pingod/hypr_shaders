#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform vec2 surface_size;
uniform float is_active;

// @param 0.0 4.0 0.1 "Blur radius (px)"
const float BLUR_PX = 1.4;

// @param 0.4 1.0 0.01 "Brightness"
const float DIM = 0.82;

void main() {
    vec2 texel = 1.0 / max(surface_size, vec2(1.0));
    vec4 src = texture(tex, v_texcoord);

    float r = BLUR_PX * (1.0 - clamp(is_active, 0.0, 1.0));
    if (r > 0.01) {
        vec4 acc  = src * 0.2270270270;
        acc += texture(tex, v_texcoord + vec2(1.384615, 0.0) * texel * r) * 0.3162162162;
        acc += texture(tex, v_texcoord - vec2(1.384615, 0.0) * texel * r) * 0.3162162162;
        acc += texture(tex, v_texcoord + vec2(0.0, 1.384615) * texel * r) * 0.0702702703;
        acc += texture(tex, v_texcoord - vec2(0.0, 1.384615) * texel * r) * 0.0702702703;
        src = acc;
    }

    float b = mix(DIM, 1.0, clamp(is_active, 0.0, 1.0));
    fragColor = vec4(src.rgb * b, src.a);
}
