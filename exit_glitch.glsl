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

// @duration 0.80
// @desc 数字信号崩坏：撕裂、RGB 分离、噪点（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    float tick = floor(time * 24.0) + floor(seed * 1000.0);
    float I = pow(remap01(t, 0.0, 0.68), 1.25);
    float burst = step(0.55, hash11(tick * 1.7 + 0.3));
    float amp = I * (0.35 + 0.65 * burst);

    float squash = easeInCubic(remap01(t, 0.68, 0.88));
    vec2 c = W * 0.5;
    float sy = mix(1.0, 0.012, squash);
    float sx = 1.0 + 0.18 * squash;
    vec2 q = c + (p - c) / vec2(sx, sy);

    float sliceH = mix(5.0, 46.0, hash11(tick + 2.0)) * S;
    float sliceId = floor(q.y / sliceH + hash11(tick + 3.0) * 7.0);
    float shiftOn = step(1.0 - amp * 0.75, hash21(vec2(sliceId * 1.3, tick + 9.0)));
    float dx = (hash21(vec2(sliceId, tick)) - 0.5) * amp * 0.28 * W.x * shiftOn;
    dx += (hash21(vec2(floor(q.y / S), tick)) - 0.5) * 3.0 * S * amp;

    vec2 bsize = vec2(90.0, 22.0) * S * (0.5 + hash11(tick + 5.0));
    vec2 bid = floor(q / bsize);
    float bh = hash21(bid + tick * 0.37);
    vec2 boff = (hash22(bid + tick) - 0.5) * vec2(70.0, 14.0) * S * step(1.0 - amp * 0.35, bh);

    vec2 sp = q + vec2(dx, 0.0) + boff;
    float split = (5.0 + 20.0 * burst) * S * amp + 4.0 * S * squash;
    vec4 cr = sampleAt(sp + vec2(split, 0.0));
    vec4 cg = sampleAt(sp);
    vec4 cb = sampleAt(sp - vec2(split, 0.0));
    vec4 col = vec4(cr.r, cg.g, cb.b, max(cg.a, max(cr.a, cb.a)));

    float inv = step(1.0 - amp * 0.12, hash21(bid * 1.7 + tick * 0.21));
    col.rgb = mix(col.rgb, col.a - col.rgb, inv);
    float tintOn = step(1.0 - amp * 0.2, hash21(vec2(sliceId * 0.7, tick + 17.0)));
    vec3 tint = hash11(sliceId + tick) > 0.5 ? vec3(0.2, 1.0, 1.0) : vec3(1.0, 0.2, 0.9);
    col.rgb = mix(col.rgb, col.rgb * tint, tintOn * 0.8);

    vec2 nid = floor(q / (vec2(60.0, 10.0) * S));
    float noiseOn = step(1.0 - amp * 0.18 * burst, hash21(nid + tick * 1.31));
    float n = hash21(floor(p / S) + tick * 3.7);
    col = mix(col, vec4(vec3(n), 1.0) * col.a, noiseOn * 0.85);

    col.rgb = mix(col.rgb, vec3(col.a), squash * 0.85);

    float blinkOn = step(0.45, hash11(tick * 3.1 + 0.7));
    float fade = 1.0 - remap01(t, 0.88, 1.0);
    float vis = t < 0.88 ? 1.0 : blinkOn * fade;
    fragColor = col * vis;
}
