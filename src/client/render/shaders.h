#pragma once

// GLSL 3.30 core sources, inline so the spike has no asset paths to get wrong.
//
// The uniform names uProjection / uView / uModel / uClipPlanes / uClipCount are
// the contract gfx_raylib.cpp resolves at shader creation; renaming one here
// silently stops it being uploaded.

namespace cnp::shaders {

// Lateral clip planes live in the vertex shader as gl_ClipDistance, the desktop
// GL 3.3 path of DESIGN.md 2.4. The portable fallback is the same five planes
// tested per fragment with discard; it belongs behind an #ifdef in this file
// rather than in a second renderer.
//
// Every attribute arrives as an UNSIGNED_BYTE that was NOT normalised, so the
// fetch hands the shader the integer value as a float and the packed fields are
// unpacked here. That is what lets the 8-byte vertex of mesher.h work without
// glVertexAttribIPointer, which rlgl does not expose.
inline constexpr const char *kWorldVS = R"(#version 330 core
layout(location = 0) in vec3  aPos;      // chunk-local, 0..32
layout(location = 1) in float aFaceAo;   // face in bits 0..2, AO in bits 3..4
layout(location = 2) in vec2  aUV;       // tiles, wraps once per block
layout(location = 3) in float aSky;      // brightness of the sky seen here, 0..255
layout(location = 4) in float aTex;      // texture layer
layout(location = 5) in float aFlow;     // a liquid's picture runs: 0 still, 1..8, 9 down;
                                         // +16 a liquid (sways), +32 its surface (ripples),
                                         // +64 a glowing one, +128 held by a block
layout(location = 6) in vec3  aLamp;     // the lamps here, red green blue, already turned to the face, 0..255
layout(location = 7) in float aClassic;  // the classic look's light: sun in the high nibble, block in the low
layout(location = 8) in float aFoliage;  // 1: takes the season's colour (core.foliage); 2..: its face that is up
                                         // takes uUpColour[aFoliage - 2] (core.node_up_face)

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;
uniform vec4 uClipPlanes[5];
uniform int  uClipCount;
uniform float uTime;                     // seconds, for what moves
uniform float uPiece;                    // 1 while the world is drawn in pieces (WorldRenderer::draw_pieces)

out vec2  vUV;
out float vClassic;                      // the whole shade in the classic look
out float vSky;                          // how much sky this point sees, 0..1
out vec3  vLamp;                         // the lamps' light on it, 0..1
out float vAo;
flat out float vTex;
flat out int   vFace;
flat out vec3  vNormal;                  // which way it looks in the world: a machine's grid is turned
flat out float vFoliage;
out vec3  vWorld;                        // for the water the eye looks through
out float vWave;                         // a liquid surface's ripple, as light: 1 elsewhere
out float vDist;                         // how far from the eye
flat out float vDense;                   // 1 on a glowing liquid, lava

out float gl_ClipDistance[5];

// The classic look (WorldRenderer::set_classic): on, and its daylight.
uniform float uClassic;
uniform float uClassicDay;

// Its flat per-direction shading, so faces read as faces without a light model.
const float kFaceShade[6] = float[6](0.80, 0.80, 1.00, 0.55, 0.68, 0.68);

// The faces in the mesher's order, +X -X +Y -Y +Z -Z.
const vec3 kFaceNormal[6] = vec3[6](vec3(1, 0, 0), vec3(-1, 0, 0), vec3(0, 1, 0),
                                    vec3(0, -1, 0), vec3(0, 0, 1), vec3(0, 0, -1));

// Ambient occlusion levels, darkest corner first.
const float kAoShade[4] = float[4](0.45, 0.66, 0.84, 1.00);

void main()
{
    vec4 world = uModel * vec4(aPos, 1.0);

    int bits   = int(aFaceAo + 0.5);
    int face   = bits & 7;
    int ao     = (bits >> 3) & 3;

    int   bitsC = int(aClassic + 0.5);
    float litC  = max(float(bitsC >> 4) / 15.0 * uClassicDay, float(bitsC & 15) / 15.0);
    vClassic    = kFaceShade[face] * kAoShade[ao] * (0.15 + 0.85 * litC);

    vSky  = aSky / 255.0;
    vLamp = aLamp / 255.0;
    vAo   = kAoShade[ao];
    vFace = face;
    vNormal = mat3(uModel) * kFaceNormal[face];
    if (uPiece > 0.5) vNormal = normalize(vNormal);   // a piece may be any size
    vFoliage = aFoliage;

    vUV    = aUV;
    vTex   = aTex + 256.0 * float(bits >> 5);   // the tile's high bits ride in face_ao

    // A running liquid's picture slides the way it runs. A cube has no fifth
    // attribute and reads the default 0, so nothing else moves.
    int flags = int(aFlow + 0.5);
    int flow  = flags & 15;
    vDense    = float((flags & 64) != 0);
    vWave     = 1.0;
    // A liquid's surface ripples: three slow waves over x and z, only ever
    // down from where the mesher put it (so it never rises through a bank),
    // and shaded by their slope -- a face's light is flat, so without that a
    // ripple seen from above would not show. Lava is heavier: slower, lower.
    // A corner against a block stays where it is: the liquid holds to it.
    bool pinned = (flags & 128) != 0;
    if ((flags & 32) != 0) {
        float amp = vDense > 0.5 ? 0.03 : 0.04;
        float t   = uTime * (vDense > 0.5 ? 0.45 : 1.0);
        vec3  a   = vec3(world.x * 0.9 + t * 1.6, world.z * 1.15 - t * 1.25,
                         (world.x + world.z) * 1.9 + t * 2.2);
        float h   = 0.5 * (sin(a.x) + sin(a.y)) + 0.35 * sin(a.z);
        if (!pinned) world.y += amp * (h - 1.35);
        float dx  = 0.45 * cos(a.x) + 0.665 * cos(a.z);
        float dz  = 0.575 * cos(a.y) + 0.665 * cos(a.z);
        vWave     = 1.0 + 0.06 * (dx + dz);
        if (face == 2) vUV += 0.04 * vec2(sin(a.y), sin(a.x));
    }
    // And every vertex of a liquid sways a little sideways, a full column's
    // too: by where it is in the world alone, so the cells it is shared by
    // move it together and no seam opens.
    if ((flags & 16) != 0 && !pinned) {
        float t   = uTime * (vDense > 0.5 ? 0.45 : 1.0);
        float amp = vDense > 0.5 ? 0.025 : 0.035;
        world.x  += amp * sin(world.y * 1.3 + world.z * 0.7 + t * 1.1);
        world.z  += amp * sin(world.y * 1.1 + world.x * 0.8 - t * 1.3);
    }
    if (flow > 0) {
        vec2 d = (flow == 9) ? vec2(0.0, -1.0)
                             : vec2(cos(float(flow - 1) * 0.785398), sin(float(flow - 1) * 0.785398));
        vUV -= d * uTime * ((flow == 9) ? 1.4 : 0.7);
    }
    vWorld = world.xyz;
    vDist  = length((uView * world).xyz);

    for (int k = 0; k < 5; ++k)
        gl_ClipDistance[k] = (k < uClipCount) ? dot(vec4(world.xyz, 1.0), uClipPlanes[k]) : 1.0;

    gl_Position = uProjection * uView * world;
}
)";

// The water in sight, shared by the world and by the sky behind it so the two
// cannot disagree about which part of the view is under water.
//
// Not a surface at one height: the water is the cells of it around the eye, in
// a box the renderer keeps (WorldRenderer::refresh_water), each with its
// surface's four corner heights exactly as the mesher worked them out -- so a
// waterfall is a wall of water, a stream's top slopes, and both are where they
// are drawn. A line of sight is walked through the box cell by cell, and what
// counts is how much of it runs under the surface of each cell of water.
//
// The line starts at the near plane, not at the eye. With the near plane
// half in a waterfall, half the screen is in the water and the other half is
// not, and the eye being wet does not make the dry half wet.
// core.view_cut: what stands between the camera and the player, thinned to a
// screen of pixels (a 4 x 4 ordered dither) -- sparse on the line from the eye
// to the body, whole at the rim of a cone round that line -- so nothing is
// sorted and nothing blends.
// Only above the body's feet plus a node, so the floor it stands on stays.
#define CNP_CUT_GLSL R"(
uniform vec4 uCut;      // xyz the point kept in sight (feet), w the radius; 0 for none
uniform vec3 uCutEye;   // the camera
bool view_cut(vec3 w)
{
    if (uCut.w <= 0.0 || w.y < uCut.y + 1.0) return false;
    vec3  d   = uCut.xyz + vec3(0.0, 1.0, 0.0) - uCutEye;
    float len = length(d);
    d /= len;
    vec3  r     = w - uCutEye;
    float along = dot(r, d);
    if (along <= 0.0 || along > len - 0.6) return false;
    // A cone from the eye, uCut.w wide at the body: a circle round it on the
    // screen, not a tube that would thin whatever passes by the camera.
    float rad = uCut.w * along / len;
    float off = length(r - d * along);
    if (off > rad) return false;
    float keep = mix(0.2, 1.0, smoothstep(rad * 0.55, rad, off));
    const float bayer[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0,
                                      3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
    ivec2 q = ivec2(gl_FragCoord.xy) & 3;
    return (bayer[q.y * 4 + q.x] + 0.5) / 16.0 > keep;
}
)"

#define CNP_WET_GLSL R"(
uniform vec4      uWater;        // xyz the box's lowest corner, w 1 when any of it is water
uniform vec4      uWaterLo;      // the cells of it that hold any water: from xyz,
uniform vec4      uWaterHi;      // to xyz, far side excluded, in the box's own frame
uniform vec4      uWaterColor;   // vec4 because the setter the renderer has uploads four
uniform vec4      uLavaColor;    // a glowing liquid's, lava's: the box's dense cells
uniform sampler2D uWaterCells;   // the box, 64 x 64 x 64 cells, its 64 layers in 8 x 8 tiles
uniform vec4      uWaterFar;     // the map past the box: x z its lowest column, y what its
                                 // heights are moved by, w 1 when any of it is water
uniform sampler2D uWaterTop;     // its columns' highest water surface (WorldRenderer::kWaterFar)

const ivec3 kWaterBox = ivec3(64, 64, 64);
const int   kWaterFar = 256;

// The height of the water's surface over the column `q` is in, from the map;
// `wet` false where it has none, or `q` is off it.
float water_top(vec3 q, out bool wet)
{
    ivec2 c = ivec2(floor(q.xz - uWaterFar.xz));
    wet     = false;
    if (any(lessThan(c, ivec2(0))) || any(greaterThanEqual(c, ivec2(kWaterFar)))) return 0.0;
    vec4 t = floor(texelFetch(uWaterTop, c, 0) * 255.0 + 0.5);
    wet    = t.a > 127.5;
    return (t.r + t.g * 256.0 + t.b * 65536.0) / 256.0 - 32768.0 + uWaterFar.y;
}

// Cell c's surface at its four corners, 0..1, x + 2 z as the mesher has them;
// all four 0 where the cell is not water. `dense` 1 for lava, which the box
// marks in the top bit of the first corner.
vec4 water_corners(ivec3 c, out float dense)
{
    vec4 raw = texelFetch(uWaterCells, ivec2((c.y % 8) * 64 + c.x, (c.y / 8) * 64 + c.z), 0) * 255.0;
    dense    = step(127.5, raw.x);
    raw.x   -= 128.0 * dense;
    return raw / 16.0;
}

// How much of p + d t, t from ta to tb, is under the plane y = k + a x + b z,
// given as (k, a, b). In t, not in nodes.
float water_below(vec3 plane, vec3 p, vec3 d, float ta, float tb)
{
    vec3  qa = p + d * ta, qb = p + d * tb;
    float fa = qa.y - dot(plane, vec3(1.0, qa.x, qa.z));
    float fb = qb.y - dot(plane, vec3(1.0, qb.x, qb.z));
    if (fa >= 0.0 && fb >= 0.0) return 0.0;
    if (fa <  0.0 && fb <  0.0) return tb - ta;
    float tr = ta + (tb - ta) * fa / (fa - fb);
    return fa < 0.0 ? tr - ta : tb - tr;
}

// The same under the surface of one cell of water with corners h, p in the
// cell's own frame. The top is the mesher's two triangles, folded along the
// diagonal whose ends differ least (emit_liquid_cell): along x == z, or along
// x + z == 1. Each triangle's plane is used on its own side of the fold.
float water_in_cell(vec4 h, vec3 p, vec3 d, float ta, float tb)
{
    bool same = abs(h.w - h.x) < abs(h.z - h.y);   // folded along x == z
    vec3 side = same ? vec3(0.0, 1.0, -1.0) : vec3(-1.0, 1.0, 1.0);   // >= 0 on hi's side
    vec3 hi   = same ? vec3(h.x, h.y - h.x, h.w - h.y) : vec3(h.z + h.y - h.w, h.w - h.z, h.w - h.y);
    vec3 lo   = same ? vec3(h.x, h.w - h.z, h.z - h.x) : vec3(h.x, h.y - h.x, h.z - h.x);

    float sa = dot(side, vec3(1.0, p.x + d.x * ta, p.z + d.z * ta));
    float sb = dot(side, vec3(1.0, p.x + d.x * tb, p.z + d.z * tb));
    if (sa * sb >= 0.0) return water_below(sa + sb >= 0.0 ? hi : lo, p, d, ta, tb);
    float tf = ta + (tb - ta) * sa / (sa - sb);   // where the line crosses the fold
    return water_below(sa > 0.0 ? hi : lo, p, d, ta, tf) +
           water_below(sa > 0.0 ? lo : hi, p, d, tf, tb);
}

// How much of the straight line from a to b runs under water, in nodes, and
// (y) how much under lava. Only
// the part of it that crosses the cells holding water is walked. Past the edge
// of the box, the map: the line is under water where it is below the surface
// of the columns it crosses (water_past). Without the map the water
// was taken to go on if the line left the box through a cell of it -- which
// a line looking down at the far sea's bed never does: it leaves the box in
// the air, so the far bed was not shaded at all and the sea was blue only as
// far as the box.
//
// ponytail: one texel fetch per cell crossed inside the span of the water, so
// a line skimming a lake end to end costs up to ~130; skip empty bricks with a
// coarser box if a frame over a big lake measures slow.
// The part of the line past the box, from where it leaves it to b or to the
// map's edge, in sixteen steps: each under the surface of the column its
// middle is over. Walked, and not read at b's column alone: past the chunks
// loaded the sea's bed is not there, and a pixel of it sees the sky through
// the surface -- a point far off the map, which left the far sea as bright
// as the sky behind it.
vec2 water_past(vec3 a, vec3 b, float tbox)
{
    if (uWaterFar.w < 0.5 || tbox >= 1.0) return vec2(0.0);
    vec3  d  = b - a;
    vec2  ds = mix(d.xz, vec2(1e-9), lessThan(abs(d.xz), vec2(1e-9)));
    vec2  m0 = (uWaterFar.xz - a.xz) / ds, m1 = (uWaterFar.xz + float(kWaterFar) - a.xz) / ds;
    vec2  mx = max(m0, m1);
    float t0 = max(tbox, 0.0);
    float t1 = min(1.0, min(mx.x, mx.y));
    if (t1 <= t0) return vec2(0.0);
    float step  = (t1 - t0) / 16.0;
    float under = 0.0;
    for (int i = 0; i < 16; ++i) {
        float ta = t0 + step * float(i);
        bool  wet;
        float top = water_top(a + d * (ta + 0.5 * step), wet);
        if (wet) under += water_below(vec3(top, 0.0, 0.0), a, d, ta, ta + step);
    }
    return vec2(under, 0.0);
}

vec2 water_between(vec3 a, vec3 b)
{
    if (uWater.w < 0.5 && uWaterFar.w < 0.5) return vec2(0.0);
    vec3 p  = a - uWater.xyz;
    vec3 d  = b - a;
    vec3 ds = mix(d, vec3(1e-9), lessThan(abs(d), vec3(1e-9)));
    float len = length(d);

    // Where the line leaves the box itself, for the water past its edge.
    vec3  tb   = max(-p / ds, (vec3(kWaterBox) - p) / ds);
    float tbox = min(tb.x, min(tb.y, tb.z));
    vec2  past = water_past(a, b, tbox);
    if (uWater.w < 0.5) return past * len;

    // The part of the line inside the span of the water.
    vec3  t0 = (uWaterLo.xyz - p) / ds, t1 = (uWaterHi.xyz - p) / ds;
    vec3  tl = min(t0, t1), th = max(t0, t1);
    float t    = max(0.0, max(tl.x, max(tl.y, tl.z)));
    float tend = min(1.0, min(th.x, min(th.y, th.z)));
    if (t >= tend) return past * len;

    ivec3 lo   = ivec3(uWaterLo.xyz), hi = ivec3(uWaterHi.xyz);
    ivec3 cell = clamp(ivec3(floor(p + d * t)), lo, hi - 1);
    ivec3 go   = ivec3(sign(d));
    vec3  adv  = 1.0 / abs(ds);   // t across one cell, per axis
    vec3  next = mix((vec3(cell) + vec3(greaterThan(d, vec3(0.0))) - p) / ds, vec3(2.0),
                     equal(go, ivec3(0)));

    vec2  under = past;
    for (int i = 0; i < 160; ++i) {
        if (any(lessThan(cell, lo)) || any(greaterThanEqual(cell, hi))) break;
        float out_t = min(min(next.x, next.y), min(next.z, tend));
        float dense;
        vec4  h     = water_corners(cell, dense);
        vec2  kind  = vec2(1.0 - dense, dense);
        bool  wet   = h.x > 0.0;
        if (wet) under += kind * water_in_cell(h, p - vec3(cell), d, t, out_t);
        if (out_t >= tend) {
            if (wet && tend >= tbox - 1e-6 && uWaterFar.w < 0.5) under += kind * (1.0 - tend);
            break;
        }
        if ((under.x + 12.0 * under.y) * len > 20.0) break;   // as murky as it gets
        t = out_t;
        if (next.x <= next.y && next.x <= next.z) { cell.x += go.x; next.x += adv.x; }
        else if (next.y <= next.z)                { cell.y += go.y; next.y += adv.y; }
        else                                      { cell.z += go.z; next.z += adv.z; }
    }
    return under * len;
}

// Ten nodes of it take half of what is behind, and never more than three
// quarters: a lake is murky, not a wall. Lava is: under a node of it 30% is
// gone, under eight nearly all.
float water_murk(vec2 under) { return min(0.75, 1.0 - exp(-0.07 * under.x)); }
float lava_murk(vec2 under) { return min(0.97, 1.0 - exp(-0.35 * under.y)); }

// What `rgb` looks like with `under` nodes of water in front of it. Tinted as
// soon as there is water in the way, over a quarter of a node rather than at
// once: the surface itself lies ON the line between wet and dry, and a step
// there speckles it.
vec3 water_shade(vec3 rgb, vec2 under)
{
    vec3 tint = mix(vec3(1.0), vec3(0.80, 0.92, 1.0), min(1.0, under.x * 4.0));
    return mix(mix(rgb * tint, uWaterColor.rgb, water_murk(under)), uLavaColor.rgb, lava_murk(under));
}

// The same over nothing, the sky: the colour and how much it covers.
vec4 water_veil(vec2 under)
{
    float w = water_murk(under), l = lava_murk(under);
    float a = 1.0 - (1.0 - w) * (1.0 - l);
    return vec4((uWaterColor.rgb * w * (1.0 - l) + uLavaColor.rgb * l) / max(a, 1e-4), a);
}

// The camera: xyz the eye; the near plane in the world, >= 0 in front of it;
// and, for the shaders that have a fragment's clip position and not its place
// in the world -- a body, a model, an opening -- the camera's axes, scaled so
// that the point a pixel sees at depth d along the view is
// eye + (X ndc.x + Y ndc.y + Z) d (WaterUniforms::set).
uniform vec4 uWaterEye;
uniform vec4 uWaterNear;
uniform vec4 uWaterRayX;
uniform vec4 uWaterRayY;
uniform vec4 uWaterRayZ;

// How far along the line from the eye to `p` it leaves the near plane, 0..1.
// A plane and not a distance, because a portal's near plane is the far
// opening, at a slant.
float water_lens(vec3 p)
{
    float fe = dot(uWaterNear.xyz, uWaterEye.xyz) + uWaterNear.w;
    float fp = dot(uWaterNear.xyz, p) + uWaterNear.w;
    return fp > fe ? clamp(fe / (fe - fp), 0.0, 1.0) : 0.0;
}
)"

// The mist (core.mist) and the lights that show in it: the lamp's beam
// (core.mist_beam), the glows (core.mist_light) and the round things that stop
// the beam (core.mist_shade). Worked out along each pixel's line by every
// shader that draws the world, as the water is, so a ship, a block and the sky
// behind them are all as deep in it. No pass of its own and no texture.
#define CNP_MIST_GLSL R"(
uniform vec4 uMist;          // its colour, and how thick it is everywhere (per node)
uniform vec4 uMistLow;       // the bank: the height it is under, its thickness, how soft its top, the seconds
uniform vec4 uMistBeam;      // the lamp, and how far its beam goes; w 0 for none
uniform vec4 uMistBeamDir;   // which way, and the cosine of its half angle
uniform vec4 uMistBeamRgb;   // its colour already times its strength; w 1 when any light is on
uniform vec4 uMistShade[8];  // what stops the beam: a ball each, w 0 for none
uniform vec4 uMistGlow[8];   // a light: where, and how far it reaches; w 0 for none
uniform vec4 uMistGlowRgb[8];
uniform vec4 uMistOrigin;    // the pass's render origin, for the billows to stay where they are

float mist_hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float mist_noise(vec2 p)
{
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mist_hash(i), mist_hash(i + vec2(1.0, 0.0)), f.x),
               mix(mist_hash(i + vec2(0.0, 1.0)), mist_hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// How thick the bank is at a height, and all of it from its top up to there:
// even under the top, thinning out above.
float bank_at(float y)  { return uMistLow.y * (y < uMistLow.x ? 1.0 : exp(-(y - uMistLow.x) / uMistLow.z)); }
float bank_sum(float y)
{
    float h = y - uMistLow.x;
    return uMistLow.y * (h < 0.0 ? h : uMistLow.z * (1.0 - exp(-h / uMistLow.z)));
}

// How much of the beam reaches p: inside the cone, softer at its rim, weaker
// with the way, and none behind what stops it.
float mist_beam(vec3 p)
{
    vec3  r = p - uMistBeam.xyz;
    float s = dot(r, uMistBeamDir.xyz);
    if (s <= 0.0 || s >= uMistBeam.w) return 0.0;
    float c    = s / length(r);
    float rim  = 1.0 - uMistBeamDir.w;
    float edge = smoothstep(uMistBeamDir.w, uMistBeamDir.w + rim * 0.45, c);
    if (edge <= 0.0) return 0.0;
    float far  = s / uMistBeam.w;
    float lit  = edge * (1.0 - far * far) / (0.35 + 2.2 * far);
    for (int k = 0; k < 8; ++k) {
        if (uMistShade[k].w <= 0.0) continue;
        vec3  q = uMistShade[k].xyz - uMistBeam.xyz;
        float t = dot(q, r) / dot(r, r);
        if (t <= 0.0 || t >= 1.0) continue;
        lit *= smoothstep(uMistShade[k].w * 0.8, uMistShade[k].w * 1.1, length(q - r * t));
    }
    return lit;
}

// The light the beam and the glows throw on a surface at p that faces n.
vec3 mist_lit(vec3 p, vec3 n)
{
    if (uMistBeamRgb.w < 0.5) return vec3(0.0);
    vec3 sum = vec3(0.0);
    if (uMistBeam.w > 0.0) {
        float b = mist_beam(p);
        if (b > 0.0) sum += uMistBeamRgb.rgb * b * (0.12 + 0.88 * max(dot(n, normalize(uMistBeam.xyz - p)), 0.0));
    }
    for (int k = 0; k < 8; ++k) {
        if (uMistGlow[k].w <= 0.0) continue;
        vec3  to = uMistGlow[k].xyz - p;
        float d  = length(to), u = 1.0 - d / uMistGlow[k].w;
        if (u <= 0.0) continue;
        sum += uMistGlowRgb[k].rgb * u * u * (0.25 + 0.75 * max(dot(n, to / max(d, 1e-3)), 0.0));
    }
    return sum;
}

// The line from a to b through the mist: the light it adds on the way, and in
// w how much of what is at b still shows.
vec4 mist_between(vec3 a, vec3 b)
{
    vec3  d   = b - a;
    float len = max(length(d), 1e-3);
    d /= len;
    float bank  = abs(d.y) > 1e-3 ? max((bank_sum(b.y) - bank_sum(a.y)) / d.y, 0.0) : bank_at(a.y) * len;
    float thick = uMist.w * len + bank;
    float left  = exp(-thick);

    // The bank is not even: slow billows over its top, where the line meets it.
    float heap = 1.0;
    if (bank > 1e-3) {
        float t = abs(d.y) > 1e-3 ? clamp((uMistLow.x - a.y) / d.y, 0.0, len) : len;
        vec2  q = (a + d * t).xz + uMistOrigin.xz;
        float w = uMistLow.w;
        float n = mist_noise(q * 0.035 + vec2(w * 0.05, w * 0.02)) * 0.65
                + mist_noise(q * 0.11 - vec2(w * 0.04, w * 0.07)) * 0.35;
        heap = mix(1.0, 0.55 + 0.95 * n, min(1.0, bank) * exp(-t * 0.004));
    }
    vec3 sum = uMist.rgb * heap * (1.0 - left);
    if (uMistBeamRgb.w < 0.5) return vec4(sum, left);

    float grain = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    if (uMistBeam.w > 0.0) {
        // Where the line is inside the cone: the roots of the cone's own
        // equation, kept to its near half and to the beam's length.
        vec3  o  = a - uMistBeam.xyz, v = uMistBeamDir.xyz;
        float c2 = uMistBeamDir.w * uMistBeamDir.w;
        float dv = dot(d, v), ov = dot(o, v);
        float A  = dv * dv - c2, B = dv * ov - c2 * dot(d, o), C = ov * ov - c2 * dot(o, o);
        float t0 = 0.0, t1 = len, D = B * B - A * C;
        // The slab between the lamp and the beam's end first.
        if (abs(dv) > 1e-4) {
            float p = -ov / dv, q = (uMistBeam.w - ov) / dv;
            t0 = max(t0, min(p, q)), t1 = min(t1, max(p, q));
        } else if (ov < 0.0 || ov > uMistBeam.w) t1 = -1.0;
        if (abs(A) < 1e-5) A = 1e-5;
        if (A < 0.0) {              // across the cone: between the roots
            if (D <= 0.0) t1 = -1.0;
            else {
                float h = sqrt(D), p = (-B + h) / A, q = (-B - h) / A;
                t0 = max(t0, min(p, q)), t1 = min(t1, max(p, q));
            }
        } else if (D > 0.0) {       // along it: before the first or after the last
            float h = sqrt(D), p = (-B - h) / A, q = (-B + h) / A;
            if (dv > 0.0) t0 = max(t0, q); else t1 = min(t1, p);
        }
        if (t1 > t0) {
            float st = (t1 - t0) / 14.0, got = 0.0;
            for (int i = 0; i < 14; ++i) {
                float t = t0 + st * (float(i) + grain);
                got += mist_beam(a + d * t) * exp(-uMist.w * t);
            }
            // Brighter looking up it than down it, as mist is.
            sum += uMistBeamRgb.rgb * got * st * 0.011 * (1.0 + 0.8 * max(-dv, 0.0));
        }
    }
    // A glow's own halo, summed along the line in closed form.
    for (int k = 0; k < 8; ++k) {
        float R = uMistGlow[k].w;
        if (R <= 0.0) continue;
        vec3  o = uMistGlow[k].xyz - a;
        float m = dot(o, d), h = sqrt(max(dot(o, o) - m * m, 0.0) + 1.5);
        float g = (atan((len - m) / h) - atan(-m / h)) / h;
        sum += uMistGlowRgb[k].rgb * g * R * 0.02 * exp(-uMist.w * max(m, 0.0));
    }
    return vec4(sum + (grain - 0.5) / 255.0, left);
}

bool mist_on() { return uMist.w > 0.0 || uMistLow.y > 0.0 || uMistBeamRgb.w > 0.5; }

// `rgb` at b, seen from a. Rolled off near white, so the beam's heart keeps its colour.
vec3 mist_shade(vec3 rgb, vec3 a, vec3 b)
{
    if (!mist_on()) return rgb;
    vec4 m = mist_between(a, b);
    vec3 c = rgb * m.w + m.rgb;
    return mix(c, 1.0 - exp(-c * 1.35), smoothstep(0.55, 1.4, max(c.r, max(c.g, c.b))));
}

// The place of the fragment whose clip position is `clip`.
vec3 clip_place(vec4 clip)
{
    vec2 ndc = clip.xy / clip.w;
    return uWaterEye.xyz + (uWaterRayX.xyz * ndc.x + uWaterRayY.xyz * ndc.y + uWaterRayZ.xyz) * clip.w;
}

// `rgb`, seen through the water and the mist between the near plane and the
// fragment whose clip position is `clip`: the same line, walked the same way,
// as a block's.
vec3 water_fade(vec3 rgb, vec4 clip)
{
    bool wet = uWater.w > 0.5 || uWaterFar.w > 0.5;
    if (!wet && !mist_on()) return rgb;
    vec3 far  = clip_place(clip);
    vec3 lens = mix(uWaterEye.xyz, far, water_lens(far));
    if (wet) rgb = water_shade(rgb, water_between(lens, far));
    return mist_shade(rgb, lens, far);
}
)"

// Both, as every shader takes them.
#define CNP_WATER_GLSL CNP_WET_GLSL CNP_MIST_GLSL
// A model's light from what the sun gives it (ndl, its shadow already in). Out
// in the world the rest is the sky's: more from above, a little to one side.
// It was one number, and in the shade or with the sun on the horizon a model of
// one colour -- a chess piece -- was a silhouette. In the hand or on a panel
// (no sun) ndl is a fixed light that already gives the shape.
#define CNP_MODEL_LIGHT_GLSL R"(
float model_light(vec3 n, float ndl)
{
    float sky = uSunOn > 0.5 ? mix(0.26, 0.66, 0.5 + 0.5 * dot(n, normalize(vec3(0.4, 0.9, 0.25)))) : 0.45;
    return sky + (1.0 - sky) * ndl;
}
)"

#define CNP_SUN_GLSL R"(
// How much of the sun reaches this point, 0..1. Pushed out along the normal by
// a texel and a half before looking it up, so a face does not shadow itself;
// four filtered taps for a soft edge; and fading to lit towards the map's
// rim, so the edge of the shadowed world is not a line on the ground.
float sun_shadow(vec3 p, vec3 n)
{
    if (uShadowOn < 0.5) return 1.0;
    vec4 c = uShadowVP * vec4(p + n * (1.5 * uShadowTexel), 1.0);
    vec3 s = c.xyz / c.w * 0.5 + 0.5;
    if (s.z > 1.0) return 1.0;
    vec2 rim = abs(s.xy - 0.5) * 2.0;
    float fade = smoothstep(0.85, 1.0, max(rim.x, rim.y));
    if (fade >= 1.0) return 1.0;
    float t = 1.0 / float(textureSize(uShadow, 0).x);
    float lit = 0.0;
    lit += texture(uShadow, vec3(s.xy + vec2(-0.5, -0.5) * t, s.z));
    lit += texture(uShadow, vec3(s.xy + vec2( 0.5, -0.5) * t, s.z));
    lit += texture(uShadow, vec3(s.xy + vec2(-0.5,  0.5) * t, s.z));
    lit += texture(uShadow, vec3(s.xy + vec2( 0.5,  0.5) * t, s.z));
    return mix(lit * 0.25, 1.0, fade);
}
)"

inline constexpr const char *kWorldFS = R"(#version 330 core
in vec2  vUV;
in float vClassic;
in float vSky;
in vec3 vLamp;
in float vAo;
flat in float vTex;
flat in int   vFace;
flat in vec3  vNormal;
flat in float vFoliage;
in vec3  vWorld;
in float vWave;
in float vDist;
flat in float vDense;

uniform sampler2D uTexture;
uniform vec4      uFoliage;      // core.foliage: the season's colour, and how much of it
uniform vec4      uUpColour[8];  // core.node_up_face: the colours
uniform vec3      uUpPlus;       // and how much each face is up for whoever looks: +X +Y +Z,
uniform vec3      uUpMinus;      // -X -Y -Z (more than one while the view swings over)
uniform float     uNightSight;   // core.night_sight: nothing darker than this
uniform vec3      uWorldGlow;    // core.world_glow: this world's own least light, a colour
uniform float     uGamma;        // the player's gamma (Options): 1 as lit, more lifts the dark
uniform float     uAtlasTiles;   // tiles per row in the fallback atlas

// The sun or the moon (core/world/daylight.h SkyLight), and its shadow map.
uniform vec3            uSunDir;
uniform vec3            uSunColor;
uniform vec3            uAmbient;
uniform mat4            uShadowVP;
uniform sampler2DShadow uShadow;
uniform float           uShadowOn;
uniform float           uShadowTexel;   // one texel of the map, in nodes
uniform float           uClassic;
// Light carried in hands (WorldRenderer::set_hand_light): a box of cells,
// 48 a side, each with the brightness of the hands' light there in R and 255
// in G where light passes, its 48 layers in 8 x 6 tiles. uHandBox.xyz is its
// lowest corner, w 1 when anything is lit.
uniform vec4      uHandBox;
// core.light_beam: a torch's cone, round the render origin as vWorld is. Its
// start and its reach (0 for none); its way and the cosine at its edge.
uniform vec4      uBeamAt;
uniform vec4      uBeamDir;
uniform vec3      uBeamRgb;
float beam_light(vec3 p, vec3 n)
{
    vec3  v = p - uBeamAt.xyz;
    float d = max(length(v), 1e-3);
    float c = dot(v, uBeamDir.xyz) / d;
    float inside = smoothstep(uBeamDir.w, mix(uBeamDir.w, 1.0, 0.45), c);
    float faces  = 0.45 + 0.55 * max(dot(n, -v / d), 0.0);
    return inside * faces * sqrt(clamp(1.0 - d / uBeamAt.w, 0.0, 1.0));
}
uniform sampler2D uHandCells;

out vec4 fragColor;
)" CNP_WATER_GLSL CNP_CUT_GLSL R"(
// How much of the sky's own light each face gets: the top sees all of it,
// the bottom what the ground throws back.
const float kFaceAmbient[6] = float[6](0.80, 0.80, 1.00, 0.55, 0.68, 0.68);

// The darkest anything gets: mesher.h kLightFloor.
const float kLightFloor = 0.02;

// Fire is not white.
const vec3 kLampTint = vec3(1.0, 0.9, 0.76);

vec2 hand_cell(ivec3 c)
{
    if (any(lessThan(c, ivec3(0))) || any(greaterThanEqual(c, ivec3(48)))) return vec2(0.0);
    return texelFetch(uHandCells, ivec2((c.y % 8) * 48 + c.x, (c.y / 8) * 48 + c.z), 0).rg;
}

// The hands' light at p, smoothed between the cells round it as the mesher
// smooths a lamp's -- over the cells light passes through only, so a wall
// does not darken the corner of the floor before it.
float hand_light(vec3 p)
{
    vec3  q = p - uHandBox.xyz - 0.5;
    ivec3 i = ivec3(floor(q));
    vec3  f = q - floor(q);
    float sum = 0.0, weight = 0.0;
    for (int k = 0; k < 8; ++k) {
        ivec3 o = ivec3(k & 1, (k >> 1) & 1, (k >> 2) & 1);
        vec3  t = mix(1.0 - f, f, vec3(o));
        vec2  v = hand_cell(i + o);
        float w = t.x * t.y * t.z * v.g;
        sum    += w * v.r;
        weight += w;
    }
    return weight > 1e-4 ? sum / weight : 0.0;
}

)" CNP_SUN_GLSL R"(
void main()
{
    if (view_cut(vWorld)) discard;
    // Greedy meshing hands over UVs that run 0..w and 0..h, so the tile has to
    // repeat across the quad rather than stretch. fract() does the wrap; with
    // the texture array of M1 this becomes a layer index and the wrap is free.
    vec2 tile = fract(vUV);

    float layer = floor(vTex + 0.5);
    float col   = mod(layer, uAtlasTiles);
    float row   = floor(layer / uAtlasTiles);

    // Inset by half a texel so the wrap never samples the neighbouring tile.
    vec2 uv = (vec2(col, row) + clamp(tile, 0.002, 0.998)) / uAtlasTiles;

    vec4 texel = texture(uTexture, uv);
    if (vFoliage > 0.5) {
        float lum  = dot(texel.rgb, vec3(0.3, 0.55, 0.15));
        vec4  tint = uFoliage;
        if (vFoliage > 1.5) {
            tint    = uUpColour[clamp(int(vFoliage + 0.5) - 2, 0, 7)];
            tint.a *= clamp(dot(max(vNormal, 0.0), uUpPlus) + dot(max(-vNormal, 0.0), uUpMinus), 0.0, 1.0);
        }
        texel.rgb = mix(texel.rgb, min(lum * tint.rgb, vec3(1.0)), tint.a);
    }

    // The sky's light: what this point sees of the sky, lit by the sky itself
    // and by the sun where the sun reaches. Block light does not dim at night;
    // taking the brighter rather than the sum keeps a torch from blowing out a
    // surface the sun already lights.
    vec3  n   = vNormal;
    float ndl = max(dot(n, uSunDir), 0.0);
    float sun = (ndl > 0.0 && vSky > 0.0) ? sun_shadow(vWorld, n) : 0.0;
    vec3  sky = vSky * (uAmbient * kFaceAmbient[vFace] + uSunColor * (ndl * sun));
    // A lamp with no colour of its own is warm; one with a colour is that colour.
    float tinted = max(vLamp.r, max(vLamp.g, vLamp.b)) - min(vLamp.r, min(vLamp.g, vLamp.b));
    vec3  warm   = mix(kLampTint, vec3(1.0), smoothstep(0.0, 0.15, tinted));
    vec3  lamp   = vLamp * warm;
    // The hands' light, read in the cell before the face as a lamp's is.
    float hand = uHandBox.w > 0.5 ? hand_light(vWorld + n * 0.5) : 0.0;
    lamp       = max(lamp, kLampTint * hand);
    vec3  beam = uBeamAt.w > 0.0 ? uBeamRgb * beam_light(vWorld, n) : vec3(0.0);
    lamp       = max(lamp, beam);
    vec3  lit    = max(max(sky, lamp), max(vec3(uNightSight * 0.55), uWorldGlow));
    // The gamma bends the light and not the colour: the dark lifted, the
    // lit nearly as it was, a texture's own colours its own.
    lit          = pow(min(lit, vec3(1.0)), vec3(1.0 / uGamma));
    vec3  rgb = texel.rgb * vAo * (kLightFloor + (1.0 - kLightFloor) * lit);
    if (uClassic > 0.5) {
        vec3 c = max(vec3(max(max(vClassic, uNightSight * 0.55), hand * 0.85)), max(uWorldGlow, beam));
        rgb    = texel.rgb * pow(min(c, vec3(1.0)), vec3(1.0 / uGamma));
    }
    rgb += texel.rgb * vAo * mist_lit(vWorld, n);
    rgb *= vWave;

    if (uWater.w > 0.5 || uWaterFar.w > 0.5) {
        // Where this pixel's line leaves the near plane.
        vec3 lens = mix(uWaterEye.xyz, vWorld, water_lens(vWorld));
        rgb       = water_shade(rgb, water_between(lens, vWorld));
    }
    if (mist_on()) rgb = mist_shade(rgb, mix(uWaterEye.xyz, vWorld, water_lens(vWorld)), vWorld);
    // Lava lets a little through near the eye, where the box beneath gives
    // its depth (lava_murk); farther, past that box, it closes.
    float alpha = vDense > 0.5 ? mix(texel.a, 1.0, smoothstep(8.0, 24.0, vDist)) : texel.a;
    fragColor = vec4(rgb, alpha);
}
)";

// The sky seen through the water: what the clear colour shows where no block
// is, fogged by the same rule as the blocks. Without it a tree on the shore,
// seen from under the lake, is murky against a sky that is not.
//
// One triangle over the whole screen at the far plane, where the depth test
// lets it through only on pixels still at the depth they were cleared to, and
// blended over the clear rather than handed the sky's colour -- so it does not
// tint the way a block is, only fades. The ends of each pixel's line are read
// back through the camera: on the near plane and on the far one, both of which
// are flat, so interpolating them across the screen is exact.
inline constexpr const char *kWaterSkyVS = R"(#version 330 core
layout(location = 0) in vec3 aPos;   // already in clip space

uniform mat4 uProjection;
uniform mat4 uView;

// Undivided: the line's ends are linear in the screen position only before the
// divide, and a portal's oblique projection gives each corner its own w -- so
// interpolated after it, the ends left the pixel's line and the clouds smeared.
out vec4 vNearH;
out vec4 vFarH;
// The near end again, from the eye: turned by the view and not moved. The
// clouds take the ray's way from this. Taken from vNearH it is the difference
// of two numbers of thousands that a near plane a few hundredths away leaves
// to the last bits, and a few thousand nodes out the sky fell into squares
// each with its own ray (2026-12-07, after a /tp).
out vec4 vNearD;
out float gl_ClipDistance[5];

void main()
{
    // Written, and kept: a portal pass enables five clip distances, and one a
    // shader leaves unwritten is undefined -- Mesa dropped the whole triangle,
    // and with it the clouds seen through a portal.
    for (int k = 0; k < 5; ++k) gl_ClipDistance[k] = 1.0;
    // One inverse at a time, applied in turn: the projection's alone is the same
    // every frame. inverse(P * V) rounds differently as the eye moves, and with
    // a small body's near plane the far end's w is two numbers of 300 that
    // nearly cancel: the clouds shook by most of a node (at 1/16).
    mat4 back_p = inverse(uProjection), back_v = inverse(uView);
    vec4 near_v = back_p * vec4(aPos.xy, -1.0, 1.0);
    vNearH = back_v * near_v;
    vNearD = vec4(mat3(back_v) * near_v.xyz, near_v.w);
    vFarH  = back_v * (back_p * vec4(aPos.xy,  1.0, 1.0));
    gl_Position = vec4(aPos.xy, 1.0, 1.0);   // on the far plane: LEQUAL passes the cleared
}
)";

inline constexpr const char *kWaterSkyFS = R"(#version 330 core
in vec4 vNearH;
in vec4 vFarH;

out vec4 fragColor;
)" CNP_WATER_GLSL R"(
void main()
{
    vec3 vNear = vNearH.xyz / vNearH.w, vFar = vFarH.xyz / vFarH.w;
    vec2 under = water_between(vNear, vFar);
    // Mist over the sky: six hundred nodes of it, past which there is only mist.
    if (mist_on() && under.x + under.y < 0.01) {
        vec3 way  = vFar - vNear;
        vec4 m    = mist_between(vNear, vNear + way * min(1.0, 600.0 / length(way)));
        float a   = max(1.0 - m.w, 0.02);
        fragColor = vec4(m.rgb / a, a);
        return;
    }
    // The sky seen down through the sea past the chunks loaded: under that
    // water is a bed the world has not sent, and it is drawn as a bed would be
    // -- a sandy one, dimmed with the day as the water is -- and not as the
    // sky, brighter than any bed, behind a veil that never quite covers it.
    // Not looking up: from under the water the sky is the sky.
    float day  = uWaterColor.b / 0.45;
    vec4  bed  = vec4(water_shade(vec3(0.62, 0.60, 0.50) * day, under), 1.0);
    float deep = smoothstep(1.0, 4.0, under.x) * step(0.5, under.x - under.y) * step(vFar.y, vNear.y);
    fragColor  = mix(water_veil(under), bed, deep);
}
)";

// The cut's cap (core.view_cut): a block thinned away leaves a hole where its
// hidden faces were never meshed -- under a wall's top, round a hedge -- and
// the clear colour showed through, sky blue in a dungeon. On kWaterSkyVS's
// triangle, on the far plane, so only where nothing was drawn: dark inside the
// cut's cone and below the horizon, the cut face of a wall.
inline constexpr const char *kCutCapFS = R"(#version 330 core
in vec4 vNearH;
in vec4 vFarH;

uniform vec4 uCut;
uniform vec3 uCutEye;

out vec4 fragColor;

void main()
{
    vec3 ray = normalize(vFarH.xyz / vFarH.w - vNearH.xyz / vNearH.w);
    if (uCut.w <= 0.0 || ray.y >= 0.0) discard;
    vec3  d   = uCut.xyz + vec3(0.0, 1.0, 0.0) - uCutEye;
    float len = length(d);
    float c   = dot(ray, d / len);
    if (c <= 0.0 || sqrt(max(0.0, 1.0 - c * c)) / c > uCut.w / len) discard;
    fragColor = vec4(0.07, 0.06, 0.06, 1.0);
}
)";

// A sky with the worlds come loose in it (core.sky_cosmos), over the pixels
// nothing covered, with kWaterSkyVS's triangle: nebulae and stars; other skies
// seen through round holes in this one; and a planet cut in two, its halves
// drawn apart, its layers showing. Everything turns slowly, and a wave goes
// out over all of it from the planet, now and then. Three reads of the clouds'
// noise a call, no loop longer than the five holes.
inline constexpr const char *kCosmosFS = R"(#version 330 core
in vec4 vNearH;
in vec4 vFarH;
in vec4 vNearD;

uniform vec4      uCosmos;   // the planet's way, and how much of all this there is, 0..1
uniform float     uTime;     // seconds
uniform sampler2D uNoise;    // cloud_noise.h's

out vec4 fragColor;

float hash(vec3 p)
{
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.x + p.y) * p.z);
}
// Clouded, 0..1, by a way or a point: the noise from three sides.
float mist(vec3 p)
{
    vec3 w = p * p;
    w *= w;
    w /= w.x + w.y + w.z;
    float n = textureLod(uNoise, p.yz, 0.0).r * w.x + textureLod(uNoise, p.zx, 0.0).r * w.y + textureLod(uNoise, p.xy, 0.0).r * w.z;
    return smoothstep(0.2, 0.8, n);
}
// Stars on the six faces of a cube round the eye, one at most to a cell.
float stars(vec3 d, float cells, float share)
{
    vec3 a = abs(d);
    vec3 q = a.x > a.y && a.x > a.z ? vec3(d.yz / a.x, d.x > 0.0 ? 1.0 : 2.0)
           : a.y > a.z              ? vec3(d.zx / a.y, d.y > 0.0 ? 3.0 : 4.0)
                                    : vec3(d.xy / a.z, d.z > 0.0 ? 5.0 : 6.0);
    vec2  g = q.xy * cells;
    vec3  c = vec3(floor(g), q.z);
    float h = hash(c);
    if (h > share) return 0.0;
    vec2  at = vec2(hash(c + 17.0), hash(c + 41.0)) * 0.6 + 0.2;
    vec2  o  = fract(g) - at;
    float big = 0.25 + 0.75 * pow(hash(c + 7.0), 6.0);
    return big * exp(-dot(o, o) * 260.0 / big) * (0.75 + 0.25 * sin(uTime * (1.0 + 3.0 * h / share) + h * 900.0));
}
vec3 turn(vec3 d, vec3 k, float a)
{
    return d * cos(a) + cross(k, d) * sin(a) + k * dot(k, d) * (1.0 - cos(a));
}

// One universe: its deep, its two mists, its stars.
vec3 universe(vec3 d, vec3 deep, vec3 one, vec3 two, float size)
{
    float a = mist(d * size + 0.03 * vec3(mist(d * size * 2.3)));
    float b = mist(d * size * 1.7 + 0.37);
    float lane = mist(d * size * 3.1 + 0.71);              // dark dust across them
    vec3  rgb = deep + one * a * a * (0.35 + 0.65 * lane) + two * b * b * b * lane;
    return rgb + vec3(1.0, 0.97, 0.92) * stars(d, 46.0, 0.35);
}

// The cut planet: rgb, and how solid.
vec4 planet(vec3 d, vec3 way)
{
    const float R = 3.6, FAR = 10.0;
    vec3  P = way * FAR;
    vec3  side = normalize(cross(way, vec3(0.0, 1.0, 0.01)));
    vec3  over = cross(side, way);
    vec3  n = normalize(over * 0.86 + side * 0.34 - way * 0.52);      // the cut's, the lower face turned to the eye
    vec3  L = normalize(side * -0.75 + over * 0.45 - way * 0.55);
    float breath = 0.75 + 0.1 * sin(uTime * 0.23);
    vec4  got = vec4(0.0);
    float best = 1e9;
    for (int k = 0; k < 2; ++k) {
        float s = k == 0 ? 1.0 : -1.0;
        vec3  c = P + n * s * breath + (k == 0 ? side * 0.35 : vec3(0.0));
        // The round of this half.
        float b = dot(d, c), h = b * b - dot(c, c) + R * R;
        if (h > 0.0) {
            float t = b - sqrt(h);
            vec3  l = (d * t - c) / R;
            if (t > 0.0 && t < best && dot(l, n) * s > 0.0) {
                best = t;
                vec3  m    = turn(l, n, uTime * 0.012 * s);
                float land = mist(m * 0.13 + 0.2), fine = mist(m * 0.47);
                vec3  sea  = vec3(0.04, 0.13, 0.27) * (0.7 + 0.6 * fine);
                vec3  soil = mix(vec3(0.16, 0.24, 0.12), vec3(0.42, 0.31, 0.20), fine);
                vec3  rgb  = mix(sea, soil, smoothstep(0.46, 0.56, land));
                float cloud = smoothstep(0.55, 0.9, mist(turn(m, n, uTime * 0.02) * 0.29 + 0.6));
                rgb = mix(rgb, vec3(0.8, 0.84, 0.9), cloud * 0.75);
                float sun = dot(l, L), edge = 1.0 - max(dot(l, -d), 0.0);
                rgb *= 0.07 + 1.25 * smoothstep(-0.12, 0.8, sun);
                rgb += vec3(0.25, 0.5, 1.0) * edge * edge * edge * (0.25 + 0.9 * max(sun + 0.2, 0.0));
                // Broken near the cut, and burning there.
                float rim = dot(l, n) * s;
                rgb = mix(rgb, vec3(1.0, 0.42, 0.12), smoothstep(0.07, 0.0, rim + 0.05 * (fine - 0.5)));
                got = vec4(rgb, 1.0);
            }
        }
        // The cut itself: crust, mantle, core.
        float dn = dot(d, n);
        if (abs(dn) > 1e-4) {
            float t = dot(c, n) / dn;
            vec3  l = (d * t - c) / R;
            float r = length(l);
            if (t > 0.0 && t < best && r < 1.0) {
                best = t;
                vec3  m   = turn(l, n, uTime * 0.012 * s);
                float w   = mist(m * 0.4 + 0.1), v = mist(m * 1.1 + 0.05 * uTime * 0.1);
                float q   = r + (w - 0.5) * 0.05;
                float hot = 0.85 + 0.15 * sin(uTime * 0.9 + r * 14.0);
                vec3  rgb = vec3(1.0, 0.95, 0.75) * 1.5 * hot;                                      // the core
                rgb = mix(rgb, vec3(1.0, 0.66, 0.20) * hot, smoothstep(0.17, 0.25, q));
                rgb = mix(rgb, vec3(0.88, 0.28, 0.07) * (0.55 + 0.7 * v), smoothstep(0.40, 0.46, q));
                rgb = mix(rgb, vec3(0.42, 0.09, 0.06) * (0.6 + 0.8 * v), smoothstep(0.64, 0.70, q));
                rgb = mix(rgb, vec3(0.20, 0.13, 0.10) * (0.6 + 0.8 * w), smoothstep(0.86, 0.89, q));
                rgb = mix(rgb, vec3(0.36, 0.30, 0.24), smoothstep(0.965, 0.98, q));
                got = vec4(rgb, 1.0);
            }
        }
    }
    // What is between the halves: light, and dust in it.
    vec3  near = d * dot(d, P) - P;
    float off  = dot(near, n), r = length(near - n * off) / R;
    float beam = exp(-off * off * 2.2) * smoothstep(1.25, 0.1, r);
    float halo = exp(-max(length(near) - R, 0.0) * 1.1) * (1.0 - got.a);
    vec3  air  = vec3(1.0, 0.55, 0.22) * beam * (0.25 + 0.5 * mist(d * 1.9 + 0.01 * uTime)) + vec3(0.18, 0.34, 0.75) * halo * 0.35;
    air += vec3(1.0, 0.8, 0.5) * beam * stars(d, 120.0, 0.5) * 2.0;
    return vec4(got.rgb + air, got.a);
}

void main()
{
    vec3 d = normalize(vNearD.xyz / vNearD.w);   // not from the ends: see kWaterSkyVS
    vec3 way = normalize(uCosmos.xyz);
    // The wave: a ring going out from the planet that bends what it passes.
    float from = acos(clamp(dot(d, way), -1.0, 1.0));
    float ring = from - fract(uTime * 0.085) * 4.2;
    float wave = exp(-ring * ring * 90.0);
    d = normalize(d + (way - d * dot(d, way)) * wave * 0.09);

    vec3 s   = turn(d, normalize(vec3(0.3, 1.0, 0.2)), uTime * 0.008);
    vec3 rgb = universe(s, vec3(0.010, 0.008, 0.030), vec3(0.24, 0.08, 0.42), vec3(0.10, 0.34, 0.62), 0.11);
    rgb += vec3(0.8, 0.85, 1.0) * stars(s, 110.0, 0.4) * 0.7;

    // Other skies, through holes: a red one, a green one, a golden one, one
    // where it is day, one nearly white.
    for (int k = 0; k < 5; ++k) {
        vec3  c = k == 0 ? vec3(-0.75, 0.42, 0.50) : k == 1 ? vec3(0.86, 0.22, -0.28) : k == 2 ? vec3(0.10, 0.86, -0.42)
                : k == 3 ? vec3(-0.52, -0.38, -0.74) : vec3(0.55, -0.55, 0.60);
        float size = k == 0 ? 0.30 : k == 1 ? 0.24 : k == 2 ? 0.34 : k == 3 ? 0.27 : 0.21;
        c = turn(normalize(c), vec3(0.0, 1.0, 0.0), 0.02 * sin(uTime * 0.11 + float(k) * 2.0));
        float a = acos(clamp(dot(d, c), -1.0, 1.0));
        float wob = size * (1.0 + 0.06 * (mist(d * 0.9 + 0.02 * uTime) - 0.5));
        if (a > wob * 1.5) continue;
        float q = a / wob;
        // Its own sky, bent as by a lens and turning another way.
        vec3 in_d = turn(normalize(d - c * (0.75 - 0.5 * q * q)), c, uTime * 0.03 * (k % 2 == 0 ? 1.0 : -1.0));
        vec3 seen, edge;
        if (k == 0)      { seen = universe(in_d, vec3(0.10, 0.012, 0.005), vec3(0.75, 0.16, 0.04), vec3(0.95, 0.55, 0.12), 0.17); edge = vec3(1.0, 0.38, 0.14); }
        else if (k == 1) { seen = universe(in_d, vec3(0.0, 0.045, 0.04), vec3(0.04, 0.45, 0.34), vec3(0.35, 0.85, 0.45), 0.15);    edge = vec3(0.25, 1.0, 0.70); }
        else if (k == 2) { seen = universe(in_d, vec3(0.07, 0.045, 0.012), vec3(0.62, 0.42, 0.12), vec3(0.95, 0.75, 0.45), 0.13);  edge = vec3(1.0, 0.82, 0.40); }
        else if (k == 3) { seen = mix(vec3(0.30, 0.56, 0.92), vec3(0.96, 0.97, 1.0), smoothstep(0.45, 0.85, mist(in_d * 0.2 + 0.004 * uTime))); edge = vec3(0.75, 0.90, 1.0); }
        else             { seen = universe(in_d, vec3(0.10, 0.09, 0.14), vec3(0.62, 0.55, 0.78), vec3(0.95, 0.80, 0.95), 0.19);    edge = vec3(0.95, 0.75, 1.0); }
        // In front of the hole, a spiral or not: two of them have a galaxy near.
        if (k == 1 || k == 4) {
            vec3  u = normalize(cross(c, vec3(0.0, 1.0, 0.0))), v = cross(c, u);
            vec2  g = vec2(dot(d, u), dot(d, v) * 2.1) / wob;
            float gr = length(g), arm = 0.5 + 0.5 * cos(2.0 * atan(g.y, g.x) - 7.0 * log(gr + 0.05) - uTime * 0.25);
            seen += edge * (exp(-gr * 9.0) * 1.6 + arm * exp(-gr * 3.2) * 0.8);
        }
        rgb = mix(rgb, seen, smoothstep(1.0, 0.94, q));
        rgb += edge * (exp(-abs(q - 0.985) * 42.0) * 1.1 + exp(-max(q - 1.0, 0.0) * 9.0) * step(1.0, q) * 0.28);
    }

    vec4 p = planet(d, way);
    rgb = rgb * (1.0 - p.a) + p.rgb;
    rgb += vec3(0.55, 0.35, 1.0) * wave * 0.30;
    fragColor = vec4(rgb, uCosmos.w);
}
)";

// The clouds: a layer of cumulus between kBase and kTop, drawn with kWaterSkyVS's
// triangle (its vNear/vFar are the two ends of each pixel's line) and marched
// through in a few steps. Each column of the layer holds cloud from the flat
// bottom up to a height the noise gives it, which is what makes a flat belly
// and a rounded top. The depth written is the first point of cloud, so a hill
// in front hides it and, from above, it hides the ground below -- and the water
// drawn after it, which is why it is written at all.
inline constexpr const char *kCloudFS = R"(#version 330 core
in vec4 vNearH;
in vec4 vFarH;
in vec4 vNearD;

uniform mat4  uProjection;
uniform mat4  uView;
uniform float uCloudDrift;   // how far the wind has carried them, in nodes
uniform float uDaylight;
uniform vec4  uSkyColor;
uniform vec3  uSunDir;     // the sun's, or by night the moon's
uniform float uSunShown;   // 0 under a fixed sky
uniform float uMoon;       // 1 when uSunDir is the moon's
uniform vec4  uStorm;      // core.world_storm: its colour, w 1 when there is one, 0.75 with no whirls
uniform vec4  uFunnel[4];  // core.storm_funnel: x, ground y, z, and w 1 when there is one
uniform float uRange;      // how far the world is drawn: a funnel past it would stand over nothing
uniform float uOvercast;   // core.overcast: 0..1, the layer thicker and grey
uniform float uEclipse;    // core.sky_eclipse: 0..1, the sun's disc black in a pale ring
uniform int   uPart;       // 1 the layer, 2 the funnels, 3 both: each pass its own depth;
                           // 4 more: a sea of cloud (core.cloud_sea), drawn without the sun
uniform vec2  uLayer;      // the layer's bottom and top: 96..112, or the sea's
uniform vec3  uOrigin;     // the pass's render origin (gfx.h), x and z wrapped by kCloudPeriod
uniform vec2  uDrift;      // the wind's carry for the pattern, wrapped by kCloudPeriod
uniform sampler2D uNoise;  // the pattern, worked out once (cloud_noise.h), kNoiseSpan nodes a side
uniform int   uSteps;      // samples through the layer: 16, or fewer on a weak PC (set_cloud_steps)

out vec4 fragColor;
)" CNP_WATER_GLSL R"(
float kBase = 96.0;   // uLayer's, set first thing in main()
float kTop  = 112.0;
const float kFar  = 420.0;   // gone into the haze by here

float hash(ivec2 p)
{
    uint h = uint(p.x) * 1664525u ^ uint(p.y) * 1013904223u;
    h ^= h >> 16; h *= 0x7feb352du; h ^= h >> 15; h *= 0x846ca68bu; h ^= h >> 16;
    return float(h) * (1.0 / 4294967295.0);
}

// The sky repeats every kCloudPeriod nodes (world_render.cpp), so it is worked
// in small numbers: far out a float steps by 8 nodes, and the clouds were
// squares (2026-12-07, at z -87654322). A multiple of the noise's 1280 and of
// a whirl's 220.
ivec2 wrap(ivec2 i, int n) { return ((i % n) + n) % n; }

// Under a storm, whirls: some cells of a 220-node grid hold one, its middle
// somewhere in the cell. Inside its reach the layer is turned whole about the
// middle, round and round with the wind's clock, and wound into two arms --
// blended into the layer outside, so the turning never winds it into mush.
// Some whirls are about to make a twister: a dark wall in the middle and,
// under it, a funnel that comes down towards the ground and draws back up.
const float kCell = 220.0;
const float kTip  = 44.0;    // the lowest a funnel's point comes down to
const int   kWhirls = 256;   // kCloudPeriod / kCell

bool whirl_at(ivec2 c, out vec2 mid, out float reach, out float way)
{
    mid = vec2(0.0); reach = 1.0; way = 1.0;
    ivec2 w = wrap(c, kWhirls);
    if (hash(w + ivec2(91, 7)) < 0.45) return false;
    mid   = (vec2(c) + vec2(hash(w), hash(w + ivec2(13, 57)))) * kCell;
    reach = 70.0 + 60.0 * hash(w + ivec2(5, 31));
    way   = hash(w + ivec2(77, 3)) < 0.5 ? -1.0 : 1.0;
    return true;
}

bool twister(ivec2 c) { return hash(wrap(c, kWhirls) + ivec2(41, 29)) < 0.4; }

// Four octaves of noise, read and not worked out: at every one of the 16 steps
// that was 16 integer hashes, 256 a pixel, the dearest thing in the frame on an
// old GPU (2026-12-26). The repeat is three times as far as the haze lets see.
const float kNoiseSpan = 1280.0;
float fbm(vec2 xz) { return textureLod(uNoise, (xz + uDrift) / kNoiseSpan, 0.0).r; }

// How tall the cloud standing on this column is, 0..1 of the layer.
float column(vec2 xz)
{
    float s = fbm(xz);
    if (uStorm.w > 0.9) {
        ivec2 cell = ivec2(floor(xz / kCell));
        for (int i = -1; i <= 1; ++i) {
            for (int j = -1; j <= 1; ++j) {
                ivec2 c = cell + ivec2(i, j);
                vec2  mid; float reach, way;
                if (!whirl_at(c, mid, reach, way)) continue;
                vec2  off  = xz - mid;
                float fall = exp(-dot(off, off) / (reach * reach));
                if (fall < 0.02) continue;
                // A turn about every half minute, the middle wound further.
                float turn = way * (uCloudDrift * 0.18 + 2.5 * fall);
                float sn = sin(turn), cs = cos(turn);
                float si = fbm(mid + vec2(cs * off.x - sn * off.y, sn * off.x + cs * off.y));
                float r    = length(off);
                float ang  = atan(off.y, off.x + 1e-4);
                float arms = 0.5 + 0.5 * cos(2.0 * (ang + turn) + way * 3.0 * log(r / reach + 0.05));
                si = si * (0.5 + 0.7 * arms) + 0.1 * fall;
                if (twister(c)) si += 0.3 * fall * fall;               // the wall a funnel hangs from
                else            si *= smoothstep(0.03, 0.14, r / reach);   // a clear eye
                s = mix(s, si, smoothstep(0.03, 0.4, fall));
            }
        }
    }
    // A sea of cloud (uPart 4) is nearly whole: a gap here and there, not a
    // sky's scattered cumulus that a look down goes straight through.
    if ((uPart & 4) != 0) return smoothstep(0.18, 0.42, s);
    return smoothstep(0.44 - 0.3 * uOvercast, 0.72 - 0.2 * uOvercast, s);
}

// A world's own twister, funnel k (uFunnel): from the clouds' belly down to
// the ground under it, narrow at the foot, its streaks turning fast, and a
// skirt of dust whirled up round the foot. How thick at p, 0..1.
float real_funnel(vec3 p, int k)
{
    vec4  f   = uFunnel[k];
    float tip = f.y;
    if (p.y < tip - 0.5) return 0.0;
    float u = clamp((p.y - tip) / (kBase - tip), 0.0, 1.0);
    // The top lags the foot, so it leans and sways.
    vec2  axis = f.xz + u * u * 4.0 * vec2(sin(uCloudDrift * 0.2 + float(k) * 1.7),
                                             cos(uCloudDrift * 0.17 + float(k) * 2.3));
    vec2  off = p.xz - axis;
    float r   = length(off);
    float ang = atan(off.y, off.x + 1e-4);
    float R   = 1.6 + 26.0 * pow(u, 2.2);
    float streak = 0.55 + 0.45 * sin(4.0 * ang + uCloudDrift * 3.0 - p.y * 0.35);
    float body   = smoothstep(R, R * 0.4, r) * streak;
    float h    = p.y - tip;
    float dR   = 6.0 + 2.0 * sin(ang * 3.0 + uCloudDrift * 4.0);
    float dust = smoothstep(dR, dR * 0.3, r) * smoothstep(7.0, 0.0, h)
               * (0.5 + 0.5 * sin(5.0 * ang - uCloudDrift * 5.0 + h));
    return max(body, dust * 0.8);
}

const int kReal = -999999;   // a candidate's cell .y for a world's own twister, .x its k

// Under the layer, a twister's funnel (cell c): how thick at p, 0..1.
float funnel(vec3 p, ivec2 c)
{
    if (c.y == kReal) return real_funnel(p, c.x);
    vec2  mid; float reach, way;
    whirl_at(c, mid, reach, way);
    // Coming down and drawing back up, every minute and a half or so.
    float tip = mix(kTip, kBase - 14.0,
                    0.5 + 0.5 * sin(uCloudDrift * 0.06 + 6.28 * hash(wrap(c, kWhirls) + ivec2(17, 61))));
    if (p.y < tip) return 0.0;
    float u = (p.y - tip) / (kBase - tip);
    // Its axis swaying, the more the lower down.
    vec2  axis = mid + (1.0 - u) * 7.0 * vec2(sin(uCloudDrift * 0.15 + p.y * 0.08),
                                               cos(uCloudDrift * 0.12 + p.y * 0.07));
    vec2  off = p.xz - axis;
    float r   = length(off);
    float R   = 1.5 + 26.0 * u * u;
    if (r > R) return 0.0;
    float ang    = atan(off.y, off.x + 1e-4);
    float streak = 0.65 + 0.35 * sin(5.0 * ang + way * uCloudDrift * 2.0 - p.y * 0.4);
    return smoothstep(R, R * 0.45, r) * smoothstep(tip, tip + 5.0, p.y) * streak;
}

const float kFunnelR = 36.0;   // no funnel reaches further than this from its middle

// The sun or the moon behind this pixel, if either is: a disc with a soft
// edge, and round the sun a glow.
vec4 disc;

// Where no cloud is: the disc at the far plane, or nothing.
void sky_only()
{
    if (disc.a <= 0.0) discard;
    fragColor    = disc;
    gl_FragDepth = 0.99999;
}

// Where the line from o along d, 0..1 of it, is between heights y0 and y1.
vec2 slab(vec3 o, vec3 d, float y0, float y1)
{
    float ta = (y0 - o.y) / d.y;
    float tb = (y1 - o.y) / d.y;
    if (ta > tb) { float x = ta; ta = tb; tb = x; }
    return vec2(max(ta, 0.0), min(tb, 1.0));
}

float keep;   // light that gets through
vec3  eyeG;   // the eye, for the haze a funnel goes into
float hit;    // where the first cloud was met, -1 none
vec3  rgb;

// Through t.x..t.y of the line in n steps: the layer, or below it twister tw's funnel.
void march(vec3 o, vec3 d, vec2 t, int n, bool below, ivec2 tw)
{
    float len    = length(d);
    float dt     = (t.y - t.x) / float(n);
    // Steps that do not band: each pixel's start moved along by interleaved
    // gradient noise, whose neighbours differ evenly -- a hash per pixel
    // left the edges of the clouds in loose dots.
    float jitter = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
    for (int i = 0; i < n; ++i) {
        float at = t.x + (float(i) + jitter) * dt;
        vec3  p  = o + d * at;
        float dens, lit;
        if (below) {
            // Gone into the haze where the ground and what stands on it are
            // no longer drawn: past there nothing would hide it.
            dens = funnel(p, tw) * (1.0 - smoothstep(0.75 * uRange, uRange, length(p.xz - eyeG.xz)));
            lit  = 0.15;
        } else {
            float h = (p.y - kBase) / (kTop - kBase);
            float c = column(p.xz);
            // Continuous in c, down to nothing: a step here put lone pixels of
            // cloud through an opening that the same view without it had as sky.
            dens = smoothstep(h - 0.16, h + 0.16, c) * smoothstep(0.0, 0.1, c);
            // Tops in the sun, bellies grey: how high in its own column the point is.
            lit  = clamp(0.35 + 0.65 * h / max(c, 0.05), 0.0, 1.0);
        }
        if (dens <= 0.0) continue;
        if (hit < 0.0) hit = at;
        float a = 1.0 - exp(-dens * dt * len * 1.2);
        vec3 low = vec3(0.58, 0.61, 0.68), top = vec3(1.0);
        if (uStorm.w > 0.5) {   // dark bellies of its colour, tops lit like embers
            low = uStorm.rgb * 0.35;
            top = min(uStorm.rgb * 1.25 + vec3(0.25, 0.12, 0.05), vec3(1.0));
        }
        low = mix(low, vec3(0.30, 0.32, 0.35), uOvercast);
        top = mix(top, vec3(0.58, 0.60, 0.63), uOvercast);
        rgb  += keep * a * mix(low, top, lit);
        keep *= 1.0 - a;
        if (keep < 0.03) return;
    }
}

// The candidates main() gathers: cell (or kReal and k), and the stretch of
// the line within kFunnelR of its middle, nearest first.
ivec2 tw[3];
vec2  twt[3];
int   ntw;
vec3  vNearG, dG;

void add_near(ivec2 c, vec2 mid, vec2 band, float dd)
{
    if (dd < 1e-6) return;
    vec2  o  = vNearG.xz - mid;
    float bq = dot(o, dG.xz) / dd;
    float cq = (dot(o, o) - kFunnelR * kFunnelR) / dd;
    float q  = bq * bq - cq;
    if (q <= 0.0) return;
    vec2 t = vec2(max(-bq - sqrt(q), band.x), min(-bq + sqrt(q), band.y));
    if (t.y <= t.x) return;
    int i = ntw < 3 ? ntw : 3;
    while (i > 0 && twt[i - 1].x > t.x) {
        if (i < 3) { tw[i] = tw[i - 1]; twt[i] = twt[i - 1]; }
        --i;
    }
    if (i < 3) { tw[i] = c; twt[i] = t; ntw = min(ntw + 1, 3); }
}

void main()
{
    // Along the eye's line and out to the haze, not to vFar: through a portal
    // the projection's near plane is oblique, which tilts its far plane down
    // onto the opening, and a line ended there never reached the layer.
    vec3 eye   = inverse(uView)[3].xyz + uOrigin;
    vec3 dir   = vNearD.xyz / vNearD.w;
    vec3 vNear = eye + dir;

    kBase = uLayer.x;
    kTop  = uLayer.y;
    disc = vec4(0.0);
    if (uSunShown > 0.5 && (uPart & 1) != 0 && (uPart & 4) == 0) {
        float c    = dot(normalize(dir), uSunDir);
        float edge = uMoon > 0.5 ? 0.99965 : 0.9992;
        float body = smoothstep(edge - 0.00004, edge + 0.00004, c);
        float glow = uMoon > 0.5 ? 0.12 * pow(max(c, 0.0), 2000.0) : 0.5 * pow(max(c, 0.0), 300.0);
        vec3  col  = uMoon > 0.5 ? vec3(0.86, 0.89, 1.0) : vec3(1.0, 0.96, 0.84);
        if (uMoon < 0.5 && uEclipse > 0.0) {
            // The moon over it: the body dark, the glow drawn in to a ring
            // round its edge, pale and a little wider than the sun.
            float ring = exp(-pow((c - (edge - 0.0003)) / 0.00022, 2.0)) * 0.9;
            vec3  dark = vec3(0.02, 0.02, 0.03);
            float b2   = body * uEclipse;
            float g2   = mix(glow, ring + 0.25 * glow, uEclipse);
            float lit  = body * (1.0 - uEclipse);
            col  = (dark * b2 + col * (lit + g2)) / max(b2 + lit + g2, 1e-4);
            disc = vec4(col, clamp(b2 + lit + g2, 0.0, 1.0));
        } else {
            disc = vec4(col, clamp(body + glow, 0.0, 1.0));
        }
    }

    vec3 d = dir * (kFar / max(length(dir.xz), 0.05 * length(dir)));
    if (abs(d.y) < 1e-5) { sky_only(); return; }
    keep = 1.0;
    hit  = -1.0;
    vNearG = vNear;
    dG     = d;
    eyeG   = eye;
    rgb  = vec3(0.0);
    vec2 lay  = slab(vNear, d, kBase, kTop);
    // The twisters the line passes near under the layer, and where: found once
    // here so the steps go only where a funnel can be. Three at most, nearest
    // first: the storm's own, and the world's (uFunnel), down to the ground.
    float low = kTip;
    bool  any = false;
    for (int k = 0; k < 4; ++k)
        if (uFunnel[k].w > 0.5) { low = min(low, uFunnel[k].y - 1.0); any = true; }
    vec2 band = uStorm.w > 0.9 || any ? slab(vNear, d, low, kBase) : vec2(1.0, 0.0);
    ntw = 0;
    if (band.y > band.x) {
        float dd = dot(d.xz, d.xz);
        if (uStorm.w > 0.9) {
            vec2  a = vNear.xz + d.xz * band.x, b = vNear.xz + d.xz * band.y;
            ivec2 lo = ivec2(floor((min(a, b) - kFunnelR) / kCell));
            ivec2 hi = ivec2(floor((max(a, b) + kFunnelR) / kCell));
            for (int i = lo.x; i <= hi.x && i <= lo.x + 4; ++i) {
                for (int j = lo.y; j <= hi.y && j <= lo.y + 4; ++j) {
                    ivec2 c = ivec2(i, j);
                    vec2  mid; float reach, way;
                    if (!whirl_at(c, mid, reach, way) || !twister(c)) continue;
                    add_near(c, mid, band, dd);
                }
            }
        }
        for (int k = 0; k < 4; ++k)
            if (uFunnel[k].w > 0.5) add_near(ivec2(k, kReal), uFunnel[k].xz, band, dd);
    }
    // Front to back: from under the layer the funnels come first.
    bool under = vNear.y < kBase;
    // One fragment has one depth, the first cloud's: drawn in one pass, a
    // funnel in front of a hill let the layer behind the hill through with it.
    if ((uPart & 2) == 0) ntw = 0;
    if ((uPart & 1) == 0) lay = vec2(1.0, 0.0);
    for (int k = 0; under && k < ntw && keep >= 0.03; ++k) march(vNear, d, twt[k], 20, true, tw[k]);
    if (lay.y > lay.x && keep >= 0.03) march(vNear, d, lay, uSteps, false, ivec2(0));
    for (int k = 0; !under && k < ntw && keep >= 0.03; ++k) march(vNear, d, twt[k], 20, true, tw[k]);
    if (hit < 0.0) { sky_only(); return; }

    float alpha = 1.0 - keep;
    rgb /= alpha;

    // From the eye and not from vNear: through a portal the near plane is
    // the opening's, and the haze would change as you step through.
    vec3  at   = vNear + d * hit;
    float dist = length(at.xz - eye.xz);
    float haze = smoothstep(80.0, kFar, dist);
    rgb   = rgb * (0.12 + 0.88 * uDaylight);
    rgb   = mix(rgb, uSkyColor.rgb, 0.08 + 0.7 * haze);   // the sky's hour tints them
    alpha *= 1.0 - smoothstep(kFar * 0.7, kFar, dist);
    if (alpha < 0.02) { sky_only(); return; }   // no depth for what cannot be seen
    rgb = water_shade(rgb, water_between(vNear - uOrigin, at - uOrigin));
    rgb = mist_shade(rgb, vNear - uOrigin, at - uOrigin);

    vec4 clip    = uProjection * uView * vec4(at - uOrigin, 1.0);
    gl_FragDepth = min(clip.z / clip.w * 0.5 + 0.5, 0.99999);
    // A thin cloud in front of the sun lets it through.
    float a2     = alpha + disc.a * (1.0 - alpha);
    fragColor    = vec4((rgb * alpha + disc.rgb * disc.a * (1.0 - alpha)) / a2, a2);
}
)";

// The portal opening. Its fragments sample the render target at their own
// screen position rather than through interpolated UVs, so the image inside the
// hole lines up with the world around it to the pixel no matter how the quad is
// angled. That exactness is what the continuity gate measures.
inline constexpr const char *kPortalVS = R"(#version 330 core
layout(location = 0) in vec3 aPos;

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;
uniform vec4 uClipPlanes[5];
uniform int  uClipCount;

out float gl_ClipDistance[5];
out vec4  vClip;    // for the water in front of it
out vec3  vWorld;   // for the closed membrane's pattern

void main()
{
    vec4 world = uModel * vec4(aPos, 1.0);
    for (int k = 0; k < 5; ++k)
        gl_ClipDistance[k] = (k < uClipCount) ? dot(vec4(world.xyz, 1.0), uClipPlanes[k]) : 1.0;
    gl_Position = uProjection * uView * world;
    vClip       = gl_Position;
    vWorld      = world.xyz;
}
)";

inline constexpr const char *kPortalFS = R"(#version 330 core
in vec4 vClip;
in vec3 vWorld;

uniform sampler2D uPortalTex;
uniform vec2      uScreenSize;

// Which half of the hole's side wall this fragment is on. In FRONT of the
// portal plane it is wall, and its material is the wall's: sampling the render
// target there is what filled the bottom of a floor-level opening with clear
// colour, because those fragments project outside the destination's own
// opening, where the target has been clipped and holds nothing. Behind the
// portal plane there is no wall to draw -- that half of the node is already the
// other place -- so it samples like the back face and the hole reads as a hole
// rather than as a pipe.
uniform int  uTunnel;
uniform vec4 uTunnelColor;

// uTunnel 2: an opening that leads nowhere yet, plugged with a membrane in its
// colour, swirling, so it reads as a portal waiting for its other end rather
// than as a hole. Centre, right and up of the opening, and its half size.
uniform vec4 uClosedColor;
uniform vec4 uCentre;
uniform vec4 uRight;
uniform vec4 uUp;
uniform vec2 uHalf;
uniform float uTime;
// 0 closed; rising to 1 as the opening's other end arrives, a hole widening
// from the middle with a bright edge, the image showing through it.
uniform float uOpen;

out vec4 fragColor;
)" CNP_WATER_GLSL R"(
vec3 closed_membrane()
{
    vec3  d = vWorld - uCentre.xyz;
    vec2  p = vec2(dot(d, uRight.xyz) / uHalf.x, dot(d, uUp.xyz) / uHalf.y);
    float r = length(p);
    float a = atan(p.y, p.x);
    vec3  c = uClosedColor.rgb;

    float swirl  = 0.5 + 0.5 * sin(a * 3.0 + r * 9.0 - uTime * 2.5);
    float ripple = 0.5 + 0.5 * sin(r * 16.0 - uTime * 4.0);
    vec3  col    = mix(c * 0.2, c, mix(swirl, ripple, 0.35));
    col *= 0.85 + 0.15 * sin(uTime * 3.0);

    // A bright rim round the oval, and the corners outside it dark.
    float rim = smoothstep(0.78, 0.96, r) * (1.0 - smoothstep(0.96, 1.02, r));
    col = mix(col, mix(c, vec3(1.0), 0.55), rim);
    col = mix(col, c * 0.1, smoothstep(1.0, 1.06, r));

    // 1.5 reaches past the corners, so at 1 nothing of it is left.
    float hole = uOpen * 1.5;
    if (r < hole) discard;
    float edge = (1.0 - smoothstep(0.0, 0.15, r - hole)) * step(0.001, uOpen);
    return mix(col, mix(c, vec3(1.0), 0.7), edge);
}

void main()
{
    if (uTunnel == 2) {
        fragColor = vec4(water_fade(closed_membrane(), vClip), 1.0);
        return;
    }
    if (uTunnel != 0) {
        fragColor = vec4(water_fade(uTunnelColor.rgb, vClip), uTunnelColor.a);
        return;
    }
    // Normalising by the screen, not by the render target, is deliberate: the
    // target may be rendered at reduced resolution (DESIGN.md 2.5 scales it
    // with recursion depth) and this still samples the right texel.
    vec2 uv   = gl_FragCoord.xy / uScreenSize;
    fragColor = vec4(water_fade(texture(uPortalTex, uv).rgb, vClip), 1.0);
}
)";

// Flat colour. Used for the selection outline, which is drawn as the BACK
// faces of a slightly inflated cube: the front faces are culled, so what
// survives is a thin shell peeking out around the block underneath. Cheaper
// than line geometry and it needs no line-width support, which core profile
// does not really have.
inline constexpr const char *kSolidVS = R"(#version 330 core
layout(location = 0) in vec3 aPos;

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;

void main()
{
    gl_Position = uProjection * uView * uModel * vec4(aPos, 1.0);
}
)";

inline constexpr const char *kSolidFS = R"(#version 330 core
uniform vec4 uColor;
out vec4 fragColor;
void main() { fragColor = uColor; }
)";

// A filled, shaded, clippable box: a body.
//
// The selection outline uses kSolid above and has no business growing clip
// planes it never needs. This one exists because a body halfway through a
// portal has to be CUT, and a cut is only visible on something filled -- a
// wireframe sliced in half still reads as a wireframe.
//
// The shade comes in per vertex rather than from a normal and a light, because
// the only thing it has to do is tell one face from another so the shape reads
// as a solid rather than as a silhouette.
inline constexpr const char *kBodyVS = R"(#version 330 core
layout(location = 0) in vec3  aPos;
layout(location = 1) in float aShade;

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;
uniform vec4 uClipPlanes[5];
uniform int  uClipCount;

out float vShade;
out vec4  vClip;   // for the water in front of it
out float gl_ClipDistance[5];

void main()
{
    vec4 world = uModel * vec4(aPos, 1.0);
    for (int k = 0; k < 5; ++k)
        gl_ClipDistance[k] = (k < uClipCount) ? dot(vec4(world.xyz, 1.0), uClipPlanes[k]) : 1.0;
    vShade      = aShade;
    gl_Position = uProjection * uView * world;
    vClip       = gl_Position;
}
)";

inline constexpr const char *kBodyFS = R"(#version 330 core
in float vShade;
in vec4  vClip;
uniform vec4 uColor;
out vec4 fragColor;
)" CNP_WATER_GLSL R"(
void main() { fragColor = vec4(water_fade(uColor.rgb * vShade, vClip), uColor.a); }
)";


// The sun's shadow map: the world's own vertex, seen from the sun, depth only.
// The atlas is read for its alpha alone, so leaves cast the shadow of leaves
// and not of a cube.
inline constexpr const char *kShadowVS = R"(#version 330 core
layout(location = 0) in vec3  aPos;
layout(location = 1) in float aFaceAo;
layout(location = 2) in vec2  aUV;
layout(location = 4) in float aTex;

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;

out vec2 vUV;
flat out float vTex;

void main()
{
    vUV  = aUV;
    vTex = aTex + 256.0 * float(int(aFaceAo + 0.5) >> 5);
    gl_Position = uProjection * uView * uModel * vec4(aPos, 1.0);
}
)";

inline constexpr const char *kShadowFS = R"(#version 330 core
in vec2 vUV;
flat in float vTex;

uniform sampler2D uTexture;
uniform float     uAtlasTiles;

void main()
{
    float layer = floor(vTex + 0.5);
    vec2  uv    = (vec2(mod(layer, uAtlasTiles), floor(layer / uAtlasTiles)) +
                   clamp(fract(vUV), 0.002, 0.998)) / uAtlasTiles;
    if (texture(uTexture, uv).a < 0.5) discard;
}
)";

// ------------------------------------------------------------------ a character
//
// Bone matrices arrive as THREE vec4 per joint, not as a mat4. GL 3.3 core
// guarantees 1024 uniform components in a vertex shader; 82 joints -- the
// larger of the two models this was written against -- want 1312 as mat4 and
// 984 this way. A bone matrix is affine and its projection row is a row of
// nothing. See core/media/gltf.h, kMaxJoints.
//
// Joint indices arrive as an UNSIGNED_SHORT that was NOT normalised, so the
// fetch hands them over as floats holding integer values -- the same trick the
// world vertex uses, and for the same reason: no glVertexAttribIPointer, which
// rlgl does not expose.
inline constexpr const char *kModelVS = R"(#version 330 core
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
layout(location = 2) in vec2 aUV;
layout(location = 3) in vec4 aJoints;    // integer values, as floats
layout(location = 4) in vec4 aWeights;

// ONE matrix and not three, and it is the difference between this linking and
// not on a conforming GL 3.3 driver. The floor is 1024 vertex uniform
// components: three mat4 cost 48 and leave room for 81 joints, one costs 16 and
// leaves room for 84. The multiply belongs on the CPU either way -- it is once
// per draw against once per vertex.
uniform mat4 uMVP;
uniform vec4 uBones[252];                // 84 joints x 3 rows, 1008 components

out vec2 vUV;
out vec3 vNormal;
out vec4 vClip;   // for the water in front of it
out vec3 vObj;    // where on the model, for a dissolve's pattern

void main()
{
    vec4 p = vec4(aPos, 1.0);
    vec3 skinned = vec3(0.0);
    vec3 normal  = vec3(0.0);

    for (int i = 0; i < 4; ++i) {
        float w = aWeights[i];
        if (w <= 0.0) continue;
        int b = int(aJoints[i] + 0.5) * 3;
        vec4 r0 = uBones[b + 0];
        vec4 r1 = uBones[b + 1];
        vec4 r2 = uBones[b + 2];
        skinned += w * vec3(dot(r0, p), dot(r1, p), dot(r2, p));
        normal  += w * vec3(dot(r0.xyz, aNormal), dot(r1.xyz, aNormal), dot(r2.xyz, aNormal));
    }

    vUV     = aUV;
    vNormal = normal;
    vObj    = aPos;
    gl_Position = uMVP * vec4(skinned, 1.0);
    vClip       = gl_Position;
}
)";

// The world's sun on a model's lit side, shadowed by the same map as the blocks
// (ModelRenderer::sun). Off the world -- in the hand, on a panel -- one fixed
// light, so a thing reads as a solid with a front and a side. Everything the sun
// needs is here and not in the vertex shader, whose uniforms the bones have
// used up: the point comes back from the clip position, the normal turned by
// the place the bones know nothing of.
inline constexpr const char *kModelFS = R"(#version 330 core
in vec2 vUV;
in vec3 vNormal;
in vec4 vClip;
in vec3 vObj;

uniform sampler2D uTexture;
uniform vec4 uColour;
uniform float uGlow;   // 1 for a material that gives its own light
uniform float uLight;  // how bright the cell it stands in is; 1 for a body
uniform vec3 uLampTint;  // the colour of the lamps on it, white for none
uniform float uMetal;    // 1 for polished metal: what it reflects, in its colour
uniform float uAlpha;  // 1 but for something fading out: a creature that died
// 0, or how much of the model is gone (core.render.model's dissolve): eaten in
// patches of a noise fixed on the model, every edge burning electric blue.
uniform float uDissolve;
uniform float uDissolveRed;   // 1 for a monster killed: the same, with edges of red fire
uniform float           uSunOn;
uniform vec3            uSunDir;
uniform mat4            uPlace;         // the model matrix, for the normal
uniform mat4            uInvViewProj;
uniform mat4            uShadowVP;
uniform sampler2DShadow uShadow;
uniform float           uShadowOn;
uniform float           uShadowTexel;
// core.render.slice: a plane round the view's origin, as uInvViewProj gives
// points back; what is on its negative side is in the other world, not here.
uniform vec4 uSlice;
uniform float uSliceOn;
uniform vec3 uSliceRgb;   // the breach's light along the cut
uniform float uSliceGlow; // 1 for a breach's, 0 for a portal's: its halves meet

out vec4 fragColour;
)" CNP_WATER_GLSL CNP_SUN_GLSL CNP_MODEL_LIGHT_GLSL R"(
// What polished metal turned as n shows to an eye looking along `ray`, in place
// of its light: a room of its own and not the world round it -- bright just over
// the horizon, dimmer overhead, a dark line under it, two soft windows -- which is what
// makes a curve read as metal. The colour goes to white at a grazing angle.
vec3 metal_shine(vec3 rgb, vec3 n, vec3 ray, float lit, float sun)
{
    if (dot(n, ray) > 0.0) n = -n;
    vec3  r     = reflect(ray, n);
    float above = mix(0.95, 0.42, smoothstep(0.05, 0.9, r.y));
    float below = mix(0.24, 0.66, smoothstep(0.0, 0.8, -r.y));
    float room  = mix(below, above, smoothstep(-0.06, 0.10, r.y));
    room += 0.9 * smoothstep(0.86, 0.95, dot(r, normalize(vec3(0.4, 0.75, 0.5))));
    room += 0.5 * smoothstep(0.88, 0.96, dot(r, normalize(vec3(-0.7, 0.5, -0.45))));
    float edge  = pow(1.0 - max(dot(n, -ray), 0.0), 5.0);
    vec3  shine = mix(rgb, vec3(1.0), 0.6 * edge) * room * (0.35 + 0.75 * lit);
    return shine + vec3(1.0, 0.96, 0.88) * sun * pow(max(dot(r, uSunDir), 0.0), 80.0);
}
float dissolve_hash(vec3 p)
{
    return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}
// Value noise, two octaves: patches of about a sixth of a node with grain in them.
float dissolve_noise(vec3 p)
{
    float sum = 0.0, amp = 0.65;
    for (int o = 0; o < 2; ++o) {
        vec3 i = floor(p), f = fract(p);
        f = f * f * (3.0 - 2.0 * f);
        float a = mix(mix(dissolve_hash(i), dissolve_hash(i + vec3(1, 0, 0)), f.x),
                      mix(dissolve_hash(i + vec3(0, 1, 0)), dissolve_hash(i + vec3(1, 1, 0)), f.x), f.y);
        float b = mix(mix(dissolve_hash(i + vec3(0, 0, 1)), dissolve_hash(i + vec3(1, 0, 1)), f.x),
                      mix(dissolve_hash(i + vec3(0, 1, 1)), dissolve_hash(i + vec3(1, 1, 1)), f.x), f.y);
        sum += amp * mix(a, b, f.z);
        p *= 2.7;
        amp = 0.35;
    }
    return sum;
}
void main()
{
    float sliced = 0.0;
    if (uSliceOn > 0.5) {
        vec4 w = uInvViewProj * vClip;
        float d = dot(uSlice.xyz, w.xyz / w.w) + uSlice.w;
        if (d < 0.0) discard;
        sliced = (1.0 - smoothstep(0.0, 0.18, d)) * uSliceGlow;
    }
    float burn = 0.0;
    if (uDissolve > 0.0) {
        float n = dissolve_noise(vObj * 6.0);
        if (n < uDissolve * 1.08) discard;
        burn = 1.0 - smoothstep(0.0, 0.09, n - uDissolve * 1.08);
    }
    vec3 n = normalize(vNormal);
    float ndl;
    if (uSunOn > 0.5) {
        n = normalize(mat3(uPlace) * n);
        ndl = max(dot(n, uSunDir), 0.0);
        if (ndl > 0.0) {
            vec4 w = uInvViewProj * vClip;
            ndl *= sun_shadow(w.xyz / w.w, n);
        }
    } else {
        ndl = max(dot(n, normalize(vec3(0.4, 0.9, 0.25))), 0.0);
    }
    float lit = model_light(n, ndl);
    lit = mix(lit * uLight, 1.0, uGlow);
    // The texture's alpha cuts (a leaf, a rail); the material's sees through
    // (a vehicle's window, drawn after the rest of the model).
    vec4 tex = texture(uTexture, vUV);
    if (tex.a < 0.5) discard;
    vec3 rgb = tex.rgb * uColour.rgb * lit * mix(uLampTint, vec3(1.0), uGlow);
    if (uMetal > 0.5) {
        vec2 at = vClip.xy / vClip.w;
        vec4 a = uInvViewProj * vec4(at, -1.0, 1.0), b = uInvViewProj * vec4(at, 1.0, 1.0);
        rgb = metal_shine(tex.rgb * uColour.rgb, normalize(mat3(uPlace) * normalize(vNormal)),
                          normalize(b.xyz / b.w - a.xyz / a.w), lit, uSunOn * ndl) * uLampTint;
    }
    // What is left goes blue as it goes, and the edge is white-hot.
    vec3 tint = mix(vec3(0.55, 0.8, 1.3), vec3(1.4, 0.3, 0.25), uDissolveRed);
    vec3 edge = mix(vec3(0.6, 0.85, 1.0), vec3(1.0, 0.16, 0.08), uDissolveRed);
    rgb = mix(rgb, rgb * tint, clamp(uDissolve * 1.6, 0.0, 1.0));
    rgb += tex.rgb * uColour.rgb * mist_lit(clip_place(vClip), normalize(mat3(uPlace) * normalize(vNormal))) * (1.0 - uGlow);
    rgb = mix(rgb, edge * 2.2, burn);
    rgb = mix(rgb, uSliceRgb * 1.6, sliced);
    fragColour = vec4(water_fade(rgb, vClip), uAlpha * uColour.a);
}
)";

// A model that brings its own light (SkinnedModel::baked): a room lit by a path
// tracer before the game was, its colours here and its light in a second picture.
// Still, and with no bones.
inline constexpr const char *kBakedVS = R"(#version 330 core
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
layout(location = 2) in vec2 aUV;
layout(location = 5) in vec2 aUV2;
uniform mat4 uMVP;
uniform mat4 uHere;          // where it stands, round the view's origin
uniform vec4 uClipPlanes[5];
uniform int  uClipCount;
out vec2 vUV;
out vec2 vUV2;
out vec3 vNormal;
out vec3 vObj;
out float gl_ClipDistance[5];
void main()
{
    vUV         = aUV;
    vUV2        = aUV2;
    vNormal     = aNormal;
    vObj        = aPos;
    gl_Position = uMVP * vec4(aPos, 1.0);
    // In a mirror's or an opening's picture: the wall it is in stands between the eye and it.
    vec4 at = uHere * vec4(aPos, 1.0);
    for (int k = 0; k < 5; ++k)
        gl_ClipDistance[k] = (k < uClipCount) ? dot(vec4(at.xyz, 1.0), uClipPlanes[k]) : 1.0;
}
)";

// Colour times light, plus what a surface of that roughness reflects of the
// room, through the curve a camera would have put it through. Light, and the
// room's panorama, are written as the logarithm of what they are: ten and a half
// stops in eight bits, 2^-7 to 2^3.5, a step of which is one of the screen's.
inline constexpr const char *kBakedFS = R"(#version 330 core
in vec2 vUV;
in vec2 vUV2;
in vec3 vNormal;
in vec3 vObj;

uniform sampler2D uTexture;
uniform sampler2D uLightA, uLightB;   // the two states'
uniform sampler2D uRoomA, uRoomB;
uniform sampler2D uGrain;
uniform vec4  uColour;
uniform vec4  uSurface;    // roughness, metal, whether there is a room, whether a grain picture (way of the face, roughness and metal)
uniform vec3  uRoomMin, uRoomMax, uRoomEye;
uniform vec3  uEye;        // in the model's own space, as everything here
uniform float uMix;        // from the first state to the second
uniform float uLight;
uniform float uAlpha;

out vec4 fragColour;

vec3 stops(vec3 x) { return exp2(x * 10.5 - 7.0); }

// AgX (Troy Sobotka), as the polynomial of Benjamin Wrensch, brought by the shift,
// the power and the saturation to what Blender calls "Medium High Contrast" (0.014 away
// on the average of its colours); what comes out is what the screen takes.
vec3 camera(vec3 c)
{
    c = mat3(0.842479062253094, 0.0423282422610123, 0.0423756549057051,
             0.0784335999999992, 0.878468636469772, 0.0784336,
             0.0792237451477643, 0.0791661274605434, 0.879142973793104) * c;
    c = clamp((log2(max(c, vec3(1e-6))) + 14.0755) / 16.5, 0.0, 1.0);
    vec3 x2 = c * c, x4 = x2 * x2;
    c = 15.5 * x4 * x2 - 40.14 * x4 * c + 31.96 * x4 - 6.868 * x2 * c + 0.4298 * x2 + 0.1191 * c - 0.00232;
    c = pow(max(c, vec3(0.0)), vec3(2.139));
    c = mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, 0.918);
    return clamp(mat3(1.19687900512017, -0.0528968517574562, -0.0529716355144438,
                      -0.0980208811401368, 1.15190312990417, -0.0980434501171241,
                      -0.0990297440797205, -0.0989611768448433, 1.15107367264116) * c, 0.0, 1.0);
}

// What is seen from here along r: the ray goes on to the wall of the room's box,
// and the panorama is looked at from its own eye towards that point.
vec3 room(vec3 r, float rough)
{
    vec3 inv = 1.0 / (r + vec3(equal(r, vec3(0.0))) * 1e-6);
    vec3 far = max((uRoomMin - vObj) * inv, (uRoomMax - vObj) * inv);
    vec3 d   = vObj + r * max(min(min(far.x, far.y), far.z), 0.0) - uRoomEye;
    d        = normalize(d);
    vec2 at  = vec2(0.5 + atan(d.x, -d.z) / 6.2831853, acos(clamp(d.y, -1.0, 1.0)) / 3.1415927);
    float lod = rough * 6.5;
    vec3 a = stops(textureLod(uRoomA, at, lod).rgb);
    return uMix <= 0.0 ? a : mix(a, stops(textureLod(uRoomB, at, lod).rgb), uMix);
}

void main()
{
    vec4 tex = texture(uTexture, vUV);
    if (tex.a < 0.5) discard;
    vec3 base  = pow(tex.rgb, vec3(2.2)) * uColour.rgb;
    vec3 light = stops(texture(uLightA, vUV2).rgb);
    if (uMix > 0.0) light = mix(light, stops(texture(uLightB, vUV2).rgb), uMix);

    vec3 v = normalize(uEye - vObj);
    vec3 n = normalize(vNormal);
    if (dot(n, v) < 0.0) n = -n;
    float rough = uSurface.x, metal = uSurface.y;
    if (uSurface.w > 0.5) {
        // The normal map's axes, out of how place and picture change across the screen.
        vec3 px = dFdx(vObj), py = dFdy(vObj);
        vec2 tx = dFdx(vUV), ty = dFdy(vUV);
        vec3 a = cross(py, n), b = cross(n, px);
        vec3 t = a * tx.x + b * ty.x, s = a * tx.y + b * ty.y;
        float k = max(dot(t, t), dot(s, s));
        vec3  g = texture(uGrain, vUV).xyz;
        vec2  w = g.xy * 2.0 - 1.0;
        if (k > 0.0)
            n = normalize(mat3(t * inversesqrt(k), -s * inversesqrt(k), n) *
                          vec3(w, sqrt(max(1.0 - dot(w, w), 0.0))));
        // The third says how rough it is there, and in its upper half that it is metal.
        metal = step(0.5, g.z);
        rough = clamp((g.z - 0.5 * metal) * 2.0 / (metal > 0.5 ? 1.0 : 0.98), 0.0, 1.0);
    }
    vec3  rgb = base * light * (1.0 - metal);
    vec3  shine = vec3(0.0);
    if (uSurface.z > 0.5) {
        float nv = clamp(dot(n, v), 0.0, 1.0);
        vec3  f0 = mix(vec3(0.04), base, metal);
        vec3  f  = f0 + (max(vec3(1.0 - rough), f0) - f0) * pow(1.0 - nv, 5.0);
        // The panorama knows nothing of what stands in the way: under a table
        // there is no window to reflect, and there is little light either.
        float open = smoothstep(0.0, 0.35, dot(light, vec3(0.2126, 0.7152, 0.0722)));
        shine = room(reflect(-v, n), rough) * f * (1.0 - 0.55 * rough) * mix(0.25, 1.0, open);
    }
    float alpha = uColour.a;
    if (alpha < 1.0) {   // glass: what it reflects, over what is behind it
        vec3 c = camera(shine * uLight);
        alpha  = clamp(max(alpha, max(c.r, max(c.g, c.b))), 0.0, 1.0);
        fragColour = vec4(c / max(alpha, 1e-3), alpha * uAlpha);
        return;
    }
    vec3 c = camera((rgb + shine) * uLight);
    // Half a step of the screen, scattered: a ceiling's slow shade without its edges.
    c += (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
    fragColour = vec4(c, uAlpha);
}
)";

// Many cells wearing the same still model (ModelRenderer::draw_cells): one call
// for up to kModelInstances of them, each cell's place and light read by
// gl_InstanceID from uInst. No bones -- only a model with no skin comes here --
// so the uniforms the bones took hold the cells instead: 4 x 60 vec4 and the
// view-projection, under GL 3.3's floor of 1024 components. Drawn one per cell,
// the tall grass of a forest cost 18 ms a frame on the CPU (9000 calls).
inline constexpr const char *kModelInstVS = R"(#version 330 core
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
layout(location = 2) in vec2 aUV;

uniform mat4 uViewProj;
uniform vec4 uInst[240];   // per cell: three rows of its place, then (light, 0, 0, 0)

out vec2 vUV;
out vec3 vNormal;   // already in the world: the place is turned in here
out vec4 vClip;
out vec3 vWorld;    // for core.view_cut
flat out float vLight;

void main()
{
    int  b = gl_InstanceID * 4;
    vec4 p = vec4(aPos, 1.0);
    vec3 w = vec3(dot(uInst[b], p), dot(uInst[b + 1], p), dot(uInst[b + 2], p));
    vNormal = vec3(dot(uInst[b].xyz, aNormal), dot(uInst[b + 1].xyz, aNormal), dot(uInst[b + 2].xyz, aNormal));
    vUV     = aUV;
    vLight  = uInst[b + 3].x;
    vWorld  = w;
    gl_Position = uViewProj * vec4(w, 1.0);
    vClip       = gl_Position;
}
)";

// kModelFS's light without what a still block never does: fade, dissolve.
inline constexpr const char *kModelInstFS = R"(#version 330 core
in vec2 vUV;
in vec3 vNormal;
in vec4 vClip;
in vec3 vWorld;
flat in float vLight;

uniform sampler2D uTexture;
uniform vec4 uColour;
uniform float uGlow;
uniform vec3 uLampTint;
uniform float           uSunOn;
uniform vec3            uSunDir;
uniform mat4            uInvViewProj;
uniform mat4            uShadowVP;
uniform sampler2DShadow uShadow;
uniform float           uShadowOn;
uniform float           uShadowTexel;

out vec4 fragColour;
)" CNP_WATER_GLSL CNP_SUN_GLSL CNP_MODEL_LIGHT_GLSL CNP_CUT_GLSL R"(
void main()
{
    if (view_cut(vWorld)) discard;
    vec3 n = normalize(vNormal);
    float ndl;
    if (uSunOn > 0.5) {
        ndl = max(dot(n, uSunDir), 0.0);
        if (ndl > 0.0) {
            vec4 w = uInvViewProj * vClip;
            ndl *= sun_shadow(w.xyz / w.w, n);
        }
    } else {
        ndl = max(dot(n, normalize(vec3(0.4, 0.9, 0.25))), 0.0);
    }
    float lit = model_light(n, ndl);
    lit = mix(lit * vLight, 1.0, uGlow);
    vec4 tex = texture(uTexture, vUV);
    if (tex.a < 0.5) discard;
    vec3 rgb = tex.rgb * uColour.rgb * lit * mix(uLampTint, vec3(1.0), uGlow);
    rgb += tex.rgb * uColour.rgb * mist_lit(vWorld, n) * (1.0 - uGlow);
    fragColour = vec4(water_fade(rgb, vClip), uColour.a);
}
)";

// A model's outline (ModelRenderer::draw_outline): the same skinning, every
// vertex pushed out along its normal as the normal falls on the screen, by a
// width in pixels whatever the distance; drawn before the model and writing no
// depth, so the model covers its inside and a rim of one colour is left.
inline constexpr const char *kOutlineVS = R"(#version 330 core
layout(location = 0) in vec3 aPos;
layout(location = 1) in vec3 aNormal;
layout(location = 3) in vec4 aJoints;
layout(location = 4) in vec4 aWeights;

uniform mat4 uMVP;
uniform vec4 uBones[252];
uniform vec2 uPush;   // the width, as a share of the screen's half width and half height

void main()
{
    vec4 p = vec4(aPos, 1.0);
    vec3 skinned = vec3(0.0);
    vec3 normal  = vec3(0.0);
    for (int i = 0; i < 4; ++i) {
        float w = aWeights[i];
        if (w <= 0.0) continue;
        int b = int(aJoints[i] + 0.5) * 3;
        vec4 r0 = uBones[b + 0];
        vec4 r1 = uBones[b + 1];
        vec4 r2 = uBones[b + 2];
        skinned += w * vec3(dot(r0, p), dot(r1, p), dot(r2, p));
        normal  += w * vec3(dot(r0.xyz, aNormal), dot(r1.xyz, aNormal), dot(r2.xyz, aNormal));
    }
    vec4 clip = uMVP * vec4(skinned, 1.0);
    vec2 n = (uMVP * vec4(normal, 0.0)).xy;
    if (dot(n, n) > 1e-12) clip.xy += normalize(n) * uPush * clip.w;
    gl_Position = clip;
}
)";

inline constexpr const char *kOutlineFS = R"(#version 330 core
uniform vec4 uColour;
out vec4 fragColour;
void main() { fragColour = uColour; }
)";

// A model in the sun's shadow map: kModelVS for the place, this for the holes.
inline constexpr const char *kModelDepthFS = R"(#version 330 core
in vec2 vUV;
uniform sampler2D uTexture;
void main() { if (texture(uTexture, vUV).a < 0.5) discard; }
)";

} // namespace cnp::shaders
