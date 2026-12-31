#pragma once

// Reading models on a thread of their own.
//
// A model out of a world's media is found in the cache, checked against its
// hash, put together in a directory, parsed, and its pictures decoded: for the
// house's furniture up to 230 ms each, and all of it was done on the thread
// that draws, between two frames. A limit of 3 ms a frame did not help, being
// looked at between one model and the next, and the game stood at 4 frames a
// second while the room behind the door was read (2026-12-31).
//
// None of that touches the world or the graphics card, so it is done here, by
// one thread that gives way to every other. What needs the card is left to
// ModelStore::bring_in.

#include <cstdint>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

#include "client/render/model_pictures.h"
#include "core/media/content_hash.h"
#include "core/media/gltf.h"

namespace cnp {

// Where one world's models come from. Not changed once it has been handed over.
struct ModelSource {
    std::unordered_map<std::string, ContentHash> served;   // the world's files, by media name
    std::string cache;    // the media cache they are in; empty for none
    std::string built;    // where a served model is put together, a directory each
    std::string folder;   // the player's own models, for what the world did not serve
};

struct ReadModel {
    uint64_t     owner = 0;
    uint16_t     id    = 0;
    std::string  name, file;
    SkinnedModel model;
    std::vector<pictures::Named> pictures;   // held, one user each, until finished with
    size_t       bytes = 0;                  // how much of them was decoded for it

    bool        ok        = false;
    bool        from_wire = false;
    bool        refused   = false;   // a name no file can be called
    std::string why;                 // a line for each thing that went wrong, ok or not
    std::vector<ContentHash> used;   // the files of the cache it was made from
    std::vector<ContentHash> spoilt; // and those that were not there, or not what they should be
};

// The model at `path` and its pictures, decoded. Any thread.
bool read_model(const std::string &path, ReadModel &out, std::string &why);

class ModelReader {
public:
    static ModelReader &get();
    ~ModelReader();

    // `owner` is a number no other store has had. `first` goes before the rest
    // of the owner's.
    void ask(uint64_t owner, uint16_t id, const std::string &name, std::shared_ptr<const ModelSource> from,
             bool first);
    void hurry(uint64_t owner, uint16_t id);
    bool take(uint64_t owner, ReadModel &out);
    // Whose models are read before anybody else's: the world stood in.
    void favour(uint64_t owner);
    // The thread that draws: what is asked, being read or read for it is let go.
    void forget(uint64_t owner);

private:
    ModelReader();
    struct Impl;
    std::unique_ptr<Impl> m_impl;
};

} // namespace cnp
