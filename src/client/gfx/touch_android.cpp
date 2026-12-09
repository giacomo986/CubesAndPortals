// The touch controls (touch.h, docs/ANDROID.md "Touch controls"), as agreed on
// 2026-12-08 from what works elsewhere:
//
//   left of the screen  a joystick that is born under the thumb, W A S D, and
//                       Shift (sprint) pushed to the rim forward
//   right of it         a finger that drags turns the view; one that taps uses
//                       or places (the right button); one held still digs or
//                       hits (the left) for as long as it stays down
//   right edge          jump and down held, fly, the bag, the menu and the
//                       chat pressed; fire, the left button held, turning
//                       the view too as it is dragged
//   the hotbar          a slot touched is that slot's number key
//
// With the cursor freed in a world (a mod's board or table: chess, the cards)
// the fingers are the mouse again, a touch its left button, and one button
// stays where the menu's is: the right button, pressed while held, so the
// mods' right click (their menus) has a finger too.
//
// What the body does says which buttons there are (plat_touch_body): F only
// where it does something -- flies a body that may fly, or gets out of a cart
// or a kart, drawn then as a way out -- and in a kart the nitro, Shift held, on
// a button of its own, as the stick at its rim would be the throttle and the
// nitro at once; and R, back to the last checkpoint (games/track), over F.
//
// Drawn as shapes, not words: nothing to translate.
#ifdef __ANDROID__

#include "client/gfx/touch.h"

#include <raylib.h>
#include <rlgl.h>

#include <algorithm>
#include <cmath>
#include <utility>

namespace {

enum Role { kFree, kIgnored, kStick, kLook, kButton, kHotbar };

struct Finger {
    int     id   = -1;
    Role    role = kFree;
    Vector2 start{}, last{};
    double  t0      = 0.0;
    bool    moved   = false;   // past the tap's slack: a look, never a tap
    bool    digging = false;   // held still long enough: the left button
    int     button  = -1;
};
constexpr int kFingers = 10;
Finger        g_finger[kFingers];

enum { kJump, kDown, kFly, kBag, kMenu, kChat, kFire, kRight, kNitro, kBack, kButtonCount };
struct Button {
    plat_key key;
    bool     hold;   // held while the finger is, or pressed once
    float    cx = 0, cy = 0, r = 0;   // window pixels, laid out each frame
};
Button g_button[kButtonCount] = {
    {PLAT_KEY_SPACE, true}, {PLAT_KEY_CTRL, true}, {PLAT_KEY_F, false},
    {PLAT_KEY_E, false},    {PLAT_KEY_ESC, false},
    {PLAT_KEY_COUNT, false},   // the chat: a 't' typed (keyboard_push), as the chat opens with
    {PLAT_KEY_COUNT, true},    // fire: the left button, held; dragged, it also turns the view
    {PLAT_KEY_COUNT, true},    // the right button, with the cursor freed (free_play)
    {PLAT_KEY_SHIFT, true},    // a kart's nitro, held
    {PLAT_KEY_R, false},       // a kart's way back to the last checkpoint
};

constexpr float kTapSeconds  = 0.30f;   // a finger up sooner than this, unmoved, is a tap
constexpr float kHoldSeconds = 0.35f;   // and one still down after this, unmoved, digs
constexpr float kSlack       = 0.025f;  // of the screen's height: what still counts as unmoved
constexpr float kStickRadius = 0.13f;   // of the height
constexpr float kStickDead   = 0.35f;   // of the radius, before a direction is a key

bool    g_grabbed = false, g_free = false;
bool    g_down[PLAT_KEY_COUNT] = {}, g_was[PLAT_KEY_COUNT] = {};
bool    g_mdown[2] = {}, g_mwas[2] = {};
int     g_tap = 0;   // frames left of a tap's right button
float   g_look_dx = 0.0f, g_look_dy = 0.0f;
bool    g_stick = false;
Vector2 g_stick_at{}, g_stick_vec{};

// Where the hotbar was drawn, in the frame's pixels; set by the world's HUD
// each frame it draws (plat_touch_hotbar), which is also how this knows a
// world is on the screen at all.
// With the mapping from window to drawn pixels as it was when the bar was drawn.
struct Hotbar { float x = 0, y = 0, slot = 0, pad = 0; int slots = 0; float ox = 0, oy = 0, sx = 1, sy = 1; };
Hotbar g_bar, g_bar_next;
bool   g_world = false, g_world_next = false;

bool active() { return g_world && g_grabbed && !g_free; }
// A world with the cursor freed by a mod: the fingers are raylib's mouse, but
// the right button has a button of its own.
bool free_play() { return g_world && g_grabbed && g_free; }

bool g_drives = false, g_flies = false, g_exits = false;   // the body's, this frame (plat_touch_body)

bool g_right = false, g_right_was = false;   // the right button's, in free play
int  g_owned = 0;   // frames the left button is not raylib's: a finger is (or just was) on it

// The buttons that answer: all but the right one in a world's play; out of it
// the bag, as it is how the bag shuts, and the right one in free play.
bool shown(int i)
{
    if (active()) {
        if (i == kRight) return false;
        if (i == kFly) return g_flies || g_exits;
        if (i == kNitro || i == kBack) return g_drives;
        return true;
    }
    return i == kBag || (i == kRight && free_play());
}

void layout(float w, float h)
{
    const float b = 0.15f * h;
    // The bottom four stand this far up, so the band along the bottom right
    // is the mods': a shooter's weapon and ammo lines (games/yafps, middles at
    // 0.875 and 0.95 of the height) were under jump and down.
    const float up = 0.90f * b;
    const float at[kButtonCount][3] = {
        {w - 1.00f * b, h - 1.10f * b - up, 0.62f * b},   // jump
        {w - 2.35f * b, h - 0.75f * b - up, 0.48f * b},   // down
        {w - 1.00f * b, h - 2.55f * b - up, 0.45f * b},   // fly
        {w - 0.75f * b, 0.75f * b, 0.45f * b},       // bag
        {w - 2.00f * b, 0.75f * b, 0.45f * b},       // menu
        {w - 3.25f * b, 0.75f * b, 0.45f * b},       // chat
        {w - 2.55f * b, h - 2.20f * b - up, 0.55f * b},   // fire
        {w - 2.00f * b, 0.75f * b, 0.45f * b},       // right: the menu's place, the menu being gone
        {w - 3.60f * b, h - 1.30f * b - up, 0.50f * b},   // nitro: left of down, under the thumb that brakes
        {w - 1.00f * b, h - 3.75f * b - up, 0.45f * b},   // back to the checkpoint: over F, out of the way
    };
    for (int i = 0; i < kButtonCount; ++i)
        g_button[i].cx = at[i][0], g_button[i].cy = at[i][1], g_button[i].r = at[i][2];
}

int button_at(Vector2 p)
{
    for (int i = 0; i < kButtonCount; ++i) {
        if (!shown(i)) continue;
        const float dx = p.x - g_button[i].cx, dy = p.y - g_button[i].cy, r = g_button[i].r * 1.25f;
        if (dx * dx + dy * dy <= r * r) return i;
    }
    return -1;
}

int hotbar_at(Vector2 p)
{
    if (g_bar.slots <= 0) return -1;
    const float fx = (p.x - g_bar.ox) * g_bar.sx, fy = (p.y - g_bar.oy) * g_bar.sy;
    if (fy < g_bar.y || fy > g_bar.y + g_bar.slot) return -1;
    for (int i = 0; i < g_bar.slots && i < 9; ++i) {
        const float x = g_bar.x + (float)i * (g_bar.slot + g_bar.pad);
        if (fx >= x && fx <= x + g_bar.slot) return i;
    }
    return -1;
}

Finger *finger(int id)
{
    for (Finger &f : g_finger)
        if (f.id == id) return &f;
    for (Finger &f : g_finger)
        if (f.id < 0) {
            f    = Finger{};
            f.id = id;
            return &f;
        }
    return nullptr;
}

bool has_role(Role r)
{
    for (const Finger &f : g_finger)
        if (f.id >= 0 && f.role == r) return true;
    return false;
}

} // namespace

void touch_cursor(bool grabbed, bool free) { g_grabbed = grabbed, g_free = free; }

void touch_update(void)
{
    g_bar   = g_bar_next;
    g_world = g_world_next;
    g_bar_next   = Hotbar{};
    g_world_next = false;

    std::copy(std::begin(g_down), std::end(g_down), std::begin(g_was));
    g_mwas[0] = g_mdown[0], g_mwas[1] = g_mdown[1];
    std::fill(std::begin(g_down), std::end(g_down), false);
    g_look_dx = g_look_dy = 0.0f;
    if (g_tap > 0 && --g_tap == 0) g_mdown[1] = false;
    g_right_was = g_right;
    g_right     = false;
    if (g_owned > 0) --g_owned;

    const float  w = (float)GetScreenWidth(), h = (float)GetScreenHeight();
    const double now = GetTime();
    layout(w, h);

    bool seen[kFingers] = {};
    const int n = GetTouchPointCount();
    for (int t = 0; t < n; ++t) {
        const int     id = GetTouchPointId(t);
        const Vector2 p  = GetTouchPosition(t);
        Finger       *f  = finger(id);
        if (!f) continue;
        seen[f - g_finger] = true;

        if (f->role == kFree) {   // just down: what it is for is decided now
            f->start = f->last = p;
            f->t0              = now;
            int i;
            if (!g_world)                       f->role = kIgnored;
            else if ((i = button_at(p)) >= 0)   f->role = kButton, f->button = i;
            else if (!active())                 f->role = kIgnored;
            else if ((i = hotbar_at(p)) >= 0)   f->role = kHotbar, g_down[PLAT_KEY_1 + i] = true;
            else if (p.x < 0.45f * w && !has_role(kStick))
                f->role = kStick, g_stick_at = p;
            else if (!has_role(kLook))          f->role = kLook;
            else                                f->role = kIgnored;
            if (f->role == kButton && f->button == kChat) keyboard_push('t');
            else if (f->role == kButton && f->button != kFire && f->button != kRight) g_down[g_button[f->button].key] = true;
        }

        const float slack = kSlack * h;
        if (std::hypot(p.x - f->start.x, p.y - f->start.y) > slack) f->moved = true;
        switch (f->role) {
        case kLook:
            g_look_dx += p.x - f->last.x, g_look_dy += p.y - f->last.y;
            if (!f->moved && !f->digging && now - f->t0 >= kHoldSeconds) f->digging = true;
            if (f->digging) g_mdown[0] = true;
            break;
        case kStick: g_stick_vec = Vector2{p.x - g_stick_at.x, p.y - g_stick_at.y}; break;
        case kButton:
            if (f->button == kRight) {
                g_right = free_play();
                g_owned = 2;   // this frame and the one after the finger lifts
            } else if (f->button == kFire) {
                g_mdown[0] = true;
                g_look_dx += p.x - f->last.x, g_look_dy += p.y - f->last.y;
            } else if (g_button[f->button].hold && f->button != kChat) {
                g_down[g_button[f->button].key] = true;
            }
            break;
        default: break;
        }
        f->last = p;
    }

    // Fingers lifted.
    for (int i = 0; i < kFingers; ++i) {
        Finger &f = g_finger[i];
        if (f.id < 0 || seen[i]) continue;
        if (f.role == kLook) {
            if (f.digging) g_mdown[0] = false;
            else if (!f.moved && now - f.t0 < kTapSeconds && active()) g_mdown[1] = true, g_tap = 2;
        }
        if (f.role == kButton && f.button == kFire) g_mdown[0] = false;
        f = Finger{};
    }

    g_stick = has_role(kStick);
    if (g_stick) {
        const float r = kStickRadius * h, len = std::hypot(g_stick_vec.x, g_stick_vec.y);
        if (len > r) g_stick_vec.x *= r / len, g_stick_vec.y *= r / len;
        const float nx = g_stick_vec.x / r, ny = g_stick_vec.y / r;
        g_down[PLAT_KEY_W] = ny < -kStickDead;
        g_down[PLAT_KEY_S] = ny > kStickDead;
        g_down[PLAT_KEY_A] = nx < -kStickDead;
        g_down[PLAT_KEY_D] = nx > kStickDead;
        // In a kart Shift is the nitro: its button's, not the stick's.
        if (!g_drives) g_down[PLAT_KEY_SHIFT] = len >= 0.92f * r && ny < -0.5f;
    }

    if (!active()) {   // the bag opened, or the menu: nothing held over
        g_mdown[0] = g_mdown[1] = false;
        g_tap = 0;
    }
}

bool touch_active(void) { return active(); }

void plat_touch_body(bool drives, bool flies, bool exits) { g_drives = drives, g_flies = flies, g_exits = exits; }

bool touch_right_down(void) { return g_right; }
bool touch_right_pressed(void) { return g_right && !g_right_was; }
bool touch_right_released(void) { return !g_right && g_right_was; }
bool touch_owns_left(void) { return g_owned > 0; }

// Past the chat button's left rim (w - 3.7 b), with b 0.15 of the height.
float plat_controls_right(void)
{
    const float w = (float)GetScreenWidth(), h = (float)GetScreenHeight();
    return active() && w > 0.0f ? std::min(0.45f, 3.7f * 0.15f * h / w) : 0.0f;
}
bool touch_key_down(plat_key k) { return k >= 0 && k < PLAT_KEY_COUNT && g_down[k]; }
bool touch_key_pressed(plat_key k) { return k >= 0 && k < PLAT_KEY_COUNT && g_down[k] && !g_was[k]; }
bool touch_mouse_down(int b) { return b >= 0 && b < 2 && g_mdown[b]; }
bool touch_mouse_pressed(int b) { return b >= 0 && b < 2 && g_mdown[b] && !g_mwas[b]; }
bool touch_mouse_released(int b) { return b >= 0 && b < 2 && !g_mdown[b] && g_mwas[b]; }

void touch_look(float *dx, float *dy)
{
    if (dx) *dx = g_look_dx;
    if (dy) *dy = g_look_dy;
}

void plat_touch_hotbar(float x, float y, float slot, float pad, int slots)
{
    // render_frame calls this with no slots before the frame begins, to say a
    // world is there: the bar the HUD gave last frame stays.
    if (slots > 0) {
        g_bar_next = Hotbar{x, y, slot, pad, slots};
        gfx_frame_map(&g_bar_next.ox, &g_bar_next.oy, &g_bar_next.sx, &g_bar_next.sy);
    }
    g_world_next = true;
}

void touch_draw(void)
{
    if (!g_world) return;
    float ox, oy, sx, sy;
    gfx_frame_map(&ox, &oy, &sx, &sy);
    auto at = [&](float x, float y) { return Vector2{(x - ox) * sx, (y - oy) * sy}; };
    const float h = (float)GetScreenHeight(), k = sx;

    const Color line{255, 255, 255, 150}, fill{20, 20, 30, 70}, lit{255, 255, 255, 60};
    if (active()) {
        const float r = kStickRadius * h;
        if (g_stick) {
            const Vector2 c = at(g_stick_at.x, g_stick_at.y);
            DrawCircleV(c, r * k, fill);
            DrawCircleLinesV(c, r * k, line);
            DrawCircleV(Vector2{c.x + g_stick_vec.x * k, c.y + g_stick_vec.y * k}, 0.4f * r * k, lit);
        } else {   // where a thumb might go
            DrawCircleLinesV(at(0.18f * (float)GetScreenWidth(), 0.70f * h), r * k, Color{255, 255, 255, 50});
        }
    }

    for (int i = 0; i < kButtonCount; ++i) {
        if (!shown(i)) continue;
        const Button &b = g_button[i];
        const Vector2 c = at(b.cx, b.cy);
        const float   r = b.r * k, s = 0.45f * r;
        const bool    on = i == kFire ? g_mdown[0] : i == kRight ? g_right : b.key < PLAT_KEY_COUNT && g_down[b.key];
        DrawCircleV(c, r, on ? lit : fill);
        DrawCircleLinesV(c, r, line);
        switch (i) {
        case kJump:
            DrawTriangle({c.x, c.y - s}, {c.x - s, c.y + 0.6f * s}, {c.x + s, c.y + 0.6f * s}, line);
            break;
        case kDown:
            DrawTriangle({c.x - s, c.y - 0.6f * s}, {c.x, c.y + s}, {c.x + s, c.y - 0.6f * s}, line);
            break;
        case kFly:
            if (g_exits) {   // a way out: a door's frame, an arrow through it
                DrawRectangleLinesEx({c.x - s, c.y - s, 1.1f * s, 2 * s}, 0.15f * s, line);
                DrawRectangleV({c.x - 0.5f * s, c.y - 0.1f * s}, {1.0f * s, 0.2f * s}, line);
                DrawTriangle({c.x + s, c.y}, {c.x + 0.4f * s, c.y - 0.5f * s}, {c.x + 0.4f * s, c.y + 0.5f * s}, line);
                break;
            }
            // two chevrons up
            for (float d : {-0.45f * s, 0.45f * s})
                DrawTriangle({c.x, c.y - 0.7f * s + d}, {c.x - s, c.y + 0.1f * s + d},
                             {c.x + s, c.y + 0.1f * s + d}, line);
            break;
        case kBag:
            DrawRectangleLinesEx({c.x - s, c.y - 0.6f * s, 2 * s, 1.5f * s}, 0.18f * s, line);
            DrawRectangleLinesEx({c.x - 0.45f * s, c.y - s, 0.9f * s, 0.5f * s}, 0.15f * s, line);
            break;
        case kMenu:
            for (float d : {-0.6f * s, 0.0f, 0.6f * s})
                DrawRectangleV({c.x - s, c.y + d - 0.1f * s}, {2 * s, 0.2f * s}, line);
            break;
        case kFire:
            if (g_drives) {   // in a kart it uses the power-up (games/track): a box, a gem in it
                DrawRectangleLinesEx({c.x - 0.85f * s, c.y - 0.85f * s, 1.7f * s, 1.7f * s}, 0.15f * s, line);
                DrawTriangle({c.x, c.y - 0.5f * s}, {c.x - 0.5f * s, c.y}, {c.x + 0.5f * s, c.y}, line);
                DrawTriangle({c.x - 0.5f * s, c.y}, {c.x, c.y + 0.5f * s}, {c.x + 0.5f * s, c.y}, line);
                break;
            }
            // a crosshair
            DrawCircleLinesV(c, 0.6f * s, line);
            DrawRectangleV({c.x - 0.08f * s, c.y - s}, {0.16f * s, 2 * s}, line);
            DrawRectangleV({c.x - s, c.y - 0.08f * s}, {2 * s, 0.16f * s}, line);
            break;
        case kRight:   // a mouse, its right button filled
            DrawRectangleRoundedLinesEx({c.x - 0.7f * s, c.y - s, 1.4f * s, 2 * s}, 0.6f, 8, 0.15f * s, line);
            DrawRectangleV({c.x - 0.04f * s, c.y - s}, {0.08f * s, 0.8f * s}, line);
            DrawRectangleV({c.x - 0.7f * s, c.y - 0.24f * s}, {1.4f * s, 0.08f * s}, line);
            DrawRectangleV({c.x + 0.1f * s, c.y - 0.85f * s}, {0.45f * s, 0.55f * s}, line);
            break;
        case kBack: {   // an arrow going round
            DrawRing(c, 0.55f * s, 0.75f * s, 30.0f, 300.0f, 24, line);
            // Its head at the 300 degrees end (raylib's angles turn clockwise
            // on the screen), pointing on round.
            const float   a = 300.0f * DEG2RAD;
            const Vector2 p{c.x + 0.65f * s * std::cos(a), c.y + 0.65f * s * std::sin(a)};
            const Vector2 n{std::cos(a), std::sin(a)}, t{-std::sin(a), std::cos(a)};
            Vector2 v1{p.x + t.x * 0.45f * s, p.y + t.y * 0.45f * s};
            Vector2 v2{p.x + n.x * 0.35f * s, p.y + n.y * 0.35f * s};
            Vector2 v3{p.x - n.x * 0.35f * s, p.y - n.y * 0.35f * s};
            // DrawTriangle wants them counter-clockwise as seen.
            if ((v2.x - v1.x) * (v3.y - v1.y) - (v2.y - v1.y) * (v3.x - v1.x) > 0.0f) std::swap(v2, v3);
            DrawTriangle(v1, v2, v3, line);
            break;
        }
        case kNitro:   // a lightning bolt
            DrawTriangle({c.x + 0.3f * s, c.y - s}, {c.x - 0.5f * s, c.y + 0.15f * s}, {c.x + 0.1f * s, c.y + 0.15f * s}, line);
            DrawTriangle({c.x - 0.1f * s, c.y - 0.15f * s}, {c.x - 0.3f * s, c.y + s}, {c.x + 0.5f * s, c.y - 0.15f * s}, line);
            break;
        case kChat:   // a speech bubble
            DrawRectangleLinesEx({c.x - s, c.y - 0.7f * s, 2 * s, 1.2f * s}, 0.18f * s, line);
            DrawTriangle({c.x - 0.6f * s, c.y + 0.5f * s}, {c.x - 0.6f * s, c.y + s}, {c.x - 0.1f * s, c.y + 0.5f * s}, line);
            break;
        }
    }
}

#endif
