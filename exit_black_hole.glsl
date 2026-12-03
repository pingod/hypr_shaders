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

// @duration 1.15
// @desc 奇点把窗口拧成漩涡吞掉（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    vec2 c = W * 0.5;
    vec2 d = p - c;
    float r = length(d);
    vec2 dir = r > 0.0 ? d / r : vec2(0.0);
    float R = 0.5 * length(W);
    float spin = seed < 0.5 ? 1.0 : -1.0;

    float grow = easeOutCubic(remap01(t, 0.0, 0.45));
    float collapse = 1.0 - easeInCubic(remap01(t, 0.68, 0.90));
    float Rmax = min(0.12 * R, 64.0 * S);
    float Rh = Rmax * grow * collapse;

    float pullT = easeInCubic(remap01(t, 0.03, 0.85));
    float pull = 10.0 * pullT;
    float tq = easeInQuad(t);
    float rn = r * (1.0 + pull) / R;
    float twist = spin * (1.0 * tq + 15.0 * tq * exp(-rn * 3.2));
    float lens = Rh * Rh * 1.6 / max(r, 0.5 * S);
    float rs = r * (1.0 + pull) + lens;
    vec2 src = c + (rot(twist) * dir) * rs;
    vec4 col = sampleAt(src);

    vec3 accent = vec3(0.95, 0.68, 0.32);
    vec3 purple = mix(accent, vec3(0.62, 0.36, 1.0), 0.6);
    float heat = remap01(pullT, 0.15, 0.8) * exp(-r / (0.5 * R));
    col.rgb = mix(col.rgb, col.a * mix(purple, vec3(1.0, 0.75, 0.95), 0.4), heat * 0.55);
    col *= 1.0 - remap01(t, 0.50, 0.80);
    if (Rh > 0.0) col.rgb *= mix(1.0, smoothstep(Rh, Rh * 2.4 + 6.0 * S, r), 0.75 * grow);

    float disk = Rh > 0.0 ? 1.0 - smoothstep(Rh - 1.0 * S, Rh + 0.6 * S, r) : 0.0;
    col = over(vec4(0.0, 0.0, 0.0, disk), col);

    float env = remap01(t, 0.06, 0.32) * (1.0 + 1.3 * exp(-pow((t - 0.66) / 0.06, 2.0)))
              * (1.0 - remap01(t, 0.78, 0.92));
    if (Rh > 0.0 && env > 0.0) {
        float ringR = Rh * 1.55 + 2.0 * S;
        float w = Rh * 0.30 + 1.5 * S;
        float band = exp(-pow((r - ringR) / w, 2.0));
        vec2 nd = rot(time * 5.0 * spin) * dir;
        float streak = 0.45 + 0.55 * fbm(nd * 2.6 + vec2(r / max(Rh, 1.0) * 1.7, seed * 9.0), 3);
        float dop = 0.6 + 0.4 * dot(dir, rot(spin * 1.2) * vec2(1.0, 0.0));
        float photon = exp(-pow((r - Rh * 1.04) / (0.9 * S), 2.0)) * 0.9;
        float halo = exp(-max(r - Rh, 0.0) / (Rh * 1.3 + 4.0 * S)) * 0.35 * smoothstep(Rh, Rh + 2.0 * S, r);
        float I = (band * streak * dop * 1.7 + halo + photon) * env;
        vec3 hot = mix(purple, vec3(1.0, 0.93, 1.0), clamp(pow(band, 3.0) * 0.8 + photon * 0.6, 0.0, 1.0));
        col = over(vec4(hot * I, clamp(I * 0.7, 0.0, 1.0)), col);
    }

    float bell = remap01(t, 0.80, 0.88) * (1.0 - remap01(t, 0.88, 1.0));
    float flash = (exp(-r / (5.0 * S)) * 1.5 + exp(-r / (36.0 * S)) * 0.35) * bell;
    col.rgb += mix(purple, vec3(1.0), 0.6) * flash;
    col.a = clamp(col.a + flash * 0.4, 0.0, 1.0);
    fragColor = col;
}
