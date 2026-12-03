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
// @desc 玻璃碎裂，碎片翻滚坠落（关窗）

void main() {
    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    float s = 1.0;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }

    float aspect = W.x / W.y;
    int cols = clamp(int(round(sqrt(28.0 * aspect))), 3, 9);
    int rows = clamp(int(round(28.0 / float(cols))), 3, 7);
    vec2 cell = W / vec2(float(cols), float(rows));
    vec2 impact = W * vec2(0.25 + 0.5 * hash11(seed * 13.7), 0.25 + 0.5 * hash11(seed * 71.3));
    float maxDist = length(W);
    float dur = duration > 0.0 ? duration : 1.05;
    const float startT = 0.075;
    float bound = length(cell) * 0.95;

    float crackR = maxDist * easeOutCubic(remap01(t, 0.0, 0.07));
    float crackVis = remap01(t, 0.0, 0.02) * (1.0 - remap01(t, 0.16, 0.34));

    float Tmax = max(t - startT, 0.0) * dur;
    float xReach = 370.0 * s * Tmax + bound + cell.x;
    int i0 = max(0, int(floor((p.x - xReach) / cell.x)));
    int i1 = min(cols - 1, int(floor((p.x + xReach) / cell.x)));
    int j1 = min(rows - 1, int(floor((p.y + 65.0 * s + bound + cell.y) / cell.y)));
    if (i1 < i0 || j1 < 0) { fragColor = vec4(0.0); return; }

    for (int j = 0; j <= j1; j++) {
        for (int i = i0; i <= i1; i++) {
            vec2 cid = vec2(float(i), float(j));
            bool diag = hash21(cid + seed * 31.7) > 0.5;
            vec2 o = cid * cell;
            for (int k = 0; k < 2; k++) {
                vec2 a0, b0, c0;
                if (!diag) {
                    a0 = o; b0 = o + vec2(cell.x, 0.0); c0 = o + (k == 0 ? cell : vec2(0.0, cell.y));
                    if (k == 1) b0 = o + cell;
                } else {
                    if (k == 0) { a0 = o; b0 = o + vec2(cell.x, 0.0); c0 = o + vec2(0.0, cell.y); }
                    else        { a0 = o + vec2(cell.x, 0.0); b0 = o + cell; c0 = o + vec2(0.0, cell.y); }
                }
                vec2 pivot = (a0 + b0 + c0) / 3.0;

                vec3 r = hash32(cid * 1.73 + float(k) * 13.1 + seed * 53.0);
                float delay = startT + 0.30 * length(pivot - impact) / maxDist + 0.05 * r.x;
                float T = max(t - delay, 0.0) * dur;

                vec2 dir = normalize(pivot - impact + vec2(0.01, 0.013));
                vec2 vel = dir * mix(70.0, 300.0, r.y) * s
                         + vec2((r.z - 0.5) * 140.0, -mix(30.0, 240.0, r.x)) * s;
                vec2 disp = vel * T + vec2(0.0, 0.5 * 2300.0 * s * T * T);
                vec2 d = p - (pivot + disp);
                if (dot(d, d) > bound * bound) continue;
                float ang = (r.z - 0.5) * 7.0 * T;
                float flip = cos(mix(3.0, 10.0, r.y) * T);
                d = rot(-ang) * d;
                d.x /= (abs(flip) < 0.05 ? 0.05 * sign(flip + 1e-4) : flip);
                vec2 q = pivot + d;
                if (dot(q - pivot, q - pivot) > bound * bound) continue;

                // Jittered grid vertices, borders pinned to the window edge.
                vec2 jit00 = (hash22(vec2(float(i), float(j)) * 1.37 + seed * 97.0) - 0.5) * 0.72 * cell;
                vec2 jit10 = (hash22(vec2(float(i + 1), float(j)) * 1.37 + seed * 97.0) - 0.5) * 0.72 * cell;
                vec2 jit01 = (hash22(vec2(float(i), float(j + 1)) * 1.37 + seed * 97.0) - 0.5) * 0.72 * cell;
                vec2 jit11 = (hash22(vec2(float(i + 1), float(j + 1)) * 1.37 + seed * 97.0) - 0.5) * 0.72 * cell;
                if (i == 0) jit00.x = 0.0;
                if (i == cols - 1) jit10.x = 0.0;
                if (j == 0) jit00.y = 0.0;
                if (j == rows - 1) jit01.y = 0.0;
                if (i == cols - 1) jit11.x = 0.0;
                if (j == rows - 1) jit11.y = 0.0;
                vec2 v00 = o + jit00, v10 = o + vec2(cell.x, 0.0) + jit10;
                vec2 v01 = o + vec2(0.0, cell.y) + jit01, v11 = o + cell + jit11;

                vec2 A, B, C;
                if (!diag) {
                    if (k == 0) { A = v00; B = v10; C = v11; } else { A = v00; B = v11; C = v01; }
                } else {
                    if (k == 0) { A = v00; B = v10; C = v01; } else { A = v10; B = v11; C = v01; }
                }
                float d1 = (B.x - A.x) * (q.y - A.y) - (B.y - A.y) * (q.x - A.x);
                float d2 = (C.x - B.x) * (q.y - B.y) - (C.y - B.y) * (q.x - B.x);
                float d3 = (A.x - C.x) * (q.y - C.y) - (A.y - C.y) * (q.x - C.x);
                bool neg = (d1 < 0.0) || (d2 < 0.0) || (d3 < 0.0);
                bool pos = (d1 > 0.0) || (d2 > 0.0) || (d3 > 0.0);
                if (neg && pos) continue;

                vec4 col = sampleAtLod(q, 0.0);
                if (col.a <= 0.001) continue;

                float edge = min(min(sdSegment(q, A, B), sdSegment(q, B, C)), sdSegment(q, C, A));
                float moving = smoothstep(0.0, 0.06, T);

                float back = flip < 0.0 ? 1.0 : 0.0;
                col.rgb *= mix(1.0, 0.72 + 0.28 * abs(flip), moving) * (1.0 - 0.18 * back * moving);
                float glint = pow(max(sin(ang * 1.7 + flip * 2.0 + r.x * 6.0), 0.0), 12.0) * 0.55 * moving;
                col.rgb += vec3(glint) * col.a;
                float rim = (1.0 - smoothstep(0.6 * s, 1.8 * s, edge)) * moving;
                col.rgb = mix(col.rgb, vec3(col.a), rim * 0.55);

                float cracked = step(length(q - impact), crackR) * crackVis * (1.0 - moving);
                float line = 1.0 - smoothstep(0.35 * s, 1.3 * s, edge);
                float halo = exp(-edge / (3.0 * s)) * 0.25;
                col.rgb = mix(col.rgb, vec3(col.a), clamp((line + halo) * cracked, 0.0, 1.0));

                float fade = 1.0 - remap01(T / dur, 0.45 + 0.25 * r.y, 0.92);
                fade *= 1.0 - remap01(t, 0.9, 1.0);
                fragColor = col * fade;
                return;
            }
        }
    }
    fragColor = vec4(0.0);
}
