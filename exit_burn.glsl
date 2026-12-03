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

// @duration 1.25
// @desc 火线烧穿窗口，留焦边和火星（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    vec4 orig = sampleAt(p);
    if (t <= 0.0) { fragColor = orig; return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    float pick = fract(seed * 5.17);
    vec2 dir = pick < 0.45 ? vec2(0.0, -1.0)
             : (pick < 0.65 ? vec2(1.0, 0.0)
             : (pick < 0.85 ? vec2(-1.0, 0.0) : normalize(vec2(1.0, -1.0))));
    vec2 c = W * 0.5;
    vec2 hs = W * 0.5;
    float ext = abs(dir.x) * hs.x + abs(dir.y) * hs.y;
    float s = dot(p - c, dir) + ext;

    float A = 90.0 * S;
    float n = fbm(p / (70.0 * S) + seed * 31.0, 4);
    float n2 = noise(p / (12.0 * S) + 7.0);
    float b = s + (n - 0.5) * 2.0 * A + (n2 - 0.5) * 12.0 * S;
    float f = mix(-A - 60.0 * S, 2.0 * ext + A + 60.0 * S, t);
    float e = f - b;

    float emberW = 3.5 * S;
    float charW = 11.0 * S;
    vec4 col;
    if (e < 0.0) {
        float k = remap01(e, -30.0 * S, 0.0);
        col = orig;
        col.rgb = mix(col.rgb, col.rgb * vec3(0.62, 0.40, 0.22), k * k * 0.9);
    } else {
        float ck = remap01(e, emberW * 0.4, emberW + charW);
        float alpha = orig.a * (1.0 - smoothstep(0.5, 1.0, ck));
        float crumble = step(0.35 + 0.6 * ck, noise(p / (3.0 * S) + 3.1));
        alpha *= mix(1.0, crumble, smoothstep(0.3, 0.8, ck));
        vec3 charCol = mix(vec3(0.13, 0.06, 0.03), vec3(0.02, 0.015, 0.01), ck);
        col = premul(charCol, alpha);
    }

    float flick = 0.75 + 0.5 * noise(p / (6.0 * S) + vec2(time * 9.0, -time * 5.0));
    float gate = smoothstep(-14.0 * S, -6.0 * S, e) * (1.0 - smoothstep(18.0 * S, 28.0 * S, e));
    float ember = exp(-abs(e - 1.2 * S) / (2.4 * S)) * gate * orig.a * flick;
    vec3 emberCol = mix(vec3(1.0, 0.32, 0.04), vec3(1.0, 0.86, 0.50), exp(-abs(e - 0.6 * S) / (1.4 * S)));
    float halo = exp(-abs(e) / (9.0 * S)) * smoothstep(-40.0 * S, -24.0 * S, e)
               * (1.0 - smoothstep(30.0 * S, 45.0 * S, e)) * orig.a;
    col.rgb += emberCol * ember * 1.5 + vec3(1.0, 0.42, 0.08) * halo * 0.45;
    col.a = clamp(col.a + ember * 0.5 + halo * 0.15, 0.0, 1.0);

    float env = remap01(t, 0.04, 0.14) * (1.0 - remap01(t, 0.84, 0.99));
    if (env > 0.0 && p.x > -30.0 * S && p.x < W.x + 30.0 * S
        && p.y > -140.0 * S && p.y < W.y + 10.0 * S) {
        float cellSz = 24.0 * S;
        float rise = time * 120.0 * S;
        vec2 q = p + vec2(0.0, rise);
        vec2 base = floor(q / cellSz);
        vec3 spark = vec3(0.0);
        for (int j = -1; j <= 1; j++) {
            for (int i = -1; i <= 1; i++) {
                vec2 cid = base + vec2(i, j);
                float h = hash21(cid + 0.37);
                if (h < 0.5) continue;
                vec2 ps = (cid + 0.15 + 0.7 * hash22(cid * 1.3)) * cellSz - vec2(0.0, rise);
                ps.x += sin(time * 4.0 + h * 40.0) * 5.0 * S;
                float es = f - (dot(ps - c, dir) + ext);
                float near = smoothstep(-30.0 * S, 10.0 * S, es) * (1.0 - smoothstep(120.0 * S, 260.0 * S, es));
                float inX = step(0.0, ps.x) * step(ps.x, W.x);
                float d = length(p - ps);
                float r = (0.7 + 1.1 * hash11(h * 13.0)) * S;
                float tw = 0.6 + 0.4 * sin(time * 30.0 + h * 90.0);
                float I = (smoothstep(r * 1.6, 0.0, d) + exp(-d / (r * 2.5)) * 0.35) * near * inX * tw;
                spark += mix(vec3(1.0, 0.45, 0.08), vec3(1.0, 0.85, 0.45), hash11(h * 7.0)) * I;
            }
        }
        spark *= env;
        col.rgb += spark;
        col.a = clamp(col.a + luminance(spark) * 0.6, 0.0, 1.0);
    }
    fragColor = col;
}
