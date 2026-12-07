#include "client/render/screen_render.h"

#include <cstdio>

namespace cnp {
namespace {

const float kQuad[12] = {-1, -1, 1, -1, 1, 1, -1, -1, 1, 1, -1, 1};

const char *const kScreenVS = R"(#version 330 core
layout(location = 0) in vec2 aCorner;

uniform mat4 uProjection;
uniform mat4 uView;
uniform mat4 uModel;
uniform vec4 uClipPlanes[5];
uniform int  uClipCount;
uniform vec3 uCenter;
uniform vec3 uRight;
uniform vec3 uUp;

out vec2 vUV;
out float gl_ClipDistance[5];

void main()
{
    vec3 p = (uModel * vec4(uCenter, 1.0)).xyz + uRight * aCorner.x + uUp * aCorner.y;   // gfx.h origin
    vUV = aCorner * 0.5 + 0.5;
    for (int k = 0; k < 5; ++k)
        gl_ClipDistance[k] = (k < uClipCount) ? dot(vec4(p, 1.0), uClipPlanes[k]) : 1.0;
    gl_Position = uProjection * uView * vec4(p, 1.0);
}
)";

const char *const kScreenFS = R"(#version 330 core
in vec2 vUV;
out vec4 fragColor;

uniform sampler2D uTex;
uniform int   uHas;
uniform int   uPlain;
uniform float uTime;
uniform int   uMirror;
uniform vec2  uScreen;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void main()
{
    vec3 col;
    if (uMirror != 0) {
        // Where this fragment is on the screen, the picture turned left to
        // right: see ScreenRenderer::draw_mirror.
        vec2 at = gl_FragCoord.xy / uScreen;
        col = uHas != 0 ? texture(uTex, vec2(1.0 - at.x, at.y)).rgb * vec3(0.93, 0.95, 0.97)
                        : mix(vec3(0.55, 0.58, 0.62), vec3(0.80, 0.83, 0.86), vUV.y);
        vec2  e     = min(vUV, 1.0 - vUV);
        float frame = smoothstep(0.0, 0.015, min(e.x, e.y));
        fragColor   = vec4(mix(vec3(0.25, 0.22, 0.2), col, frame), 1.0);
        return;
    }
    if (uHas != 0) {
        // A render target is upright as GL keeps it: its first row at the bottom.
        col = texture(uTex, vUV).rgb;
        if (uPlain != 0) col *= 0.85;                           // a print, not a lit screen
        else col *= 0.92 + 0.08 * sin(vUV.y * 128.0 * 3.14159);   // scan lines
    } else {
        col = vec3(hash(floor(vUV * 64.0) + floor(uTime * 24.0)) * 0.7);
    }
    // The edge of the glass a little darker.
    vec2  e    = min(vUV, 1.0 - vUV);
    float edge = smoothstep(0.0, 0.04, min(e.x, e.y));
    fragColor  = vec4(col * (0.75 + 0.25 * edge), 1.0);
}
)";

} // namespace

bool ScreenRenderer::init()
{
    m_shader = gfx_shader_create(kScreenVS, kScreenFS);
    if (!m_shader.id) {
        std::fprintf(stderr, "screen renderer: shader compilation failed\n");
        return false;
    }
    m_loc_center = gfx_uniform_location(m_shader, "uCenter");
    m_loc_right  = gfx_uniform_location(m_shader, "uRight");
    m_loc_up     = gfx_uniform_location(m_shader, "uUp");
    m_loc_tex    = gfx_uniform_location(m_shader, "uTex");
    m_loc_has    = gfx_uniform_location(m_shader, "uHas");
    m_loc_time   = gfx_uniform_location(m_shader, "uTime");
    m_loc_plain  = gfx_uniform_location(m_shader, "uPlain");
    m_loc_mirror = gfx_uniform_location(m_shader, "uMirror");
    m_loc_screen = gfx_uniform_location(m_shader, "uScreen");

    m_vb = gfx_buffer_create(kQuad, (int)sizeof(kQuad), false, false);
    gfx_vertexlayout layout{};
    layout.stride     = 2 * (int)sizeof(float);
    layout.attr_count = 1;
    layout.attrs[0]   = gfx_attr{0, 2, GFX_ATTR_F32, false, 0};
    m_mesh            = gfx_mesh_create(&layout, m_vb, gfx_buffer{0});
    return m_mesh.id != 0;
}

void ScreenRenderer::shutdown()
{
    if (m_mesh.id)   gfx_mesh_destroy(m_mesh);
    if (m_vb.id)     gfx_buffer_destroy(m_vb);
    if (m_shader.id) gfx_shader_destroy(m_shader);
}

void ScreenRenderer::draw(gfx_texture tex, Vec3 center, Vec3 right, Vec3 up, float time, bool plain,
                          const Mat4 &projection, const Mat4 &view)
{
    if (m_mesh.id == 0) return;
    gfx_shader_bind(m_shader);
    gfx_projection_set(projection.m);
    gfx_view_set(view.m);
    // The centre round the render origin in doubles, and a model that puts
    // the origin back, which gfx then takes off again (gfx.h): exact far out.
    double o[3];
    gfx_origin(o);
    gfx_model_set(mat4_translate(Vec3{o[0], o[1], o[2]}).m);
    const float c[3] = {(float)(center.x - o[0]), (float)(center.y - o[1]), (float)(center.z - o[2])},
                r[3] = {(float)right.x, (float)right.y, (float)right.z}, u[3] = {(float)up.x, (float)up.y, (float)up.z};
    gfx_uniform_set_v3(m_loc_center, c);
    gfx_uniform_set_v3(m_loc_right, r);
    gfx_uniform_set_v3(m_loc_up, u);
    gfx_uniform_set_f(m_loc_time, time);
    gfx_uniform_set_int(m_loc_has, tex.id != 0 ? 1 : 0);
    gfx_uniform_set_int(m_loc_plain, plain ? 1 : 0);
    gfx_uniform_set_int(m_loc_mirror, 0);
    gfx_texture_bind(tex, 0);
    gfx_uniform_set_int(m_loc_tex, 0);

    gfx_state state = gfx_state_default();
    state.cull      = GFX_CULL_NONE;
    gfx_state_set(&state);
    gfx_draw(m_mesh, 6, 0);
    gfx_texture_bind(gfx_texture{0}, 0);
}

void ScreenRenderer::draw_mirror(gfx_texture tex, Vec3 center, Vec3 right, Vec3 up, const Mat4 &projection,
                                 const Mat4 &view)
{
    if (m_mesh.id == 0) return;
    gfx_shader_bind(m_shader);
    gfx_projection_set(projection.m);
    gfx_view_set(view.m);
    // The centre round the render origin in doubles, and a model that puts
    // the origin back, which gfx then takes off again (gfx.h): exact far out.
    double o[3];
    gfx_origin(o);
    gfx_model_set(mat4_translate(Vec3{o[0], o[1], o[2]}).m);
    const float c[3] = {(float)(center.x - o[0]), (float)(center.y - o[1]), (float)(center.z - o[2])},
                r[3] = {(float)right.x, (float)right.y, (float)right.z}, u[3] = {(float)up.x, (float)up.y, (float)up.z};
    // The screen's size, as a portal's opening reads its picture.
    const float screen[2] = {(float)gfx_screen_width(), (float)gfx_screen_height()};
    gfx_uniform_set_v3(m_loc_center, c);
    gfx_uniform_set_v3(m_loc_right, r);
    gfx_uniform_set_v3(m_loc_up, u);
    gfx_uniform_set_int(m_loc_has, tex.id != 0 ? 1 : 0);
    gfx_uniform_set_int(m_loc_plain, 0);
    gfx_uniform_set_int(m_loc_mirror, 1);
    gfx_uniform_set_v2(m_loc_screen, screen);
    gfx_texture_bind(tex, 0);
    gfx_uniform_set_int(m_loc_tex, 0);

    gfx_state state = gfx_state_default();
    state.cull      = GFX_CULL_NONE;
    gfx_state_set(&state);
    gfx_draw(m_mesh, 6, 0);
    gfx_texture_bind(gfx_texture{0}, 0);
}

} // namespace cnp
