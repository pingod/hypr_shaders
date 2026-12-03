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
// @desc 新窗口边缘闪起星光与光环（开窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0 || t >= 1.0) { fragColor = texture(tex, v_texcoord); return; }

    float S = 1.0;
    float sd = sdBox(p - W * 0.5, W * 0.5);
    vec4 src = texture(tex, v_texcoord);

    vec2 c = W * 0.5;
    vec2 hs = W * 0.5;
    vec3 accentSoft = mix(vec3(0.98, 0.74, 0.30), vec3(1.0), 0.35);
    vec3 gold = vec3(1.0, 0.90, 0.66);

    vec3 light = vec3(0.0);

    // Point on the window outline for s in [0,1), plus its outward normal.
    float Wd = hs.x * 2.0, Hd = hs.y * 2.0;

    for (int i = 0; i < 44; i++) {
        float fi = float(i);
        float h1 = hash11(fi * 1.31 + seed * 17.0);
        float h2 = hash11(fi * 2.17 + 5.3 + seed * 9.0);
        float h3 = hash11(fi * 3.73 + 1.1 + seed * 3.0);
        float birth = h2 * 0.55;
        float life = 0.30 + 0.20 * h3;
        float lt = (t - birth) / life;
        if (lt <= 0.0 || lt >= 1.0) continue;

        float sfrac = fract((fi + 0.8 * h1) / 44.0);
        float dpath = sfrac * 2.0 * (Wd + Hd);
        vec2 pos; vec2 nrm;
        if (dpath < Wd)      { nrm = vec2(0.0, -1.0); pos = c + vec2(-hs.x + dpath, -hs.y); }
        else if (dpath < Wd + Hd) { dpath -= Wd; nrm = vec2(1.0, 0.0); pos = c + vec2(hs.x, -hs.y + dpath); }
        else if (dpath < 2.0 * Wd + Hd) { dpath -= Wd + Hd; nrm = vec2(0.0, 1.0); pos = c + vec2(hs.x - dpath, hs.y); }
        else { dpath -= 2.0 * Wd + Hd; nrm = vec2(-1.0, 0.0); pos = c + vec2(-hs.x, hs.y - dpath); }

        pos -= nrm * ((3.0 + 46.0 * easeOutCubic(lt) * (0.4 + h3)) * S + (h2 - 0.3) * 10.0 * S);
        float size = (11.0 + 13.0 * h3) * S;
        vec2 d = p - pos;
        if (dot(d, d) > size * size * 4.0) continue;
        d = rot(lt * 0.9 * (h1 - 0.5)) * d;

        vec2 a = abs(d) / size;
        float rays = exp(-a.x * 7.0) * exp(-a.y * 1.5) + exp(-a.y * 7.0) * exp(-a.x * 1.5);
        float core = exp(-length(d) / (size * 0.16));
        float halo = exp(-length(d) / (size * 0.45)) * 0.35;
        float star = rays * 1.1 + core * 1.4 + halo;

        float tw = sin(PI * lt);
        tw *= tw;
        tw *= 0.7 + 0.3 * sin(time * 40.0 * (0.5 + h1) + fi);
        light += (h3 > 0.5 ? accentSoft : gold) * star * tw;
    }

    float rt = easeOutCubic(remap01(t, 0.0, 0.8));
    float ringD = abs(sd + rt * 55.0 * S + 1.0 * S);
    float ring = (exp(-ringD / (1.6 * S)) + exp(-ringD / (9.0 * S)) * 0.4) * (1.0 - rt) * 0.75 * remap01(t, 0.0, 0.06);
    float edge = exp(-abs(sd) / (2.5 * S)) * sin(PI * t) * 0.4;
    light += accentSoft * (ring + edge);

    fragColor = vec4(src.rgb + light * src.a, src.a);
}
