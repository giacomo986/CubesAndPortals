#pragma once

// The touch controls of the Android build (docs/ANDROID.md): the fingers made
// into the keys and the mouse the game already reads, so nothing above
// platform.h knows a phone from a desktop. Only in a world, with the cursor
// taken (plat_cursor_grab); elsewhere a finger is raylib's mouse, which is what
// the menus want.

#include "client/gfx/platform.h"

#ifdef __ANDROID__

void touch_update(void);   // once a frame, first (gfx_begin_frame)
void touch_draw(void);     // once a frame, last, over the image (gfx_end_frame)

bool touch_active(void);   // the controls hold the fingers this frame
bool touch_key_down(plat_key key);
bool touch_key_pressed(plat_key key);
bool touch_mouse_down(int button);       // 0 left, 1 right
bool touch_mouse_pressed(int button);
bool touch_mouse_released(int button);
void touch_look(float *dx, float *dy);   // this frame's turn, in window pixels

// With the cursor freed in a world (a mod's board): the right button's own
// button, and whether a finger on it keeps raylib's left button from counting.
bool touch_right_down(void);
bool touch_right_pressed(void);
bool touch_right_released(void);
bool touch_owns_left(void);

void touch_cursor(bool grabbed, bool free);

// The buttons a player may change (Options > Touch buttons, asked for on the
// forum on 2026-12-20): each one's place is fixed, what it does, the shape it
// is drawn as, its size and how see-through it is are the player's. Kept in
// the options file as "touch.<n>.<what> <number>" lines (touch_options).
struct TouchSlot {
    int   action = 0;     // one of touch_action_label's; 0 none: not drawn
    int   icon   = 0;     // one of touch_icon_label's; 0 the action's own
    float size   = 1.0f;  // times the button's own size, 0.5 to 2
    float alpha  = 1.0f;  // times its usual opacity, 0.1 to 1
};
int         touch_slot_count(void);
TouchSlot   touch_slot_get(int slot);
void        touch_slot_set(int slot, TouchSlot t);
void        touch_slots_reset(void);
int         touch_action_count(void);
const char *touch_action_label(int action);   // English, translated where drawn
int         touch_icon_count(void);
const char *touch_icon_label(int icon);
// One line of the options file read ("touch.3.size", 1.2): false for a key not
// its own. And every slot changed from its default, as those lines.
bool        touch_option(const char *key, float value);
void        touch_options(char *out, int size);
// While the Touch buttons page is open: every button drawn, wherever the game
// is, that one ringed; -1 when it closes.
void        touch_editing(int slot);

// keyboard_android.cpp: the on-screen keyboard, shown while plat_typing is
// called, and the characters its keys typed, oldest first, 0 when none.
void keyboard_update(void);   // once a frame, with touch_update
int  keyboard_char(void);
void keyboard_push(int c);   // a character typed by something else (the chat button)
bool keyboard_pressed(int raylib_key);
bool tap_pressed(void);    // a tap raylib missed, down this frame, up the next
bool tap_released(void);   // backspace, enter, delete: this frame   // what plat_cursor_* were told

// gfx_raylib.cpp's: a window pixel to the frame's is (p - o) * s, the frame
// being the game's resolution (gfx_set_resolution) fitted into the window.
void gfx_frame_map(float *ox, float *oy, float *sx, float *sy);

#endif
