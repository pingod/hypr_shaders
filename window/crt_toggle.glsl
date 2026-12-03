#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform vec2 surface_size;

// @param 0.0 0.5 0.01 "Scanlines"
const float SCAN = 0.12;

// @param 0.0 0.01 0.0005 "Aberration"
const float ABERRATION = 0.0018;

// @param 0.0 0.9 0.01 "Vignette"
const float VIGNETTE = 0.30;

void main() {
    vec4 src = texture(tex, v_texcoord);
    float r = texture(tex, clamp(v_texcoord + vec2(ABERRATION, 0.0), 0.0, 1.0)).r;
    float b = texture(tex, clamp(v_texcoord - vec2(ABERRATION, 0.0), 0.0, 1.0)).b;
    vec3 col = vec3(r, src.g, b);

    float scan = 0.5 + 0.5 * sin(v_texcoord.y * surface_size.y * 3.14159265);
    col *= 1.0 - SCAN * scan;

    vec2 d = v_texcoord - 0.5;
    col *= 1.0 - VIGNETTE * smoothstep(0.12, 0.85, dot(d, d) * 2.0);

    fragColor = vec4(min(col, vec3(src.a)), src.a);
}
