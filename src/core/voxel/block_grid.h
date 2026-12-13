#pragma once

#include "core/voxel/chunk.h"

#include <cstdint>
#include <vector>

// Blocks that go with a machine instead of standing in the world: a raft, a
// ship (core.craft.blocks). A small grid of its own, cell 0, 0, 0 at the left,
// the bottom and the nose: x to the machine's right, y up, z towards its stern
// -- the world's own axes when it faces yaw 0. It stands on the machine's base,
// its middle over the base's.

namespace cnp {

class NodeRegistry;

struct BlockGrid {
    // One chunk with room round it for the light, so that a client meshes a
    // grid as it does a chunk of the world. A machine's hull is smaller still
    // (craft_spec's clamps: 12 x 8 x 20).
    static constexpr int kMaxSide = 28;

    int w = 0, h = 0, l = 0;            // cells to the right, up, towards the stern
    std::vector<BlockId> blocks;        // at(x, y, z), w * h * l of them
    std::vector<uint8_t> facings;       // and how each is turned

    size_t at(int x, int y, int z) const { return (size_t)x + (size_t)w * ((size_t)z + (size_t)l * (size_t)y); }
    size_t cells() const { return (size_t)w * (size_t)h * (size_t)l; }
};

// Whether a grid can hold this block: air, and whole cubes. What is drawn or
// walked on as anything else -- boxes, models, liquids, roads -- cannot yet.
// ponytail: cubes only; boxes need WorldRenderer::draw_parts to take a turn.
bool grid_takes(const NodeRegistry &reg, BlockId id);

// What is solid of a grid, as few boxes as a greedy merge makes of it, in the
// machine's frame.
std::vector<World::GridBox> grid_boxes(const BlockGrid &g, const NodeRegistry &reg);

} // namespace cnp
