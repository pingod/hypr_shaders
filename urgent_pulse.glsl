#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform float time;
uniform float progress;

// @duration 1.80
// @color "Pulse colour"
const vec3 URGENT = vec3(1.0, 0.12, 0.08);

// @param 0.0 2.0 0.01 "Strength"
const float STRENGTH = 0.75;

// @param 0.01 0.20 0.005 "Edge width"
const float EDGE = 0.085;

void main() {
    vec4 src = texture(tex, v_texcoord);
    float d = min(min(v_texcoord.x, 1.0 - v_texcoord.x),
                  min(v_texcoord.y, 1.0 - v_texcoord.y));
    float edge = 1.0 - smoothstep(0.0, EDGE, d);
    float pulse = 0.55 + 0.45 * sin(time * 9.0);
    float fade = 1.0 - smoothstep(0.0, 1.0, clamp(progress, 0.0, 1.0));
    float g = edge * pulse * fade * STRENGTH;
    vec3 col = src.rgb + URGENT * g * src.a;
    fragColor = vec4(min(col, vec3(src.a)), src.a);
}
