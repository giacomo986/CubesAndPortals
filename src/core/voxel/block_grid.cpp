#include "core/voxel/block_grid.h"

#include "core/registry/node_registry.h"

namespace cnp {

bool grid_takes(const NodeRegistry &reg, BlockId id)
{
    if (id == kAir) return true;
    return id < reg.size() && reg.get(id).is_cube() && !reg.is_liquid(id);
}

std::vector<World::GridBox> grid_boxes(const BlockGrid &g, const NodeRegistry &reg)
{
    std::vector<uint8_t> left(g.cells(), 0);   // solid and in no box yet
    for (size_t i = 0; i < left.size(); ++i) left[i] = g.blocks[i] != kAir && reg.is_solid(g.blocks[i]);

    // A box from each cell still left: as wide as it goes, then as long, then
    // as high.
    std::vector<World::GridBox> out;
    for (int y = 0; y < g.h; ++y)
        for (int z = 0; z < g.l; ++z)
            for (int x = 0; x < g.w; ++x) {
                const auto all = [&](int x0, int x1, int y0, int y1, int z0, int z1) {
                    for (int b = y0; b < y1; ++b)
                        for (int c = z0; c < z1; ++c)
                            for (int a = x0; a < x1; ++a)
                                if (!left[g.at(a, b, c)]) return false;
                    return true;
                };
                if (!left[g.at(x, y, z)]) continue;
                int x1 = x + 1, y1 = y + 1, z1 = z + 1;
                while (x1 < g.w && left[g.at(x1, y, z)]) ++x1;
                while (z1 < g.l && all(x, x1, y, y + 1, z1, z1 + 1)) ++z1;
                while (y1 < g.h && all(x, x1, y1, y1 + 1, z, z1)) ++y1;
                for (int b = y; b < y1; ++b)
                    for (int c = z; c < z1; ++c)
                        for (int a = x; a < x1; ++a) left[g.at(a, b, c)] = 0;
                const float mx = 0.5f * (float)g.w, mz = 0.5f * (float)g.l;
                out.push_back({Vec3{(float)x - mx, (float)y, (float)z - mz},
                               Vec3{(float)x1 - mx, (float)y1, (float)z1 - mz}});
            }
    return out;
}

} // namespace cnp
