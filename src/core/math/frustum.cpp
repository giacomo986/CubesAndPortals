#include "core/math/frustum.h"

#include <cmath>

namespace cnp {

Frustum frustum_from_view_projection(const Mat4 &m)
{
    // Gribb-Hartmann: each plane is a row of the matrix added to or subtracted
    // from the w row. With m[row + 4*col] indexing, "row i" is m.at(i, c).
    auto row = [&](int i) {
        return Vec4{m.at(i, 0), m.at(i, 1), m.at(i, 2), m.at(i, 3)};
    };
    const Vec4 r0 = row(0), r1 = row(1), r2 = row(2), r3 = row(3);

    auto add = [](Vec4 a, Vec4 b) { return Vec4{a.x + b.x, a.y + b.y, a.z + b.z, a.w + b.w}; };
    auto sub = [](Vec4 a, Vec4 b) { return Vec4{a.x - b.x, a.y - b.y, a.z - b.z, a.w - b.w}; };

    Frustum f;
    f.planes[0] = plane_normalize(add(r3, r0));   // left
    f.planes[1] = plane_normalize(sub(r3, r0));   // right
    f.planes[2] = plane_normalize(add(r3, r1));   // bottom
    f.planes[3] = plane_normalize(sub(r3, r1));   // top
    f.planes[4] = plane_normalize(add(r3, r2));   // near
    f.planes[5] = plane_normalize(sub(r3, r2));   // far
    return f;
}

ViewProj view_proj(const Mat4 &projection, const Mat4 &view)
{
    ViewProj out;
    double   eye[3];
    for (int k = 0; k < 3; ++k) {
        eye[k] = 0.0;
        for (int r = 0; r < 3; ++r) eye[k] -= (double)view.at(r, k) * view.tx(r);
        out.o[k] = std::round(eye[k]);
    }
    Mat4 rel = view;
    for (int r = 0; r < 3; ++r) {
        double t = view.tx(r);
        for (int k = 0; k < 3; ++k) t += (double)view.at(r, k) * out.o[k];
        rel.t[r] = t;
        rel.m[12 + r] = (float)t;
    }
    out.m = mat4_multiply(projection, rel);
    return out;
}

Vec4 ViewProj::apply(Vec3 p) const
{
    return mat4_transform_vec4(m, Vec4{(float)(p.x - o[0]), (float)(p.y - o[1]), (float)(p.z - o[2]), 1.0f});
}

Frustum frustum_from(const ViewProj &vp)
{
    Frustum f = frustum_from_view_projection(vp.m);
    for (int k = 0; k < 3; ++k) f.o[k] = vp.o[k];
    return f;
}

bool Frustum::contains_point(Vec3 p) const
{
    p = p - Vec3{o[0], o[1], o[2]};
    for (const Plane &pl : planes)
        if (plane_distance(pl, p) < 0.0f) return false;
    return true;
}

bool Frustum::intersects_aabb(Vec3 min, Vec3 max) const
{
    const Vec3 shift{o[0], o[1], o[2]};
    min = min - shift;
    max = max - shift;
    for (const Plane &pl : planes) {
        // The corner furthest along the plane normal. If even that one is
        // behind the plane, every corner is, and the box is out.
        const Vec3 far_corner{
            pl.x >= 0.0f ? max.x : min.x,
            pl.y >= 0.0f ? max.y : min.y,
            pl.z >= 0.0f ? max.z : min.z};
        if (plane_distance(pl, far_corner) < 0.0f) return false;
    }
    return true;
}

} // namespace cnp
