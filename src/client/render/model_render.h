#pragma once

// Drawing a character.
//
// The skinning is on the GPU and the bone matrices are 3x4, which is the one
// decision in this file that is not a preference. GL 3.3 core -- the floor
// DESIGN.md 2 targets -- guarantees 1024 uniform components in a vertex shader.
// The larger of the two models this was written against has 82 joints: as 4x4
// that is 1312 components and fails to link on a conforming driver while
// working perfectly on the one it was written on. As 3x4 it is 984. A bone
// matrix is affine and its projection row is a row of nothing.
//
// CPU skinning was the alternative and it is the one raylib takes. It costs a
// full vertex buffer upload every frame per character, which is 1.3 MB a frame
// for the larger model -- the exact shape of cost M9 spent itself removing from
// the meshing path.
//
// One model per renderer, uploaded once. A crowd of the same character is a
// second draw with a second set of bones and the same buffers, which is what
// this shape allows and does not yet do.

#include "client/gfx/gfx.h"
#include "client/render/model_pictures.h"
#include "client/render/water.h"
#include "core/math/mat4.h"
#include "core/media/gltf.h"

#include <cmath>
#include <algorithm>
#include <unordered_map>
#include <vector>

namespace cnp {

// The sun of the world being drawn, set by WorldRenderer::draw for the models
// of that pass, off outside it (a panel, an icon).
struct ModelSun {
    bool        on = false;
    bool        shadows = false;
    float       dir[3] = {0.0f, 1.0f, 0.0f};
    Mat4        shadow_vp;              // takes points minus shadow_o (gfx.h, render origin)
    double      shadow_o[3] = {0.0, 0.0, 0.0};
    gfx_texture map{0};
    float       texel = 0.0f;

    // The map's matrix for a pass drawn round origin o.
    Mat4 shadow_vp_at(const double o[3]) const
    {
        const double d[3] = {o[0] - shadow_o[0], o[1] - shadow_o[1], o[2] - shadow_o[2]};
        Mat4         m;
        gfx_rel_matrix_at(shadow_vp.m, d, m.m);
        return m;
    }
};

// A camera's view from an eye in doubles: the view in the world, as every
// caller wants it, and its exact twin round the render origin noted for the
// GPU (gfx_view_note).
inline Mat4 view_look_to(const double eye[3], Vec3 forward, Vec3 up)
{
    double o[3];
    for (int k = 0; k < 3; ++k) o[k] = std::round(eye[k] / kRenderOriginStep) * kRenderOriginStep;
    const Mat4 view = mat4_look_to(Vec3{(float)eye[0], (float)eye[1], (float)eye[2]}, forward, up);
    const Mat4 rel  = mat4_look_to(Vec3{(float)(eye[0] - o[0]), (float)(eye[1] - o[1]), (float)(eye[2] - o[2])},
                                   forward, up);
    gfx_view_note(view.m, rel.m, o);
    return view;
}
inline Mat4 view_look_to(Vec3 eye, Vec3 forward, Vec3 up)
{
    const double e[3] = {eye.x, eye.y, eye.z};
    return view_look_to(e, forward, up);
}

// A view, its projection and a model matrix moved to the view's render origin
// (gfx.h): what the model shaders, which fold their own matrices, take.
struct RelView {
    double o[3];
    Mat4   view;   // takes points minus o
    explicit RelView(const Mat4 &v) { gfx_view_split(v.m, view.m, o); }
    Mat4 place(const Mat4 &model) const
    {
        Mat4 m;
        gfx_rel_place_exact(model.m, model.t, o, m.m);
        return m;
    }
};

class ModelRenderer {
public:
    // core.night_sight, 0..1: no model drawn darker. One for every renderer,
    // as the eye is one.
    static inline float night_sight = 0.0f;
    // core.world_glow's brightest channel, and the player's gamma: a model's
    // light bent as the world shader bends a block's (lit).
    static inline float glow  = 0.0f;
    static inline float gamma = 1.0f;
    static float lit(float light)
    {
        const float l = std::clamp(std::max(light, std::max(night_sight * 0.55f, glow)), 0.0f, 1.0f);
        return gamma == 1.0f ? l : std::pow(l, 1.0f / std::clamp(gamma, 0.5f, 3.0f));
    }
    // The colour of the lamps on what is drawn next (WorldRenderer::cell_tint).
    static inline float lamp_tint[3] = {1.0f, 1.0f, 1.0f};

    static inline ModelSun sun;
    // core.view_cut: the point kept in sight (feet) and the radius round the
    // line to it, 0 for none; and whether the view being drawn is the one it
    // is for -- the player's own, not an opening's. Read by the world's shader
    // too (WorldRenderer::bind_world).
    static inline double view_cut[4] = {0.0, 0.0, 0.0, 0.0};   // a place: double
    static inline bool  cut_now     = false;
    // The world (its Session) whose code asked for the cut: only its own view
    // is cut. Nothing else ever cleared it, and the arpg's cone went on
    // thinning the walls of whatever world came after it, through an opening
    // or on another server.
    static inline const void *cut_owner = nullptr;
    // The uniforms for it, from a view matrix: (x, y, z, r) and the eye.
    static void cut_uniforms(const Mat4 &view, float cut[4], float eye[3]);
    // core.render.slice: breaches in the sky that a ship or a body comes out
    // of or goes into. A model whose place is near one (within `radius` of
    // its line, `2 * radius` before or beyond it) is not drawn on the side
    // `n` points to -- the other world, which it is not yet out of or is
    // already in -- and glows `rgb` along the cut. Kept by the world (its
    // Session) and the mod that made them; only `slice_world`'s are used.
    struct Slice {
        const void *world = nullptr;
        const void *vm    = nullptr;
        int         id    = 0;
        double      c[3]  = {0.0, 0.0, 0.0};
        float       n[3]  = {0.0f, 0.0f, 1.0f};
        float       radius = 1.0f;
        float       depth  = 2.0f;   // how far beyond it (2 * radius before it)
        float       rgb[3] = {1.0f, 1.0f, 1.0f};
    };
    static inline std::vector<Slice> slices;
    static inline const void        *slice_world = nullptr;   // the world being drawn
    // The slice `place` (a model's exact place) is in, or none.
    static const Slice *slice_at(const double place[3]);
    // A portal's cut on what is drawn next, before any slice (draw_bodies):
    // the side of the plane through `at` that `n` points to is kept, and the
    // rest is not drawn -- a body half through an opening, drawn once where it
    // is and once, as a copy, at the other end. No rim: the two halves meet.
    struct Keep {
        bool   on;
        float  n[3];
        double at[3];
    };
    static inline Keep keep = {false, {0.0f, 1.0f, 0.0f}, {0.0, 0.0, 0.0}};
    // And the portal's map from here to there, for the copy: put before every
    // model's place while it is set.
    static inline const Mat4 *carry = nullptr;
    // Drawing through a mirror (a thing in the left hand, made for the right):
    // the triangles wind the other way, so the other side is culled.
    static inline bool mirrored = false;
    // How much of the second state's light a model that brings its own is drawn
    // in, 0..1 (core.render.model's `mix`).
    static inline float second_light = 0.0f;

    // What the eye's pass draws, kept for the next frame's shadow map, which
    // puts it where its body is by then (move_casters): its pose is a frame
    // late, which a shadow does not show; its place was, and the sails of a ship
    // under way shook in their own shadow, by as much as it went in a frame and
    // no two frames are as long. Only within
    // kCasterReach of the eye and kMaxCasters of them.
    // ponytail: first come; nearest first if a crowd loses its shadows.
    static inline bool recording = false;
    static inline Vec3 caster_eye;
    static void begin_casters(Vec3 eye);
    // The body what is drawn from here on belongs to, and where it stands; 0 for none.
    static inline uint64_t caster_body = 0;
    static inline Mat4     caster_body_inv;
    static void move_casters(const std::unordered_map<uint64_t, Mat4> &bodies);
    // Into the bound shadow target: `vp` is the sun's camera.
    static void draw_casters(const Mat4 &vp, const double o[3]);   // vp takes points minus o

    bool init();
    void shutdown();

    // Hands the model to the GPU. Returns false when the model has more joints
    // than a shader can hold, or when a picture it names is not among `held`,
    // the ones already on the card (pictures::send) -- a character drawn with a
    // missing texture is a white silhouette, and silently drawing one is how a
    // broken asset path ships.
    bool upload(const SkinnedModel &model, const std::vector<pictures::Named> &held, std::string &why);

    bool ready() const { return m_index_count > 0; }

    // `bones` is joint_count * 12 floats, 3x4 row major -- the same shape
    // SkinnedModel::bind_pose comes in. Passing the bind pose draws the model
    // exactly as its file describes it.
    //
    // `texture`, when given, is sampled by every part instead of its own: a
    // block held in the hand is a cube cut out of the world's atlas.
    void draw(const Mat4 &projection, const Mat4 &view, const Mat4 &model,
              const std::vector<float> &bones, gfx_texture texture = gfx_texture{0},
              float light = 1.0f,    // how bright where it stands, 0..1; a body is 1
              float alpha = 1.0f,    // under 1 blended over what is behind it: fading out
              uint32_t tag = 0,      // a stack's colours (ItemStack::tag) on its tint_1..3 materials
              float dissolve = 0.0f,  // 0..1, how much of it is eaten away (core.render.model)
              bool dissolve_red = false); // a monster killed: its edges red, not electric blue

    // A rim of one colour round the model as `draw` will draw it next: the
    // same place and bones, `px` pixels wide on the screen (core.outline: the
    // creature under the pointer, the one being fought). Called BEFORE draw,
    // which covers its inside.
    // Many cells wearing this model, still: one call per kModelInstances of
    // them instead of one each (kModelInstVS). Only for a model with no skin.
    // A cell that `casts` goes to the sun's shadow map like any model; one that
    // does not -- a plant, nothing solid -- leaves the casters' places to
    // bodies, which grass within reach used to fill.
    struct Cell {
        Mat4  place;
        float light;   // as draw()'s
        bool  casts;
    };
    // Once a view, before its draw_cells: what every model's cells share.
    static void begin_cells(const Mat4 &projection, const Mat4 &view);
    // `pass` 0 draws only the solid parts, 1 only the see-through ones, -1
    // both, one after the other, per batch. A see-through part writes no
    // depth, so what is drawn after it covers it even from behind: the caller
    // draws every model's solid parts first, then the see-through ones from
    // the farthest cell to the nearest (a tank's water over the full tank
    // under it, and not the other way round, and not in a new order each frame).
    void        draw_cells(const Cell *cells, size_t count, int pass = -1);
    // Whether any part is see-through (a colour with alpha under 1).
    bool        see_through() const;
    // Where the view's eye is, in the world.
    static void eye_of(const Mat4 &view, double eye[3]);

    void draw_outline(const Mat4 &projection, const Mat4 &view, const Mat4 &model,
                      const std::vector<float> &bones, const float rgba[4], float px) const;

    int joint_count() const { return m_joint_count; }

private:
    void set_bones(int location, const std::vector<float> &bones) const;
    // A model that brings its own light (SkinnedModel::baked): kBakedFS, and
    // nothing of the world's -- its sun, its lamps, its shadows.
    void draw_baked(const Mat4 &projection, const Mat4 &view, const Mat4 &model, float light, float alpha) const;

    struct Caster {
        const ModelRenderer *who = nullptr;
        Mat4                 place;
        uint64_t             body = 0;   // caster_body, and its place in that one's
        Mat4                 on_body;
        std::vector<float>   bones;
        gfx_texture          texture{0};
    };
    static inline std::vector<Caster> casters;
    static inline size_t              caster_count = 0;

    struct Part {
        uint32_t    first_index = 0;
        uint32_t    index_count = 0;
        gfx_texture texture{0};
        float       colour[4] = {1.0f, 1.0f, 1.0f, 1.0f};
        bool        double_sided = false;
        bool        glow = false;
        bool        metal = false;   // a material named metal_*: drawn with reflections
        int         tint = -1;   // 0..2 for a material named tint_1..tint_3: a stack's colour
        gfx_texture baked[2] = {};   // its light in the two states, and its grain
        gfx_texture normal{0};
        float       rough = 1.0f, metalness = 0.0f;
    };

    gfx_shader m_shader{0};
    gfx_buffer m_vb{0};
    gfx_buffer m_ib{0};
    gfx_mesh   m_mesh{0};
    gfx_texture m_white{0};    // for a material that names no texture

    std::vector<Part> m_parts;
    int m_index_count = 0;
    int m_joint_count = 0;
    // A sphere round the bind pose, in the model's own space: draw_cells skips
    // a cell whose sphere is out of the view.
    Vec3  m_centre{};
    float m_radius = 0.0f;

    int m_loc_mvp = -1;
    int m_loc_bones = -1;
    int m_loc_colour = -1;
    int m_loc_texture = -1;
    int m_loc_glow = -1;
    int m_loc_light = -1;
    int m_loc_alpha = -1;
    int m_loc_dissolve = -1;
    int m_loc_lamp_tint = -1;
    int  m_loc_metal = -1;
    bool m_metal     = false;   // whether any part is
    bool        m_baked = false;
    gfx_texture m_room[2] = {};
    float       m_room_box[9] = {};   // least corner, greatest, the panorama's eye
    int m_loc_dissolve_red = -1;
    int m_loc_slice = -1, m_loc_slice_on = -1, m_loc_slice_rgb = -1, m_loc_slice_glow = -1;
    int m_loc_sun_on = -1, m_loc_sun_dir = -1, m_loc_place = -1, m_loc_inv_vp = -1;
    int m_loc_shadow_vp = -1, m_loc_shadow = -1, m_loc_shadow_on = -1, m_loc_shadow_texel = -1;
    WaterUniforms m_water;
};

} // namespace cnp
