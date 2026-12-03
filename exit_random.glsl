#version 320 es
// @duration 0.55
// @desc 每次关窗随机从 12 个效果里挑一个（同一段动画内不变）
//
// 由同目录 exit_*.glsl 拼成：每个效果原样搬进来当函数，main 只调用其中一个。
// 池子里是 12 个纯关窗效果；exit_glint / exit_sparkle 是开窗用的（只加光、
// 不淡出），放进来会变成硬切，所以不收录。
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

// ------------------------------------------------------------ exit_oldtv
void fx_oldtv() {

    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }

    vec2 c = W * 0.5;
    vec2 hs = W * 0.5;
    float px = 1.0;

    float sy = 1.0 - easeInCubic(remap01(t, 0.0, 0.40));
    float sx = 1.0 - easeInQuad(remap01(t, 0.40, 0.74));
    float lineH = 1.2 * px;
    float halfH = max(hs.y * sy, lineH);
    float halfW = max(hs.x * sx, 1.5 * px) * (1.0 + 0.06 * remap01(t, 0.15, 0.40));

    vec2 q = (p - c) / vec2(halfW, halfH);
    vec4 col = sampleAt(c + q * hs);
    float inside = step(abs(q.x), 1.0) * step(abs(q.y), 1.0);
    col *= inside;

    float flash = remap01(t, 0.12, 0.42);
    col.rgb = mix(col.rgb, vec3(col.a), flash);
    float scan = 0.9 + 0.1 * sin(p.y / px * 2.2);
    col.rgb *= mix(1.0, scan, remap01(t, 0.0, 0.15) * (1.0 - flash));
    float shift = 3.0 * px * remap01(t, 0.05, 0.35) * (1.0 - flash);
    float r = sampleAt(c + (q + vec2(shift / halfW, 0.0)) * hs).r * inside;
    col.r = mix(col.r, max(col.r, r), 0.6);

    float d = max(sdBox(p - c, vec2(halfW, halfH)), 0.0);
    float glowAmt = remap01(t, 0.25, 0.45) * (1.0 - remap01(t, 0.82, 1.0));
    float glow = exp(-d / (10.0 * px)) * 0.55 + exp(-d / (40.0 * px)) * 0.25;
    vec3 tint = mix(vec3(0.75, 0.9, 1.0), vec3(1.0), 0.5);
    vec4 g = vec4(tint * glow * glowAmt, glow * glowAmt * 0.6);

    float fade = 1.0 - remap01(t, 0.80, 1.0);
    fragColor = over(col, g) * fade;
}

// ------------------------------------------------------------ exit_glitch
void fx_glitch() {

    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    if (t <= 0.0) { fragColor = sampleAt(p); return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    float tick = floor(time * 24.0) + floor(seed * 1000.0);
    float I = pow(remap01(t, 0.0, 0.68), 1.25);
    float burst = step(0.55, hash11(tick * 1.7 + 0.3));
    float amp = I * (0.35 + 0.65 * burst);

    float squash = easeInCubic(remap01(t, 0.68, 0.88));
    vec2 c = W * 0.5;
    float sy = mix(1.0, 0.012, squash);
    float sx = 1.0 + 0.18 * squash;
    vec2 q = c + (p - c) / vec2(sx, sy);

    float sliceH = mix(5.0, 46.0, hash11(tick + 2.0)) * S;
    float sliceId = floor(q.y / sliceH + hash11(tick + 3.0) * 7.0);
    float shiftOn = step(1.0 - amp * 0.75, hash21(vec2(sliceId * 1.3, tick + 9.0)));
    float dx = (hash21(vec2(sliceId, tick)) - 0.5) * amp * 0.28 * W.x * shiftOn;
    dx += (hash21(vec2(floor(q.y / S), tick)) - 0.5) * 3.0 * S * amp;

    vec2 bsize = vec2(90.0, 22.0) * S * (0.5 + hash11(tick + 5.0));
    vec2 bid = floor(q / bsize);
    float bh = hash21(bid + tick * 0.37);
    vec2 boff = (hash22(bid + tick) - 0.5) * vec2(70.0, 14.0) * S * step(1.0 - amp * 0.35, bh);

    vec2 sp = q + vec2(dx, 0.0) + boff;
    float split = (5.0 + 20.0 * burst) * S * amp + 4.0 * S * squash;
    vec4 cr = sampleAt(sp + vec2(split, 0.0));
    vec4 cg = sampleAt(sp);
    vec4 cb = sampleAt(sp - vec2(split, 0.0));
    vec4 col = vec4(cr.r, cg.g, cb.b, max(cg.a, max(cr.a, cb.a)));

    float inv = step(1.0 - amp * 0.12, hash21(bid * 1.7 + tick * 0.21));
    col.rgb = mix(col.rgb, col.a - col.rgb, inv);
    float tintOn = step(1.0 - amp * 0.2, hash21(vec2(sliceId * 0.7, tick + 17.0)));
    vec3 tint = hash11(sliceId + tick) > 0.5 ? vec3(0.2, 1.0, 1.0) : vec3(1.0, 0.2, 0.9);
    col.rgb = mix(col.rgb, col.rgb * tint, tintOn * 0.8);

    vec2 nid = floor(q / (vec2(60.0, 10.0) * S));
    float noiseOn = step(1.0 - amp * 0.18 * burst, hash21(nid + tick * 1.31));
    float n = hash21(floor(p / S) + tick * 3.7);
    col = mix(col, vec4(vec3(n), 1.0) * col.a, noiseOn * 0.85);

    col.rgb = mix(col.rgb, vec3(col.a), squash * 0.85);

    float blinkOn = step(0.45, hash11(tick * 3.1 + 0.7));
    float fade = 1.0 - remap01(t, 0.88, 1.0);
    float vis = t < 0.88 ? 1.0 : blinkOn * fade;
    fragColor = col * vis;
}

// ------------------------------------------------------------ exit_burn
void fx_burn() {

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

// ------------------------------------------------------------ exit_black_hole
void fx_black_hole() {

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

// ------------------------------------------------------------ exit_melt
void fx_melt() {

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

// ------------------------------------------------------------ exit_vacuum
void fx_vacuum() {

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

// ------------------------------------------------------------ exit_dust
void fx_dust() {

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

// ------------------------------------------------------------ exit_pixel_dissolve
void fx_pixel_dissolve() {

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

// ------------------------------------------------------------ exit_shatter
void fx_shatter() {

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

// ------------------------------------------------------------ exit_confetti
void fx_confetti() {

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

// ------------------------------------------------------------ exit_sticker_peel
void fx_sticker_peel() {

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

// ------------------------------------------------------------ exit_ascii
void fx_ascii() {

    vec2 W = winPx();
    vec2 local = (v_texcoord - window_rect.xy) / window_rect.zw;
    vec2 p = local * W;
    float t = progress;
    vec4 orig = sampleAt(p);
    if (t <= 0.0) { fragColor = orig; return; }
    if (t >= 1.0) { fragColor = vec4(0.0); return; }
    if (orig.a <= 0.0) { fragColor = vec4(0.0); return; }

    float S = 1.0;
    float gp = 1.45 * S;
    vec2 cs = vec2(6.0, 9.0) * gp;
    vec2 g = p / cs;
    vec2 cell = floor(g);
    vec2 grid = ceil(W / cs);
    vec2 lp = fract(g) * vec2(6.0, 9.0);
    vec2 ccPx = (cell + 0.5) * cs;

    float texelsPerPx = float(textureSize(tex, 0).x) / W.x;
    float lod = log2(max(cs.x, cs.y) * texelsPerPx);
    vec4 avg = sampleAtLod(ccPx, lod);
    vec3 straight = avg.rgb / max(avg.a, 1e-3);
    float lum = luminance(straight);
    vec4 whole = sampleAtLod(W * 0.5, 16.0);
    float globalLum = luminance(whole.rgb / max(whole.a, 1e-3));
    float ink = globalLum > 0.5 ? 1.0 - lum : lum;
    ink = smoothstep(0.04, 0.8, ink);

    float edgeDist = min(min(ccPx.x, W.x - ccPx.x), min(ccPx.y, W.y - ccPx.y));
    float edge = clamp(edgeDist / (0.5 * min(W.x, W.y)), 0.0, 1.0);
    float rnd = hash21(cell + floor(seed * 113.0));
    float tc = 0.02 + 0.30 * edge + 0.06 * rnd;
    float k = smoothstep(tc, tc + 0.07, t);

    float tick = floor(time * 28.0);
    int gi = int(clamp(ink, 0.0, 0.999) * 10.0);
    if (t < tc + 0.13) gi = int(hash21(cell + tick * 0.731) * 10.0);
    else if (hash21(cell * 1.13 + tick * 0.37) < 0.025) gi = int(hash21(cell + tick) * 10.0);

    float colRnd = hash11(cell.x * 1.37 + seed * 71.0);
    float tf = 0.44 + 0.24 * colRnd;
    const float trail = 7.0;
    float speed = (grid.y + trail + 2.0) / (0.96 - tf);
    float front = (t - tf) * speed - 1.0;
    float dr = front - cell.y;

    vec3 phos = vec3(0.30, 1.00, 0.48);
    vec3 glyphCol = mix(straight, phos, 0.55) * (0.95 + 0.5 * ink);
    vec3 bgCol = straight * 0.10 + vec3(0.0, 0.035, 0.015);
    float bgA = 0.93;
    float glyphA = 1.0;

    if (dr >= trail) { fragColor = vec4(0.0); return; }
    if (dr >= 0.0) {
        int rg = int(hash21(cell + floor(time * 18.0) * 0.917) * 10.0);
        if (dr < 1.0) {
            gi = rg;
            glyphCol = vec3(0.85, 1.0, 0.9) * 1.6;
            bgA = 0.93;
        } else {
            float f = 1.0 - (dr - 1.0) / (trail - 1.0);
            gi = rg;
            glyphCol = phos * (0.5 + 0.8 * f);
            glyphA = f;
            bgA = 0.93 * f * f;
        }
    }

    // 5x7 bitmap glyphs, bit 4 = leftmost pixel.
    int gx = int(floor(lp.x));
    int gy = int(floor(lp.y)) - 1;
    float on = 0.0;
    if (gx >= 0 && gx <= 4 && gy >= 0 && gy <= 6) {
        const int FONT[70] = int[70](
             0,  0,  0,  0,  0, 12, 12,
             0,  0,  0, 14,  0,  0,  0,
             0, 12, 12,  0, 12, 12,  0,
             0,  4,  4, 31,  4,  4,  0,
             0,  0, 31,  0, 31,  0,  0,
             0, 21, 14, 31, 14, 21,  0,
             0,  0, 14, 17, 17, 14,  0,
            25, 26,  2,  4,  8, 11, 19,
            10, 10, 31, 10, 31, 10, 10,
            14, 17, 23, 21, 23, 16, 15);
        int row = FONT[clamp(gi, 0, 9) * 7 + gy];
        on = float((row >> (4 - gx)) & 1);
        vec2 f = fract(lp) - 0.5;
        float dotShape = smoothstep(0.66, 0.40, length(f));
        on *= mix(1.0, dotShape, 0.45);
    }
    if (dr < 0.0 && ink < 0.08 && hash21(cell * 0.71 + 9.0) < 0.6) on = 0.0;

    float flash = 1.0 - abs(k * 2.0 - 1.0);
    vec3 rgb = mix(bgCol, glyphCol, on) + phos * flash * 0.5 * (0.4 + on);
    float a = max(bgA, on * glyphA);
    rgb *= 0.92 + 0.08 * sin(p.y / S * 2.4);
    vec4 asc = premul(rgb, a * orig.a);

    fragColor = mix(orig, asc, k);
}

void main() {
    fragColor = vec4(0.0);
    // 选片只读「整段关窗动画里不变」的量：窗口 seed 和关窗时的窗口矩形。
    // 不能用 time：它是 float32 的插件运行秒数，开机一天多后 ULP 已有 ~4ms，
    // time - progress*时长 每帧抖几毫秒，被 sin 哈希放大后整段动画里每帧换
    // 一个效果（动画就乱了）。也不能用 progress 乘未知时长去还原开始时刻。
    // seed 是窗口指针哈希，同一窗口反复打开会重复，所以再揉进窗口位置/尺寸。
    float x = seed * 37.19
            + dot(window_rect.xy, vec2(13.7, 7.3))
            + dot(window_rect.zw, vec2(3.1, 5.7))
            + dot(surface_size, vec2(0.0137, 0.0193));
    float pick = floor(fract(sin(x) * 43758.5453123) * 12.0);
    if (pick < 0.5) fx_oldtv();
    else if (pick < 1.5) fx_glitch();
    else if (pick < 2.5) fx_burn();
    else if (pick < 3.5) fx_black_hole();
    else if (pick < 4.5) fx_melt();
    else if (pick < 5.5) fx_vacuum();
    else if (pick < 6.5) fx_dust();
    else if (pick < 7.5) fx_pixel_dissolve();
    else if (pick < 8.5) fx_shatter();
    else if (pick < 9.5) fx_confetti();
    else if (pick < 10.5) fx_sticker_peel();
    else if (pick < 11.5) fx_ascii();
}
