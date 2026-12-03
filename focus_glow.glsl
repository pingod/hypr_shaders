#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform float progress;

// @duration 0.50
// @color "Glow colour"
const vec3 GLOW = vec3(1.0, 0.62, 0.18);

// @param 0.0 2.0 0.01 "Strength"
const float STRENGTH = 0.55;

// @param 0.01 0.20 0.005 "Edge width"
const float EDGE = 0.055;

void main() {
    vec4 src = texture(tex, v_texcoord);
    float d = min(min(v_texcoord.x, 1.0 - v_texcoord.x),
                  min(v_texcoord.y, 1.0 - v_texcoord.y));
    float edge = 1.0 - smoothstep(0.0, EDGE, d);
    float fade = 1.0 - smoothstep(0.0, 1.0, clamp(progress, 0.0, 1.0));
    float g = edge * fade * STRENGTH;
    vec3 col = src.rgb + GLOW * g * src.a;
    fragColor = vec4(min(col, vec3(src.a)), src.a);
}
