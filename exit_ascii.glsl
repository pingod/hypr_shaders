#version 320 es
precision highp float;

in vec2 v_texcoord;
out vec4 fragColor;
uniform sampler2D tex;

uniform float progress;
uniform float time;
uniform float seed;
uniform float duration;
uniform vec4  window_rect;
uniform vec2  surface_size;

// Work in window-local pixels: origin at the window's top-left, y grows down.
vec2 winPx() { return surface_size * window_rect.zw; }
vec2 toUV(vec2 lp) { return window_rect.xy + lp / winPx() * window_rect.zw; }
vec4 sampleAt(vec2 lp) { return texture(tex, toUV(lp)); }
vec4 sampleAtLod(vec2 lp, float lod) { return textureLod(tex, toUV(lp), lod); }

const float PI  = 3.14159265358979;
const float TAU = 6.28318530717959;

float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash21(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
vec2 hash22(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.xx + p3.yz) * p3.zy); }
vec3 hash32(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); p3 += dot(p3, p3.yxz + 33.33); return fract((p3.xxy + p3.yzz) * p3.zyx); }

float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    vec2 w = f * f * (3.0 - 2.0 * f);
    float a = hash21(i), b = hash21(i + vec2(1, 0));
    float c = hash21(i + vec2(0, 1)), d = hash21(i + vec2(1, 1));
    return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}
float fbm(vec2 p, int octaves) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < octaves; i++) { v += a * noise(p); p = p * 2.03 + 17.17; a *= 0.5; }
    return v;
}

float easeInQuad(float t) { return t * t; }
float easeOutQuad(float t) { return 1.0 - (1.0 - t) * (1.0 - t); }
float easeInOutQuad(float t) { return t < 0.5 ? 2.0 * t * t : 1.0 - pow(-2.0 * t + 2.0, 2.0) * 0.5; }
float easeInCubic(float t) { return t * t * t; }
float easeOutCubic(float t) { return 1.0 - pow(1.0 - t, 3.0); }
float easeInOutCubic(float t) { return t < 0.5 ? 4.0 * t * t * t : 1.0 - pow(-2.0 * t + 2.0, 3.0) * 0.5; }
float easeOutBack(float t) { const float c = 1.70158; float s = t - 1.0; return 1.0 + (c + 1.0) * s * s * s + c * s * s; }
float remap01(float x, float a, float b) { return clamp((x - a) / (b - a), 0.0, 1.0); }

float sdBox(vec2 p, vec2 halfSize) { vec2 d = abs(p) - halfSize; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sdRoundBox(vec2 p, vec2 halfSize, float r) { return sdBox(p, halfSize - r) - r; }
float sdSegment(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0); return length(pa - ba * h); }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, s, -s, c); }

float luminance(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec4 premul(vec3 rgb, float a) { return vec4(rgb * a, a); }
vec4 over(vec4 top, vec4 bottom) { return top + bottom * (1.0 - top.a); }

// @duration 1.35
// @desc 变成荧光绿字符再从下往上刷掉（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    vec4 orig = sampleAt(p);
    if (t <= 0.0) { fragColor = orig; return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }
    if (orig.a <= 0.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    float gp = 1.45 * S;
    vec2 cs = vec2(6.0, 9.0) * gp;
    vec2 g = p / cs;
    vec2 cell = floor(g);
    vec2 grid = ceil(W / cs);
    vec2 lp = fract(g) * vec2(6.0, 9.0);
    vec2 ccPx = (cell + 0.5) * cs;

    float texelsPerPx = float(textureSize(tex, 0).x) / W.x;
    float lod = log2(max(cs.x, cs.y) * texelsPerPx);
    vec4 avg = sampleAtLod(ccPx, lod);
    vec3 straight = avg.rgb / max(avg.a, 1e-3);
    float lum = luminance(straight);
    vec4 whole = sampleAtLod(W * 0.5, 16.0);
    float globalLum = luminance(whole.rgb / max(whole.a, 1e-3));
    float ink = globalLum > 0.5 ? 1.0 - lum : lum;
    ink = smoothstep(0.04, 0.8, ink);

    float edgeDist = min(min(ccPx.x, W.x - ccPx.x), min(ccPx.y, W.y - ccPx.y));
    float edge = clamp(edgeDist / (0.5 * min(W.x, W.y)), 0.0, 1.0);
    float rnd = hash21(cell + floor(seed * 113.0));
    float tc = 0.02 + 0.30 * edge + 0.06 * rnd;
    float k = smoothstep(tc, tc + 0.07, t);

    float tick = floor(time * 28.0);
    int gi = int(clamp(ink, 0.0, 0.999) * 10.0);
    if (t < tc + 0.13) gi = int(hash21(cell + tick * 0.731) * 10.0);
    else if (hash21(cell * 1.13 + tick * 0.37) < 0.025) gi = int(hash21(cell + tick) * 10.0);

    float colRnd = hash11(cell.x * 1.37 + seed * 71.0);
    float tf = 0.44 + 0.24 * colRnd;
    const float trail = 7.0;
    float speed = (grid.y + trail + 2.0) / (0.96 - tf);
    float front = (t - tf) * speed - 1.0;
    float dr = front - cell.y;

    vec3 phos = vec3(0.30, 1.00, 0.48);
    vec3 glyphCol = mix(straight, phos, 0.55) * (0.95 + 0.5 * ink);
    vec3 bgCol = straight * 0.10 + vec3(0.0, 0.035, 0.015);
    float bgA = 0.93;
    float glyphA = 1.0;

    if (dr >= trail) { fragColor = vec4(0.0); return; }
    if (dr >= 0.0) {
        int rg = int(hash21(cell + floor(time * 18.0) * 0.917) * 10.0);
        if (dr < 1.0) {
            gi = rg;
            glyphCol = vec3(0.85, 1.0, 0.9) * 1.6;
            bgA = 0.93;
        } else {
            float f = 1.0 - (dr - 1.0) / (trail - 1.0);
            gi = rg;
            glyphCol = phos * (0.5 + 0.8 * f);
            glyphA = f;
            bgA = 0.93 * f * f;
        }
    }

    // 5x7 bitmap glyphs, bit 4 = leftmost pixel.
    int gx = int(floor(lp.x));
    int gy = int(floor(lp.y)) - 1;
    float on = 0.0;
    if (gx >= 0 && gx <= 4 && gy >= 0 && gy <= 6) {
        const int FONT[70] = int[70](
             0,  0,  0,  0,  0, 12, 12,
             0,  0,  0, 14,  0,  0,  0,
             0, 12, 12,  0, 12, 12,  0,
             0,  4,  4, 31,  4,  4,  0,
             0,  0, 31,  0, 31,  0,  0,
             0, 21, 14, 31, 14, 21,  0,
             0,  0, 14, 17, 17, 14,  0,
            25, 26,  2,  4,  8, 11, 19,
            10, 10, 31, 10, 31, 10, 10,
            14, 17, 23, 21, 23, 16, 15);
        int row = FONT[clamp(gi, 0, 9) * 7 + gy];
        on = float((row >> (4 - gx)) & 1);
        vec2 f = fract(lp) - 0.5;
        float dotShape = smoothstep(0.66, 0.40, length(f));
        on *= mix(1.0, dotShape, 0.45);
    }
    if (dr < 0.0 && ink < 0.08 && hash21(cell * 0.71 + 9.0) < 0.6) on = 0.0;

    float flash = 1.0 - abs(k * 2.0 - 1.0);
    vec3 rgb = mix(bgCol, glyphCol, on) + phos * flash * 0.5 * (0.4 + on);
    float a = max(bgA, on * glyphA);
    rgb *= 0.92 + 0.08 * sin(p.y / S * 2.4);
    vec4 asc = premul(rgb, a * orig.a);

    fragColor = mix(orig, asc, k);
}
