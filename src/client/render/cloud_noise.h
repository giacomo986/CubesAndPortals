// The clouds' pattern (shaders::kCloudFS): four octaves of value noise, worked
// out once at the start into a texture that repeats. It was worked out in the
// shader, at every step of every pixel of sky.
#pragma once

#include <cmath>
#include <cstdint>
#include <vector>

namespace cnp {

constexpr int kCloudNoiseSize = 1024;   // texels a side, 1.25 nodes each: eight to the smallest octave's cell

inline float cloud_hash(int x, int y)
{
    uint32_t h = (uint32_t)x * 1664525u ^ (uint32_t)y * 1013904223u;
    h ^= h >> 16; h *= 0x7feb352du; h ^= h >> 15; h *= 0x846ca68bu; h ^= h >> 16;
    return (float)h * (1.0f / 4294967295.0f);
}

// One byte a texel, 0..1. The first octave's cell is 80 nodes, 16 to the side
// (1280 nodes, kNoiseSpan in the shader); each octave's lattice wraps at its own size.
inline std::vector<uint8_t> cloud_noise()
{
    std::vector<float> sum((size_t)kCloudNoiseSize * kCloudNoiseSize, 0.0f);
    int   n = 16;
    float a = 0.5f, ox = 0.0f, oy = 0.0f;   // each octave is moved along, so their lattices do not line up
    for (int k = 0; k < 4; ++k) {
        std::vector<float> cell((size_t)n * n);
        for (int y = 0; y < n; ++y)
            for (int x = 0; x < n; ++x) cell[(size_t)y * n + x] = cloud_hash(x, y);
        for (int y = 0; y < kCloudNoiseSize; ++y) {
            const float py = ((float)y + 0.5f) * (float)n / kCloudNoiseSize + oy, fy = py - std::floor(py);
            const int   y0 = (int)std::floor(py) % n, y1 = (y0 + 1) % n;
            const float v = fy * fy * (3.0f - 2.0f * fy);
            for (int x = 0; x < kCloudNoiseSize; ++x) {
                const float px = ((float)x + 0.5f) * (float)n / kCloudNoiseSize + ox, fx = px - std::floor(px);
                const int   x0 = (int)std::floor(px) % n, x1 = (x0 + 1) % n;
                const float u = fx * fx * (3.0f - 2.0f * fx);
                const float top = cell[(size_t)y0 * n + x0] * (1.0f - u) + cell[(size_t)y0 * n + x1] * u;
                const float bot = cell[(size_t)y1 * n + x0] * (1.0f - u) + cell[(size_t)y1 * n + x1] * u;
                sum[(size_t)y * kCloudNoiseSize + x] += a * (top * (1.0f - v) + bot * v);
            }
        }
        ox = ox * 2.0f + 13.7f;
        oy = oy * 2.0f + 7.1f;
        n *= 2;
        a *= 0.5f;
    }
    std::vector<uint8_t> out(sum.size());
    for (size_t i = 0; i < sum.size(); ++i) out[i] = (uint8_t)std::lround(sum[i] * 255.0f);
    return out;
}

}  // namespace cnp
