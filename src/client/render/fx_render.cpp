#include "client/render/fx_render.h"

#include "client/render/world_render.h"

#include <cstdio>
#include <cstring>

namespace cnp {
namespace {

// The quad: a corner in -1..1 each way. Where it goes is the vertex shader's:
// facing the eye, flat on the ground, or drawn out between two points.
const float kQuad[12] = {-1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1, 1};

const char *const kFxVS = R"(#version 330 core
layout(location = 0) in vec2 aCorner;

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;
uniform vec4 uClipPlanes[5];
uniform int  uClipCount;

uniform int   uKind;
uniform vec3  uCenter;
uniform vec3  uEnd;
uniform float uSize;
uniform vec4  uCut;
uniform int   uCutOn;

out vec2 vUV;
out vec3 vWorld;        // the quad's point, for a cut at an opening (uCut)
flat out vec3 vC, vEye;
out float gl_ClipDistance[5];

void main()
{
    // Through uModel: the render origin (gfx.h) comes off there.
    vec3 C = (uModel * vec4(uCenter, 1.0)).xyz, E = (uModel * vec4(uEnd, 1.0)).xyz;
    vec3 p;
    if (uKind == 2 || uKind == 3) {
        // On the ground, a little over it so the floor does not cut it.
        p = C + vec3(aCorner.x, 0.02, aCorner.y) * vec3(uSize, 1.0, uSize);
    } else if (uKind == 10) {
        // A curtain standing on the line from the centre to the end, size tall.
        p = mix(C, E, aCorner.x * 0.5 + 0.5) + vec3(0.0, (aCorner.y * 0.5 + 0.5) * uSize, 0.0);
    } else if (uKind == 4 || uKind == 8 || uKind == 9 || uKind == 15) {
        // A ribbon from the centre to the end, turned to the eye about its length.
        vec3 eye  = (inverse(uView) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
        vec3 mid  = mix(C, E, aCorner.y * 0.5 + 0.5);
        vec3 axis = E - C;
        vec3 side = normalize(cross(axis, eye - mid) + vec3(1e-5));
        p = mid + side * aCorner.x * uSize;
    } else if (uKind == 13) {
        // A rift stands upright as a door does, turned to the eye only about
        // the vertical: seen from above it is still a door, not a disc.
        vec3 eye   = (inverse(uView) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
        vec3 level = vec3(eye.x - C.x, 0.0, eye.z - C.z);
        vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), level + vec3(1e-4, 0.0, 0.0)));
        p = C + (right * aCorner.x * 0.75 + vec3(0.0, aCorner.y, 0.0)) * uSize;
    } else if (uKind == 14) {
        // A breach is a disc in a plane of its own, facing the end, its
        // halo a third wider than its hole (the size).
        vec3 n     = normalize(E - C + vec3(1e-5));
        vec3 up0   = abs(n.y) > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
        vec3 right = normalize(cross(up0, n));
        vec3 up    = cross(n, right);
        p = C + (right * aCorner.x + up * aCorner.y) * uSize * 1.3;
    } else if (uKind == 17) {
        // A cone is mostly looked along, from beside its lamp: it widens
        // across the line its two ends make on the screen, not across the
        // line itself, so its far end is as wide as the spot it lights.
        vec3 a     = (uView * vec4(C, 1.0)).xyz;
        vec3 b     = (uView * vec4(E, 1.0)).xyz;
        vec2 along = b.xy / max(-b.z, 0.05) - a.xy / max(-a.z, 0.05);
        vec2 over  = length(along) > 1e-4 ? normalize(vec2(-along.y, along.x)) : vec2(1.0, 0.0);
        vec3 right = vec3(uView[0][0], uView[1][0], uView[2][0]);
        vec3 up    = vec3(uView[0][1], uView[1][1], uView[2][1]);
        p = mix(C, E, aCorner.y * 0.5 + 0.5) + (right * over.x + up * over.y) * aCorner.x * uSize;
    } else if (uKind == 16) {
        // A field faces the eye from in front of what it holds -- brought a
        // radius nearer and shrunk to look as wide -- so its lattice is seen
        // over the thing and not hidden behind it; a sixth wider for its halo.
        vec3  eye   = (inverse(uView) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
        vec3  to    = eye - C;
        float dist  = max(length(to), 1e-3);
        float pull  = min(uSize, dist * 0.6);
        // Cut at an opening (uCut), never brought past its face: seen from
        // the far end's picture, whose camera stands behind that face, a
        // radius towards the eye was behind the picture's near plane, and
        // the part of the field over the hole was not there (2026-12-20).
        // The cut itself is the fragment shader's, on the ball.
        if (uCutOn != 0) {
            float dC   = dot(vec4(C, 1.0), uCut);
            float rate = dot(to / dist, uCut.xyz);
            if (abs(rate) > 1e-4) {
                float need = (0.02 - dC) / rate;
                pull = rate > 0.0 ? max(pull, need) : min(pull, need);
            }
            pull = clamp(pull, -uSize, dist * 0.9);
        }
        vec3  right = vec3(uView[0][0], uView[1][0], uView[2][0]);
        vec3  up    = vec3(uView[0][1], uView[1][1], uView[2][1]);
        p = C + to / dist * pull + (right * aCorner.x + up * aCorner.y) * uSize * 1.18 * (dist - pull) / dist;
    } else {
        vec3 right = vec3(uView[0][0], uView[1][0], uView[2][0]);
        vec3 up    = vec3(uView[0][1], uView[1][1], uView[2][1]);
        // An aura is a body's shape: taller than it is wide.
        p = C + (right * aCorner.x * (uKind == 12 ? 0.6 : 1.0) + up * aCorner.y) * uSize;
    }
    vUV    = aCorner;
    vWorld = p;
    vC     = C;
    vEye   = (inverse(uView) * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
    for (int k = 0; k < 5; ++k)
        gl_ClipDistance[k] = (k < uClipCount) ? dot(vec4(p, 1.0), uClipPlanes[k]) : 1.0;
    gl_Position = uProjection * uView * vec4(p, 1.0);
}
)";

// Every kind is a brightness over the quad; the colour is the mod's, the
// hottest part of it whiter. Output alpha is the brightness: GFX_BLEND_ADD
// adds colour times it -- but smoke's is how thick it is, and it is mixed
// over what is behind (GFX_BLEND_ALPHA): grey smoke hides, light would not.
// An aura is mixed too: added to a bright sky its red would be pink.
const char *const kFxFS = R"(#version 330 core
in vec2 vUV;
in vec3 vWorld;
flat in vec3 vC, vEye;
out vec4 fragColor;

uniform int   uKind;
uniform float uSize;
uniform vec4  uCut;     // keep where the point of the ball seen here is on its side
uniform int   uCutOn;   // 1 the part not through, 2 the copy of the part through
uniform vec3  uHole, uHoleR, uHoleU;   // the opening: its middle and its axes
uniform vec2  uHoleHalf;
uniform vec4  uColor;
uniform float uT;      // 0 just made .. 1 gone
uniform float uTime;   // seconds, for what flickers

const float PI = 3.14159265;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p)
{
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; ++i) { v += a * noise(p); p *= 2.03; a *= 0.5; }
    return v;
}

void main()
{
    // Cut at an opening: the light about something half through is a ball,
    // and what is kept is the part of it whose surface, where this pixel
    // sees it, is on this side of the face -- the rest is drawn by its copy
    // at the other end, and the two meet. Off the ball (its halo), the point
    // of the line nearest the middle.
    if (uCutOn != 0) {
        float rad = uSize;
        if (uKind == 16) rad *= mix(0.55, 1.0, smoothstep(0.0, 0.3, uT)) * mix(1.0, 1.3, smoothstep(0.5, 1.0, uT));
        vec3  d  = normalize(vWorld - vEye);
        vec3  oc = vEye - vC;
        float bq = dot(oc, d), h = bq * bq - (dot(oc, oc) - rad * rad);
        vec3  P  = vEye + d * (h >= 0.0 ? -bq - sqrt(h) : -bq);
        vec3  q  = P - uHole;
        bool  inHole = abs(dot(q, uHoleR)) <= uHoleHalf.x && abs(dot(q, uHoleU)) <= uHoleHalf.y;
        bool  kept   = dot(vec4(P, 1.0), uCut) >= 0.0;
        if (uCutOn == 2 ? !(kept && inHole) : (!kept && inHole)) discard;
    }
    vec2  uv   = vUV;
    float r    = length(uv);
    float ang  = atan(uv.y, uv.x);
    float fade = 1.0 - uT;
    float b    = 0.0;      // brightness
    float hot  = 0.0;      // how much of it is white
    vec3  own  = vec3(0.0);   // a kind that paints its own colours (the rift)

    if (uKind == 0) {            // glow
        b   = exp(-r * r * 5.0) * fade;
        hot = exp(-r * r * 22.0);
    } else if (uKind == 1) {     // flame: noise climbing up a teardrop
        vec2  q = vec2(uv.x * 1.3, uv.y + 0.25);
        float n = fbm(vec2(q.x * 3.0, q.y * 2.5 - uTime * 3.5));
        float shape = 1.0 - length(vec2(q.x, max(q.y, 0.0) * 0.55 + min(q.y, 0.0) * 1.4));
        b   = clamp((shape + n * 0.55 - 0.45) * 2.4, 0.0, 1.0) * fade;
        hot = clamp((shape - 0.45) * 2.5, 0.0, 1.0);
    } else if (uKind == 2) {     // ring: a shockwave out to the rim
        float rad  = uT;
        float n    = fbm(vec2(ang * 3.0, uTime * 2.0));
        float band = exp(-pow((r - rad) * (9.0 + n * 6.0), 2.0));
        float fill = smoothstep(rad, 0.0, r) * 0.18;
        b   = (band + fill) * fade * step(r, 1.0);
        hot = band * 0.5;
    } else if (uKind == 3) {     // frost: shards out from the middle and a ring
        float rad    = min(1.0, uT * 1.6);
        float spikes = pow(abs(cos(ang * 6.0 + noise(vec2(ang * 4.0, 1.0)) * 2.0)), 18.0);
        float inside = smoothstep(rad, rad * 0.6, r);
        float band   = exp(-pow((r - rad) * 10.0, 2.0));
        b   = (spikes * inside * 0.9 + band * 0.8 + inside * 0.15) * fade * step(r, 1.0);
        hot = spikes * inside * 0.6;
    } else if (uKind == 4) {     // bolt: a jagged line down the ribbon, flickering
        float y   = uv.y * 6.0;
        float off = (noise(vec2(y * 2.0, floor(uTime * 24.0))) - 0.5) * 0.9
                  + (noise(vec2(y * 7.0, floor(uTime * 24.0) + 3.0)) - 0.5) * 0.35;
        float d   = abs(uv.x - off);
        b   = (exp(-d * d * 220.0) + exp(-d * d * 12.0) * 0.35) * fade;
        b  *= 0.75 + 0.25 * noise(vec2(uTime * 40.0, 0.0));
        hot = exp(-d * d * 600.0);
    } else if (uKind == 5) {     // slash: a crescent swept across, thin at its ends
        float sweep = mix(-PI * 0.75, PI * 0.75, smoothstep(0.0, 0.55, uT));
        float a     = ang;
        float along = step(-PI * 0.75, a) * step(a, sweep);
        float trail = clamp(1.0 - (sweep - a) / 2.2, 0.0, 1.0);
        float band  = exp(-pow((r - 0.70) * (6.0 + 6.0 * (1.0 - trail)), 2.0));
        b   = band * along * (0.35 + 0.65 * trail) * fade * 1.8;
        hot = band * trail * trail;
    } else if (uKind == 6) {     // sparks: streaks flying out
        float cells = 18.0;
        float id    = floor((ang + PI) / (2.0 * PI) * cells);
        float c     = fract((ang + PI) / (2.0 * PI) * cells) - 0.5;
        float len   = 0.4 + 0.6 * hash(vec2(id, 7.0));
        float head  = uT * len * 1.3;
        float on    = step(hash(vec2(id, 3.0)), 0.7);
        float line  = exp(-c * c * 90.0) * smoothstep(head - 0.35, head, r) * step(r, head);
        b   = line * on * fade + exp(-r * r * 30.0) * (1.0 - uT) * (1.0 - uT);
        hot = line * 0.6;
    } else if (uKind == 8) {     // jet: from the nozzle (bottom) out to the tip, narrowing and licking
        float along = uv.y * 0.5 + 0.5;
        float n     = fbm(vec2(uv.x * 2.5, along * 5.0 - uTime * 16.0));
        float width = (1.0 - along * 0.85) * (0.55 + 0.45 * n);
        float d     = abs(uv.x) / max(width, 1e-3);
        b   = clamp(1.0 - d, 0.0, 1.0) * (1.0 - smoothstep(0.45 + 0.4 * n, 1.0, along)) * 1.6 * fade;
        hot = clamp(1.0 - d * 1.8, 0.0, 1.0) * (1.0 - along * 1.6);
    } else if (uKind == 9) {     // streak: a thin tail brightening to a head at the end
        float along = uv.y * 0.5 + 0.5;
        float d     = abs(uv.x);
        float tail  = exp(-d * d * (60.0 / max(along, 0.05))) * along * along;
        float head  = exp(-(pow((1.0 - along) * 9.0, 2.0) + d * d * 18.0));
        b   = (tail * 0.9 + head * 1.4) * fade;
        hot = head;
    } else if (uKind == 15) {    // beam: its head runs out to the end by t 0.3, two strands wound
                                 // round a white core behind it, the whole thinning away after
        float along = uv.y * 0.5 + 0.5;
        float head  = smoothstep(0.0, 0.3, uT);
        float gone  = smoothstep(0.25, 1.0, uT);              // eaten from the muzzle on
        float on    = step(along, head) * step(gone, along);
        float wind  = along * 46.0 - uTime * 30.0;
        float wide  = 0.55 * (1.0 - 0.5 * along) * (1.0 - gone);
        float d1    = abs(uv.x - wide * sin(wind));
        float d2    = abs(uv.x + wide * sin(wind));
        float back  = 0.5 + 0.5 * cos(wind);                  // the strand going behind the core is dimmer
        float strands = exp(-d1 * d1 * 140.0) * (0.45 + 0.55 * back) + exp(-d2 * d2 * 140.0) * (1.0 - 0.55 * back);
        float core  = exp(-uv.x * uv.x * 70.0) * (0.55 + 0.45 * noise(vec2(along * 30.0 - uTime * 40.0, 0.0)));
        float tail  = smoothstep(gone, gone + 0.35, along);    // brighter towards the head
        float tip   = exp(-(pow((along - head) * 14.0, 2.0) + uv.x * uv.x * 6.0)) * (1.0 - smoothstep(0.3, 0.55, uT));
        b   = (strands * 0.9 + core * 0.8) * on * (0.35 + 0.65 * tail) * (1.0 - gone * 0.6) + tip * 1.8;
        hot = core * on * 0.7 + tip;
    } else if (uKind == 10) {    // aurora: rays across a curtain, sharp at its foot, fading up
        float u  = uv.x * 0.5 + 0.5;
        float h  = uv.y * 0.5 + 0.5;
        float n  = fbm(vec2(u * 5.0 + uTime * 0.05, uTime * 0.08));
        float ry = noise(vec2(u * 60.0 + n * 9.0, uTime * 0.4));
        float foot = smoothstep(0.0, 0.08 + 0.1 * n, h);
        float ends = smoothstep(0.0, 0.15, u) * smoothstep(1.0, 0.85, u);
        b   = foot * pow(1.0 - h, 1.6) * (0.35 + 0.9 * ry * ry) * (0.5 + n) * ends * fade;
        hot = 0.0;
        // Its top towards violet, whatever the colour at its foot.
        uv  = vec2(h);
    } else if (uKind == 11) {    // smoke: a billowing puff, swelling as it thins
        float swell = 0.55 + 0.45 * uT;
        float n     = fbm(uv * 2.2 + vec2(uTime * 0.15, -uTime * 0.35));
        float body  = smoothstep(swell, swell * 0.25, r + (n - 0.5) * 0.45);
        b   = body * (0.55 + 0.45 * n) * fade * 0.85;
        hot = 0.0;
    } else if (uKind == 12) {    // aura: flames climbing a body's outline, hollow where the body is
        float n     = fbm(vec2(uv.x * 4.0, uv.y * 3.0 - uTime * 3.2));
        float rim   = 0.66 + 0.2 * n + 0.08 * uv.y;          // taller over the head
        float band  = smoothstep(0.3, 0.62, r) * smoothstep(rim + 0.22, rim - 0.06, r);
        float pulse = 0.85 + 0.15 * sin(uTime * 5.0);
        b   = band * (0.45 + 0.75 * n) * pulse * smoothstep(1.0, 0.82, r) * fade;
        hot = smoothstep(rim - 0.05, 0.45, r) * n;        // brighter against the body
    } else if (uKind == 13) {    // rift: torn open, held, closed -- t 0..0.4 opening, 0.5 open, 0.6..1 closing
        // First a seam of light tears down the air, then it opens to an
        // oval; behind its rim a tunnel runs away, wound about the middle,
        // stars streaming out of it towards the eye; the rim trembles and
        // throws arcs. A flash when it is wide open and one when it shuts.
        float tall = smoothstep(0.0, 0.14, uT) * (1.0 - smoothstep(0.86, 0.97, uT));
        float wide = smoothstep(0.08, 0.38, uT) * (1.0 - smoothstep(0.58, 0.88, uT));
        vec2  p    = vec2(uv.x * 0.75, uv.y);   // square in the effect's size
        vec2  q    = vec2(p.x / (0.55 * wide + 0.012), p.y / (0.88 * tall + 0.01));
        float qa   = atan(q.y, q.x);
        float wob  = (fbm(vec2(qa * 2.5 + uTime * 0.7, uTime * 1.3)) - 0.5) * 0.16 * wide;
        float d    = length(q) + wob;
        float inside = smoothstep(1.0, 0.93, d);

        // The tunnel: depth grows towards the middle and runs on with time.
        float z    = 0.32 / max(d, 0.03) + uTime * 1.4;
        float tw   = qa + z * 0.85 + uTime * 0.5;
        float sw   = fbm(vec2(cos(tw), sin(tw)) * 2.2 + vec2(z * 0.7, uTime * 0.2));
        float arms = pow(0.5 + 0.5 * sin(tw * 3.0 + sw * 5.0), 3.0);
        vec2  sc   = vec2((qa + PI) / (2.0 * PI) * 28.0, z * 3.0);
        vec2  sf   = fract(sc) - 0.5;
        float star = step(0.88, hash(floor(sc))) * exp(-dot(sf, sf) * 70.0) * smoothstep(0.15, 0.7, d);
        float core = exp(-d * d * 7.0);
        vec3  deep = mix(uColor.rgb, vec3(0.5, 0.22, 0.95), 0.55);
        vec3  rc   = deep * (0.10 + 1.1 * arms * sw) + mix(uColor.rgb, vec3(1.0), 0.6) * core * 0.9
                   + vec3(1.0) * star;
        float ra   = inside * 0.96;

        // The rim, flickering; arcs leaping off it now and then.
        float fl   = 0.7 + 0.3 * noise(vec2(qa * 9.0, uTime * 22.0));
        float band = exp(-pow((d - 1.0) * 13.0, 2.0)) * fl;
        float jump = floor(uTime * 12.0);
        float arcd = 1.0 + 0.06 + 0.18 * noise(vec2(qa * 4.0, jump));
        float arc  = exp(-pow((d - arcd) * 55.0, 2.0)) * step(0.62, noise(vec2(qa * 2.2, jump + 9.0)))
                   * smoothstep(1.0, 1.04, d) * wide;
        // Gone before the quad ends, or the light round a rift is a square.
        float halo = exp(-max(d - 1.0, 0.0) * 4.5) * (1.0 - inside) * 0.45
                   * smoothstep(1.0, 0.7, abs(uv.x)) * smoothstep(1.0, 0.88, abs(uv.y));
        vec3  rim  = mix(uColor.rgb, vec3(1.0), clamp(band * band, 0.0, 1.0) * 0.85);
        rc = mix(rc, uColor.rgb * 1.2, halo * (1.0 - ra));
        ra = max(ra, halo);
        rc = mix(rc, rim, clamp(band, 0.0, 1.0));
        ra = max(ra, clamp(band, 0.0, 1.0));
        rc = mix(rc, vec3(0.85, 0.95, 1.0), clamp(arc, 0.0, 1.0));
        ra = max(ra, clamp(arc, 0.0, 1.0));

        // Flashes: opened wide, and shut.
        float flash = exp(-pow((uT - 0.37) * 22.0, 2.0)) * 0.8 + exp(-pow((uT - 0.95) * 20.0, 2.0));
        float bloom = flash * exp(-dot(p, p) * 2.5);
        rc = mix(rc, vec3(1.0), clamp(bloom, 0.0, 1.0));
        ra = max(ra, clamp(bloom, 0.0, 1.0));

        b   = ra * step(0.001, tall);
        hot = 0.0;
        uv  = vec2(0.0);
        own = rc;
    } else if (uKind == 14) {    // breach: l'Ospite coming through a ring -- t 0..1 over its whole arrival
        // The ring wakes, its rim lit going round (to .12); cracks of light
        // run out from the middle across a membrane (.08 to .3); it tears
        // open on a maelstrom of the void between the worlds, wound tighter
        // towards a heart that beats, motes streaming out of it, arcs
        // leaping in off the rim (.12 to .8); a flash as the thing comes
        // through (.48); it closes to a point (.8 to .95) with a last flash.
        vec2  w     = vUV * 1.3;                 // 1 the hole's edge, the halo out to 1.3
        float R     = length(w);
        float A     = atan(w.y, w.x);
        float T     = uT;
        float alive = smoothstep(0.0, 0.03, T) * (1.0 - smoothstep(0.93, 0.995, T));
        float sweep = smoothstep(0.0, 0.12, T) * 1.05;
        float a01   = (A + PI) / (2.0 * PI);
        float lit   = smoothstep(a01 - 0.03, a01, sweep);
        float open  = smoothstep(0.12, 0.32, T) * (1.0 - smoothstep(0.80, 0.95, T));

        // The rim, trembling and flickering.
        float rn   = fbm(vec2(A * 3.0, uTime * 2.5));
        float shut = smoothstep(0.84, 0.95, T);   // the rim drawn in to a point
        float rr   = (0.97 + (rn - 0.5) * 0.08) * mix(1.0, 0.08, shut);
        float band = exp(-pow((R - rr) * 22.0, 2.0)) * (0.65 + 0.35 * noise(vec2(A * 14.0, uTime * 30.0)))
                   * lit * alive;
        float halo = exp(-max(R - rr, 0.0) * 7.0) * step(rr, R) * (0.35 + 0.4 * open) * lit * alive;

        // The hole and what is in it.
        float hole   = rr * open * (1.0 + (fbm(vec2(A * 2.0 + uTime, uTime * 0.7)) - 0.5) * 0.3 * open);
        float inside = smoothstep(hole + 0.02, hole - 0.05, R) * step(0.001, open);
        float tw     = A + 2.4 / (R + 0.18) - uTime * 2.2;
        float sw     = fbm(vec2(cos(tw), sin(tw)) * 2.0 + vec2(R * 3.0 + uTime * 1.5, uTime * 0.3));
        float arms   = pow(0.5 + 0.5 * sin(tw * 3.0 + sw * 6.0), 4.0);
        float beat   = 0.55 + 0.45 * pow(abs(sin(uTime * 3.4)), 12.0);
        vec3  deep   = vec3(0.035, 0.008, 0.07);
        vec3  heart  = mix(uColor.rgb, vec3(1.0), 0.55) * exp(-R * R * 16.0) * beat * 1.6;
        vec2  sc     = vec2(a01 * 40.0, log(R + 0.02) * 5.0 - uTime * 2.6);
        vec2  sf     = fract(sc) - 0.5;
        float mote   = step(0.86, hash(floor(sc))) * exp(-dot(sf, sf) * 60.0) * smoothstep(0.1, 0.6, R);
        vec3  rc     = deep + uColor.rgb * arms * (0.2 + 1.0 * sw) + heart + mix(uColor.rgb, vec3(1.0), 0.7) * mote;
        float ra     = inside * 0.97;

        // Before it opens: cracks of light across a dark membrane.
        float reach = smoothstep(0.06, 0.28, T);
        float ca    = A * 4.0 + (fbm(vec2(R * 5.0, 1.7)) - 0.5) * 4.0;
        float early = 1.0 - step(0.5, T);          // the membrane is only there before it opens
        float crack = pow(abs(sin(ca)), 70.0) * step(R, reach) * (1.0 - open) * alive * early;
        float skin  = smoothstep(0.05, 0.15, T) * (1.0 - open) * step(R, 0.97) * 0.55 * early;
        rc = mix(rc, deep * 2.5 + uColor.rgb * 0.15 * fbm(w * 4.0 + uTime * 0.4), clamp(skin * (1.0 - ra), 0.0, 1.0));
        ra = max(ra, skin);
        rc = mix(rc, mix(uColor.rgb, vec3(1.0), 0.75), clamp(crack, 0.0, 1.0));
        ra = max(ra, clamp(crack, 0.0, 1.0));

        // Arcs leaping in off the rim while it is open.
        float jump = floor(uTime * 11.0);
        float arcr = rr - 0.12 - 0.25 * noise(vec2(A * 3.0, jump));
        float arc  = exp(-pow((R - arcr) * 50.0, 2.0)) * step(0.66, noise(vec2(A * 2.5, jump + 5.0)))
                   * step(arcr, R) * open;
        vec3 rim = mix(uColor.rgb, vec3(1.0), clamp(band * band, 0.0, 1.0) * 0.8);
        rc = mix(rc, uColor.rgb * 1.2, clamp(halo * (1.0 - ra), 0.0, 1.0));
        ra = max(ra, halo);
        rc = mix(rc, rim, clamp(band, 0.0, 1.0));
        ra = max(ra, clamp(band, 0.0, 1.0));
        rc = mix(rc, vec3(0.92, 0.85, 1.0), clamp(arc, 0.0, 1.0));
        ra = max(ra, clamp(arc, 0.0, 1.0));

        // The flashes: the thing through, and the hole shut.
        float flash = exp(-pow((T - 0.483) * 26.0, 2.0)) * 1.3 + exp(-pow((T - 0.95) * 30.0, 2.0)) * 0.8;
        float bloom = flash * exp(-R * R * 1.4) + shut * (1.0 - smoothstep(0.95, 0.995, T)) * exp(-R * R * 30.0) * 1.5;
        rc = mix(rc, vec3(1.0, 0.94, 1.0), clamp(bloom, 0.0, 1.0));
        ra = max(ra, clamp(bloom, 0.0, 1.0));

        b   = ra * step(R, 1.3);
        hot = 0.0;
        uv  = vec2(0.0);
        own = rc;
    } else if (uKind == 16) {    // field: a bubble of force about something held up. t 0 to 0.5
                                 // it forms, 0.5 held, 0.5 to 1 it lets go and is gone
        float form  = smoothstep(0.0, 0.3, uT);
        float go    = smoothstep(0.5, 1.0, uT);
        vec2  q     = uv * 1.18 / (mix(0.55, 1.0, form) * mix(1.0, 1.3, go));
        float R     = length(q);
        float z     = sqrt(max(0.0, 1.0 - R * R));
        // The shell's own point, turning slowly about the vertical and tipped
        // a little, so the lattice runs over it instead of sitting on the screen.
        vec3  n     = vec3(q, z);
        float a1    = uTime * 0.45, a2 = 0.35 + 0.15 * sin(uTime * 0.3);
        n = vec3(n.x * cos(a1) + n.z * sin(a1), n.y, -n.x * sin(a1) + n.z * cos(a1));
        n = vec3(n.x, n.y * cos(a2) - n.z * sin(a2), n.y * sin(a2) + n.z * cos(a2));
        vec2  hp    = vec2(atan(n.z, n.x) * 2.6, asin(clamp(n.y, -1.0, 1.0)) * 3.1);
        // Hexagons: the nearer of two staggered grids' centres.
        const vec2 S = vec2(1.0, 1.7320508);
        vec4  hc    = floor(vec4(hp, hp - vec2(0.5, 1.0)) / S.xyxy) + 0.5;
        vec4  hh    = vec4(hp - hc.xy * S, hp - (hc.zw + 0.5) * S);
        bool  first = dot(hh.xy, hh.xy) < dot(hh.zw, hh.zw);
        vec2  g     = first ? hh.xy : hh.zw;
        vec2  id    = first ? hc.xy : hc.zw + 0.5;
        float edge  = 0.5 - max(dot(abs(g), S * 0.5), abs(g.x));
        // Gone towards the poles, where the hexagons crowd into a star.
        float lines = exp(-edge * edge * 900.0) * smoothstep(0.93, 0.75, abs(n.y));
        float cell  = pow(0.5 + 0.5 * sin(uTime * 2.2 + hash(id) * 6.283), 6.0) * 0.5;   // cells that light up
        float rim   = pow(1.0 - z, 2.4);
        float sweep = exp(-pow((n.y - sin(uTime * 1.3) * 1.1) * 7.0, 2.0));              // a band passing over it
        float shell = step(R, 1.0);
        float halo  = exp(-pow(max(R - 1.0, 0.0) * 14.0, 2.0)) * (1.0 - shell);
        float shim  = 0.8 + 0.2 * noise(vec2(uTime * 9.0, R * 6.0));
        float lit   = form * (1.0 - go);
        float flash = exp(-pow((uT - 0.22) * 12.0, 2.0)) + exp(-pow((uT - 0.6) * 12.0, 2.0)) * 0.7;
        b   = ((lines * (0.15 + 0.8 * rim) + cell * (0.05 + 0.25 * rim) + sweep * (0.06 + 0.5 * lines)) * shell
               + rim * shell * 0.75 + halo * 0.5) * shim * lit
            + flash * (shell * (0.25 + rim) + halo) * 0.9;
        hot = rim * 0.35 + lines * sweep * 0.6 + flash * 0.8;
    } else if (uKind == 17) {    // cone: light in the air, brightest at the lamp, motes of dust in it
        float along = uv.y * 0.5 + 0.5;
        float wide  = mix(0.02, 1.0, along);
        float d     = abs(uv.x) / wide;
        float body  = smoothstep(1.0, 0.35, d) * (0.75 + 0.25 * smoothstep(0.55, 0.95, d));
        float haze  = 0.8 + 0.4 * (fbm(vec2(uv.x * 3.0 + uTime * 0.05, along * 7.0 - uTime * 0.12)) - 0.5);
        vec2  dc    = vec2(uv.x * 26.0, along * 60.0 - uTime * 0.7);
        vec2  df    = fract(dc) - 0.5;
        float dust  = step(0.965, hash(floor(dc))) * exp(-dot(df, df) * 40.0);
        b   = body * (haze + dust * 1.5) * 1.2 * smoothstep(0.0, 0.012, along) * smoothstep(1.0, 0.3, along) * fade;
        hot = 0.0;
    } else {                     // vortex: arms wound about the middle
        float arms = 0.5 + 0.5 * sin(ang * 3.0 + r * 9.0 - uTime * 6.0);
        float n    = fbm(vec2(ang * 2.0 + uTime, r * 4.0));
        float edge = smoothstep(1.0, 0.55, r);
        b   = pow(arms, 3.0) * edge * (0.6 + n * 0.8) * sin(uT * PI) + exp(-r * r * 12.0) * 0.5 * sin(uT * PI);
        hot = exp(-r * r * 30.0) * 0.6;
    }

    b *= uColor.a;
    if (b < 0.003) discard;
    vec3 col = mix(uColor.rgb, vec3(1.0), clamp(hot, 0.0, 1.0) * 0.8);
    if (uKind == 11) col = uColor.rgb * (0.8 + 0.3 * noise(vUV * 3.0 + uTime * 0.2));   // lit unevenly
    if (uKind == 12) col = mix(uColor.rgb, vec3(1.0, 0.72, 0.25), clamp(hot, 0.0, 1.0) * 0.7);   // red to amber, never white
    if (uKind == 10) col = mix(uColor.rgb, vec3(0.62, 0.32, 0.88), smoothstep(0.35, 0.9, uv.y));
    if (uKind == 13 || uKind == 14) col = own;
    fragColor = vec4(col, clamp(b, 0.0, 1.0));
}
)";

const char *const kMarkVS = R"(#version 330 core
layout(location = 0) in vec4 aCorner;   // x y z, and when it was left

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;
uniform vec4 uClipPlanes[5];
uniform int  uClipCount;
uniform float uTime;
uniform float uLife;

out float vFade;
out float gl_ClipDistance[5];

void main()
{
    vec4 p = uModel * vec4(aCorner.xyz, 1.0);   // the render origin off (gfx.h)
    vFade = clamp(1.0 - (uTime - aCorner.w) / uLife, 0.0, 1.0);
    for (int k = 0; k < 5; ++k)
        gl_ClipDistance[k] = (k < uClipCount) ? dot(p, uClipPlanes[k]) : 1.0;
    gl_Position = uProjection * uView * p;
}
)";

const char *const kMarkFS = R"(#version 330 core
in float vFade;
out vec4 fragColor;
void main()
{
    if (vFade <= 0.0) discard;
    fragColor = vec4(0.02, 0.02, 0.025, 0.75 * vFade);
}
)";

} // namespace

int fx_kind_named(const char *name)
{
    static const char *const kNames[] = {"glow", "flame", "ring", "frost", "bolt", "slash", "sparks", "vortex", "jet",
                                         "streak", "aurora", "smoke", "aura", "rift", "breach", "beam", "field", "cone"};
    for (int k = 0; k < (int)FxKind::Count; ++k)
        if (name && std::strcmp(name, kNames[k]) == 0) return k;
    return -1;
}

bool FxRenderer::init()
{
    m_shader = gfx_shader_create(kFxVS, kFxFS);
    if (!m_shader.id) {
        std::fprintf(stderr, "fx renderer: shader compilation failed\n");
        return false;
    }
    m_loc_kind   = gfx_uniform_location(m_shader, "uKind");
    m_loc_center = gfx_uniform_location(m_shader, "uCenter");
    m_loc_end    = gfx_uniform_location(m_shader, "uEnd");
    m_loc_size   = gfx_uniform_location(m_shader, "uSize");
    m_loc_color  = gfx_uniform_location(m_shader, "uColor");
    m_loc_t      = gfx_uniform_location(m_shader, "uT");
    m_loc_time   = gfx_uniform_location(m_shader, "uTime");
    m_loc_cut    = gfx_uniform_location(m_shader, "uCut");
    m_loc_cut_on = gfx_uniform_location(m_shader, "uCutOn");
    m_loc_hole      = gfx_uniform_location(m_shader, "uHole");
    m_loc_hole_r    = gfx_uniform_location(m_shader, "uHoleR");
    m_loc_hole_u    = gfx_uniform_location(m_shader, "uHoleU");
    m_loc_hole_half = gfx_uniform_location(m_shader, "uHoleHalf");

    m_vb = gfx_buffer_create(kQuad, (int)sizeof(kQuad), false, false);
    gfx_vertexlayout layout{};
    layout.stride     = 2 * (int)sizeof(float);
    layout.attr_count = 1;
    layout.attrs[0]   = gfx_attr{0, 2, GFX_ATTR_F32, false, 0};
    m_mesh            = gfx_mesh_create(&layout, m_vb, gfx_buffer{0});

    m_mark_shader = gfx_shader_create(kMarkVS, kMarkFS);
    if (!m_mark_shader.id) {
        std::fprintf(stderr, "fx renderer: mark shader compilation failed\n");
        return false;
    }
    m_loc_mark_time = gfx_uniform_location(m_mark_shader, "uTime");
    m_loc_mark_life = gfx_uniform_location(m_mark_shader, "uLife");
    return m_mesh.id != 0;
}

void FxRenderer::shutdown()
{
    if (m_mark_mesh.id)   gfx_mesh_destroy(m_mark_mesh);
    if (m_mark_vb.id)     gfx_buffer_destroy(m_mark_vb);
    if (m_mark_shader.id) gfx_shader_destroy(m_mark_shader);
    if (m_mesh.id)   gfx_mesh_destroy(m_mesh);
    if (m_vb.id)     gfx_buffer_destroy(m_vb);
    if (m_shader.id) gfx_shader_destroy(m_shader);
}

void FxRenderer::draw(FxKind kind, Vec3 at, Vec3 to, float size, const float rgba[4], float t, float time,
                      const Mat4 &projection, const Mat4 &view)
{
    if (m_mesh.id == 0) return;
    gfx_shader_bind(m_shader);
    gfx_projection_set(projection.m);
    gfx_view_set(view.m);
    // The ends round the render origin in doubles, and a model that puts the
    // origin back, which gfx takes off again (gfx.h): exact far out.
    double o[3];
    gfx_origin(o);
    gfx_model_set(mat4_translate(Vec3{o[0], o[1], o[2]}).m);
    gfx_uniform_set_int(m_loc_kind, (int)kind);
    const float c[3] = {(float)(at.x - o[0]), (float)(at.y - o[1]), (float)(at.z - o[2])},
                e[3] = {(float)(to.x - o[0]), (float)(to.y - o[1]), (float)(to.z - o[2])};
    gfx_uniform_set_v3(m_loc_center, c);
    gfx_uniform_set_v3(m_loc_end, e);
    gfx_uniform_set_f(m_loc_size, size);
    // Through the mist, as deep as its middle (core.mist): one light, one place.
    float dim[4] = {rgba[0], rgba[1], rgba[2], rgba[3]};
    if (const Mist *m = WorldRenderer::mist_now()) {
        const double eye[3] = {(double)-(view.at(0, 0) * view.at(0, 3) + view.at(1, 0) * view.at(1, 3) + view.at(2, 0) * view.at(2, 3)),
                               (double)-(view.at(0, 1) * view.at(0, 3) + view.at(1, 1) * view.at(1, 3) + view.at(2, 1) * view.at(2, 3)),
                               (double)-(view.at(0, 2) * view.at(0, 3) + view.at(1, 2) * view.at(1, 3) + view.at(2, 2) * view.at(2, 3))};
        const double p[3]   = {at.x, at.y, at.z};
        dim[3] *= m->left(eye, p);
    }
    gfx_uniform_set_v4(m_loc_color, dim, 1);
    gfx_uniform_set_f(m_loc_t, t);
    gfx_uniform_set_f(m_loc_time, time);
    gfx_uniform_set_int(m_loc_cut_on, cut.on ? (cut.copy ? 2 : 1) : 0);
    if (cut.on) {
        const float plane[4] = {cut.n[0], cut.n[1], cut.n[2],
                                (float)-(cut.n[0] * (cut.at[0] - o[0]) + cut.n[1] * (cut.at[1] - o[1]) +
                                         cut.n[2] * (cut.at[2] - o[2]))};
        gfx_uniform_set_v4(m_loc_cut, plane, 1);
        const float hole[3] = {(float)(cut.hole[0] - o[0]), (float)(cut.hole[1] - o[1]), (float)(cut.hole[2] - o[2])};
        const float half[2] = {cut.half_w, cut.half_h};
        gfx_uniform_set_v3(m_loc_hole, hole);
        gfx_uniform_set_v3(m_loc_hole_r, cut.right);
        gfx_uniform_set_v3(m_loc_hole_u, cut.up);
        gfx_uniform_set_v2(m_loc_hole_half, half);
    }

    gfx_state state   = gfx_state_default();
    state.cull        = GFX_CULL_NONE;
    state.depth_write = false;
    state.blend       = kind == FxKind::Smoke || kind == FxKind::Aura || kind == FxKind::Rift || kind == FxKind::Breach
                            ? GFX_BLEND_ALPHA : GFX_BLEND_ADD;
    gfx_state_set(&state);
    gfx_draw(m_mesh, 6, 0);
    state = gfx_state_default();
    gfx_state_set(&state);
}

void FxRenderer::draw_marks(const std::vector<float> &corners, bool changed, float time, float life,
                            const Mat4 &projection, const Mat4 &view)
{
    if (m_mark_shader.id == 0 || corners.empty()) return;
    const int count = (int)(corners.size() / 4);
    if (count > m_mark_capacity) {   // grown to the ring once, then only updated
        if (m_mark_mesh.id) gfx_mesh_destroy(m_mark_mesh);
        if (m_mark_vb.id)   gfx_buffer_destroy(m_mark_vb);
        m_mark_vb = gfx_buffer_create(corners.data(), (int)(corners.size() * sizeof(float)), true, false);
        gfx_vertexlayout layout{};
        layout.stride     = 4 * (int)sizeof(float);
        layout.attr_count = 1;
        layout.attrs[0]   = gfx_attr{0, 4, GFX_ATTR_F32, false, 0};
        m_mark_mesh       = gfx_mesh_create(&layout, m_mark_vb, gfx_buffer{0});
        m_mark_capacity   = count;
    } else if (changed) {
        gfx_buffer_update(m_mark_vb, corners.data(), (int)(corners.size() * sizeof(float)), 0);
    }
    m_mark_count = count;
    if (m_mark_mesh.id == 0) return;

    gfx_shader_bind(m_mark_shader);
    gfx_projection_set(projection.m);
    gfx_view_set(view.m);
    gfx_model_set(Mat4{}.m);
    gfx_uniform_set_f(m_loc_mark_time, time);
    gfx_uniform_set_f(m_loc_mark_life, life);
    gfx_state state   = gfx_state_default();
    state.cull        = GFX_CULL_NONE;
    state.depth_write = false;
    state.blend       = GFX_BLEND_ALPHA;
    gfx_state_set(&state);
    gfx_draw(m_mark_mesh, m_mark_count, 0);
    state = gfx_state_default();
    gfx_state_set(&state);
}

} // namespace cnp
