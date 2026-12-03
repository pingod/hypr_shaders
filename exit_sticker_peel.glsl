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

// @duration 1.05
// @desc 像贴纸从一角卷起揭走（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    float s = 1.0;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }

    float pick = fract(seed * 7.31);
    int corner = pick < 0.4 ? 2 : pick < 0.8 ? 3 : pick < 0.9 ? 1 : 0;
    vec2 sgn = corner == 0 ? vec2(1, 1) : corner == 1 ? vec2(-1, 1) : corner == 2 ? vec2(-1, -1) : vec2(1, -1);
    vec2 cornerPos = W * (0.5 - 0.5 * sgn);
    vec2 dir = normalize(sgn * vec2(1.0, 0.8));
    float L = dot(W, abs(dir));
    float sizeK = clamp(min(W.x, W.y) / 420.0, 0.6, 1.6);

    float peel = remap01(t, 0.0, 0.70);
    float lift = easeInCubic(remap01(t, 0.50, 1.0));
    float R = (12.0 + 26.0 * peel) * s * sizeK;
    float c = (0.50 * L + PI * R) * (0.55 * peel + 0.45 * easeInOutQuad(peel));
    const float k = 0.52;
    float shadowAmt = remap01(c, 0.0, 3.0 * R);

    vec2 pivot = W * 0.5;
    vec2 fly = (dir * 0.16 * L + vec2(0.0, -50.0 * s)) * lift;
    float sc = 1.0 + 0.16 * lift;
    float ang = (corner == 2 || corner == 0 ? 1.0 : -1.0) * 0.16 * lift;
    vec2 ps = pivot + rot(-ang) * (p - pivot - fly) / sc;

    float sp = dot(ps - cornerPos, dir);

    vec4 outc = vec4(0.0);
    bool done = false;

    // Lifted flap, back side up.
    if (sp >= c) {
        float s0 = c - PI * R - (sp - c) / k;
        vec4 w = sampleAt(ps + (s0 - sp) * dir);
        if (w.a > 0.002) {
            float x = (sp - c) / max(k * (c - PI * R), 1.0);
            float spec = 0.12 * exp(-(sp - c) / (2.0 * R)) + 0.10 * exp(-pow((x - 0.35) / 0.18, 2.0));
            vec3 base = vec3(0.93, 0.94, 0.965);
            vec3 col = base * (0.62 + 0.38 * (0.88 + 0.12 * x)) + vec3(spec);
            col = mix(col, w.rgb / max(w.a, 1e-3), 0.05);
            outc = premul(col, w.a);
            done = w.a > 0.995;
        }
    }

    // The curl.
    if (!done && sp >= c - R && sp < c) {
        float x = clamp((c - sp) / R, 0.0, 1.0);
        float phiU = PI - asin(x);
        vec4 w = sampleAt(ps + ((c - R * phiU) - sp) * dir);
        if (w.a > 0.002) {
            float nz = -cos(phiU);
            float spec = 0.55 * exp(-pow((phiU - 0.74 * PI) / 0.16, 2.0));
            vec3 base = vec3(0.93, 0.94, 0.965);
            vec3 col = base * (0.62 + 0.38 * nz) + vec3(spec);
            col = mix(col, w.rgb / max(w.a, 1e-3), 0.05);
            outc = over(outc, premul(col, w.a));
            done = outc.a > 0.995;
        }
        if (!done) {
            float phiL = asin(x);
            vec4 f = sampleAt(ps + ((c - R * phiL) - sp) * dir);
            if (f.a > 0.002) {
                outc = over(outc, vec4(f.rgb * (0.45 + 0.4 * cos(phiL)), f.a));
                done = outc.a > 0.995;
            }
        }
    }

    // Still stuck down, shaded by the flap.
    if (!done && sp >= c) {
        vec4 f = sampleAt(ps);
        if (f.a > 0.0) {
            float shade = 1.0 - 0.30 * shadowAmt * exp(-(sp - c) / (1.6 * R))
                              - 0.10 * shadowAmt * exp(-(sp - c) / (6.0 * R));
            outc = over(outc, vec4(f.rgb * shade, f.a));
            done = outc.a > 0.995;
        }
    }

    // Soft shadow on the desktop.
    if (!done) {
        vec2 onFold = ps + (c - sp) * dir;
        float inCol = 1.0 - smoothstep(-2.0 * s, 10.0 * s, sdBox(onFold - W * 0.5, W * 0.5));
        float curlSh = 0.24 * shadowAmt * exp(-abs(sp - (c - 0.4 * R)) / (1.6 * R)) * inCol;
        vec2 shp = pivot + (p - pivot - fly * 0.6 - vec2(0.0, 26.0 * s) * lift) / (1.0 + 0.06 * lift);
        float blur = (14.0 + 50.0 * lift) * s;
        float liftSh = 0.20 * sin(PI * min(lift * 1.2, 1.0)) * (1.0 - smoothstep(-blur, blur, sdBox(shp - W * 0.5, W * 0.5)));
        float sh = max(curlSh * (1.0 - lift), liftSh);
        outc = over(outc, vec4(0.0, 0.0, 0.0, sh));
    }

    float fade = 1.0 - easeInOutQuad(remap01(t, 0.62, 1.0));
    fragColor = outc * fade;
}
