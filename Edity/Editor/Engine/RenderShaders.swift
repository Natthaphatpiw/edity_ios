/// Every pass of the picture. Kept as text and compiled when the first frame is drawn, so building the app needs no Metal toolchain.
/// All maths runs on encoded sRGB values, as the website's canvas does.
enum RenderShaders {
    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Quad {
        float4 rect;    // x, y, w, h in the quad's own space
        float4 m;       // its turn and scale into output px
        float4 o;       // its place in output px; view scale; px added around it
        float4 v;       // view offset; size of the texture drawn into
        float4 im;      // output px back into the clip's space
        float4 io;
        float4 uv;      // part of the texture shown
    };

    struct Shape {
        float4 reveal;  // the part of the clip shown, in its own space; w < 0 = all
        float4 box;     // edges to soften, in its own space
        float4 px;      // output px per unit across and down; kind 0 none 1 box 2 round 3 circle 4 cut-out; radius
        float4 colour;  // premultiplied
        float4 opt;     // alpha; brightness; 1 = take only the texture's alpha and fill with colour
    };

    struct Point {
        float4 pos [[position]];
        float2 uv;
        float2 unit;
        float2 local;
        float2 out;
    };

    vertex Point quadVertex(uint id [[vertex_id]], constant Quad& q [[buffer(0)]]) {
        float2 c = float2(id & 1, id >> 1);
        float2 grow = q.o.ww;
        float2 p = mix(q.rect.xy - grow, q.rect.xy + q.rect.zw + grow, c);
        float2 o = float2(q.m.x * p.x + q.m.z * p.y, q.m.y * p.x + q.m.w * p.y) + q.o.xy;
        float2 px = (o + q.v.xy) * q.o.z;
        Point r;
        r.pos = float4(px.x / q.v.z * 2 - 1, 1 - px.y / q.v.w * 2, 0, 1);
        r.unit = (p - q.rect.xy) / q.rect.zw;
        r.uv = q.uv.xy + r.unit * q.uv.zw;
        r.out = o;
        r.local = float2(q.im.x * o.x + q.im.z * o.y, q.im.y * o.x + q.im.w * o.y) + q.io.xy;
        return r;
    }

    constexpr sampler smooth(filter::linear, mip_filter::linear, address::clamp_to_edge);
    constexpr sampler flat2(filter::linear, address::clamp_to_edge);
    constexpr sampler clear(filter::linear, address::clamp_to_zero);

    static float inBox(float2 p, float4 b, float2 s) {
        float2 d = min(p - b.xy, b.xy + b.zw - p) * s + 0.5;
        return saturate(d.x) * saturate(d.y);
    }

    static float inRound(float2 p, float4 b, float r, float2 s) {
        float2 half2 = b.zw * 0.5;
        float2 q = abs(p - b.xy - half2) - half2 + r;
        float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
        return saturate(0.5 - d * min(s.x, s.y));
    }

    static float coverage(constant Shape& s, float2 p, texture2d<float> cut) {
        float a = s.reveal.z < 0 ? 1 : inBox(p, s.reveal, s.px.xy);
        int kind = int(s.px.z + 0.5);
        if (kind == 1) a *= inBox(p, s.box, s.px.xy);
        else if (kind == 2) a *= inRound(p, s.box, s.px.w, s.px.xy);
        else if (kind == 3) a *= saturate(0.5 + (s.px.w - length(p - s.box.xy - s.box.zw * 0.5)) * min(s.px.x, s.px.y));
        else if (kind == 4) a *= cut.sample(clear, (p - s.box.xy) / s.box.zw).r;
        return a;
    }

    fragment float4 solidFragment(Point in [[stage_in]], constant Shape& s [[buffer(0)]], texture2d<float> cut [[texture(3)]]) {
        return s.colour * coverage(s, in.local, cut) * s.opt.x;
    }

    fragment float4 layerFragment(Point in [[stage_in]], constant Shape& s [[buffer(0)]], texture2d<float> tex [[texture(0)]], texture2d<float> cut [[texture(3)]]) {
        float4 c = tex.sample(smooth, in.uv);
        if (s.opt.z > 0.5) c = s.colour * c.a;
        else if (s.opt.y != 1) c.rgb = min(c.rgb * s.opt.y, c.a);
        return c * coverage(s, in.local, cut) * s.opt.x;
    }

    // ------------------------------ the picture itself ------------------------------

    struct Picture {
        float4 uvm;      // shown picture (0..1) into the texture: turn, scale
        float4 uvo;      // offset; mirror across, mirror down
        float4 crop;     // x, y, w, h of the part shown
        float4 size;     // width and height of the result; one reference px of the shown picture
        float4 basic;    // brightness, contrast, saturation, hue turn
        float4 tone;     // warmth, tint, fade grey, vignette
        float4 detail;   // highlights, shadows, sharpen, grain
        float4 flags;    // curve, families, time of the grain, source: 0 rgba, 1 two planes
        float4 key;
        float4 keyOpt;   // on, tolerance, softness, spill
        float4 mask;
        float4 maskOpt;  // shape, feather, inverted
        float4 yuv;      // luma scale and offset, chroma scale
        float4 yuvm;     // Cr to R, Cb to G, Cr to G, Cb to B
        float4 hsl[6];
    };

    constant float3 LUMA = float3(0.2126, 0.7152, 0.0722);
    constant float3 CB = float3(-0.168736, -0.331264, 0.5);
    constant float3 CR = float3(0.5, -0.418688, -0.081312);

    static float3 softLight(float3 b, float3 s) {
        float3 d = select(sqrt(b), ((16 * b - 12) * b + 4) * b, b <= 0.25);
        return select(b + (2 * s - 1) * (d - b), b - (1 - 2 * s) * b * (1 - b), s <= 0.5);
    }

    static float3 rgb2hsl(float3 c) {
        float mx = max3(c.r, c.g, c.b), mn = min3(c.r, c.g, c.b);
        float l = (mx + mn) * 0.5, d = mx - mn, h = 0, s = 0;
        if (d > 0.00001) {
            s = d / (1 - abs(2 * l - 1) + 0.00001);
            if (mx == c.r) { h = (c.g - c.b) / d; h = h - 6 * floor(h / 6); }
            else if (mx == c.g) h = (c.b - c.r) / d + 2;
            else h = (c.r - c.g) / d + 4;
            h /= 6;
        }
        return float3(h, saturate(s), l);
    }

    static float3 hsl2rgb(float3 hsl) {
        float3 k = float3(0, 8, 4) + hsl.x * 12;
        k = k - 12 * floor(k / 12);
        float a = hsl.y * min(hsl.z, 1 - hsl.z);
        return hsl.z - a * clamp(min(k - 3, 9 - k), -1.0, 1.0);
    }

    static float4 source(constant Picture& p, float2 shown, texture2d<float> a, texture2d<float> b) {
        float2 uv = float2(p.uvm.x * shown.x + p.uvm.z * shown.y, p.uvm.y * shown.x + p.uvm.w * shown.y) + p.uvo.xy;
        if (p.flags.w > 0.5) {
            float y = (a.sample(flat2, uv).r - p.yuv.y) * p.yuv.x;
            float2 c = (b.sample(flat2, uv).rg - 0.5) * p.yuv.z;
            return float4(saturate(float3(y + p.yuvm.x * c.y, y + p.yuvm.y * c.x + p.yuvm.z * c.y, y + p.yuvm.w * c.x)), 1);
        }
        float4 c = a.sample(smooth, uv);
        return float4(c.a > 0.0001 ? saturate(c.rgb / c.a) : c.rgb, c.a);
    }

    static float4 graded(constant Picture& p, float2 v, texture2d<float> a, texture2d<float> b, texture2d<float> curve) {
        float2 uv = p.crop.xy + v * p.crop.zw;
        float4 src = source(p, uv, a, b);
        float3 c = src.rgb;
        float alpha = src.a;

        if (p.detail.z > 0) {
            float3 n = source(p, uv + float2(0, -p.size.w), a, b).rgb + source(p, uv + float2(0, p.size.w), a, b).rgb
                     + source(p, uv + float2(-p.size.z, 0), a, b).rgb + source(p, uv + float2(p.size.z, 0), a, b).rgb;
            c = saturate(c + (4 * c - n) * p.detail.z);
        }
        if (p.keyOpt.x > 0.5) {
            float d = distance(float2(dot(c, CB), dot(c, CR)), float2(dot(p.key.rgb, CB), dot(p.key.rgb, CR)));
            float keep = smoothstep(p.keyOpt.y, p.keyOpt.y + p.keyOpt.z, d);
            float close = 1 - smoothstep(p.keyOpt.y, p.keyOpt.y + p.keyOpt.z + 0.2, d);
            c = mix(c, float3(dot(c, LUMA)), close * p.keyOpt.w);
            alpha *= keep;
        }
        c = saturate(c * p.basic.x);
        c = saturate((c - 0.5) * p.basic.y + 0.5);
        c = saturate(mix(float3(dot(c, float3(0.213, 0.715, 0.072))), c, p.basic.z));
        if (p.basic.w != 0) {
            float cs = cos(p.basic.w), sn = sin(p.basic.w);
            c = saturate(float3(
                dot(c, float3(0.213 + cs * 0.787 - sn * 0.213, 0.715 - cs * 0.715 - sn * 0.715, 0.072 - cs * 0.072 + sn * 0.928)),
                dot(c, float3(0.213 - cs * 0.213 + sn * 0.143, 0.715 + cs * 0.285 + sn * 0.140, 0.072 - cs * 0.072 - sn * 0.283)),
                dot(c, float3(0.213 - cs * 0.213 - sn * 0.787, 0.715 - cs * 0.715 + sn * 0.715, 0.072 + cs * 0.928 + sn * 0.072))));
        }
        if (p.tone.x != 0) {
            float3 col = p.tone.x > 0 ? float3(1.0, 0.541, 0.165) : float3(0.165, 0.482, 1.0);
            c = mix(c, softLight(c, col), min(0.9, abs(p.tone.x) * 0.9));
        }
        if (p.tone.y != 0) {
            float3 col = p.tone.y > 0 ? float3(1.0, 0.310, 0.847) : float3(0.247, 0.839, 0.420);
            c = mix(c, softLight(c, col), min(0.8, abs(p.tone.y) * 0.8));
        }
        if (p.detail.x != 0 || p.detail.y != 0) {
            float l = dot(c, LUMA);
            c = saturate(c + p.detail.y * 0.3 * (1 - l) * (1 - l) + p.detail.x * 0.3 * l * l);
        }
        if (p.flags.y > 0.5) {
            float3 h = rgb2hsl(c), adj = 0;
            for (int i = 0; i < 6; i++) {
                float dh = abs(h.x - float(i) / 6);
                dh = min(dh, 1 - dh);
                adj += p.hsl[i].xyz * max(0.0, 1 - dh * 6);
            }
            float amt = smoothstep(0.04, 0.2, h.y);
            h.x = fract(h.x + adj.x * amt / 12);
            h.y = saturate(h.y * (1 + adj.y * amt));
            h.z = saturate(h.z + adj.z * amt * 0.3 * (1 - abs(2 * h.z - 1) * 0.5));
            c = hsl2rgb(h);
        }
        if (p.flags.x > 0.5) {
            float3 at = (c * 255 + 0.5) / 256;
            c = float3(curve.sample(flat2, float2(at.r, 0.5)).r, curve.sample(flat2, float2(at.g, 0.5)).r, curve.sample(flat2, float2(at.b, 0.5)).r);
        }
        if (p.tone.z > 0) c = 1 - (1 - c) * (1 - p.tone.z);
        if (p.tone.w > 0) {
            float r0 = min(p.size.x, p.size.y) * 0.25, r1 = max(p.size.x, p.size.y) * 0.75;
            c *= 1 - saturate((length((v - 0.5) * p.size.xy) - r0) / (r1 - r0)) * min(0.9, p.tone.w);
        }
        if (p.detail.w > 0) {
            float2 cell = floor(v * p.size.xy / max(1.0, min(p.size.x, p.size.y) / 540));
            float n = fract(sin(dot(cell + p.flags.z, float2(12.9898, 78.233))) * 43758.5453) - 0.5;
            c = saturate(c + n * p.detail.w * 0.28);
        }
        if (p.maskOpt.x > 0.5) {
            float2 q = (v - p.mask.xy) / max(p.mask.zw * 0.5, float2(0.0005));
            float d = p.maskOpt.x > 1.5 ? length(q) : max(abs(q.x), abs(q.y));
            float m = 1 - smoothstep(1 - max(0.002, p.maskOpt.y), 1.0, d);
            alpha *= p.maskOpt.z > 0.5 ? 1 - m : m;
        }
        return float4(c * alpha, alpha);
    }

    fragment float4 pictureFragment(Point in [[stage_in]], constant Shape& s [[buffer(0)]], constant Picture& p [[buffer(1)]],
                                    texture2d<float> a [[texture(0)]], texture2d<float> b [[texture(1)]], texture2d<float> curve [[texture(2)]], texture2d<float> cut [[texture(3)]]) {
        float2 v = saturate(in.unit);
        if (p.uvo.z > 0.5) v.x = 1 - v.x;
        if (p.uvo.w > 0.5) v.y = 1 - v.y;
        float4 c = graded(p, v, a, b, curve);
        if (s.opt.z > 0.5) c = s.colour * c.a;
        return c * coverage(s, in.local, cut) * s.opt.x;
    }

    // ------------------------------ whole-frame passes ------------------------------

    struct Pass {
        float4 a;
        float4 b;
    };

    fragment float4 copyFragment(Point in [[stage_in]], texture2d<float> tex [[texture(0)]]) { return tex.sample(flat2, in.uv); }

    // a: step across, step down, sigma, reach; b.x: 1 = see-through beyond the edges
    fragment float4 blurFragment(Point in [[stage_in]], constant Pass& p [[buffer(0)]], texture2d<float> tex [[texture(0)]]) {
        float4 sum = tex.sample(clear, in.uv);
        float total = 1;
        float k = -0.5 / (p.a.z * p.a.z);
        int reach = int(p.a.w);
        for (int i = 1; i <= reach; i += 2) {
            float w1 = exp(k * float(i * i)), w2 = exp(k * float((i + 1) * (i + 1)));
            float w = w1 + w2, at = float(i) + w2 / w;
            sum += (tex.sample(clear, in.uv + p.a.xy * at) + tex.sample(clear, in.uv - p.a.xy * at)) * w;
            total += 2 * w;
        }
        return sum / total;
    }

    static float3 blended(int mode, float3 b, float3 s) {
        switch (mode) {
            case 1: return b + s - b * s;
            case 2: return max(b, s);
            case 3: return b * s;
            case 4: return min(b, s);
            case 5: return select(1 - 2 * (1 - b) * (1 - s), 2 * b * s, b <= 0.5);
            case 6: return softLight(b, s);
            case 7: return select(1 - 2 * (1 - b) * (1 - s), 2 * b * s, s <= 0.5);
            case 8: return abs(b - s);
            default: return s;
        }
    }

    // a: mode, alpha, brightness of the layer
    fragment float4 blendFragment(Point in [[stage_in]], constant Pass& p [[buffer(0)]], texture2d<float> under [[texture(0)]], texture2d<float> layer [[texture(1)]]) {
        float3 b = under.sample(flat2, in.uv).rgb;
        float4 l = layer.sample(flat2, in.uv);
        float3 s = l.a > 0.0001 ? saturate(l.rgb / l.a * p.a.z) : float3(0);
        return float4(mix(b, blended(int(p.a.x + 0.5), b, s), l.a * p.a.y), 1);
    }

    // a: inner and outer radius, strongest black; b.xy: size
    fragment float4 edgeFragment(Point in [[stage_in]], constant Pass& p [[buffer(0)]]) {
        float d = length((in.uv - 0.5) * p.b.xy);
        return float4(0, 0, 0, saturate((d - p.a.x) / (p.a.y - p.a.x)) * p.a.z);
    }

    fragment float4 greyFragment(Point in [[stage_in]], constant Pass& p [[buffer(0)]], texture2d<float> tex [[texture(0)]]) {
        float3 c = tex.sample(flat2, in.uv).rgb;
        float g = 1 - saturate(p.a.x);
        c = saturate(float3(dot(c, float3(0.2126 + 0.7874 * g, 0.7152 - 0.7152 * g, 0.0722 - 0.0722 * g)),
                            dot(c, float3(0.2126 - 0.2126 * g, 0.7152 + 0.2848 * g, 0.0722 - 0.0722 * g)),
                            dot(c, float3(0.2126 - 0.2126 * g, 0.7152 - 0.7152 * g, 0.0722 + 0.9278 * g))));
        return float4(saturate((c - 0.5) * 1.1 + 0.5), 1);
    }
    """
}
