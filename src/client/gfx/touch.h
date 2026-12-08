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

void touch_cursor(bool grabbed, bool free);   // what plat_cursor_* were told

// gfx_raylib.cpp's: a window pixel to the frame's is (p - o) * s, the frame
// being the game's resolution (gfx_set_resolution) fitted into the window.
void gfx_frame_map(float *ox, float *oy, float *sx, float *sy);

#endif
