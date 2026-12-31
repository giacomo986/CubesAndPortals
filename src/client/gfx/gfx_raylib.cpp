// raylib/rlgl implementation of gfx.h.
//
// This is the only translation unit in the client allowed to include raylib.h.
// It deliberately drives rlgl rather than raylib's high-level drawing: we own
// the render graph (DESIGN.md 2.2), so there is no foreign Draw3D to hook into
// and no reason to let raylib decide when matrices get uploaded.

#include "client/gfx/gfx.h"
#include "client/gfx/touch.h"

#include "core/diag/stack_dump.h"

#include <cmath>
#include <cstring>
#include <raylib.h>
#include <rlgl.h>

#include <algorithm>
#include <string>
#include <cstdio>
#include <cstdlib>
#include <unordered_map>
#include <utility>
#include <vector>

// GL core entry points raylib does not re-export. glEnable/glDisable have been
// in libGL since 1.0 and are part of the Linux OpenGL ABI, so declaring them is
// enough -- no loader, no GLAD, no second GL binding in the process
// (DESIGN.md 2.4). Anything newer than GL 1.2 must go through
// glfwGetProcAddress instead; the texture-array shim in M1 is the first case.
extern "C" {
void glEnable(unsigned int cap);
void glDisable(unsigned int cap);
void glFinish(void);
void glBindTexture(unsigned int target, unsigned int texture);
void glTexParameteri(unsigned int target, unsigned int pname, int param);
void glReadBuffer(unsigned int mode);
#ifdef __ANDROID__
// GLES 3 has no glDrawBuffer, only the plural; and no GLFW, EGL loads instead.
void glDrawBuffers(int n, const unsigned int *bufs);
void (*eglGetProcAddress(const char *name))(void);
#else
void glDrawBuffer(unsigned int mode);
void (*glfwGetProcAddress(const char *name))(void);
#endif
}
#ifdef __ANDROID__
static void glDrawBuffer(unsigned int mode) { glDrawBuffers(1, &mode); }
#define glfwGetProcAddress eglGetProcAddress
#endif

#define GL_CLIP_DISTANCE0 0x3000
#define GL_UNSIGNED_SHORT 0x1403
#define GL_SHORT          0x1402
#define GL_TEXTURE_2D           0x0DE1
#define GL_TEXTURE_MIN_FILTER   0x2801
#define GL_TEXTURE_MAX_LEVEL    0x813D
#define GL_TEXTURE_MAG_FILTER   0x2800
#define GL_TEXTURE_WRAP_S       0x2802
#define GL_TEXTURE_WRAP_T       0x2803
#define GL_LINEAR               0x2601
#define GL_CLAMP_TO_EDGE        0x812F
#define GL_TEXTURE_COMPARE_MODE 0x884C
#define GL_TEXTURE_COMPARE_FUNC 0x884D
#define GL_COMPARE_REF_TO_TEXTURE 0x884E
#define GL_LEQUAL               0x0203
#define GL_NONE                 0

namespace {

constexpr int kMaxClipPlanes = 5;

struct MeshEntry {
    unsigned int vao       = 0;
    unsigned int index_vbo = 0;
    bool         in_use    = false;
};

struct RtEntry {
    unsigned int fbo    = 0;
    unsigned int color  = 0;
    unsigned int depth  = 0;
    int          width  = 0;
    int          height = 0;
    bool         in_use = false;
};

// Uniform locations resolved once per shader. The names are a contract with
// shaders.h; a shader missing one simply gets -1 and the upload is skipped.
struct ShaderEntry {
    int loc_projection = -1;
    int loc_view       = -1;
    int loc_model      = -1;
    int loc_clip       = -1;
    int loc_clip_count = -1;
};

struct State {
    // Handle tables with free lists. Without the free list a destroyed handle
    // leaks its slot, and a renderer that recreates a chunk mesh whenever it
    // outgrows its buffer recreates them by the million over a long session --
    // which is what a ten-minute soak caught as a slow, steady climb in
    // resident memory.
    std::vector<MeshEntry> meshes;
    std::vector<uint32_t>  free_meshes;
    std::vector<RtEntry>   rts;
    std::vector<uint32_t>  free_rts;
    std::unordered_map<unsigned int, ShaderEntry> shaders;

    float projection[16] = {1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1};
    float view[16]       = {1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1};
    float model[16]      = {1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1};
    double model_t[3]    = {0.0, 0.0, 0.0};   // its translation, exact (gfx_model_set_exact)

    double origin[3] = {0.0, 0.0, 0.0};   // gfx.h, render origin
    bool   view_rel  = false;             // the view already takes points minus origin

    double clip_planes[kMaxClipPlanes * 4] = {};   // in the world, d in doubles
    int   clip_count = 0;

    bool         present = true;
    unsigned int current_shader = 0;
    int          screen_w = 0;
    int          screen_h = 0;
    int          rt_depth = 0;    // >0 while a render target is bound
    int          rt_w = 0, rt_h = 0;   // and its size

    // The game's own resolution, when it is not the window's: the whole frame,
    // HUD included, goes into `frame` and is scaled to the window at the end.
    int    want_w = 0, want_h = 0;   // 0 is the window's
    gfx_rt frame{0};
    int    fit_x = 0, fit_y = 0, fit_w = 0, fit_h = 0;   // where the image lands in the window
    bool   native = false;   // gfx_ui_native: the rest of this frame on the window itself
};

State g;

// raylib's Matrix names its fields by index (mN == row + 4*col, column major)
// but declares them in a different order than it stores them, and raymath
// reshuffles on upload. So a float[16] column-major array maps element-for-
// element onto mN, and this conversion has to be written out field by field:
// a memcpy compiles and silently transposes.
Matrix to_raylib(const float m[16])
{
    Matrix r;
    r.m0  = m[0];  r.m1  = m[1];  r.m2  = m[2];  r.m3  = m[3];
    r.m4  = m[4];  r.m5  = m[5];  r.m6  = m[6];  r.m7  = m[7];
    r.m8  = m[8];  r.m9  = m[9];  r.m10 = m[10]; r.m11 = m[11];
    r.m12 = m[12]; r.m13 = m[13]; r.m14 = m[14]; r.m15 = m[15];
    return r;
}

int gl_type_of(gfx_attr_type t)
{
    switch (t) {
        case GFX_ATTR_F32: return RL_FLOAT;
        case GFX_ATTR_U8:  return RL_UNSIGNED_BYTE;
        case GFX_ATTR_U16: return GL_UNSIGNED_SHORT;
        case GFX_ATTR_I16: return GL_SHORT;
    }
    return RL_FLOAT;
}

int rl_pixel_format(gfx_pixel_format f)
{
    return (f == GFX_PF_R8) ? RL_PIXELFORMAT_UNCOMPRESSED_GRAYSCALE
                            : RL_PIXELFORMAT_UNCOMPRESSED_R8G8B8A8;
}

ShaderEntry &shader_entry(unsigned int id)
{
    auto it = g.shaders.find(id);
    if (it != g.shaders.end()) return it->second;

    ShaderEntry e;
    e.loc_projection = rlGetLocationUniform(id, "uProjection");
    e.loc_view       = rlGetLocationUniform(id, "uView");
    e.loc_model      = rlGetLocationUniform(id, "uModel");
    e.loc_clip       = rlGetLocationUniform(id, "uClipPlanes");
    e.loc_clip_count = rlGetLocationUniform(id, "uClipCount");
    return g.shaders.emplace(id, e).first->second;
}

// Matrices and clip planes are pushed at draw time rather than when they are
// set. Our draws bypass rlgl's batch, so nothing else would ever upload them.
void flush_uniforms()
{
    if (g.current_shader == 0) return;
    const ShaderEntry &e = shader_entry(g.current_shader);

    float view[16], model[16], clip[kMaxClipPlanes * 4];
    if (g.view_rel) std::copy(g.view, g.view + 16, view);
    else            gfx_rel_matrix_at(g.view, g.origin, view);
    gfx_rel_place_exact(g.model, g.model_t, g.origin, model);
    for (int k = 0; k < g.clip_count; ++k) {
        const double *p = g.clip_planes + 4 * k;
        clip[4 * k] = (float)p[0], clip[4 * k + 1] = (float)p[1], clip[4 * k + 2] = (float)p[2];
        clip[4 * k + 3] = (float)(p[3] + p[0] * g.origin[0] + p[1] * g.origin[1] + p[2] * g.origin[2]);
    }
    if (e.loc_projection >= 0) rlSetUniformMatrix(e.loc_projection, to_raylib(g.projection));
    if (e.loc_view >= 0)       rlSetUniformMatrix(e.loc_view, to_raylib(view));
    if (e.loc_model >= 0)      rlSetUniformMatrix(e.loc_model, to_raylib(model));

    if (e.loc_clip >= 0 && g.clip_count > 0)
        rlSetUniform(e.loc_clip, clip, RL_SHADER_UNIFORM_VEC4, g.clip_count);
    if (e.loc_clip_count >= 0)
        rlSetUniform(e.loc_clip_count, &g.clip_count, RL_SHADER_UNIFORM_INT, 1);
}

} // namespace

// ---------------------------------------------------------------- lifecycle

bool gfx_init(const gfx_desc *desc)
{
    // ALWAYS_RUN, and it is not a preference. Without it raylib parks the frame
    // loop in glfwWaitEvents() the moment the window is minimised:
    //
    //     if (eventWaiting || (MINIMIZED && !ALWAYS_RUN)) glfwWaitEvents();
    //
    // glfwWaitEvents BLOCKS until an input event arrives, and a window nobody
    // is looking at gets none -- so the process stops dead, holding open
    // network sessions it no longer services. That is TODO.md OPEN-6: a hang
    // about once in fifty runs, more often on a busy desktop, that vanished
    // under every debugger pointed at it. It was caught by the watchdog with
    // _glfwWaitEventsX11 on the stack.
    //
    // A game that keeps rendering while minimised is a choice; a client that
    // keeps ANSWERING while minimised is not optional here, because the world
    // on the other end is somebody else's server and a session that stops
    // being serviced is a session that gets dropped.
    unsigned int flags = FLAG_WINDOW_ALWAYS_RUN;
    if (desc->vsync)   flags |= FLAG_VSYNC_HINT;
    if (desc->msaa > 0) flags |= FLAG_MSAA_4X_HINT;
    if (desc->resizable) flags |= FLAG_WINDOW_RESIZABLE;
    SetConfigFlags(flags);

#ifdef __ANDROID__
    // The whole screen, whatever was asked: 0 x 0 is raylib's "the display's
    // size". A 1920x1080 asked of a 2712x1220 phone came out letterboxed.
    InitWindow(0, 0, desc->title ? desc->title : "cubes and portals");
#else
    InitWindow(desc->width, desc->height, desc->title ? desc->title : "cubes and portals");
#endif
    if (!IsWindowReady()) return false;

    // A window the size of the screen does not fit ON the screen: the title bar
    // and the desktop's own panel are somewhere, and asking for exactly the
    // monitor's resolution puts the bottom of the game behind the taskbar with
    // no way to drag it out. Measured on a 1920x1080 desktop, which is exactly
    // the size this asks for by default.
    //
    // Only for a window somebody can resize. A measurement asks for the shape
    // it intends to measure and gets it, whatever monitor it is on, or the
    // numbers stop being comparable between machines.
    if (desc->resizable) {
        const int monitor = GetCurrentMonitor();
        const int mw      = GetMonitorWidth(monitor);
        const int mh      = GetMonitorHeight(monitor);

        // Nine tenths, which clears a panel on any edge and still fills the
        // screen. Centred afterwards, because a window that fits and is jammed
        // into a corner has only solved half of it.
        if (mw > 0 && mh > 0) {
            const int w = desc->width  < mw * 9 / 10 ? desc->width  : mw * 9 / 10;
            const int h = desc->height < mh * 9 / 10 ? desc->height : mh * 9 / 10;

            if (w != desc->width || h != desc->height) {
                SetWindowSize(w, h);
                SetWindowPosition((mw - w) / 2, (mh - h) / 2);
            }
        }
    }

    // No SetTargetFPS: exit criterion 3 is a frame-rate measurement, and a
    // frame limiter would make it meaningless.
    g.screen_w = GetScreenWidth();
    g.screen_h = GetScreenHeight();

    g.meshes.reserve(64);
    g.rts.reserve(16);
    return true;
}

void gfx_shutdown(void)
{
    CloseWindow();
}

// Back to what the game draws on outside a render target.
static void bind_frame(void)
{
    if (g.frame.id && !g.native) rlEnableFramebuffer(g.rts[g.frame.id - 1].fbo);
    else            rlDisableFramebuffer();
}

void gfx_set_resolution(int w, int h) { g.want_w = w, g.want_h = h; }

// Reads the window's size and sets up this frame's image, proportions kept
// (bars where the shapes differ). The mouse is mapped here too, so every caller
// of plat_mouse_position gets the game's pixels without knowing about any of it.
static void frame_setup(void)
{
    g.native = false;
    const int win_w = GetRenderWidth(), win_h = GetRenderHeight();
    const bool want = g.want_w > 0 && g.want_h > 0 && (g.want_w != win_w || g.want_h != win_h);
    if (g.frame.id && (!want || gfx_rt_width(g.frame) != g.want_w || gfx_rt_height(g.frame) != g.want_h)) {
        gfx_rt_destroy(g.frame);
        g.frame = gfx_rt{0};
    }
    if (want && !g.frame.id) g.frame = gfx_rt_create(g.want_w, g.want_h, true);

    if (g.frame.id) {
        g.screen_w = g.want_w, g.screen_h = g.want_h;
        const float fit = std::min((float)win_w / g.screen_w, (float)win_h / g.screen_h);
        g.fit_w = (int)(g.screen_w * fit), g.fit_h = (int)(g.screen_h * fit);
        g.fit_x = (win_w - g.fit_w) / 2, g.fit_y = (win_h - g.fit_h) / 2;
        SetMouseOffset(-g.fit_x, -g.fit_y);
        SetMouseScale((float)g.screen_w / g.fit_w, (float)g.screen_h / g.fit_h);
        bind_frame();
        rlViewport(0, 0, g.screen_w, g.screen_h);
    } else {
        g.screen_w = GetScreenWidth(), g.screen_h = GetScreenHeight();
        SetMouseOffset(0, 0);
        SetMouseScale(1.0f, 1.0f);
    }
    // raylib's own ortho (the debug text's) is the window's until told otherwise.
    rlMatrixMode(RL_PROJECTION);
    rlLoadIdentity();
    rlOrtho(0.0, g.screen_w, g.screen_h, 0.0, 0.0, 1.0);
    rlMatrixMode(RL_MODELVIEW);
}

// The image onto the window, smoothed: rlBlitFramebuffer only does nearest.
static void frame_present(void)
{
    if (!g.frame.id || g.native) return;
    using Blit = void (*)(int, int, int, int, int, int, int, int, unsigned int, unsigned int);
    static const Blit blit = (Blit)glfwGetProcAddress("glBlitFramebuffer");
    rlDrawRenderBatchActive();
    rlDisableScissorTest();   // a blit obeys it, and so does the clear
    rlDisableFramebuffer();
    rlColorMask(true, true, true, true);
    rlClearColor(0, 0, 0, 255);
    rlClearScreenBuffers();   // the bars
    rlBindFramebuffer(RL_READ_FRAMEBUFFER, g.rts[g.frame.id - 1].fbo);
    blit(0, 0, g.screen_w, g.screen_h, g.fit_x, g.fit_y, g.fit_x + g.fit_w, g.fit_y + g.fit_h,
         0x4000 /* GL_COLOR_BUFFER_BIT */, 0x2601 /* GL_LINEAR */);
    rlDisableFramebuffer();
    rlViewport(0, 0, GetRenderWidth(), GetRenderHeight());
}

void gfx_ui_native(void)
{
    if (!g.frame.id || g.native) return;
    frame_present();
    g.native   = true;
    g.screen_w = GetScreenWidth(), g.screen_h = GetScreenHeight();
    SetMouseOffset(0, 0);
    SetMouseScale(1.0f, 1.0f);
    rlMatrixMode(RL_PROJECTION);
    rlLoadIdentity();
    rlOrtho(0.0, g.screen_w, g.screen_h, 0.0, 0.0, 1.0);
    rlMatrixMode(RL_MODELVIEW);
}

static bool   g_measure = false;
static double g_frame_t0 = 0.0, g_frame_cost = 0.0;

void   gfx_measure_frames(bool on) { g_measure = on, g_frame_cost = 0.0; }
double gfx_frame_cost_ms(void) { return g_frame_cost; }

void gfx_begin_frame(void)
{
    g_frame_t0 = GetTime();
    // The window may have been dragged since the last frame. Read once, here,
    // so everything downstream in this frame agrees about how big the screen
    // is -- asking raylib again halfway through a frame is how a projection and
    // a viewport come to be built from two different sizes.
    g.screen_w = GetScreenWidth();
    g.screen_h = GetScreenHeight();

    // One store, once a frame: the watchdog's definition of "still moving".
    // Here rather than in each of the twelve run_* loops, because a loop that
    // forgot to say it was alive would be a watchdog firing on a healthy
    // process, which is worse than no watchdog.
    cnp::watchdog_beat();

    BeginDrawing();
    frame_setup();
#ifdef __ANDROID__
    touch_update();
    keyboard_update();
#endif
}

#ifdef __ANDROID__
void gfx_frame_map(float *ox, float *oy, float *sx, float *sy)
{
    const bool frame = g.frame.id != 0 && !g.native;
    *ox = frame ? (float)g.fit_x : 0.0f;
    *oy = frame ? (float)g.fit_y : 0.0f;
    *sx = frame ? (float)g.screen_w / (float)g.fit_w : 1.0f;
    *sy = frame ? (float)g.screen_h / (float)g.fit_h : 1.0f;
}
#endif

void gfx_end_frame(void)
{
#ifdef __ANDROID__
    // The controls over everything, in the frame's pixels: whatever the HUD
    // left bound, the plain 2D state again.
    rlDrawRenderBatchActive();
    bind_frame();
    rlViewport(0, 0, g.screen_w, g.screen_h);
    rlDisableDepthTest();
    rlDisableBackfaceCulling();
    rlMatrixMode(RL_PROJECTION);
    rlLoadIdentity();
    rlOrtho(0.0, g.screen_w, g.screen_h, 0.0, 0.0, 1.0);
    rlMatrixMode(RL_MODELVIEW);
    rlLoadIdentity();
    touch_draw();
    rlDrawRenderBatchActive();
#endif
    frame_present();
    if (g_measure) {
        rlDrawRenderBatchActive();
        glFinish();
        g_frame_cost = (GetTime() - g_frame_t0) * 1000.0;
    }
    if (g.present) {
        EndDrawing();
        return;
    }
    // Everything EndDrawing does except handing the image to the compositor.
    // Input still has to be pumped or the window stops responding.
    rlDrawRenderBatchActive();
    PollInputEvents();
}

void gfx_set_present(bool enabled) { g.present = enabled; }
void gfx_open_url(const char *url) { OpenURL(url); }

void gfx_finish(void) { glFinish(); }

void gfx_viewport(int x, int y, int w, int h)
{
    rlViewport(x, y, w, h);
}

void gfx_scissor(int x, int y, int w, int h)
{
    rlDrawRenderBatchActive();
    rlEnableScissorTest();
    rlScissor(x, y, w, h);
}

void gfx_scissor_off(void)
{
    rlDrawRenderBatchActive();
    rlDisableScissorTest();
}

void gfx_clear(float r, float gg, float b, float a, bool depth)
{
    // rlgl only offers a combined colour+depth clear, so `depth` is accepted
    // for the interface's sake and ignored here. A backend with finer control
    // (sokol, raw GL) can honour it without changing any caller.
    (void)depth;

    // Depth writes ON first, because a clear obeys the depth mask: with writes
    // disabled, glClear leaves the depth buffer exactly as it was and says
    // nothing. The HUD pass turns depth off for its text and leaves it off at
    // the end of a frame, so the next frame's clear kept the PREVIOUS frame's
    // depth -- geometry failing the test against a scene that is no longer
    // there. It stayed invisible because the portal pass ran first and set the
    // default state on its way in; the frame that skipped that pass (a one-way
    // portal seen from behind) is what finally showed it, as a torn ground and
    // a world half missing. See docs/archive/M5_FINDINGS.md 13.6.
    //
    // Leaving writes enabled afterwards is the honest default: it is what
    // gfx_state_default says, and a caller wanting them off sets its own state
    // after the clear, which is the order everything here already uses.
    rlEnableDepthMask();

    rlClearColor((unsigned char)(r * 255.0f), (unsigned char)(gg * 255.0f),
                 (unsigned char)(b * 255.0f), (unsigned char)(a * 255.0f));
    rlClearScreenBuffers();
}

int gfx_screen_width(void)  { return g.screen_w; }
int gfx_screen_height(void) { return g.screen_h; }

unsigned char *gfx_read_screen(int *out_w, int *out_h)
{
    // Flush first, or the read races whatever is still queued.
    rlDrawRenderBatchActive();
    if (out_w) *out_w = g.screen_w;
    if (out_h) *out_h = g.screen_h;
    return rlReadScreenPixels(g.screen_w, g.screen_h);
}

unsigned char *gfx_read_target(gfx_rt rt, int *out_w, int *out_h)
{
    if (rt.id == 0 || rt.id > g.rts.size()) return nullptr;
    const RtEntry &e = g.rts[rt.id - 1];

    rlDrawRenderBatchActive();
    rlEnableFramebuffer(e.fbo);
    unsigned char *px = rlReadScreenPixels(e.width, e.height);
    bind_frame();
    rlViewport(0, 0, g.screen_w, g.screen_h);

    if (out_w) *out_w = e.width;
    if (out_h) *out_h = e.height;
    return px;
}

void gfx_free_pixels(unsigned char *pixels)
{
    // rlReadScreenPixels hands back a malloc'd buffer.
    std::free(pixels);
}

// ------------------------------------------------------------------ buffers

gfx_buffer gfx_buffer_create(const void *data, int size_bytes, bool dynamic, bool index)
{
    gfx_buffer b;
    b.id = index ? rlLoadVertexBufferElement(data, size_bytes, dynamic)
                 : rlLoadVertexBuffer(data, size_bytes, dynamic);
    return b;
}

void gfx_buffer_update(gfx_buffer buf, const void *data, int size_bytes, int offset_bytes)
{
    rlUpdateVertexBuffer(buf.id, data, size_bytes, offset_bytes);
}

void gfx_buffer_destroy(gfx_buffer buf)
{
    if (buf.id) rlUnloadVertexBuffer(buf.id);
}

gfx_mesh gfx_mesh_create(const gfx_vertexlayout *layout, gfx_buffer vertex, gfx_buffer index)
{
    gfx_mesh m{0};

    const unsigned int vao = rlLoadVertexArray();
    if (!rlEnableVertexArray(vao)) {
        // No VAO support: the spike targets GL 3.3 core, where VAOs are
        // mandatory, so this is a hard failure rather than a fallback.
        TraceLog(LOG_ERROR, "gfx: VAOs unavailable, GL 3.3 core required");
        return m;
    }

    rlEnableVertexBuffer(vertex.id);
    for (int i = 0; i < layout->attr_count; ++i) {
        const gfx_attr &a = layout->attrs[i];
        rlSetVertexAttribute((unsigned int)a.location, a.count, gl_type_of(a.type),
                             a.normalized, layout->stride, a.offset);
        rlEnableVertexAttribute((unsigned int)a.location);
    }
    if (index.id) rlEnableVertexBufferElement(index.id);
    rlDisableVertexArray();

    MeshEntry e;
    e.vao       = vao;
    e.index_vbo = index.id;
    e.in_use    = true;

    if (!g.free_meshes.empty()) {
        m.id = g.free_meshes.back();
        g.free_meshes.pop_back();
        g.meshes[m.id - 1] = e;
    } else {
        g.meshes.push_back(e);
        m.id = (uint32_t)g.meshes.size();   // handle is 1-based; 0 stays invalid
    }
    return m;
}

void gfx_mesh_destroy(gfx_mesh mesh)
{
    if (mesh.id == 0 || mesh.id > g.meshes.size()) return;
    MeshEntry &e = g.meshes[mesh.id - 1];
    if (!e.in_use) return;
    rlUnloadVertexArray(e.vao);
    e.in_use = false;
    g.free_meshes.push_back(mesh.id);
}

// ----------------------------------------------------------------- textures

unsigned char *gfx_image_decode_rgba(const void *bytes, int size, int *w, int *h)
{
    if (bytes == nullptr || size <= 0) return nullptr;

    // The extension tells raylib which decoder to use; the bytes are the file.
    const unsigned char *head = (const unsigned char *)bytes;
    const bool           jpeg = size > 3 && head[0] == 0xFF && head[1] == 0xD8 && head[2] == 0xFF;
    Image img = LoadImageFromMemory(jpeg ? ".jpg" : ".png", head, size);
    if (img.data == nullptr || img.width <= 0 || img.height <= 0) return nullptr;

    // Whatever it was, it comes out RGBA8: the atlas has one layout and a
    // caller should not have to branch on what a file happened to be saved as.
    if (img.format != PIXELFORMAT_UNCOMPRESSED_R8G8B8A8)
        ImageFormat(&img, PIXELFORMAT_UNCOMPRESSED_R8G8B8A8);

    if (w) *w = img.width;
    if (h) *h = img.height;
    return (unsigned char *)img.data;   // freed by gfx_image_free
}

void gfx_image_free(unsigned char *pixels)
{
    if (pixels) MemFree(pixels);
}

gfx_texture gfx_texture_create(const void *pixels, int w, int h, gfx_pixel_format fmt,
                               gfx_filter filter)
{
    gfx_texture t;
    // One level uploaded; the mip chain, when asked for, is generated after.
    t.id = rlLoadTexture(pixels, w, h, rl_pixel_format(fmt), 1);
    if (t.id) gfx_texture_filter(t, w, h, fmt, filter);
    return t;
}

gfx_texture gfx_texture_reserve(int w, int h, gfx_pixel_format fmt)
{
    return gfx_texture{rlLoadTexture(nullptr, w, h, rl_pixel_format(fmt), 1)};
}

void gfx_texture_filter(gfx_texture t, int w, int h, gfx_pixel_format fmt, gfx_filter filter)
{
    if (filter == GFX_FILTER_NEAREST_MIP) {
        int levels = 1;
        rlGenTextureMipmaps(t.id, w, h, rl_pixel_format(fmt), &levels);
        rlTextureParameters(t.id, RL_TEXTURE_MIN_FILTER, RL_TEXTURE_FILTER_NEAREST_MIP_LINEAR);
        rlTextureParameters(t.id, RL_TEXTURE_MAG_FILTER, RL_TEXTURE_FILTER_NEAREST);
    } else if (filter == GFX_FILTER_LINEAR_MIP) {
        int levels = 1;
        rlGenTextureMipmaps(t.id, w, h, rl_pixel_format(fmt), &levels);
        rlTextureParameters(t.id, RL_TEXTURE_MIN_FILTER, RL_TEXTURE_FILTER_MIP_LINEAR);
        rlTextureParameters(t.id, RL_TEXTURE_MAG_FILTER, RL_TEXTURE_FILTER_LINEAR);
        rlTextureParameters(t.id, RL_TEXTURE_FILTER_ANISOTROPIC, 8);
    } else if (filter == GFX_FILTER_PIXELS) {
        int levels = 1;
        rlGenTextureMipmaps(t.id, w, h, rl_pixel_format(fmt), &levels);
        rlTextureParameters(t.id, RL_TEXTURE_MIN_FILTER, RL_TEXTURE_FILTER_MIP_LINEAR);
        rlTextureParameters(t.id, RL_TEXTURE_MAG_FILTER, RL_TEXTURE_FILTER_NEAREST);
        glBindTexture(GL_TEXTURE_2D, t.id);
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAX_LEVEL, 2);
        glBindTexture(GL_TEXTURE_2D, 0);
    } else {
        const int f = (filter == GFX_FILTER_LINEAR) ? RL_TEXTURE_FILTER_LINEAR
                                                    : RL_TEXTURE_FILTER_NEAREST;
        rlTextureParameters(t.id, RL_TEXTURE_MIN_FILTER, f);
        rlTextureParameters(t.id, RL_TEXTURE_MAG_FILTER, f);
    }
}

void gfx_texture_update(gfx_texture tex, const void *pixels, int x, int y, int w, int h,
                        gfx_pixel_format fmt)
{
    rlUpdateTexture(tex.id, x, y, w, h, rl_pixel_format(fmt), pixels);
}

void gfx_texture_destroy(gfx_texture tex)
{
    if (tex.id) rlUnloadTexture(tex.id);
}

void gfx_texture_bind(gfx_texture tex, int slot)
{
    rlActiveTextureSlot(slot);
    rlEnableTexture(tex.id);
}

gfx_texture gfx_texture_array_create(const void *pixels, int w, int h, int layers,
                                     gfx_pixel_format fmt, gfx_filter filter)
{
    // GL_TEXTURE_2D_ARRAY needs glTexImage3D, which is GL 1.2+ and therefore
    // must come through glfwGetProcAddress rather than a bare declaration.
    // M1 owns that shim; M0 has one texture and does not need it.
    (void)pixels; (void)w; (void)h; (void)layers; (void)fmt; (void)filter;
    TraceLog(LOG_WARNING, "gfx: texture arrays not implemented before M1");
    gfx_texture t{0};
    return t;
}

// ------------------------------------------------------------------ shaders

#ifdef __ANDROID__
// Our shaders are GLSL 3.30, made GLSL ES 3.00 here rather than written twice.
// The headers differ by a line and the precisions ES wants. The clip distances
// are DESIGN.md 2.4's road B: GLES 3 has no gl_ClipDistance short of an
// extension nobody guarantees, so the vertex shader hands the same five
// distances down as a varying and the fragment shader discards where one is
// below zero. Interpolated linearly, as the clipper would; it only costs
// early-z on the passes that clip.
static std::string gles_source(const char *src, bool vertex, bool clips)
{
    static const std::string from = "#version 330 core";
    std::string s = src;
    const size_t v = s.find(from);
    if (v == std::string::npos) return s;   // not one of ours
    std::string head = "#version 300 es\n"
                       "precision highp float;\nprecision highp int;\n"
                       "precision highp sampler2DArray;\nprecision highp sampler2DShadow;\n";
    if (vertex) {
        for (size_t at; (at = s.find("out float gl_ClipDistance[5];")) != std::string::npos;)
            s.erase(at, 29);
        for (size_t at; (at = s.find("gl_ClipDistance[")) != std::string::npos;)
            s.replace(at, 16, "cnpClip[");
        if (clips) head += "out float cnpClip[5];\n";
    } else if (clips) {
        head += "in float cnpClip[5];\n";
        const size_t m = s.find("void main()");
        const size_t b = m == std::string::npos ? m : s.find('{', m);
        if (b != std::string::npos)
            s.insert(b + 1, "\n    for (int k_ = 0; k_ < 5; ++k_) if (cnpClip[k_] < 0.0) discard;");
    }
    s.replace(v, from.size(), head);
    return s;
}
#endif

gfx_shader gfx_shader_create(const char *vs_source, const char *fs_source)
{
    gfx_shader s;
#ifdef __ANDROID__
    const bool        clips = std::strstr(vs_source, "gl_ClipDistance") != nullptr;
    const std::string vs = gles_source(vs_source, true, clips);
    const std::string fs = gles_source(fs_source, false, clips);
    s.id = rlLoadShaderProgram(vs.c_str(), fs.c_str());
#else
    s.id = rlLoadShaderProgram(vs_source, fs_source);
#endif
    return s;
}

void gfx_shader_destroy(gfx_shader shader)
{
    if (!shader.id) return;
    g.shaders.erase(shader.id);
    rlUnloadShaderProgram(shader.id);
}

void gfx_shader_bind(gfx_shader shader)
{
    g.current_shader = shader.id;
    rlEnableShader(shader.id);
}

void gfx_shader_bind_default(void)
{
    // Flush first: whatever is queued was recorded expecting the shader that is
    // current right now, not the default one.
    rlDrawRenderBatchActive();
    rlSetShader(rlGetShaderIdDefault(), rlGetShaderLocsDefault());
    g.current_shader = 0;
}

// ----------------------------------------------------------------------- 2D
//
// Driven through rlgl like everything else in this file, and not through
// raylib's DrawRectangle/DrawTexturePro: those set up their own matrices, and
// the whole point of gfx_2d_begin is that ONE ortho is installed and everything
// after it lands in the same space -- including anything drawn into a render
// target, which is where the gate reads it back from.
//
// Text is the exception and it is a deliberate one: raylib's font atlas, its
// glyph metrics and its codepoint handling are a thousand lines nobody here
// wants to own, and DrawTextEx feeds the same rlgl batch, so it lands in our
// ortho like everything else.

namespace {

// Everything gfx_2d_begin turned off, so gfx_2d_end can put it back rather than
// leaving the pipeline in a state the next 3D pass has to guess at.
struct Gfx2dState {
    bool active   = false;
    int  width    = 0;
    int  height   = 0;
    bool scissored = false;
};

Gfx2dState g_2d;

} // namespace

void gfx_2d_begin(int width, int height)
{
    if (g_2d.active) return;

    // The batch is flushed and the default shader put back for the same reason
    // gfx_shader_bind_default exists: one of ours left bound feeds our vertex
    // layout to rlgl's shader, and the result is garbage rather than an error.
    gfx_shader_bind_default();

    rlMatrixMode(RL_PROJECTION);
    rlPushMatrix();
    rlLoadIdentity();
    // Top-left origin: near-plane last two arguments are rlgl's, and the flip
    // is the second and third -- 0 at the top, `height` at the bottom.
    rlOrtho(0.0, (double)width, (double)height, 0.0, -1.0, 1.0);

    rlMatrixMode(RL_MODELVIEW);
    rlPushMatrix();
    rlLoadIdentity();

    rlDisableDepthTest();
    rlEnableColorBlend();
    rlSetBlendMode(RL_BLEND_ALPHA);

    g_2d.active    = true;
    g_2d.width     = width;
    g_2d.height    = height;
    g_2d.scissored = false;
}

void gfx_2d_end(void)
{
    if (!g_2d.active) return;

    rlDrawRenderBatchActive();

    if (g_2d.scissored) {
        rlDisableScissorTest();
        g_2d.scissored = false;
    }

    rlMatrixMode(RL_MODELVIEW);
    rlPopMatrix();
    rlMatrixMode(RL_PROJECTION);
    rlPopMatrix();
    rlMatrixMode(RL_MODELVIEW);

    rlEnableDepthTest();
    g_2d.active = false;
}

void gfx_2d_rect(float x, float y, float w, float h, const float rgba[4])
{
    if (!g_2d.active || w <= 0.0f || h <= 0.0f) return;

    // rlgl's untextured path is a white 1x1 texture, not a separate shader:
    // binding it is what makes a coloured quad come out the colour it was
    // given rather than whatever was bound last.
    rlSetTexture(rlGetTextureIdDefault());
    rlBegin(RL_QUADS);
    rlColor4f(rgba[0], rgba[1], rgba[2], rgba[3]);
    rlNormal3f(0.0f, 0.0f, 1.0f);
    rlTexCoord2f(0.0f, 0.0f); rlVertex2f(x,     y);
    rlTexCoord2f(0.0f, 1.0f); rlVertex2f(x,     y + h);
    rlTexCoord2f(1.0f, 1.0f); rlVertex2f(x + w, y + h);
    rlTexCoord2f(1.0f, 0.0f); rlVertex2f(x + w, y);
    rlEnd();
    rlSetTexture(0);
}

void gfx_2d_image(gfx_texture tex, float u, float v, float uw, float vh,
                  float x, float y, float w, float h, const float rgba[4])
{
    if (!g_2d.active || tex.id == 0 || w <= 0.0f || h <= 0.0f) return;

    const float u0 = u, v0 = v;
    const float u1 = u + uw, v1 = v + vh;

    rlSetTexture(tex.id);
    rlBegin(RL_QUADS);
    rlColor4f(rgba[0], rgba[1], rgba[2], rgba[3]);
    rlNormal3f(0.0f, 0.0f, 1.0f);
    rlTexCoord2f(u0, v0); rlVertex2f(x,     y);
    rlTexCoord2f(u0, v1); rlVertex2f(x,     y + h);
    rlTexCoord2f(u1, v1); rlVertex2f(x + w, y + h);
    rlTexCoord2f(u1, v0); rlVertex2f(x + w, y);
    rlEnd();
    rlSetTexture(0);
}

void gfx_2d_scissor(float x, float y, float w, float h)
{
    if (!g_2d.active) return;

    rlDrawRenderBatchActive();   // what is queued belongs to the old clip

    if (w <= 0.0f || h <= 0.0f) {
        if (g_2d.scissored) rlDisableScissorTest();
        g_2d.scissored = false;
        return;
    }

    // GL's scissor box is bottom-up in the CURRENT framebuffer, so the flip is
    // against the height this pass was begun with rather than the window's --
    // inside a render target those are not the same number.
    const int gy = g_2d.height - (int)(y + h);
    rlEnableScissorTest();
    rlScissor((int)x, gy, (int)w, (int)h);
    g_2d.scissored = true;
}

void gfx_2d_circle(float cx, float cy, float radius, const float rgba[4])
{
    if (!g_2d.active || radius <= 0.0f) return;
    const Color c{(unsigned char)(rgba[0] * 255.0f), (unsigned char)(rgba[1] * 255.0f),
                  (unsigned char)(rgba[2] * 255.0f), (unsigned char)(rgba[3] * 255.0f)};
    DrawCircleV(Vector2{cx, cy}, radius, c);
}

float gfx_2d_text(const char *text, float x, float y, float size, const float rgba[4])
{
    if (!g_2d.active || text == nullptr) return 0.0f;

    const Font  font = GetFontDefault();
    const Color c{(unsigned char)(rgba[0] * 255.0f), (unsigned char)(rgba[1] * 255.0f),
                  (unsigned char)(rgba[2] * 255.0f), (unsigned char)(rgba[3] * 255.0f)};

    // Spacing scaled with the size, which is what raylib's own DrawText does;
    // passing zero gives letters that touch at any size above the font's own.
    const float spacing = size / 10.0f;
    DrawTextEx(font, text, Vector2{x, y}, size, spacing, c);
    return MeasureTextEx(font, text, size, spacing).x;
}

// ----------------------------------------------------------------------- 3D text
//
// The 2D font's glyphs, as quads in the world: the same atlas, the same
// advance and spacing DrawTextEx uses (rtext.c), so a sign reads like the hud.
// Through rlgl's batch with the pass's matrices loaded for the length of the
// call, and flushed before they are put back.

namespace {

constexpr float kLineGap = 1.25f;   // a line's step, in line heights

// Each line of `text` (at '\n'), as a view into it.
std::vector<std::pair<const char *, int>> text_lines(const char *text)
{
    std::vector<std::pair<const char *, int>> out;
    const char *start = text;
    for (const char *c = text;; ++c) {
        if (*c == '\n' || *c == 0) {
            out.emplace_back(start, (int)(c - start));
            if (*c == 0) break;
            start = c + 1;
        }
    }
    return out;
}

// One line's width at `size`, in the units of `size`, as DrawTextEx lays it.
float line_width(const Font &font, const char *s, int n, float size)
{
    const float scale = size / (float)font.baseSize, spacing = size / 10.0f;
    float       w = 0.0f;
    int         count = 0;
    for (int i = 0; i < n;) {
        int       bytes = 0;
        const int cp    = GetCodepointNext(s + i, &bytes);
        if (bytes <= 0) break;
        i += bytes;
        const int   glyph = GetGlyphIndex(font, cp);
        const float adv = font.glyphs[glyph].advanceX != 0 ? (float)font.glyphs[glyph].advanceX : font.recs[glyph].width;
        w += adv * scale + spacing;
        ++count;
    }
    return count > 0 ? w - spacing : 0.0f;
}

} // namespace

float gfx_3d_text_width(const char *text, float size, int *lines)
{
    if (text == nullptr) {
        if (lines) *lines = 0;
        return 0.0f;
    }
    const Font font = GetFontDefault();
    const auto ls   = text_lines(text);
    float      w    = 0.0f;
    for (const auto &l : ls) w = std::max(w, line_width(font, l.first, l.second, size));
    if (lines) *lines = (int)ls.size();
    return w;
}

float gfx_3d_text(const char *text, const double center_at[3], const float right[3], const float up[3], float size,
                  const float rgba[4], const float projection[16], const float view[16])
{
    if (text == nullptr || *text == 0 || !(size > 0.0f)) return 0.0f;
    const Font  font  = GetFontDefault();
    const float scale = size / (float)font.baseSize, spacing = size / 10.0f;
    const auto  ls    = text_lines(text);

    gfx_shader_bind_default();
    rlDrawRenderBatchActive();
    // The pass's matrices in place of rlgl's own, and theirs back after. Not
    // through rlPushMatrix: in modelview mode that does not keep the matrix
    // but starts a transform applied to the vertices on the CPU, on a stack
    // the projection shares, and a second text in one pass came out nowhere.
    const Matrix was_projection = rlGetMatrixProjection();
    const Matrix was_view       = rlGetMatrixModelview();
    // Round the view's own origin (gfx.h): the corners from the centre moved
    // there, the view taking them from there.
    double o[3];
    float  rel_view[16], center[3];
    gfx_view_split(view, rel_view, o);
    for (int c = 0; c < 3; ++c) center[c] = (float)(center_at[c] - o[c]);
    rlSetMatrixProjection(to_raylib(projection));
    rlSetMatrixModelview(to_raylib(rel_view));
    rlEnableDepthTest();
    rlDisableDepthMask();
    rlEnableColorBlend();
    rlSetBlendMode(RL_BLEND_ALPHA);
    rlEnableBackfaceCulling();

    // A point of the text's plane, (px right, py down) from the block's top left.
    const float block_h = size * (kLineGap * (float)(ls.size() - 1) + 1.0f);
    float       widest  = 0.0f;
    auto at = [&](float px, float py, float half_w) {
        const float x = px - half_w, y = block_h * 0.5f - py;
        rlVertex3f(center[0] + right[0] * x + up[0] * y, center[1] + right[1] * x + up[1] * y,
                   center[2] + right[2] * x + up[2] * y);
    };
    const float tw = (float)font.texture.width, th = (float)font.texture.height;
    const unsigned char cr = (unsigned char)(std::clamp(rgba[0], 0.0f, 1.0f) * 255.0f),
                        cg = (unsigned char)(std::clamp(rgba[1], 0.0f, 1.0f) * 255.0f),
                        cb = (unsigned char)(std::clamp(rgba[2], 0.0f, 1.0f) * 255.0f),
                        ca = (unsigned char)(std::clamp(rgba[3], 0.0f, 1.0f) * 255.0f);
    for (size_t li = 0; li < ls.size(); ++li) {
        const char *s = ls[li].first;
        const int   n = ls[li].second;
        const float w = line_width(font, s, n, size);
        widest = std::max(widest, w);
        const float half_w = w * 0.5f, top = size * kLineGap * (float)li;
        float       pen = 0.0f;
        for (int i = 0; i < n;) {
            int       bytes = 0;
            const int cp    = GetCodepointNext(s + i, &bytes);
            if (bytes <= 0) break;
            i += bytes;
            const int       gi  = GetGlyphIndex(font, cp);
            const Rectangle rec = font.recs[gi];
            const float     adv = font.glyphs[gi].advanceX != 0 ? (float)font.glyphs[gi].advanceX : rec.width;
            if (cp != ' ' && cp != '\t') {
                const float pad = (float)font.glyphPadding;
                const float x0 = pen + ((float)font.glyphs[gi].offsetX - pad) * scale;
                const float y0 = top + ((float)font.glyphs[gi].offsetY - pad) * scale;
                const float x1 = x0 + (rec.width + 2.0f * pad) * scale;
                const float y1 = y0 + (rec.height + 2.0f * pad) * scale;
                const float u0 = (rec.x - pad) / tw, v0 = (rec.y - pad) / th;
                const float u1 = (rec.x + rec.width + pad) / tw, v1 = (rec.y + rec.height + pad) / th;
                rlCheckRenderBatchLimit(4);
                rlSetTexture(font.texture.id);
                rlBegin(RL_QUADS);
                rlColor4ub(cr, cg, cb, ca);
                // Counter-clockwise seen from the front: top left, bottom left,
                // bottom right, top right.
                rlTexCoord2f(u0, v0); at(x0, y0, half_w);
                rlTexCoord2f(u0, v1); at(x0, y1, half_w);
                rlTexCoord2f(u1, v1); at(x1, y1, half_w);
                rlTexCoord2f(u1, v0); at(x1, y0, half_w);
                rlEnd();
                rlSetTexture(0);
            }
            pen += adv * scale + spacing;
        }
    }

    rlDrawRenderBatchActive();
    rlSetMatrixProjection(was_projection);
    rlSetMatrixModelview(was_view);
    rlEnableDepthMask();
    return widest;
}

float gfx_2d_text_width(const char *text, float size)
{
    if (text == nullptr) return 0.0f;
    return MeasureTextEx(GetFontDefault(), text, size, size / 10.0f).x;
}

int gfx_uniform_location(gfx_shader shader, const char *name)
{
    return rlGetLocationUniform(shader.id, name);
}

void gfx_uniform_set_f(int loc, float v)
{
    if (loc >= 0) rlSetUniform(loc, &v, RL_SHADER_UNIFORM_FLOAT, 1);
}

void gfx_uniform_set_v2(int loc, const float v[2])
{
    if (loc >= 0) rlSetUniform(loc, v, RL_SHADER_UNIFORM_VEC2, 1);
}

void gfx_uniform_set_v3(int loc, const float v[3])
{
    if (loc >= 0) rlSetUniform(loc, v, RL_SHADER_UNIFORM_VEC3, 1);
}

void gfx_uniform_set_v4(int loc, const float v[4], int count)
{
    if (loc >= 0) rlSetUniform(loc, v, RL_SHADER_UNIFORM_VEC4, count);
}

void gfx_uniform_set_mat4(int loc, const float m[16])
{
    if (loc >= 0) rlSetUniformMatrix(loc, to_raylib(m));
}

void gfx_uniform_set_int(int loc, int v)
{
    if (loc >= 0) rlSetUniform(loc, &v, RL_SHADER_UNIFORM_INT, 1);
}

// ----------------------------------------------------------------- matrices

void gfx_projection_set(const float m[16]) { for (int i = 0; i < 16; ++i) g.projection[i] = m[i]; }
void gfx_view_set(const float m[16])
{
    gfx_view_split(m, g.view, g.origin);
    g.view_rel = true;
}

namespace {
struct NotedView {
    float  view[16], rel[16];
    double o[3];
};
NotedView g_noted[32];
int       g_noted_next = 0, g_noted_count = 0;
} // namespace

void gfx_view_note(const float view[16], const float rel[16], const double o[3])
{
    NotedView &n = g_noted[g_noted_next];
    std::copy(view, view + 16, n.view);
    std::copy(rel, rel + 16, n.rel);
    n.o[0] = o[0], n.o[1] = o[1], n.o[2] = o[2];
    g_noted_next  = (g_noted_next + 1) % 32;
    g_noted_count = std::min(g_noted_count + 1, 32);
}

void gfx_view_split(const float view[16], float rel[16], double o[3])
{
    for (int k = 1; k <= g_noted_count; ++k) {
        const NotedView &n = g_noted[(g_noted_next - k + 32) % 32];
        if (std::memcmp(n.view, view, sizeof n.view) != 0) continue;
        std::copy(n.rel, n.rel + 16, rel);
        o[0] = n.o[0], o[1] = n.o[1], o[2] = n.o[2];
        return;
    }
    gfx_origin_of(view, o);
    gfx_rel_matrix_at(view, o, rel);
}

void gfx_view_set_rel(const float m[16], const double o[3])
{
    for (int i = 0; i < 16; ++i) g.view[i] = m[i];
    for (int c = 0; c < 3; ++c) g.origin[c] = o[c];
    g.view_rel = true;
}

// ------------------------------------------------------------ render origin

void gfx_origin(double o[3]) { o[0] = g.origin[0], o[1] = g.origin[1], o[2] = g.origin[2]; }

void gfx_origin_of(const float v[16], double o[3])
{
    // The eye of V = R T(-eye) is -R^T t; m[row + 4*col]. A view that is not
    // a camera (a sun's turn, the identity) has its eye at 0 or near it.
    for (int c = 0; c < 3; ++c) {
        double e = 0.0;
        for (int r = 0; r < 3; ++r) e -= (double)v[r + 4 * c] * (double)v[r + 12];
        o[c] = std::round(e / kRenderOriginStep) * kRenderOriginStep;
    }
}

void gfx_rel_point(const float p[3], float out[3])
{
    for (int c = 0; c < 3; ++c) out[c] = (float)((double)p[c] - g.origin[c]);
}

void gfx_rel_matrix_at(const float m[16], const double o[3], float out[16])
{
    for (int i = 0; i < 12; ++i) out[i] = m[i];
    for (int r = 0; r < 4; ++r)
        out[r + 12] = (float)((double)m[r + 12] + (double)m[r] * o[0] + (double)m[r + 4] * o[1] +
                              (double)m[r + 8] * o[2]);
}

void gfx_rel_matrix(const float m[16], float out[16]) { gfx_rel_matrix_at(m, g.origin, out); }

void gfx_rel_place_at(const float m[16], const double o[3], float out[16])
{
    for (int c = 0; c < 4; ++c) {
        for (int r = 0; r < 3; ++r) out[r + 4 * c] = (float)((double)m[r + 4 * c] - o[r] * (double)m[3 + 4 * c]);
        out[3 + 4 * c] = m[3 + 4 * c];
    }
}
void gfx_rel_place_exact(const float m[16], const double t[3], const double o[3], float out[16])
{
    gfx_rel_place_at(m, o, out);
    for (int r = 0; r < 3; ++r) {
        const double exact = (float)t[r] == m[12 + r] ? t[r] : (double)m[12 + r];
        out[12 + r] = (float)(exact - o[r] * (double)m[15]);
    }
}
void gfx_model_set(const float m[16])
{
    for (int i = 0; i < 16; ++i) g.model[i] = m[i];
    for (int r = 0; r < 3; ++r) g.model_t[r] = m[12 + r];
}
void gfx_model_set_exact(const float m[16], const double t[3])
{
    gfx_model_set(m);
    for (int r = 0; r < 3; ++r) g.model_t[r] = t[r];
}

// -------------------------------------------------------------- clip planes

void gfx_clip_planes_set(const float *planes_xyzw, int count)
{
    const double zero[3] = {0.0, 0.0, 0.0};
    gfx_clip_planes_set_at(planes_xyzw, count, zero);
}

int gfx_clip_planes_count(void) { return g.clip_count; }
void gfx_clip_planes_set_at(const float *planes_xyzw, int count, const double anchor[3])
{
    if (count > kMaxClipPlanes) count = kMaxClipPlanes;
    if (count < 0) count = 0;

    for (int i = 0; i < count; ++i) {
        const float *p = planes_xyzw + 4 * i;
        double      *q = g.clip_planes + 4 * i;
        q[0] = p[0], q[1] = p[1], q[2] = p[2];
        q[3] = (double)p[3] - ((double)p[0] * anchor[0] + (double)p[1] * anchor[1] + (double)p[2] * anchor[2]);
    }

    // Enable exactly the distances in use and disable the rest every time.
    // Leaving a stale GL_CLIP_DISTANCE enabled clips the next pass against a
    // plane it never asked for, which looks like geometry randomly missing.
#ifndef __ANDROID__   // there the shaders discard (gles_source)
    for (int i = 0; i < kMaxClipPlanes; ++i) {
        if (i < count) glEnable(GL_CLIP_DISTANCE0 + i);
        else           glDisable(GL_CLIP_DISTANCE0 + i);
    }
#endif
    g.clip_count = count;
}

// ------------------------------------------------------------ render targets

gfx_rt gfx_rt_create(int w, int h, bool with_depth)
{
    gfx_rt rt{0};

    RtEntry e;
    e.width  = w;
    e.height = h;
    e.fbo    = rlLoadFramebuffer();
    if (!e.fbo) return rt;

    rlEnableFramebuffer(e.fbo);

    e.color = rlLoadTexture(nullptr, w, h, RL_PIXELFORMAT_UNCOMPRESSED_R8G8B8A8, 1);
    rlTextureParameters(e.color, RL_TEXTURE_MIN_FILTER, RL_TEXTURE_FILTER_LINEAR);
    rlTextureParameters(e.color, RL_TEXTURE_MAG_FILTER, RL_TEXTURE_FILTER_LINEAR);
    rlFramebufferAttach(e.fbo, e.color, RL_ATTACHMENT_COLOR_CHANNEL0, RL_ATTACHMENT_TEXTURE2D, 0);

    if (with_depth) {
        // A renderbuffer, not a texture: nothing samples portal depth yet, and
        // renderbuffers are the cheaper attachment.
        e.depth = rlLoadTextureDepth(w, h, true);
        rlFramebufferAttach(e.fbo, e.depth, RL_ATTACHMENT_DEPTH, RL_ATTACHMENT_RENDERBUFFER, 0);
    }

    const bool complete = rlFramebufferComplete(e.fbo);
    bind_frame();
    if (!complete) {
        rlUnloadFramebuffer(e.fbo);
        return rt;
    }

    e.in_use = true;
    if (!g.free_rts.empty()) {
        rt.id = g.free_rts.back();
        g.free_rts.pop_back();
        g.rts[rt.id - 1] = e;
    } else {
        g.rts.push_back(e);
        rt.id = (uint32_t)g.rts.size();
    }
    return rt;
}

gfx_rt gfx_shadow_create(int size)
{
    gfx_rt rt{0};

    RtEntry e;
    e.width  = size;
    e.height = size;
    e.fbo    = rlLoadFramebuffer();
    if (!e.fbo) return rt;

    rlEnableFramebuffer(e.fbo);
    e.depth = rlLoadTextureDepth(size, size, false);
    glBindTexture(GL_TEXTURE_2D, e.depth);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_COMPARE_MODE, GL_COMPARE_REF_TO_TEXTURE);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_COMPARE_FUNC, GL_LEQUAL);
    glBindTexture(GL_TEXTURE_2D, 0);
    rlFramebufferAttach(e.fbo, e.depth, RL_ATTACHMENT_DEPTH, RL_ATTACHMENT_TEXTURE2D, 0);

    // No colour attachment, and GL 3.3 calls a framebuffer whose draw buffer
    // names a missing attachment incomplete. Bound again first: the attach
    // above leaves framebuffer 0 bound, and the window's draw buffer set to
    // none is a black window.
    rlEnableFramebuffer(e.fbo);
    glDrawBuffer(GL_NONE);
    glReadBuffer(GL_NONE);

    const bool complete = rlFramebufferComplete(e.fbo);
    bind_frame();
    if (!complete) {
        rlUnloadFramebuffer(e.fbo);
        return rt;
    }

    e.in_use = true;
    if (!g.free_rts.empty()) {
        rt.id = g.free_rts.back();
        g.free_rts.pop_back();
        g.rts[rt.id - 1] = e;
    } else {
        g.rts.push_back(e);
        rt.id = (uint32_t)g.rts.size();
    }
    return rt;
}

gfx_texture gfx_rt_depth(gfx_rt rt)
{
    gfx_texture t{0};
    if (rt.id == 0 || rt.id > g.rts.size()) return t;
    t.id = g.rts[rt.id - 1].depth;
    return t;
}

void gfx_rt_destroy(gfx_rt rt)
{
    if (rt.id == 0 || rt.id > g.rts.size()) return;
    RtEntry &e = g.rts[rt.id - 1];
    if (!e.in_use) return;
    rlUnloadFramebuffer(e.fbo);   // also drops its attachments
    e.in_use = false;
    g.free_rts.push_back(rt.id);
}

void gfx_rt_begin(gfx_rt rt)
{
    if (rt.id == 0 || rt.id > g.rts.size()) return;
    const RtEntry &e = g.rts[rt.id - 1];

    // Flush anything rlgl still has pending so it lands on the previous target
    // rather than this one.
    rlDrawRenderBatchActive();
    rlEnableFramebuffer(e.fbo);
    rlViewport(0, 0, e.width, e.height);
    g.rt_depth++;
    g.rt_w = e.width, g.rt_h = e.height;
}

int gfx_target_width(void)  { return g.rt_depth > 0 ? g.rt_w : g.screen_w; }
int gfx_target_height(void) { return g.rt_depth > 0 ? g.rt_h : g.screen_h; }

void gfx_rt_end(void)
{
    rlDrawRenderBatchActive();
    bind_frame();
    rlViewport(0, 0, g.screen_w, g.screen_h);
    if (g.rt_depth > 0) g.rt_depth--;
}

gfx_texture gfx_rt_texture(gfx_rt rt)
{
    gfx_texture t{0};
    if (rt.id == 0 || rt.id > g.rts.size()) return t;
    t.id = g.rts[rt.id - 1].color;
    return t;
}

int gfx_rt_width(gfx_rt rt)
{
    return (rt.id && rt.id <= g.rts.size()) ? g.rts[rt.id - 1].width : 0;
}

int gfx_rt_height(gfx_rt rt)
{
    return (rt.id && rt.id <= g.rts.size()) ? g.rts[rt.id - 1].height : 0;
}

// -------------------------------------------------------------------- state

gfx_state gfx_state_default(void)
{
    gfx_state s;
    s.depth_test  = true;
    s.depth_write = true;
    s.cull        = GFX_CULL_BACK;
    s.blend       = GFX_BLEND_NONE;
    s.color_mask[0] = s.color_mask[1] = s.color_mask[2] = s.color_mask[3] = true;
    return s;
}

void gfx_state_set(const gfx_state *state)
{
    if (state->depth_test) rlEnableDepthTest(); else rlDisableDepthTest();
    if (state->depth_write) rlEnableDepthMask(); else rlDisableDepthMask();

    if (state->cull == GFX_CULL_NONE) {
        rlDisableBackfaceCulling();
    } else {
        rlEnableBackfaceCulling();
        rlSetCullFace(state->cull == GFX_CULL_BACK ? RL_CULL_FACE_BACK : RL_CULL_FACE_FRONT);
    }

    if (state->blend == GFX_BLEND_NONE) {
        rlDisableColorBlend();
    } else {
        rlEnableColorBlend();
        // A change of mode makes rlgl draw what its own batch holds first, and
        // that ends in glUseProgram(0): the shader bound for the next draw --
        // the world's, for the glass after the opaque pass -- is gone, and the
        // draw goes out with no program and lands nowhere. Seen as glass that
        // was there one frame and not the next, in the test chambers both
        // directly and through portals (2026-11-02), whenever the batch held
        // anything (the debug text). Bound again here.
        rlSetBlendMode(state->blend == GFX_BLEND_ADD ? RL_BLEND_ADDITIVE : RL_BLEND_ALPHA);
        if (g.current_shader != 0) rlEnableShader(g.current_shader);
    }

    rlColorMask(state->color_mask[0], state->color_mask[1],
                state->color_mask[2], state->color_mask[3]);
}

// --------------------------------------------------------------------- draw

void gfx_draw(gfx_mesh mesh, int count, int offset)
{
    if (mesh.id == 0 || mesh.id > g.meshes.size()) return;
    const MeshEntry &e = g.meshes[mesh.id - 1];
    if (!e.in_use) return;

    flush_uniforms();
    rlEnableVertexArray(e.vao);
    if (e.index_vbo) rlDrawVertexArrayElements(offset, count, nullptr);
    else             rlDrawVertexArray(offset, count);
    rlDisableVertexArray();
}

void gfx_draw_instanced(gfx_mesh mesh, int count, int offset, int instances)
{
    if (mesh.id == 0 || mesh.id > g.meshes.size()) return;
    const MeshEntry &e = g.meshes[mesh.id - 1];
    if (!e.in_use) return;

    flush_uniforms();
    rlEnableVertexArray(e.vao);
    if (e.index_vbo) rlDrawVertexArrayElementsInstanced(offset, count, nullptr, instances);
    else             rlDrawVertexArrayInstanced(offset, count, instances);
    rlDisableVertexArray();
}
