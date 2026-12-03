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

// @duration 0.62
// @desc 显像管关机：压成亮线再缩成光点（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }

    vec2 c = W * 0.5;
    vec2 hs = W * 0.5;
    float px = 1.0;

    float sy = 1.0 - easeInCubic(remap01(t, 0.0, 0.40));
    float sx = 1.0 - easeInQuad(remap01(t, 0.40, 0.74));
    float lineH = 1.2 * px;
    float halfH = max(hs.y * sy, lineH);
    float halfW = max(hs.x * sx, 1.5 * px) * (1.0 + 0.06 * remap01(t, 0.15, 0.40));

    vec2 q = (p - c) / vec2(halfW, halfH);
    vec4 col = sampleAt(c + q * hs);
    float inside = step(abs(q.x), 1.0) * step(abs(q.y), 1.0);
    col *= inside;

    float flash = remap01(t, 0.12, 0.42);
    col.rgb = mix(col.rgb, vec3(col.a), flash);
    float scan = 0.9 + 0.1 * sin(p.y / px * 2.2);
    col.rgb *= mix(1.0, scan, remap01(t, 0.0, 0.15) * (1.0 - flash));
    float shift = 3.0 * px * remap01(t, 0.05, 0.35) * (1.0 - flash);
    float r = sampleAt(c + (q + vec2(shift / halfW, 0.0)) * hs).r * inside;
    col.r = mix(col.r, max(col.r, r), 0.6);

    float d = max(sdBox(p - c, vec2(halfW, halfH)), 0.0);
    float glowAmt = remap01(t, 0.25, 0.45) * (1.0 - remap01(t, 0.82, 1.0));
    float glow = exp(-d / (10.0 * px)) * 0.55 + exp(-d / (40.0 * px)) * 0.25;
    vec3 tint = mix(vec3(0.75, 0.9, 1.0), vec3(1.0), 0.5);
    vec4 g = vec4(tint * glow * glowAmt, glow * glowAmt * 0.6);

    float fade = 1.0 - remap01(t, 0.80, 1.0);
    fragColor = over(col, g) * fade;
}
