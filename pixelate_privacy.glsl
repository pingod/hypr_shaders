#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;
uniform vec2 surface_size;

// @param 8.0 160.0 1.0 "Block size (px)"
const float BLOCK = 42.0;

void main() {
    vec2 blocks = max(surface_size / BLOCK, vec2(1.0));
    vec2 uv = (floor(v_texcoord * blocks) + 0.5) / blocks;
    fragColor = texture(tex, uv);
}
