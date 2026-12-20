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
// Two more on the right since 2026-12-20, asked for on the forum: the
// catalogue (C, mods/creative) and the camera (V, third person). And every
// button is the player's to change (Options > Touch buttons): what it does,
// the shape it is drawn as, its size and how see-through it is, two spare
// places left empty for a button of their own (Drop, Swap hands...). A
// button's place stays where it is; what it shows when follows its action, so
// a nitro moved onto another place still waits for a kart.
//
// Drawn as shapes, not words: nothing to translate.
#ifdef __ANDROID__

#include "client/gfx/touch.h"

#include <raylib.h>
#include <rlgl.h>

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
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

// What a button does, saved by number in the options file: new ones go at
// the end. Each its key (PLAT_KEY_COUNT for those that are not one), whether
// it is held or pressed once, and the shape it is drawn as by default.
enum Action {
    aNone, aJump, aDown, aFly, aBag, aMenu, aChat, aFire, aNitro, aCheckpoint, aCatalogue, aCamera,
    aDrop, aSwap, aBackpack, aSprint, aUse, aHud, aTurnLeft, aTurnRight, aSpawn, aKeyI, aKeyK,
    kActionCount
};
// The shapes, also by number.
enum Icon {
    iAuto, iUp, iDown, iChevrons, iDoor, iBag, iLines, iBubble, iCrosshair, iGem, iBolt, iRound,
    iGrid, iCamera, iDrop, iSwap, iBackpack, iBlock, iEye, iLeft, iRight, iHouse, iFast, iStar, iDot,
    kIconCount
};
struct ActionDef { const char *label; plat_key key; bool hold; Icon icon; };
const ActionDef kActions[kActionCount] = {
    {"None", PLAT_KEY_COUNT, false, iDot},
    {"Jump", PLAT_KEY_SPACE, true, iUp},
    {"Crouch / down", PLAT_KEY_CTRL, true, iDown},
    {"Fly / get out", PLAT_KEY_F, false, iChevrons},   // a door where F gets out of a cart
    {"Bag", PLAT_KEY_E, false, iBag},
    {"Menu", PLAT_KEY_ESC, false, iLines},
    {"Chat", PLAT_KEY_COUNT, false, iBubble},           // a 't' typed (keyboard_push), as the chat opens with
    {"Fire", PLAT_KEY_COUNT, true, iCrosshair},         // the left button, held; dragged, it also turns the view
    {"Nitro", PLAT_KEY_SHIFT, true, iBolt},             // a kart's, held
    {"Back to the checkpoint", PLAT_KEY_R, false, iRound},   // a kart's
    {"Catalogue", PLAT_KEY_C, false, iGrid},            // mods/creative
    {"Third person", PLAT_KEY_V, false, iCamera},
    {"Drop", PLAT_KEY_Q, false, iDrop},
    {"Swap hands", PLAT_KEY_H, false, iSwap},
    {"Backpack", PLAT_KEY_B, false, iBackpack},
    {"Sprint", PLAT_KEY_SHIFT, true, iFast},
    {"Use / place", PLAT_KEY_COUNT, true, iBlock},      // the right button, held
    {"Hide the HUD", PLAT_KEY_F1, false, iEye},
    {"Turn piece left", PLAT_KEY_Z, false, iLeft},
    {"Turn piece right", PLAT_KEY_X, false, iRight},
    {"Back to spawn", PLAT_KEY_R, false, iHouse},
    {"Game key I", PLAT_KEY_I, false, iStar},
    {"Game key K", PLAT_KEY_K, false, iStar},
};
const char *const kIconLabels[kIconCount] = {
    "Its own", "Arrow up", "Arrow down", "Two chevrons", "Door", "Bag", "Three lines", "Speech bubble",
    "Crosshair", "Gem in a box", "Lightning", "Round arrow", "Grid", "Camera", "Drop", "Swap",
    "Backpack", "Block", "Eye", "Arrow left", "Arrow right", "House", "Fast", "Star", "Dot",
};

// The places, in b (0.15 of the screen's height) from the right edge and from
// the top, or from the bottom less `up` (layout); the radius in b too; and
// what each holds until the player says otherwise.
struct Place { float x, y, r; bool bottom; Action def; };
const Place kPlaces[] = {
    {1.00f, 1.10f, 0.62f, true, aJump},
    {2.35f, 0.75f, 0.48f, true, aDown},
    {1.00f, 2.55f, 0.45f, true, aFly},
    {0.75f, 0.75f, 0.45f, false, aBag},
    {2.00f, 0.75f, 0.45f, false, aMenu},
    {3.25f, 0.75f, 0.45f, false, aChat},
    {2.55f, 2.20f, 0.55f, true, aFire},
    {3.60f, 1.30f, 0.50f, true, aNitro},        // left of down, under the thumb that brakes
    {1.00f, 3.75f, 0.45f, true, aCheckpoint},   // over F, out of the way
    {3.50f, 2.00f, 0.45f, false, aCatalogue},   // the row under the top one
    {2.25f, 2.00f, 0.45f, false, aCamera},
    {4.50f, 0.75f, 0.45f, false, aNone},        // the two spare places
    {4.75f, 2.00f, 0.45f, false, aNone},
};
constexpr int kSlots = (int)(sizeof(kPlaces) / sizeof(kPlaces[0]));
constexpr int kRight = kSlots;   // the right button, with the cursor freed (free_play): not the player's

TouchSlot g_slot[kSlots];
bool      g_slots_set = false;
int       g_editing   = -1;
int       g_edit_frames = 0;   // the page says it is open each frame it is drawn

void defaults()
{
    for (int i = 0; i < kSlots; ++i) g_slot[i] = TouchSlot{kPlaces[i].def, iAuto, 1.0f, 1.0f};
    g_slots_set = true;
}
TouchSlot &slot(int i)
{
    if (!g_slots_set) defaults();
    return g_slot[i];
}
int action(int i) { return i >= 0 && i < kSlots ? slot(i).action : aNone; }

struct Button { float cx = 0, cy = 0, r = 0; };   // window pixels, laid out each frame
Button g_button[kSlots + 1];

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

// Whether a button's action is there now, in a world's play: F only where it
// does something, a kart's own only in a kart, sprinting out of one.
bool fits(int act)
{
    switch (act) {
    case aNone: return false;
    case aFly: return g_flies || g_exits;
    case aNitro:
    case aCheckpoint: return g_drives;
    case aSprint: return !g_drives;
    default: return true;
    }
}

// The buttons that answer: the player's in a world's play; out of it the
// bag, as it is how the bag shuts, and the right one in free play. None while
// the Touch buttons page is open: they are drawn there to be seen, and a
// finger on the page is for the page.
bool shown(int i)
{
    if (g_editing >= 0) return false;
    if (i == kRight) return free_play();
    if (active()) return fits(action(i));
    return action(i) == aBag && g_world;
}
// Drawn: the ones that answer, or all the player has given an action while
// they are being changed.
bool drawn(int i)
{
    if (g_editing >= 0) return i < kSlots && action(i) != aNone;
    return shown(i);
}

void layout(float w, float h)
{
    const float b = 0.15f * h;
    // The bottom ones stand this far up, so the band along the bottom right
    // is the mods': a shooter's weapon and ammo lines (games/yafps, middles at
    // 0.875 and 0.95 of the height) were under jump and down.
    const float up = 0.90f * b;
    for (int i = 0; i < kSlots; ++i) {
        const Place &p = kPlaces[i];
        g_button[i].cx = w - p.x * b;
        g_button[i].cy = p.bottom ? h - p.y * b - up : p.y * b;
        g_button[i].r  = p.r * b * std::clamp(slot(i).size, 0.5f, 2.0f);
    }
    // The right button in the menu's place, the menu being gone.
    g_button[kRight] = Button{w - 2.00f * b, 0.75f * b, 0.45f * b};
}

int button_at(Vector2 p)
{
    for (int i = 0; i <= kSlots; ++i) {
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
    // The Touch buttons page not drawn since the last frame: it is shut.
    if (g_edit_frames > 0 && --g_edit_frames == 0) g_editing = -1;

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
            if (f->role == kButton && f->button != kRight) {
                const int a = action(f->button);
                if (a == aChat) keyboard_push('t');
                else if (kActions[a].key < PLAT_KEY_COUNT) g_down[kActions[a].key] = true;
            }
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
            } else if (action(f->button) == aFire) {
                g_mdown[0] = true;
                g_look_dx += p.x - f->last.x, g_look_dy += p.y - f->last.y;
            } else if (action(f->button) == aUse) {
                g_mdown[1] = true;
            } else if (kActions[action(f->button)].hold && kActions[action(f->button)].key < PLAT_KEY_COUNT) {
                g_down[kActions[action(f->button)].key] = true;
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
        if (f.role == kButton && action(f.button) == aFire) g_mdown[0] = false;
        if (f.role == kButton && action(f.button) == aUse) g_mdown[1] = false;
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
        // A Sprint button of the player's holds it as well.
        if (!g_drives && len >= 0.92f * r && ny < -0.5f) g_down[PLAT_KEY_SHIFT] = true;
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

// Past the left rim of the leftmost button in the top half, as the player
// has them (sized, given an action or none).
float plat_controls_right(void)
{
    const float w = (float)GetScreenWidth(), h = (float)GetScreenHeight();
    if (!active() || w <= 0.0f) return 0.0f;
    float left = w;
    for (int i = 0; i <= kSlots; ++i)
        if (shown(i) && g_button[i].cy < 0.5f * h) left = std::min(left, g_button[i].cx - g_button[i].r);
    return std::clamp((w - left) / w, 0.0f, 0.45f);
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

namespace {

// A shape, s across from the middle c, in `line`. Auto is the action's own,
// as what the body does says: F a door out of a cart, fire a kart's power-up.
void draw_icon(int icon, int act, Vector2 c, float s, Color line)
{
    if (icon == iAuto) {
        icon = kActions[act].icon;
        if (act == aFly && g_exits) icon = iDoor;
        if (act == aFire && g_drives) icon = iGem;   // in a kart it uses the power-up (games/track)
    }
    switch (icon) {
    case iUp:
        DrawTriangle({c.x, c.y - s}, {c.x - s, c.y + 0.6f * s}, {c.x + s, c.y + 0.6f * s}, line);
        break;
    case iDown:
        DrawTriangle({c.x - s, c.y - 0.6f * s}, {c.x, c.y + s}, {c.x + s, c.y - 0.6f * s}, line);
        break;
    case iChevrons:   // two chevrons up
        for (float d : {-0.45f * s, 0.45f * s})
            DrawTriangle({c.x, c.y - 0.7f * s + d}, {c.x - s, c.y + 0.1f * s + d}, {c.x + s, c.y + 0.1f * s + d}, line);
        break;
    case iDoor:   // a way out: a door's frame, an arrow through it
        DrawRectangleLinesEx({c.x - s, c.y - s, 1.1f * s, 2 * s}, 0.15f * s, line);
        DrawRectangleV({c.x - 0.5f * s, c.y - 0.1f * s}, {1.0f * s, 0.2f * s}, line);
        DrawTriangle({c.x + s, c.y}, {c.x + 0.4f * s, c.y - 0.5f * s}, {c.x + 0.4f * s, c.y + 0.5f * s}, line);
        break;
    case iBag:
        DrawRectangleLinesEx({c.x - s, c.y - 0.6f * s, 2 * s, 1.5f * s}, 0.18f * s, line);
        DrawRectangleLinesEx({c.x - 0.45f * s, c.y - s, 0.9f * s, 0.5f * s}, 0.15f * s, line);
        break;
    case iBackpack:   // the bag, with its straps
        DrawRectangleRoundedLinesEx({c.x - 0.8f * s, c.y - 0.8f * s, 1.6f * s, 1.8f * s}, 0.4f, 6, 0.15f * s, line);
        DrawRectangleV({c.x - 0.5f * s, c.y + 0.1f * s}, {1.0f * s, 0.15f * s}, line);
        DrawRectangleLinesEx({c.x - 0.35f * s, c.y - s, 0.7f * s, 0.3f * s}, 0.12f * s, line);
        break;
    case iLines:
        for (float d : {-0.6f * s, 0.0f, 0.6f * s})
            DrawRectangleV({c.x - s, c.y + d - 0.1f * s}, {2 * s, 0.2f * s}, line);
        break;
    case iBubble:   // a speech bubble
        DrawRectangleLinesEx({c.x - s, c.y - 0.7f * s, 2 * s, 1.2f * s}, 0.18f * s, line);
        DrawTriangle({c.x - 0.6f * s, c.y + 0.5f * s}, {c.x - 0.6f * s, c.y + s}, {c.x - 0.1f * s, c.y + 0.5f * s}, line);
        break;
    case iCrosshair:
        DrawCircleLinesV(c, 0.6f * s, line);
        DrawRectangleV({c.x - 0.08f * s, c.y - s}, {0.16f * s, 2 * s}, line);
        DrawRectangleV({c.x - s, c.y - 0.08f * s}, {2 * s, 0.16f * s}, line);
        break;
    case iGem:   // a box, a gem in it
        DrawRectangleLinesEx({c.x - 0.85f * s, c.y - 0.85f * s, 1.7f * s, 1.7f * s}, 0.15f * s, line);
        DrawTriangle({c.x, c.y - 0.5f * s}, {c.x - 0.5f * s, c.y}, {c.x + 0.5f * s, c.y}, line);
        DrawTriangle({c.x - 0.5f * s, c.y}, {c.x, c.y + 0.5f * s}, {c.x + 0.5f * s, c.y}, line);
        break;
    case iBolt:   // a lightning bolt
        DrawTriangle({c.x + 0.3f * s, c.y - s}, {c.x - 0.5f * s, c.y + 0.15f * s}, {c.x + 0.1f * s, c.y + 0.15f * s}, line);
        DrawTriangle({c.x - 0.1f * s, c.y - 0.15f * s}, {c.x - 0.3f * s, c.y + s}, {c.x + 0.5f * s, c.y - 0.15f * s}, line);
        break;
    case iRound: {   // an arrow going round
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
    case iGrid:   // the catalogue: four squares
        for (float dx : {-0.5f * s, 0.5f * s})
            for (float dy : {-0.5f * s, 0.5f * s})
                DrawRectangleLinesEx({c.x + dx - 0.4f * s, c.y + dy - 0.4f * s, 0.8f * s, 0.8f * s}, 0.13f * s, line);
        break;
    case iCamera:   // a body, a lens, the viewfinder on top
        DrawRectangleRoundedLinesEx({c.x - s, c.y - 0.55f * s, 2 * s, 1.35f * s}, 0.3f, 6, 0.14f * s, line);
        DrawCircleLinesV({c.x, c.y + 0.12f * s}, 0.42f * s, line);
        DrawRectangleV({c.x - 0.45f * s, c.y - 0.85f * s}, {0.6f * s, 0.3f * s}, line);
        break;
    case iDrop:   // an arrow down onto the ground
        DrawRectangleV({c.x - 0.12f * s, c.y - s}, {0.24f * s, 0.9f * s}, line);
        DrawTriangle({c.x - 0.55f * s, c.y - 0.15f * s}, {c.x, c.y + 0.5f * s}, {c.x + 0.55f * s, c.y - 0.15f * s}, line);
        DrawRectangleV({c.x - s, c.y + 0.75f * s}, {2 * s, 0.18f * s}, line);
        break;
    case iSwap:   // two arrows, one each way
        DrawRectangleV({c.x - 0.9f * s, c.y - 0.5f * s}, {1.3f * s, 0.18f * s}, line);
        DrawTriangle({c.x + 0.4f * s, c.y - 0.85f * s}, {c.x + 0.4f * s, c.y - 0.05f * s}, {c.x + s, c.y - 0.41f * s}, line);
        DrawRectangleV({c.x - 0.4f * s, c.y + 0.32f * s}, {1.3f * s, 0.18f * s}, line);
        DrawTriangle({c.x - 0.4f * s, c.y + 0.05f * s}, {c.x - s, c.y + 0.41f * s}, {c.x - 0.4f * s, c.y + 0.85f * s}, line);
        break;
    case iBlock:   // a block, seen from a corner
        DrawLineEx({c.x, c.y - s}, {c.x + 0.87f * s, c.y - 0.5f * s}, 0.14f * s, line);
        DrawLineEx({c.x + 0.87f * s, c.y - 0.5f * s}, {c.x + 0.87f * s, c.y + 0.5f * s}, 0.14f * s, line);
        DrawLineEx({c.x + 0.87f * s, c.y + 0.5f * s}, {c.x, c.y + s}, 0.14f * s, line);
        DrawLineEx({c.x, c.y + s}, {c.x - 0.87f * s, c.y + 0.5f * s}, 0.14f * s, line);
        DrawLineEx({c.x - 0.87f * s, c.y + 0.5f * s}, {c.x - 0.87f * s, c.y - 0.5f * s}, 0.14f * s, line);
        DrawLineEx({c.x - 0.87f * s, c.y - 0.5f * s}, {c.x, c.y - s}, 0.14f * s, line);
        DrawLineEx({c.x - 0.87f * s, c.y - 0.5f * s}, {c.x, c.y}, 0.14f * s, line);
        DrawLineEx({c.x + 0.87f * s, c.y - 0.5f * s}, {c.x, c.y}, 0.14f * s, line);
        DrawLineEx({c.x, c.y}, {c.x, c.y + s}, 0.14f * s, line);
        break;
    case iEye:
        DrawEllipseLines((int)c.x, (int)c.y, s, 0.55f * s, line);
        DrawCircleV(c, 0.3f * s, line);
        break;
    case iLeft:
        DrawTriangle({c.x - s, c.y}, {c.x + 0.1f * s, c.y + 0.7f * s}, {c.x + 0.1f * s, c.y - 0.7f * s}, line);
        DrawRectangleV({c.x, c.y - 0.15f * s}, {s, 0.3f * s}, line);
        break;
    case iRight:
        DrawTriangle({c.x + s, c.y}, {c.x - 0.1f * s, c.y - 0.7f * s}, {c.x - 0.1f * s, c.y + 0.7f * s}, line);
        DrawRectangleV({c.x - s, c.y - 0.15f * s}, {s, 0.3f * s}, line);
        break;
    case iHouse:
        DrawTriangle({c.x, c.y - s}, {c.x - s, c.y - 0.1f * s}, {c.x + s, c.y - 0.1f * s}, line);
        DrawRectangleLinesEx({c.x - 0.7f * s, c.y - 0.1f * s, 1.4f * s, 1.0f * s}, 0.15f * s, line);
        break;
    case iFast:   // two chevrons right
        for (float d : {-0.45f * s, 0.45f * s})
            DrawTriangle({c.x + 0.7f * s + d, c.y}, {c.x - 0.1f * s + d, c.y - s}, {c.x - 0.1f * s + d, c.y + s}, line);
        break;
    case iStar:
        DrawPoly(c, 3, s, -90.0f, line);
        DrawPoly(c, 3, s, 90.0f, line);
        break;
    case iDot:
    default: DrawCircleV(c, 0.35f * s, line); break;
    }
}

Color faded(Color c, float alpha)
{
    c.a = (unsigned char)std::lround((float)c.a * std::clamp(alpha, 0.1f, 1.0f));
    return c;
}

} // namespace

void touch_draw(void)
{
    if (!g_world && g_editing < 0) return;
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

    for (int i = 0; i <= kSlots; ++i) {
        if (!drawn(i)) continue;
        const Button &b = g_button[i];
        const Vector2 c = at(b.cx, b.cy);
        const float   r = b.r * k, s = 0.45f * r;
        if (i == kRight) {   // a mouse, its right button filled
            DrawCircleV(c, r, g_right ? lit : fill);
            DrawCircleLinesV(c, r, line);
            DrawRectangleRoundedLinesEx({c.x - 0.7f * s, c.y - s, 1.4f * s, 2 * s}, 0.6f, 8, 0.15f * s, line);
            DrawRectangleV({c.x - 0.04f * s, c.y - s}, {0.08f * s, 0.8f * s}, line);
            DrawRectangleV({c.x - 0.7f * s, c.y - 0.24f * s}, {1.4f * s, 0.08f * s}, line);
            DrawRectangleV({c.x + 0.1f * s, c.y - 0.85f * s}, {0.45f * s, 0.55f * s}, line);
            continue;
        }
        const TouchSlot &t = slot(i);
        const plat_key   key = kActions[t.action].key;
        const bool on = t.action == aFire ? g_mdown[0] : t.action == aUse ? g_mdown[1] : key < PLAT_KEY_COUNT && g_down[key];
        DrawCircleV(c, r, faded(on ? lit : fill, t.alpha));
        DrawCircleLinesV(c, r, faded(line, t.alpha));
        draw_icon(t.icon, t.action, c, s, faded(line, t.alpha));
        if (i == g_editing) {   // the one being changed, ringed
            const float pulse = 0.5f + 0.5f * std::sin((float)GetTime() * 6.0f);
            DrawRing(c, r + 0.08f * r, r + 0.18f * r, 0.0f, 360.0f, 48,
                     Color{255, 220, 60, (unsigned char)(150 + 100 * pulse)});
        }
    }
}

// --- What the player changed (Options > Touch buttons) ---

int       touch_slot_count(void) { return kSlots; }
TouchSlot touch_slot_get(int i) { return i >= 0 && i < kSlots ? slot(i) : TouchSlot{}; }
void      touch_slot_set(int i, TouchSlot t)
{
    if (i < 0 || i >= kSlots) return;
    t.action = std::clamp(t.action, 0, kActionCount - 1);
    t.icon   = std::clamp(t.icon, 0, kIconCount - 1);
    t.size   = std::clamp(t.size, 0.5f, 2.0f);
    t.alpha  = std::clamp(t.alpha, 0.1f, 1.0f);
    slot(i)  = t;
}
void        touch_slots_reset(void) { defaults(); }
int         touch_action_count(void) { return kActionCount; }
const char *touch_action_label(int a) { return a >= 0 && a < kActionCount ? kActions[a].label : ""; }
int         touch_icon_count(void) { return kIconCount; }
const char *touch_icon_label(int i) { return i >= 0 && i < kIconCount ? kIconLabels[i] : ""; }
void        touch_editing(int i)
{
    g_editing     = i >= 0 && i < kSlots ? i : -1;
    g_edit_frames = 2;
}

bool touch_option(const char *key, float value)
{
    if (std::strncmp(key, "touch.", 6) != 0) return false;
    char *end = nullptr;
    const long i = std::strtol(key + 6, &end, 10);
    if (end == key + 6 || *end != '.' || i < 0 || i >= kSlots) return true;   // ours, of a place there is not
    TouchSlot t = slot((int)i);
    const char *what = end + 1;
    if (std::strcmp(what, "action") == 0) t.action = (int)value;
    else if (std::strcmp(what, "icon") == 0) t.icon = (int)value;
    else if (std::strcmp(what, "size") == 0) t.size = value;
    else if (std::strcmp(what, "alpha") == 0) t.alpha = value;
    touch_slot_set((int)i, t);
    return true;
}

void touch_options(char *out, int size)
{
    if (size <= 0) return;
    out[0] = '\0';
    int used = 0;
    for (int i = 0; i < kSlots && used < size; ++i) {
        const TouchSlot &t = slot(i);
        if (t.action != kPlaces[i].def)
            used += std::snprintf(out + used, (size_t)(size - used), "touch.%d.action %d\n", i, t.action);
        if (used < size && t.icon != iAuto)
            used += std::snprintf(out + used, (size_t)(size - used), "touch.%d.icon %d\n", i, t.icon);
        if (used < size && std::fabs(t.size - 1.0f) > 0.001f)
            used += std::snprintf(out + used, (size_t)(size - used), "touch.%d.size %g\n", i, (double)t.size);
        if (used < size && std::fabs(t.alpha - 1.0f) > 0.001f)
            used += std::snprintf(out + used, (size_t)(size - used), "touch.%d.alpha %g\n", i, (double)t.alpha);
    }
}

#endif
