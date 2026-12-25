#pragma once

#include "client/gfx/gfx.h"
#include "core/math/mat4.h"

namespace cnp {

// A world's mist and the lights that show in it (core.mist, core.mist_beam,
// core.mist_light, core.mist_shade; CNP_MIST_GLSL in shaders.h). Places in the
// world, in doubles; all of it off by default.
struct Mist {
    static constexpr int kSlots = 8;
    float  rgb[3]{}, thick = 0.0f;                         // everywhere, per node
    float  low_thick = 0.0f, low_soft = 1.0f;              // the bank under low_top
    double low_top = 0.0;
    double beam[3]{};
    float  beam_dir[3]{0.0f, 0.0f, 1.0f}, beam_cos = 1.0f, beam_far = 0.0f, beam_rgb[3]{};
    double shade[kSlots][3]{};
    float  shade_r[kSlots]{};
    double glow[kSlots][3]{};
    float  glow_r[kSlots]{}, glow_rgb[kSlots][3]{};

    bool lit() const
    {
        if (beam_far > 0.0f) return true;
        for (float r : glow_r)
            if (r > 0.0f) return true;
        return false;
    }
    bool on() const { return thick > 0.0f || low_thick > 0.0f || lit(); }
    // How much of a light at `p` still shows from `eye` (the effects, which are
    // one place each and not a surface).
    float left(const double eye[3], const double p[3]) const;
};

// The water in sight, as one shader's uniforms (CNP_WATER_GLSL in shaders.h).
// Every shader that draws into the player's view keeps one of these -- the
// world's, the sky's, a body's, a model's, an opening's -- so that all of them
// fade by the same water. It is the water of the WorldRenderer whose set_water
// is on, and none while no renderer's is: a portal's camera is another place.
// Defined in world_render.cpp, next to the water it reads.
//
// And the mist (Mist below) and the lights in it, which every one of them
// needs along the same line.
struct WaterUniforms {
    void locate(gfx_shader shader);

    // Onto the bound shader, for the camera `projection` and `view` -- a plain
    // perspective one, or a portal's with its near plane made oblique. The cells go on
    // texture unit 1 and the map past it
    // on unit 4, and unit 0 is left active with nothing bound: the caller
    // binds its own texture there afterwards.
    void set(const Mat4 &projection, const Mat4 &view) const;
    void off() const;   // for a draw that is not in the world, like a blit

    int water = -1, lo = -1, hi = -1, colour = -1, lava = -1, cells = -1;
    int eye = -1, near = -1, ray_x = -1, ray_y = -1, ray_z = -1;
    int mist = -1, mist_low = -1, mist_beam = -1, mist_dir = -1, mist_beam_rgb = -1, mist_shade = -1, mist_glow = -1,
        mist_glow_rgb = -1, mist_origin = -1;
    int far = -1, top = -1;   // the map past the box (WorldRenderer::kWaterFar)
};

} // namespace cnp
