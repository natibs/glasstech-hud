#version 140
// GlassTech Light Trace. KWin strips this #version and adds the right header for GL / GLES.
// The texture is the window rendered offscreen (premultiplied alpha), covering its
// expanded geometry (frame + shadow). frameRect locates the frame inside it.

uniform sampler2D sampler;
uniform vec4 modulation;

uniform float progress;   // 0..1 (open), 1..0 (close)
uniform vec4 frameRect;   // x0, y0, x1, y1 in texture coords
uniform vec2 frameSize;   // frame size in pixels
uniform float flipY;      // 1.0 if texcoords run bottom-up
uniform float lead;       // share of the timeline reserved for the incoming spark (0 when closing)

in vec2 texcoord0;
out vec4 fragColor;

uniform float lightMode;
#define CYAN mix(vec3(0.373,0.890,1.000),vec3(0.72,0.47,0.095),lightMode)
#define WHITE mix(vec3(0.910,0.984,1.000),vec3(1.0,0.88,0.53),lightMode)

float seg(float t, float a, float b) { return clamp((t - a) / (b - a), 0.0, 1.0); }
float eio(float x) { return x < 0.5 ? 4.0 * x * x * x : 1.0 - pow(-2.0 * x + 2.0, 3.0) / 2.0; }

void main()
{
    vec4 tex = texture(sampler, texcoord0);
    float t = seg(clamp(progress, 0.0, 1.0), lead, 1.0);   // wait for the spark to land

    vec2 uv = texcoord0;
    if (flipY > 0.5) { uv.y = 1.0 - uv.y; }
    vec2 f = (uv - frameRect.xy) / (frameRect.zw - frameRect.xy);   // 0..1 across the frame
    vec2 p = f * frameSize;                                           // px inside the frame
    float w = frameSize.x, h = frameSize.y;
    bool inside = f.x >= 0.0 && f.x <= 1.0 && f.y >= 0.0 && f.y <= 1.0;

    // ---- timeline (matches the concept video) ----
    float ck = seg(t, 0.00, 0.28);          // corner brackets flash
    float pk = eio(seg(t, 0.04, 0.52));     // beam runs around the outline
    float fk = eio(seg(t, 0.34, 0.78));     // scan line materialises the window
    float ca = seg(t, 0.62, 1.00);          // full opacity of the content
    float edgeFade = 1.0 - seg(t, 0.80, 1.00);

    // ---- window body: hidden -> hologram (behind the scan line) -> solid ----
    float y = p.y;
    float revealed = inside ? smoothstep(-1.5, 1.5, fk * h - y) : fk;   // shadow follows the scan
    float bodyA = revealed * mix(0.38, 1.0, ca);
    vec3 holo = mix(tex.rgb, tex.rgb * 0.55 + CYAN * 0.10 * tex.a, (1.0 - ca));
    vec4 col = vec4(holo, tex.a) * bodyA;

    vec3 light = vec3(0.0);
    float lightA = 0.0;

    if (inside || length(max(-p, p - frameSize)) < 18.0) {
        float L = 2.0 * (w + h);
        // distance to the nearest edge (inside), and position along the outline (clockwise from top-left)
        float dT = p.y, dR = w - p.x, dB = h - p.y, dL = p.x;
        float d = min(min(dT, dR), min(dB, dL));
        float s;
        if (d == dT)      s = p.x;
        else if (d == dR) s = w + p.y;
        else if (d == dB) s = w + h + (w - p.x);
        else              s = 2.0 * w + h + (h - p.y);
        // outside the frame (shadow area) only the soft glow may spill, never the hard core
        float dOut = length(max(-p, p - frameSize));
        float dCore = inside ? d : 1e4;
        d = inside ? d : dOut;

        // the beam
        float head = pk * L;
        if (pk > 0.0 && s <= head + 0.5) {
            float tail = exp(-(head - s) / 260.0);
            float core = smoothstep(2.2, 0.4, dCore);
            float glow = exp(-d / 7.0) * (inside ? 0.55 : 0.30);
            float a = (core * (0.55 + 0.45 * tail) + glow * (0.35 + 0.65 * tail)) * edgeFade;
            light += mix(CYAN, WHITE, core * tail) * a;
            lightA += a * 0.9;
        }
        // the beam's head: a bright spark
        if (pk > 0.0 && pk < 1.0) {
            vec2 hp;
            if (head < w)               hp = vec2(head, 0.0);
            else if (head < w + h)      hp = vec2(w, head - w);
            else if (head < 2.0*w + h)  hp = vec2(w - (head - w - h), h);
            else                        hp = vec2(0.0, h - (head - 2.0*w - h));
            float r = length(p - hp);
            float a = (smoothstep(5.0, 1.0, r) + exp(-r / 12.0) * 0.8);
            light += WHITE * a;
            lightA += a * 0.9;
        }
        // corner brackets
        if (ck > 0.0 && ck < 1.0 && inside) {
            vec2 q = min(p, frameSize - p);          // distance to the nearest corner along each axis
            float arm = 30.0;
            float br = (q.x < arm && q.y < 2.5) || (q.y < arm && q.x < 2.5) ? 1.0 : 0.0;
            float a = br * sin(ck * 3.14159);
            light += WHITE * a;
            lightA += a;
        }
        // scan line
        if (inside && fk > 0.0 && fk < 1.0) {
            float dy = abs(y - fk * h);
            float a = smoothstep(1.6, 0.0, dy) + exp(-dy / 10.0) * 0.45;
            light += mix(CYAN, WHITE, smoothstep(1.6, 0.0, dy)) * a;
            lightA += a * 0.8;
        }
    }

    col.rgb += light;
    col.a = clamp(col.a + lightA, 0.0, 1.0);
    col.rgb = min(col.rgb, vec3(col.a));      // stay valid premultiplied
    fragColor = col * modulation;
}
