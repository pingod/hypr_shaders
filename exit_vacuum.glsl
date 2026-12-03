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

// @duration 0.75
// @desc 被吸进一点、旋着缩没（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    float s = 1.0;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }

    // No cursor position here; pick a stable spot inside the window from the seed.
    vec2 C = W * vec2(0.30 + 0.40 * hash11(seed * 91.7), 0.30 + 0.40 * hash11(seed * 57.3));
    vec2 far = max(abs(C), abs(W - C));
    float Rmax = length(far) + 1.0;

    vec2 d = p - C;
    float r = length(d);
    vec4 col = vec4(0.0);

    float lt0 = clamp((t - 0.5 * (Rmax / Rmax)) / 0.5, 0.0, 1.0);
    if (Rmax * (1.0 - (easeInCubic(lt0) * 0.85 + easeInQuad(lt0) * 0.15)) >= r) {
        float lo = r, hi = Rmax;
        for (int i = 0; i < 16; i++) {
            float mid = 0.5 * (lo + hi);
            float ltm = clamp((t - 0.5 * (mid / Rmax)) / 0.5, 0.0, 1.0);
            float rm = mid * (1.0 - (easeInCubic(ltm) * 0.85 + easeInQuad(ltm) * 0.15));
            if (rm < r) lo = mid; else hi = mid;
        }
        float r0 = 0.5 * (lo + hi);
        float lt = clamp((t - 0.5 * (r0 / Rmax)) / 0.5, 0.0, 1.0);
        float E = easeInCubic(lt) * 0.85 + easeInQuad(lt) * 0.15;
        float swirl = (fract(seed * 3.7) > 0.5 ? 1.0 : -1.0) * 1.6 * E * E;
        float a = atan(d.y, d.x) - swirl;
        vec2 src = C + r0 * vec2(cos(a), sin(a));
        float lod = clamp(log2(1.0 / max(1.0 - E, 0.02)) * 0.7, 0.0, 5.0);
        col = sampleAtLod(src, lod);
        col.rgb *= 1.0 - 0.35 * E;
        col.rgb += vec3(0.9, 0.95, 1.0) * col.a * 0.35 * E * E;
    }

    float flash = sin(PI * remap01(t, 0.72, 1.0));
    float glow = exp(-r / (10.0 * s)) * 0.9 + exp(-r / (34.0 * s)) * 0.3;
    vec3 tint = mix(vec3(1.0), vec3(0.95, 0.72, 0.35), 0.45);
    vec4 g = vec4(tint * glow * flash, glow * flash * 0.25);

    fragColor = over(g, col) * (1.0 - remap01(t, 0.94, 1.0));
}
