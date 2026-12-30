#include "client/render/model_render.h"

#include "client/render/shaders.h"
#include "core/math/frustum.h"
#include "core/item/inventory.h"
#include "core/media/media_cache.h"

#include <cstdio>
#include <cstring>
#include <unordered_map>
#include <vector>

namespace cnp {

namespace {

// Reads a file whole. Models name their textures relative to themselves, and
// what is on the other end of that name is a file on disk today and a hash in
// the media cache tomorrow (DESIGN.md 4.5) -- which is why the decode below
// goes through gfx_image_decode_rgba, from memory, and not through a path.
bool read_file(const std::string &path, std::vector<uint8_t> &out)
{
    std::FILE *f = std::fopen(path.c_str(), "rb");
    if (!f) return false;
    std::fseek(f, 0, SEEK_END);
    const long n = std::ftell(f);
    std::fseek(f, 0, SEEK_SET);
    if (n <= 0) { std::fclose(f); return false; }
    out.resize((size_t)n);
    const bool ok = std::fread(out.data(), 1, (size_t)n, f) == (size_t)n;
    std::fclose(f);
    return ok;
}

// The pictures of the models that bring their own light, by what is in them: a
// room is many models, and they share their panorama and most of their woods.
struct Shared {
    gfx_texture tex{0};
    int         users = 0;
};
std::unordered_map<uint64_t, Shared> &shared_pictures()
{
    static std::unordered_map<uint64_t, Shared> all;
    return all;
}

// `smooth` for a light: it changes slowly, and its smaller copies would mix one
// face's with its neighbour's in the picture, a dark line along every corner.
bool share_picture(const std::string &path, gfx_texture &out, std::string &why, bool smooth = false)
{
    std::vector<uint8_t> bytes;
    if (!read_file(path, bytes)) {
        why = "a texture this model names could not be read: " + path;
        return false;
    }
    uint64_t h = 1469598103934665603ull + (smooth ? 1 : 0);
    for (uint8_t b : bytes) h = (h ^ b) * 1099511628211ull;
    Shared &s = shared_pictures()[h];
    if (s.users == 0) {
        int            w = 0, t = 0;
        unsigned char *px = gfx_image_decode_rgba(bytes.data(), (int)bytes.size(), &w, &t);
        if (px) s.tex = gfx_texture_create(px, w, t, GFX_PF_RGBA8, smooth ? GFX_FILTER_LINEAR : GFX_FILTER_LINEAR_MIP);
        gfx_image_free(px);
        if (s.tex.id == 0) {
            shared_pictures().erase(h);
            why = "a texture this model names is not a picture: " + path;
            return false;
        }
    }
    ++s.users;
    out = s.tex;
    return true;
}

// True when it was one of those: it goes with its last user.
bool unshare_picture(gfx_texture tex)
{
    auto &all = shared_pictures();
    for (auto it = all.begin(); it != all.end(); ++it) {
        if (it->second.tex.id != tex.id) continue;
        if (--it->second.users == 0) {
            gfx_texture_destroy(it->second.tex);
            all.erase(it);
        }
        return true;
    }
    return false;
}

struct BakedShader {
    gfx_shader shader = gfx_shader_create(shaders::kBakedVS, shaders::kBakedFS);
    int        at(const char *name) const { return gfx_uniform_location(shader, name); }
    int        mvp = at("uMVP"), here = at("uHere"), colour = at("uColour"), surface = at("uSurface"), least = at("uRoomMin"),
        most = at("uRoomMax"), room_eye = at("uRoomEye"), eye = at("uEye"), mix = at("uMix"), light = at("uLight"),
        alpha = at("uAlpha");
    int units[6] = {at("uTexture"), at("uLightA"), at("uLightB"), at("uRoomA"), at("uRoomB"), at("uGrain")};
};

} // namespace

constexpr size_t kMaxCasters  = 256;
constexpr float  kCasterReach = 48.0f;

const ModelRenderer::Slice *ModelRenderer::slice_at(const double place[3])
{
    for (const Slice &s : slices) {
        if (s.world != slice_world) continue;
        const double d[3]  = {place[0] - s.c[0], place[1] - s.c[1], place[2] - s.c[2]};
        const double along = d[0] * s.n[0] + d[1] * s.n[1] + d[2] * s.n[2];
        const double side2 = d[0] * d[0] + d[1] * d[1] + d[2] * d[2] - along * along;
        if (along >= -2.0 * s.radius && along <= s.depth && side2 <= (double)s.radius * s.radius) return &s;
    }
    return nullptr;
}

bool ModelRenderer::init()
{
    m_shader = gfx_shader_create(shaders::kModelVS, shaders::kModelFS);
    if (m_shader.id == 0) return false;

    m_loc_mvp     = gfx_uniform_location(m_shader, "uMVP");
    m_loc_bones   = gfx_uniform_location(m_shader, "uBones");
    m_loc_colour  = gfx_uniform_location(m_shader, "uColour");
    m_loc_texture = gfx_uniform_location(m_shader, "uTexture");
    m_loc_glow    = gfx_uniform_location(m_shader, "uGlow");
    m_loc_light   = gfx_uniform_location(m_shader, "uLight");
    m_loc_alpha   = gfx_uniform_location(m_shader, "uAlpha");
    m_loc_dissolve = gfx_uniform_location(m_shader, "uDissolve");
    m_loc_lamp_tint = gfx_uniform_location(m_shader, "uLampTint");
    m_loc_metal     = gfx_uniform_location(m_shader, "uMetal");
    m_loc_dissolve_red = gfx_uniform_location(m_shader, "uDissolveRed");
    m_loc_slice     = gfx_uniform_location(m_shader, "uSlice");
    m_loc_slice_on  = gfx_uniform_location(m_shader, "uSliceOn");
    m_loc_slice_rgb = gfx_uniform_location(m_shader, "uSliceRgb");
    m_loc_slice_glow = gfx_uniform_location(m_shader, "uSliceGlow");
    m_loc_sun_on  = gfx_uniform_location(m_shader, "uSunOn");
    m_loc_sun_dir = gfx_uniform_location(m_shader, "uSunDir");
    m_loc_place   = gfx_uniform_location(m_shader, "uPlace");
    m_loc_inv_vp  = gfx_uniform_location(m_shader, "uInvViewProj");
    m_loc_shadow_vp    = gfx_uniform_location(m_shader, "uShadowVP");
    m_loc_shadow       = gfx_uniform_location(m_shader, "uShadow");
    m_loc_shadow_on    = gfx_uniform_location(m_shader, "uShadowOn");
    m_loc_shadow_texel = gfx_uniform_location(m_shader, "uShadowTexel");
    m_water.locate(m_shader);

    // One white texel, for a material that names no texture. The alternative is
    // a second shader with the sampler taken out, and two shaders that differ
    // by one multiplication is two shaders to keep in step.
    const uint8_t white[4] = {255, 255, 255, 255};
    m_white = gfx_texture_create(white, 1, 1, GFX_PF_RGBA8, GFX_FILTER_NEAREST);
    return m_white.id != 0;
}

void ModelRenderer::shutdown()
{
    caster_count = 0;   // they point at renderers, and one is going
    for (Part &p : m_parts) {
        if (p.texture.id != 0 && p.texture.id != m_white.id && !(m_baked && unshare_picture(p.texture)))
            gfx_texture_destroy(p.texture);
        for (gfx_texture t : {p.baked[0], p.baked[1], p.normal})
            if (t.id != 0) unshare_picture(t);
    }
    m_parts.clear();
    for (gfx_texture &t : m_room) {
        if (t.id != 0) unshare_picture(t);
        t = gfx_texture{0};
    }
    m_baked = false;

    if (m_mesh.id) gfx_mesh_destroy(m_mesh);
    if (m_vb.id) gfx_buffer_destroy(m_vb);
    if (m_ib.id) gfx_buffer_destroy(m_ib);
    if (m_white.id) gfx_texture_destroy(m_white);
    if (m_shader.id) gfx_shader_destroy(m_shader);

    m_mesh = gfx_mesh{0};
    m_vb = m_ib = gfx_buffer{0};
    m_white = gfx_texture{0};
    m_shader = gfx_shader{0};
    m_index_count = 0;
    m_metal       = false;
    m_joint_count = 0;
}

bool ModelRenderer::upload(const SkinnedModel &model, std::string &why)
{
    why.clear();

    if (model.joint_count > kMaxJoints) {
        why = "this skeleton has more joints than a GL 3.3 vertex shader can hold";
        return false;
    }
    if (model.vertices.empty() || model.indices.empty()) {
        why = "this model has no geometry";
        return false;
    }

    m_vb = gfx_buffer_create(model.vertices.data(),
                             (int)(model.vertices.size() * sizeof(SkinVertex)), false, false);
    // Sixteen bits, because that is what the backend draws -- see gfx.h. A
    // model past 65535 vertices is refused rather than drawn as noise: the
    // failure of a 32-bit buffer read as 16 is silent and looks like a shader
    // bug for as long as somebody is willing to look at the shader.
    if (model.vertices.size() > 65535) {
        why = "this model has more vertices than a 16-bit index can name";
        return false;
    }
    std::vector<uint16_t> indices16(model.indices.size());
    for (size_t i = 0; i < model.indices.size(); ++i)
        indices16[i] = (uint16_t)model.indices[i];

    m_ib = gfx_buffer_create(indices16.data(), (int)(indices16.size() * sizeof(uint16_t)), false,
                             true);
    if (m_vb.id == 0 || m_ib.id == 0) {
        why = "the model's buffers could not be made";
        return false;
    }

    // The layout is the struct, written out once. Joint indices are NOT
    // normalised: the shader wants 0..83, not 0..1.
    gfx_vertexlayout layout{};
    layout.stride     = (int)sizeof(SkinVertex);
    layout.attr_count = 6;
    layout.attrs[0] = gfx_attr{0, 3, GFX_ATTR_F32, false, (int)offsetof(SkinVertex, pos)};
    layout.attrs[1] = gfx_attr{1, 3, GFX_ATTR_F32, false, (int)offsetof(SkinVertex, normal)};
    layout.attrs[2] = gfx_attr{2, 2, GFX_ATTR_F32, false, (int)offsetof(SkinVertex, uv)};
    layout.attrs[3] = gfx_attr{3, 4, GFX_ATTR_U16, false, (int)offsetof(SkinVertex, joints)};
    layout.attrs[4] = gfx_attr{4, 4, GFX_ATTR_F32, false, (int)offsetof(SkinVertex, weights)};

    layout.attrs[5] = gfx_attr{5, 2, GFX_ATTR_F32, false, (int)offsetof(SkinVertex, uv2)};

    m_mesh = gfx_mesh_create(&layout, m_vb, m_ib);
    if (m_mesh.id == 0) {
        why = "the model's mesh could not be made";
        return false;
    }

    m_baked = model.baked;
    std::copy_n(model.room_min, 3, m_room_box);
    std::copy_n(model.room_max, 3, m_room_box + 3);
    std::copy_n(model.room_eye, 3, m_room_box + 6);
    for (int i = 0; i < 2; ++i)
        if (!model.room[i].empty() && !share_picture(model.room[i], m_room[i], why)) return false;

    for (const ModelPart &src : model.parts) {
        Part p;
        p.first_index = src.first_index;
        p.index_count = src.index_count;
        p.texture     = m_white;

        if (src.material >= 0 && (size_t)src.material < model.materials.size()) {
            const ModelMaterial &mat = model.materials[(size_t)src.material];
            std::memcpy(p.colour, mat.base_colour, sizeof(p.colour));
            p.double_sided = mat.double_sided;
            p.glow         = mat.glow;
            p.metal        = mat.name.rfind("metal_", 0) == 0;
            m_metal        = m_metal || p.metal;
            // "tint_1".."tint_3", and Blender's ".001" copies of them.
            if (mat.name.rfind("tint_", 0) == 0 && mat.name.size() >= 6 && mat.name[5] >= '1' &&
                mat.name[5] <= '3')
                p.tint = mat.name[5] - '1';

            p.rough     = mat.rough;
            p.metalness = mat.metal;
            if (m_baked) {
                if (!mat.texture.empty() && !share_picture(mat.texture, p.texture, why)) return false;
                for (int i = 0; i < 2; ++i)
                    if (!mat.light[i].empty() && !share_picture(mat.light[i], p.baked[i], why, true)) return false;
                if (!mat.normal.empty() && !share_picture(mat.normal, p.normal, why)) return false;
            } else if (!mat.texture.empty()) {
                std::vector<uint8_t> bytes;
                if (!read_file(mat.texture, bytes)) {
                    // Refused rather than drawn white. A character with a
                    // missing texture is a white silhouette, and silently
                    // drawing one is how a broken asset path ships.
                    why = "a texture this model names could not be read: " + mat.texture;
                    return false;
                }
                int            w = 0, h = 0;
                unsigned char *px = gfx_image_decode_rgba(bytes.data(), (int)bytes.size(), &w, &h);
                if (!px) {
                    why = "a texture this model names is not a picture: " + mat.texture;
                    return false;
                }
                p.texture = gfx_texture_create(px, w, h, GFX_PF_RGBA8, GFX_FILTER_LINEAR);
                gfx_image_free(px);
                if (p.texture.id == 0) {
                    why = "a texture this model names could not go to the GPU";
                    return false;
                }
            }
        }
        m_parts.push_back(p);
    }

    m_index_count = (int)model.indices.size();
    m_joint_count = model.joint_count;

    Vec3 lo{model.vertices[0].pos[0], model.vertices[0].pos[1], model.vertices[0].pos[2]}, hi = lo;
    for (const SkinVertex &v : model.vertices) {
        lo = Vec3{std::min(lo.x, (double)v.pos[0]), std::min(lo.y, (double)v.pos[1]), std::min(lo.z, (double)v.pos[2])};
        hi = Vec3{std::max(hi.x, (double)v.pos[0]), std::max(hi.y, (double)v.pos[1]), std::max(hi.z, (double)v.pos[2])};
    }
    m_centre = (lo + hi) * 0.5f;
    m_radius = length(hi - m_centre);
    return true;
}

void ModelRenderer::set_bones(int location, const std::vector<float> &bones) const
{
    // Three vec4 a joint, and the array is uploaded whole rather than per part:
    // the parts of one character share one skeleton, and uploading it twice
    // would be uploading it twice.
    if (location >= 0 && !bones.empty()) {
        const int rows = (int)(bones.size() / 4);
        gfx_uniform_set_v4(location, bones.data(), rows);
    } else if (location >= 0) {
        // A model with NO skeleton -- a block's, and any glTF exported without
        // one. The loader binds such a vertex to joint 0 with weight 1, so the
        // shader reads three rows that nobody uploaded: the mesh collapses to
        // the origin and draws nothing at all, which is exactly what a block
        // wearing a model did until this line (TODO.md OPEN-43).
        //
        // One identity joint, here rather than in the shader: the shader runs
        // per vertex and this runs once per draw, and the alternative is a
        // branch on every vertex of every character.
        static const float identity[12] = {1.0f, 0.0f, 0.0f, 0.0f,
                                           0.0f, 1.0f, 0.0f, 0.0f,
                                           0.0f, 0.0f, 1.0f, 0.0f};
        gfx_uniform_set_v4(location, identity, 3);
    }
}

void ModelRenderer::draw_outline(const Mat4 &projection, const Mat4 &view, const Mat4 &model,
                                 const std::vector<float> &bones, const float rgba[4], float px) const
{
    static gfx_shader shader = gfx_shader_create(shaders::kOutlineVS, shaders::kOutlineFS);
    if (shader.id == 0 || m_index_count == 0 || px <= 0.0f) return;
    static const int loc_mvp = gfx_uniform_location(shader, "uMVP"), loc_bones = gfx_uniform_location(shader, "uBones"),
                     loc_push = gfx_uniform_location(shader, "uPush"),
                     loc_colour = gfx_uniform_location(shader, "uColour");
    gfx_shader_bind(shader);
    const RelView rel(view);
    gfx_uniform_set_mat4(loc_mvp, mat4_multiply(mat4_multiply(projection, rel.view), rel.place(model)).m);
    set_bones(loc_bones, bones);
    const float push[2] = {2.0f * px / (float)std::max(1, gfx_screen_width()),
                           2.0f * px / (float)std::max(1, gfx_screen_height())};
    gfx_uniform_set_v2(loc_push, push);
    gfx_uniform_set_v4(loc_colour, rgba, 1);
    // Every face, depth tested against the world but writing none: drawn
    // BEFORE the model (draw_body_model), which then covers all of it that is
    // inside its outline. Culling the front faces instead left a rim round
    // every separate piece of a model (a Meshy body is many), lines across it.
    gfx_state state = gfx_state_default();
    state.cull        = GFX_CULL_NONE;
    state.depth_write = false;
    state.blend       = rgba[3] < 1.0f ? GFX_BLEND_ALPHA : GFX_BLEND_NONE;
    gfx_state_set(&state);
    for (const Part &p : m_parts) gfx_draw(m_mesh, (int)p.index_count, (int)p.first_index);
    state.cull        = GFX_CULL_BACK;
    state.depth_write = true;
    state.blend       = GFX_BLEND_NONE;
    gfx_state_set(&state);
}

void ModelRenderer::begin_casters(Vec3 eye)
{
    caster_eye   = eye;
    caster_count = 0;
    recording    = true;
}

void ModelRenderer::move_casters(const std::unordered_map<uint64_t, Mat4> &bodies)
{
    for (size_t i = 0; i < caster_count; ++i) {
        if (casters[i].body == 0) continue;
        if (const auto at = bodies.find(casters[i].body); at != bodies.end())
            casters[i].place = mat4_multiply(at->second, casters[i].on_body);
    }
}

void ModelRenderer::draw_casters(const Mat4 &vp, const double o[3])
{
    static gfx_shader shader = gfx_shader_create(shaders::kModelVS, shaders::kModelDepthFS);
    if (shader.id == 0 || caster_count == 0) return;
    static const int loc_mvp = gfx_uniform_location(shader, "uMVP"), loc_bones = gfx_uniform_location(shader, "uBones"),
                     loc_tex = gfx_uniform_location(shader, "uTexture");
    gfx_shader_bind(shader);
    gfx_uniform_set_int(loc_tex, 0);
    for (size_t i = 0; i < caster_count; ++i) {
        const Caster &c = casters[i];
        Mat4 place;
        gfx_rel_place_exact(c.place.m, c.place.t, o, place.m);
        gfx_uniform_set_mat4(loc_mvp, mat4_multiply(vp, place).m);
        c.who->set_bones(loc_bones, c.bones);
        for (const Part &p : c.who->m_parts) {
            if (p.colour[3] < 1.0f) continue;   // a windscreen lets the sun through
            gfx_texture_bind(c.texture.id != 0 ? c.texture : p.texture, 0);
            gfx_draw(c.who->m_mesh, (int)p.index_count, (int)p.first_index);
        }
    }
}

void ModelRenderer::draw_baked(const Mat4 &projection, const Mat4 &view, const Mat4 &model, float light,
                               float alpha) const
{
    static const BakedShader sh;
    if (sh.shader.id == 0) return;
    gfx_shader_bind(sh.shader);
    const RelView rel(view);
    const Mat4    here = rel.place(model);
    gfx_uniform_set_mat4(sh.mvp, mat4_multiply(mat4_multiply(projection, rel.view), here).m);
    gfx_uniform_set_mat4(sh.here, here.m);
    gfx_view_set(view.m);   // whose origin the clip planes are sent round
    float cut[4], eye[3];
    cut_uniforms(view, cut, eye);   // round the view's origin, as `here` is
    const Vec3  own    = mat4_transform_point(mat4_invert(here), Vec3{eye[0], eye[1], eye[2]});
    const float own3[3] = {(float)own.x, (float)own.y, (float)own.z};
    gfx_uniform_set_v3(sh.eye, own3);
    gfx_uniform_set_v3(sh.least, m_room_box);
    gfx_uniform_set_v3(sh.most, m_room_box + 3);
    gfx_uniform_set_v3(sh.room_eye, m_room_box + 6);
    gfx_uniform_set_f(sh.light, light);
    gfx_uniform_set_f(sh.alpha, alpha);
    for (int i = 0; i < 6; ++i) gfx_uniform_set_int(sh.units[i], i);
    const gfx_texture day = m_room[0].id ? m_room[0] : m_white;
    gfx_texture_bind(day, 3);
    gfx_texture_bind(m_room[1].id ? m_room[1] : day, 4);

    gfx_state state = gfx_state_default();
    for (int see = 0; see < 2; ++see)
        for (const Part &p : m_parts) {
            if ((p.colour[3] < 1.0f) != (see == 1)) continue;
            state.blend       = see == 1 || alpha < 1.0f ? GFX_BLEND_ALPHA : GFX_BLEND_NONE;
            state.depth_write = see == 0;
            state.cull        = p.double_sided ? GFX_CULL_NONE : mirrored ? GFX_CULL_FRONT : GFX_CULL_BACK;
            gfx_state_set(&state);
            const gfx_texture own_light = p.baked[0].id ? p.baked[0] : m_white;
            gfx_texture_bind(p.texture, 0);
            gfx_texture_bind(own_light, 1);
            gfx_texture_bind(p.baked[1].id ? p.baked[1] : own_light, 2);
            gfx_texture_bind(p.normal.id ? p.normal : m_white, 5);
            const float surface[4] = {p.rough, p.metalness, m_room[0].id ? 1.0f : 0.0f, p.normal.id ? 1.0f : 0.0f};
            gfx_uniform_set_v4(sh.surface, surface, 1);
            gfx_uniform_set_v4(sh.colour, p.colour, 1);
            gfx_uniform_set_f(sh.mix, second_light);
            gfx_draw(m_mesh, (int)p.index_count, (int)p.first_index);
        }
    state = gfx_state_default();
    gfx_state_set(&state);
}

void ModelRenderer::draw(const Mat4 &projection, const Mat4 &view, const Mat4 &placed,
                         const std::vector<float> &bones, gfx_texture texture, float light,
                         float alpha, uint32_t tag, float dissolve, bool dissolve_red)
{
    // Carried through a portal: the copy at the other end (draw_bodies).
    const Mat4 model = carry ? mat4_multiply(*carry, placed) : placed;
    if (m_index_count == 0 || m_shader.id == 0) return;
    if (m_baked) {
        draw_baked(projection, view, model, light, alpha);
        return;
    }

    gfx_shader_bind(m_shader);

    // Folded here rather than in the shader, which is what makes room for the
    // bones -- see shaders.h. Once per draw against once per vertex, too.
    const RelView rel(view);
    const Mat4    mvp = mat4_multiply(mat4_multiply(projection, rel.view), rel.place(model));
    if (m_loc_mvp >= 0) gfx_uniform_set_mat4(m_loc_mvp, mvp.m);

    set_bones(m_loc_bones, bones);

    // The sun, in the world only: an arm in the hand is drawn with no view, in
    // its own space.
    static const Mat4 no_view = mat4_identity();
    const bool sunlit = sun.on && std::memcmp(view.m, no_view.m, sizeof view.m) != 0;
    if (m_loc_sun_on >= 0) gfx_uniform_set_f(m_loc_sun_on, sunlit ? 1.0f : 0.0f);
    if (m_loc_place >= 0) gfx_uniform_set_mat4(m_loc_place, model.m);   // the lights in the mist turn by it too
    if (sunlit) {
        gfx_uniform_set_v3(m_loc_sun_dir, sun.dir);
        gfx_uniform_set_mat4(m_loc_inv_vp, mat4_invert(mat4_multiply(projection, rel.view)).m);
        gfx_uniform_set_mat4(m_loc_shadow_vp, sun.shadow_vp_at(rel.o).m);
        gfx_uniform_set_f(m_loc_shadow_on, sun.shadows ? 1.0f : 0.0f);
        gfx_uniform_set_f(m_loc_shadow_texel, sun.texel);
        gfx_texture_bind(sun.map, 3);
        gfx_uniform_set_int(m_loc_shadow, 3);
    }
    // What a metal reflects depends on where it is seen from: the same two, off
    // the world too (in the hand, on a panel).
    if (m_metal && !sunlit) {
        gfx_uniform_set_mat4(m_loc_place, model.m);
        gfx_uniform_set_mat4(m_loc_inv_vp, mat4_invert(mat4_multiply(projection, rel.view)).m);
    }
    // Through a breach: the part still in the other world is not drawn. The
    // plane keeps the side away from `n`, given round the view's own origin
    // as the point the shader gets back from uInvViewProj is.
    // Or by a portal it is half through (keep), which comes first.
    const bool   in_world = std::memcmp(view.m, no_view.m, sizeof view.m) != 0;
    const double place[3] = {model.tx(0), model.tx(1), model.tx(2)};
    const Slice *slice    = (!keep.on && !slices.empty() && in_world) ? slice_at(place) : nullptr;
    const bool   cut      = slice || (keep.on && in_world);
    if (m_loc_slice_on >= 0) gfx_uniform_set_f(m_loc_slice_on, cut ? 1.0f : 0.0f);
    if (cut) {
        const float   k[3] = {slice ? -slice->n[0] : keep.n[0], slice ? -slice->n[1] : keep.n[1],
                              slice ? -slice->n[2] : keep.n[2]};
        const double *at   = slice ? slice->c : keep.at;
        const double  w    = -(k[0] * (at[0] - rel.o[0]) + k[1] * (at[1] - rel.o[1]) + k[2] * (at[2] - rel.o[2]));
        const float   plane[4] = {k[0], k[1], k[2], (float)w};
        gfx_uniform_set_v4(m_loc_slice, plane, 1);
        if (slice) gfx_uniform_set_v3(m_loc_slice_rgb, slice->rgb);
        gfx_uniform_set_f(m_loc_slice_glow, slice ? 1.0f : 0.0f);
        if (!sunlit) gfx_uniform_set_mat4(m_loc_inv_vp, mat4_invert(mat4_multiply(projection, rel.view)).m);
    }
    // Half through a breach it casts no shadow: the half in the other world would.
    // Nor half through a portal: the copy is drawn with the portal's map in the view.
    if (recording && sunlit && !cut && alpha >= 1.0f && dissolve <= 0.0f && caster_count < kMaxCasters &&
        length_sq(Vec3{model.m[12], model.m[13], model.m[14]} - caster_eye) < kCasterReach * kCasterReach) {
        if (casters.size() <= caster_count) casters.emplace_back();
        Caster &c = casters[caster_count++];
        c.who     = this;
        c.place   = model;
        c.body    = caster_body;
        if (caster_body != 0) c.on_body = mat4_multiply(caster_body_inv, model);
        c.bones   = bones;
        c.texture = texture;
    }
    if (m_loc_texture >= 0) gfx_uniform_set_int(m_loc_texture, 0);
    if (m_loc_light >= 0) gfx_uniform_set_f(m_loc_light, lit(light));
    if (m_loc_alpha >= 0) gfx_uniform_set_f(m_loc_alpha, alpha);
    if (m_loc_dissolve >= 0) gfx_uniform_set_f(m_loc_dissolve, dissolve);
    if (m_loc_lamp_tint >= 0) gfx_uniform_set_v3(m_loc_lamp_tint, lamp_tint);
    if (m_loc_dissolve_red >= 0) gfx_uniform_set_f(m_loc_dissolve_red, dissolve_red ? 1.0f : 0.0f);
    m_water.set(projection, view);   // before the parts bind their textures to unit 0

    gfx_state state = gfx_state_default();
    // Still writing depth, so a fading body shows its near side and not its
    // own insides through it.
    if (alpha < 1.0f) state.blend = GFX_BLEND_ALPHA;
    // The solid parts, then the see-through ones (a material whose colour's
    // alpha is under 1: a windscreen, a canopy) over them, blended and not
    // writing depth, so what is inside shows.
    // ponytail: not sorted against other models' glass; sort when two overlap.
    for (int see = 0; see < 2; ++see)
    for (const Part &p : m_parts) {
        if ((p.colour[3] < 1.0f) != (see == 1)) continue;
        if (see == 1) {
            state.blend       = GFX_BLEND_ALPHA;
            state.depth_write = false;
        }
        // Both sides, when the material says so. A garment modelled as a
        // surface has no inside, and culling its back faces shows the world
        // through the character.
        // And while it dissolves: through its holes its inside shows.
        state.cull = p.double_sided || dissolve > 0.0f ? GFX_CULL_NONE
                   : mirrored                          ? GFX_CULL_FRONT
                                                       : GFX_CULL_BACK;
        gfx_state_set(&state);

        gfx_texture_bind(texture.id != 0 ? texture : p.texture, 0);
        if (m_loc_colour >= 0) {
            const int dye = p.tint >= 0 ? tag_colour(tag, p.tint) : 0;
            if (dye > 0) {
                const float c[4] = {kDyeColours[dye - 1][0] / 255.0f, kDyeColours[dye - 1][1] / 255.0f,
                                    kDyeColours[dye - 1][2] / 255.0f, p.colour[3]};
                gfx_uniform_set_v4(m_loc_colour, c, 1);
            } else {
                gfx_uniform_set_v4(m_loc_colour, p.colour, 1);
            }
        }
        if (m_loc_glow >= 0) gfx_uniform_set_f(m_loc_glow, p.glow ? 1.0f : 0.0f);
        if (m_loc_metal >= 0) gfx_uniform_set_f(m_loc_metal, p.metal ? 1.0f : 0.0f);
        gfx_draw(m_mesh, (int)p.index_count, (int)p.first_index);
    }

    state.cull        = GFX_CULL_BACK;
    state.blend       = GFX_BLEND_NONE;
    state.depth_write = true;
    gfx_state_set(&state);
}

namespace {

// One shader for every still model, as the outline's: its uniforms are the
// same for all of them, so they are set once a view (begin_cells) and not once
// a model -- thirty models in each of ten views was 216 settings a frame.
struct InstShader {
    gfx_shader    shader = gfx_shader_create(shaders::kModelInstVS, shaders::kModelInstFS);
    int           vp = gfx_uniform_location(shader, "uViewProj"), inst = gfx_uniform_location(shader, "uInst"),
                  tex = gfx_uniform_location(shader, "uTexture"), colour = gfx_uniform_location(shader, "uColour"),
                  glow = gfx_uniform_location(shader, "uGlow"), lamp = gfx_uniform_location(shader, "uLampTint"),
                  sun_on = gfx_uniform_location(shader, "uSunOn"), sun_dir = gfx_uniform_location(shader, "uSunDir"),
                  inv_vp = gfx_uniform_location(shader, "uInvViewProj"),
                  shadow_vp = gfx_uniform_location(shader, "uShadowVP"), shadow = gfx_uniform_location(shader, "uShadow"),
                  shadow_on = gfx_uniform_location(shader, "uShadowOn"),
                  shadow_texel = gfx_uniform_location(shader, "uShadowTexel"),
                  cut = gfx_uniform_location(shader, "uCut"), cut_eye = gfx_uniform_location(shader, "uCutEye");
    WaterUniforms water = [this] { WaterUniforms w; w.locate(shader); return w; }();
    Frustum       frustum{};   // begin_cells's view
    double        origin[3] = {0.0, 0.0, 0.0};   // and its render origin
};

InstShader &inst_shader()
{
    static InstShader s;
    return s;
}

} // namespace

void ModelRenderer::cut_uniforms(const Mat4 &view, float cut[4], float eye[3])
{
    // Both round the view's render origin (gfx.h), as the shaders' points are.
    const RelView rel(view);
    for (int k = 0; k < 4; ++k) cut[k] = cut_now ? (float)view_cut[k] : 0.0f;
    if (cut_now)
        for (int k = 0; k < 3; ++k) cut[k] = (float)(view_cut[k] - rel.o[k]);
    // For V = R * T(-eye), the translation column is -R*eye, so eye = -R^T * t.
    const Mat4 &v = rel.view;
    for (int k = 0; k < 3; ++k)
        eye[k] = -(v.at(0, k) * v.at(0, 3) + v.at(1, k) * v.at(1, 3) + v.at(2, k) * v.at(2, 3));
}

void ModelRenderer::eye_of(const Mat4 &view, double eye[3])
{
    const RelView rel(view);
    float cut[4], e[3];
    cut_uniforms(view, cut, e);
    for (int k = 0; k < 3; ++k) eye[k] = rel.o[k] + (double)e[k];
}

bool ModelRenderer::see_through() const
{
    for (const Part &p : m_parts)
        if (p.colour[3] < 1.0f) return true;
    return false;
}

void ModelRenderer::begin_cells(const Mat4 &projection, const Mat4 &view)
{
    InstShader &sh = inst_shader();
    if (sh.shader.id == 0) return;
    gfx_shader_bind(sh.shader);
    // The instances' places round the view's render origin (gfx.h); the
    // frustum stays in the world, where the cells are tested.
    const RelView rel(view);
    for (int k = 0; k < 3; ++k) sh.origin[k] = rel.o[k];
    const Mat4 vp = mat4_multiply(projection, rel.view);
    gfx_uniform_set_mat4(sh.vp, vp.m);
    gfx_uniform_set_f(sh.sun_on, sun.on ? 1.0f : 0.0f);
    if (sun.on) {
        gfx_uniform_set_v3(sh.sun_dir, sun.dir);
        gfx_uniform_set_mat4(sh.inv_vp, mat4_invert(vp).m);
        gfx_uniform_set_mat4(sh.shadow_vp, sun.shadow_vp_at(rel.o).m);
        gfx_uniform_set_f(sh.shadow_on, sun.shadows ? 1.0f : 0.0f);
        gfx_uniform_set_f(sh.shadow_texel, sun.texel);
        gfx_texture_bind(sun.map, 3);
        gfx_uniform_set_int(sh.shadow, 3);
    }
    gfx_uniform_set_int(sh.tex, 0);
    gfx_uniform_set_v3(sh.lamp, lamp_tint);
    sh.water.set(projection, view);
    float cut[4], eye[3];
    cut_uniforms(view, cut, eye);
    gfx_uniform_set_v4(sh.cut, cut, 1);
    gfx_uniform_set_v3(sh.cut_eye, eye);
    sh.frustum = frustum_from(view_proj(projection, view));
}

void ModelRenderer::draw_cells(const Cell *cells, size_t count, int pass)
{
    InstShader &sh = inst_shader();
    if (m_index_count == 0 || count == 0 || sh.shader.id == 0) return;
    constexpr int kModelInstances = 60;   // kModelInstVS's uInst / 4
    gfx_shader_bind(sh.shader);   // a body or a chest may have bound its own since begin_cells
    const Frustum &frustum = sh.frustum;

    // The cells in sight. A chunk is in view or not as a whole, and an
    // opening's camera sees a sliver of each: of the plaza's gates' 1500 model
    // cells a view, more than half were out of it (2026-11-29). A caster is
    // kept whether or not it is seen: its shadow may be.
    static std::vector<const Cell *> seen;
    seen.clear();
    for (size_t i = 0; i < count; ++i) {
        const Cell &c = cells[i];
        if (pass != 1 && c.casts && recording && sun.on && caster_count < kMaxCasters &&
            length_sq(Vec3{c.place.m[12], c.place.m[13], c.place.m[14]} - caster_eye) <
                kCasterReach * kCasterReach) {
            if (casters.size() <= caster_count) casters.emplace_back();
            Caster &k = casters[caster_count++];
            k.who     = this;
            k.place   = c.place;
            k.body    = 0;
            k.bones.clear();
            k.texture = gfx_texture{0};
        }
        const Vec3 at = mat4_transform_point(c.place, m_centre);
        const Vec3 r{m_radius, m_radius, m_radius};
        if (frustum.intersects_aabb(at - r, at + r)) seen.push_back(&c);
    }

    static std::vector<float> inst;
    for (size_t first = 0; first < seen.size(); first += kModelInstances) {
        const size_t n = std::min(seen.size() - first, (size_t)kModelInstances);
        inst.assign(n * 16, 0.0f);
        for (size_t i = 0; i < n; ++i) {
            const Cell &c = *seen[first + i];
            float      *o = &inst[i * 16];
            for (int r = 0; r < 3; ++r)
                for (int k = 0; k < 4; ++k) o[r * 4 + k] = c.place.at(r, k);
            for (int r = 0; r < 3; ++r)   // the place's translation, minus the origin, in doubles
                o[r * 4 + 3] = (float)(c.place.tx(r) - sh.origin[r]);
            o[12] = lit(c.light);
        }
        gfx_uniform_set_v4(sh.inst, inst.data(), (int)n * 4);

        // draw()'s order: the solid parts, then the see-through ones over them.
        gfx_state state = gfx_state_default();
        for (int see = pass == 1 ? 1 : 0; see < (pass == 0 ? 1 : 2); ++see)
            for (const Part &p : m_parts) {
                if ((p.colour[3] < 1.0f) != (see == 1)) continue;
                if (see == 1) {
                    state.blend       = GFX_BLEND_ALPHA;
                    state.depth_write = false;
                }
                state.cull = p.double_sided ? GFX_CULL_NONE : mirrored ? GFX_CULL_FRONT : GFX_CULL_BACK;
                gfx_state_set(&state);
                gfx_texture_bind(p.texture, 0);
                gfx_uniform_set_v4(sh.colour, p.colour, 1);
                gfx_uniform_set_f(sh.glow, p.glow ? 1.0f : 0.0f);
                gfx_draw_instanced(m_mesh, (int)p.index_count, (int)p.first_index, (int)n);
            }
    }

    gfx_state state = gfx_state_default();
    gfx_state_set(&state);
}

} // namespace cnp
