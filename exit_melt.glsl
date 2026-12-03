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

// @duration 1.20
// @desc 像蜡一样融化、滴落（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    float s = 1.0;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }

    float H = W.y;
    float x = p.x;

    float cellW = clamp(W.x / 9.0, 40.0 * s, 110.0 * s);
    // Drip profile at x: (length 0..1, position across the drip -1..1).
    float ci = floor(x / cellW);
    vec2 drip = vec2(0.0, 0.0);
    for (int k = -1; k <= 1; k++) {
        float cc = ci + float(k);
        vec3 r = hash32(vec2(cc * 1.31 + 4.0, seed * 17.0 + 2.0));
        if (r.z < 0.18) continue;
        float center = (cc + 0.22 + 0.56 * r.x) * cellW;
        float w = mix(0.16, 0.40, r.y) * cellW;
        float len = mix(0.30, 1.0, (r.z - 0.18) / 0.82);
        float dx = (x - center) / w;
        float shape = pow(max(1.0 - dx * dx, 0.0), 0.42);
        float v = len * shape;
        if (v > drip.x) drip = vec2(v, dx);
    }
    float sagN = noise(vec2(x / W.x * 3.0 + seed * 9.0, 0.5));

    float eSag = easeInOutQuad(remap01(t, 0.0, 0.9));
    float eDrip = easeInCubic(remap01(t, 0.04, 1.0));
    float slide = easeInCubic(remap01(t, 0.45, 1.0)) * 0.35 * H;
    float sag = (0.10 + 0.14 * sagN) * H * eSag;
    float dripLen = drip.x * 1.15 * H * eDrip;

    float lo = 0.0, hi = 1.0;
    float yTop = sag * 0.3 + slide;
    float yBot = H + sag + dripLen + slide;
    if (p.y < yTop - 1.0 || p.y > yBot + 1.0) { fragColor = vec4(0.0); return; }
    for (int i = 0; i < 14; i++) {
        float v = 0.5 * (lo + hi);
        float y = v * H + sag * (0.3 + 0.7 * v) + dripLen * pow(v, 5.0) + slide;
        if (y < p.y) lo = v; else hi = v;
    }
    float v = 0.5 * (lo + hi);

    float stretch = (sag * 0.7 + dripLen * 5.0 * pow(v, 4.0)) / H;
    float lod = clamp(log2(1.0 + stretch) * 1.1, 0.0, 4.0);
    vec4 col = sampleAtLod(vec2(x, v * H), lod);

    float onDrip = remap01(stretch, 0.3, 2.0) * step(0.001, drip.x);
    float nx = clamp(drip.y, -1.0, 1.0);
    float diffuse = 0.78 + 0.22 * sqrt(max(1.0 - nx * nx, 0.0)) - 0.12 * nx;
    float spec = pow(max(1.0 - abs(nx + 0.35) * 2.2, 0.0), 3.0) * 0.45;
    col.rgb *= mix(1.0, diffuse, onDrip);
    col.rgb += vec3(spec * onDrip) * col.a;
    col.rgb *= mix(vec3(1.0), vec3(1.0, 0.94, 0.88), eSag * 0.5);

    float border = min(min(p.x, p.y), min(W.x - p.x, W.y - p.y));
    float edgeFade = smoothstep(0.0, 90.0 * s, border);
    float fade = 1.0 - easeInQuad(remap01(t, 0.6, 1.0));
    fragColor = col * fade * mix(1.0, edgeFade, remap01(t, 0.0, 0.2));
}
