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

// @duration 1.40
// @desc 炸成漫天彩色纸屑（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    float s = 1.0;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }

    vec2 ctr = W * 0.5;

    float inflate = 0.04 * sin(PI * remap01(t, 0.0, 0.12));
    float pop = easeInCubic(remap01(t, 0.08, 0.17));
    float sc = 1.0 + inflate - 0.15 * pop;
    vec4 win = sampleAt(ctr + (p - ctr) / sc);
    win.rgb = mix(win.rgb, vec3(win.a), 0.75 * remap01(t, 0.06, 0.15));
    win *= 1.0 - pop;

    vec4 acc = vec4(0.0);

    vec2 q = (p - ctr) / (W * 0.5);
    float ringR = mix(0.5, 1.45, easeOutCubic(remap01(t, 0.10, 0.40)));
    float ringA = remap01(t, 0.10, 0.13) * (1.0 - remap01(t, 0.13, 0.40));
    float ring = exp(-pow((length(q) - ringR) / 0.03, 2.0)) * ringA;
    acc.rgb += vec3(1.0, 0.90, 0.70) * ring * 0.30;

    const float burst = 0.12;
    if (t > burst) {
        float Tp = (t - burst) * (duration > 0.0 ? duration : 1.4);
        const float drag = 3.0;
        const float g = 1300.0;
        float ed = (1.0 - exp(-drag * Tp)) / drag;
        float fall = (g * s / drag) * (Tp - ed);
        float spread = (ed * drag) * 85.0 * s;
        float flutterAmp = remap01(Tp, 0.15, 0.6) * 16.0 * s;
        float clusterR = spread * 1.5 + flutterAmp + 14.0 * s;

        for (int i = 0; i < 56; i++) {
            vec3 r = hash32(vec2(float(i) * 1.618 + 0.5, seed * 91.3 + 3.0));
            vec2 start = W * (0.06 + 0.88 * r.xy);
            vec2 away = (start - ctr) / max(W.x, W.y);
            vec2 dir = away * 1.6 + (r.zx - 0.5) * 0.8 + vec2(0.0, -0.55);
            vec2 pos = start + dir * (mix(700.0, 1500.0, r.z) * s * ed);
            pos.y += fall;
            vec2 d0 = p - pos;
            if (dot(d0, d0) > clusterR * clusterR) continue;

            for (int j = 0; j < 3; j++) {
                vec3 rj = fract(r * vec3(13.17, 7.31, 5.77) * float(j + 1) + r.zxy + float(j) * 0.37);
                vec2 off = (rj.xy - 0.5) * 2.0 * spread;
                off.x += sin(Tp * mix(5.0, 10.0, rj.z) + rj.x * TAU) * flutterAmp;

                // One piece at offset d from its center.
                vec2 d = d0 - off;
                float size = mix(6.0, 11.5, rj.x) * s;
                vec4 c = vec4(0.0);
                if (dot(d, d) <= size * size * 1.3) {
                    d = rot(-(rj.y * TAU + (rj.z - 0.5) * 24.0 * Tp)) * d;
                    float flip = cos(Tp * mix(7.0, 16.0, rj.z) + rj.x * TAU);
                    float cov;
                    if (rj.y < 0.2) {
                        vec2 e = d / vec2(max(abs(flip), 0.15), 1.0);
                        cov = 1.0 - smoothstep(-0.6 * s, 0.6 * s, length(e) - size * 0.55);
                    } else {
                        vec2 hs = vec2(size * 0.95, size * 0.42 * max(abs(flip), 0.07));
                        cov = 1.0 - smoothstep(-0.6 * s, 0.6 * s, sdBox(d, hs));
                    }
                    if (cov > 0.0) {
                        int ci = (i * 3 + j) & 7;
                        vec3 col = vec3(1.0, 0.30, 0.38);
                        if (ci == 1) col = vec3(1.00, 0.78, 0.18);
                        else if (ci == 2) col = vec3(0.28, 0.84, 0.46);
                        else if (ci == 3) col = vec3(0.24, 0.58, 1.00);
                        else if (ci == 4) col = vec3(0.70, 0.40, 1.00);
                        else if (ci == 5) col = vec3(1.00, 0.50, 0.78);
                        else if (ci == 6) col = vec3(0.18, 0.86, 0.92);
                        else if (ci == 7) col = vec3(1.00, 0.58, 0.20);
                        col *= flip > 0.0 ? 0.78 + 0.22 * flip : 0.58 + 0.22 * -flip;
                        col += pow(abs(flip), 16.0) * 0.35;
                        c = premul(col, cov);
                    }
                }
                if (c.a <= 0.0) continue;
                float life = 1.0 - remap01(t, 0.55 + 0.38 * rj.y, 0.98);
                acc = over(c * life, acc);
            }
        }
    }

    vec4 res = over(acc, win);
    fragColor = res * (1.0 - remap01(t, 0.97, 1.0));
}
