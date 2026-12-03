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

// @duration 0.95
// @desc 碎成方块像素飘走（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    float B = 11.0 * S;
    vec2 grid = ceil(W / B);

    float ang = (seed - 0.5) * 0.7;
    vec2 D = vec2(sin(ang), -cos(ang));
    if (abs(D.x) < 0.02) D.x = 0.02;
    D = normalize(D);
    float L = min(150.0 + 0.25 * W.x / S, 380.0) * S;

    if (p.y > W.y + B) { fragColor = vec4(0.0); return; }
    if (p.y < -L - B) { fragColor = vec4(0.0); return; }

    float pick = fract(seed * 7.31);
    vec2 sweepDir = pick < 0.34 ? vec2(0.0, 1.0)
                  : (pick < 0.67 ? normalize(vec2(0.7, 1.0)) : normalize(vec2(-0.7, 1.0)));
    float sweepNorm = 0.5 * (abs(sweepDir.x) + abs(sweepDir.y));
    float seedOffset = floor(seed * 97.0);
    vec3 glintCol = mix(vec3(1.0), vec3(0.98, 0.74, 0.30), 0.35);

    vec2 ro = p / B;
    vec2 rd = -D;
    vec2 cell = floor(ro);
    vec2 stp = sign(rd);
    vec2 tDelta = abs(1.0 / rd);
    vec2 tMax = (mix(cell, cell + 1.0, step(0.0, stp)) - ro) / rd;
    float maxT = L / B + 1.5;

    vec4 result = vec4(0.0);
    for (int i = 0; i < 96; i++) {
        if (all(greaterThanEqual(cell, vec2(0.0))) && all(lessThan(cell, grid))) {
            vec2 cuv = (cell + 0.5) / grid;
            float h = hash21(cell + seedOffset);
            float sweep = dot(cuv - 0.5, sweepDir) / sweepNorm * 0.5 + 0.5;
            float delay = 0.02 + sweep * 0.50 + h * 0.13;
            float lt = clamp((t - delay) / 0.33, 0.0, 1.0);
            float m = L * (0.2 * lt + 0.8 * lt * lt) * (0.85 + 0.3 * hash11(h * 91.7));
            float shrink = 1.0 - 0.62 * lt;
            vec2 cc = (cell + 0.5) * B;
            vec2 d = p - (cc + D * m);
            float halfB = 0.5 * B * shrink;
            float md = max(abs(d.x), abs(d.y));
            if (md <= halfB + 0.75) {
                float cov = lt > 0.0 ? clamp(halfB - md + 0.75, 0.0, 1.0) : (md <= halfB ? 1.0 : 0.0);
                vec4 col = sampleAtLod(lt > 0.0 ? cc + d / shrink : p, 0.0);
                float glint = lt * (1.0 - lt) * 4.0;
                col.rgb += glintCol * col.a * 0.28 * glint * glint;
                col *= (1.0 - smoothstep(0.35, 1.0, lt)) * cov;
                result = over(col, result);
            }
        }
        float tNext = min(tMax.x, tMax.y);
        if (tNext > maxT) break;
        if (tMax.x < tMax.y) { tMax.x += tDelta.x; cell.x += stp.x; }
        else                 { tMax.y += tDelta.y; cell.y += stp.y; }
    }
    fragColor = result;
}
