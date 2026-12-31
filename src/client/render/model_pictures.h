#pragma once

// The pictures models are painted with, kept by what is in them: a room is
// many models, and they share their panorama and most of their woods.
//
// A picture is made in two halves, because only one of them needs the graphics
// card. Reading and decoding it -- 40 ms for a photograph of 2048 a side -- is
// done by whoever reads the model, on any thread; sending it to the card is
// done on the thread that draws, a strip at a time, so that no frame waits for
// a whole one.

#include <cstdint>
#include <string>
#include <vector>

#include "client/gfx/gfx.h"
#include "core/media/gltf.h"

namespace cnp::pictures {

// A picture a model names. With smaller copies of it (LINEAR_MIP) for a photograph
// seen from any distance; a light goes without: it changes slowly, and its smaller
// copies would mix one face's with its neighbour's in the picture, a dark line along
// every corner. Neither does a model of the ordinary kind, whose pictures are small,
// unless its material asks for its pixels (ModelMaterial::pixels).
struct Named {
    std::string path;
    gfx_filter  filter = GFX_FILTER_LINEAR;
    uint64_t    key  = 0;   // 0 until hold()
};
std::vector<Named> of(const SkinnedModel &model);
// How the picture of its colours is to be seen.
gfx_filter base_filter(const SkinnedModel &model, const ModelMaterial &mat);

// Any thread. One more user of what is in `bytes`, decoded if nobody had: `key`
// is its name from here on. False for bytes that are no picture, and then there
// is nothing to drop. `fresh`, when given, grows by the bytes it was decoded to.
bool hold(const std::vector<uint8_t> &bytes, gfx_filter filter, uint64_t &key, size_t *fresh = nullptr);

// The thread that draws, all of these.
//
// Sends a held picture on until `until` (plat_time) and one strip at least.
// True once the whole of it is on the card.
bool        send(uint64_t key, double until);
gfx_texture texture(uint64_t key);   // and one more user of it
void        drop(uint64_t key);      // it goes with its last user
void        drop(gfx_texture tex);

} // namespace cnp::pictures
