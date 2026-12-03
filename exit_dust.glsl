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
// @desc 化成灰烬被风吹散（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    float P = 2.5 * S;
    float ltr = fract(seed * 3.7) > 0.7 ? -1.0 : 1.0;
    vec2 baseDir = normalize(vec2(ltr, -0.6));
    float L = min(170.0 + 0.2 * W.x / S, 320.0) * S;
    const float life = 0.34;

    float margin = 24.0 * S;
    if (p.y > W.y + margin) { fragColor = vec4(0.0); return; }
    if (ltr > 0.0 && p.x < -margin) { fragColor = vec4(0.0); return; }
    if (ltr < 0.0 && p.x > W.x + margin) { fragColor = vec4(0.0); return; }

    float relP = clamp((t - max(0.04 + 0.40 * clamp((ltr > 0.0 ? p.x : W.x - p.x) / W.x, -0.2, 1.2)
        + 0.12 * fbm(p / (90.0 * S) + seed * 17.0, 2) + 0.03 * clamp(p.y / W.y, 0.0, 1.0), 0.02)) * 4.0, 0.0, 1.0);
    if (relP > 0.0) {
        vec2 tp = p / (38.0 * S);
        vec2 w = vec2(noise(tp + vec2(0.0, time * 1.3)), noise(tp + vec2(5.2, 1.3 - time * 1.1))) - 0.5;
        p += w * 32.0 * S * relP;
    }

    float seedOff = floor(seed * 31.0);
    vec4 base = vec4(0.0);
    vec4 dust = vec4(0.0);
    for (int k = 0; k < 6; k++) {
        float fk = float(k);
        float ang = (hash11(fk * 3.1 + 1.7 + seedOff) - 0.5) * 0.9;
        float spd = 0.55 + 0.9 * hash11(fk * 7.3 + 4.1 + seedOff);
        vec2 D = rot(ang * ltr) * baseDir;
        float delay = fk / 6.0 * 0.08;

        vec2 s = p;
        float lt = 0.0;
        for (int it = 0; it < 4; it++) {
            vec2 uv = s / W;
            float x = ltr > 0.0 ? uv.x : 1.0 - uv.x;
            float n = fbm(s / (90.0 * S) + seed * 17.0, 2);
            float rel = 0.04 + 0.40 * clamp(x, -0.2, 1.2) + 0.12 * n + 0.03 * clamp(uv.y, 0.0, 1.0);
            lt = clamp((t - rel - delay) / life, 0.0, 1.0);
            s = p - D * (L * spd * (0.25 * lt + 0.75 * lt * lt));
        }

        vec2 cf = s / P;
        vec2 cell = floor(cf);
        int cls = int(hash21(cell + seedOff) * 6.0);
        if (cls != k) continue;

        if (lt <= 0.0) { base = sampleAt(s); continue; }
        float h2 = hash21(cell * 1.7 + 3.3);
        float ltp = clamp(lt * (0.75 + 0.55 * h2), 0.0, 1.0);
        float shrink = 1.0 - 0.55 * ltp;
        vec2 loc = fract(cf) - 0.5;
        if (max(abs(loc.x), abs(loc.y)) > 0.5 * shrink) continue;
        vec4 col = sampleAt((cell + 0.5 + loc / shrink) * P);
        float lum = luminance(col.rgb / max(col.a, 1e-3));
        vec3 ash = vec3(0.36, 0.32, 0.29) * (0.55 + 0.7 * lum) * col.a;
        col.rgb = mix(col.rgb, ash, smoothstep(0.0, 0.7, ltp) * 0.85);
        col *= 1.0 - smoothstep(0.25, 1.0, ltp);
        dust = over(col, dust);
    }
    fragColor = over(dust, base);
}
