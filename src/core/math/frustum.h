#pragma once

#include "core/math/mat4.h"
#include "core/math/vec.h"

namespace cnp {

// Six planes pulled straight out of a view-projection matrix, each oriented so
// that a point inside the frustum has a non-negative distance to all of them.
//
// Lives in core/ rather than in the renderer because the portal pass needs a
// frustum for a camera that does not exist as a camera -- the virtual one --
// and because it is worth being able to test culling without a GPU.
struct Frustum {
    Plane  planes[6];                 // left, right, bottom, top, near, far
    double o[3] = {0.0, 0.0, 0.0};    // the planes take points minus this

    bool contains_point(Vec3 p) const;

    // Conservative: a box that only touches the frustum counts as inside. The
    // cost of a false positive is one wasted draw call; the cost of a false
    // negative is a hole in the world.
    bool intersects_aabb(Vec3 min, Vec3 max) const;
};

Frustum frustum_from_view_projection(const Mat4 &view_projection);

// A view-projection round a point near the eye. Far out a float product of
// the two cancels a million against a million: the near plane pulled out of
// it was hundreds of nodes off, and chunks came and went as the view turned
// (2026-12-07, a /tp far out). Built from the view's exact translation
// (Mat4::t), so every plane and projected point is a small number.
struct ViewProj {
    Mat4   m;                         // takes points minus o
    double o[3] = {0.0, 0.0, 0.0};
    Vec4 apply(Vec3 p) const;         // m * (p - o, 1)
};
ViewProj view_proj(const Mat4 &projection, const Mat4 &view);
Frustum  frustum_from(const ViewProj &vp);

} // namespace cnp
