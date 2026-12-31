#pragma once

// The models this client has, in the ids the world it is looking at uses.
//
// A world names its models in the welcome -- "core:person", "mymod:crab" -- and
// a body on the wire carries a POSITION in that list plus one. This turns that
// number back into something to draw, and it is the only place that knows a
// model is a file at all.
//
// A NAME IS NOT A PATH, and this is where that is enforced. The names come off
// the wire from somebody else's server, so "mymod:crab" becomes
// "mymod_crab.gltf" inside one directory and a name that could climb out of it
// -- a slash, a backslash, a leading dot -- is refused and counted. The same
// rule the texture pack manifest lives by, for the same reason: content arrives
// over the wire, and a model table that could name ../../.ssh/id_ed25519 reads
// whatever the player can read.
//
// A MISSING MODEL IS A BOX AND NEVER A HOLE. A client that has not got the file
// keeps no entry for that id, and the body is drawn the way every body was
// drawn before there were models. An invisible player is worse than a
// rectangular one.

#include <cstdint>
#include <functional>
#include <memory>
#include <string>
#include <unordered_map>
#include <vector>

#include "client/render/model_reader.h"
#include "client/render/model_render.h"
#include "core/media/gltf.h"
#include "core/registry/model_registry.h"

namespace cnp {

class ModelStore {
public:
    struct Entry {
        std::string   name;
        std::string   file;
        SkinnedModel  model;
        ModelRenderer renderer;
        bool          ready = false;
    };

    // One model, put in by hand at the id it should answer to, read and sent to
    // the card there and then: a local world's, and the drawing gate's.
    bool put(uint16_t id, const std::string &name, const std::string &path, std::string &why);

    // And a joined world's, which are read elsewhere (model_reader.h) while the
    // game goes on. A model is asked for once, whatever is said again; `first`
    // puts it before the rest, also when it was asked for already.
    //
    // Every id is asked for anew after clear(): a client that walks into a
    // second world is a client whose table changed underneath it.
    void ask(uint16_t id, const std::string &name, const std::shared_ptr<const ModelSource> &from, bool first);

    // What has been read, sent to the card a little at a time until `until`
    // (plat_time); nothing at all when that is past. `settled` hears of each
    // that is done with, there or not, `model.why` saying what went wrong.
    void   bring_in(double until, const std::function<void(const ReadModel &model)> &settled);
    size_t waiting() const { return m_waiting; }   // asked for and not settled
    void   favour() const { ModelReader::get().favour(m_owner); }   // before any other store's

    void clear();

    // Whether it is read, and nothing else. entry() is for drawing: a miss
    // there is something on screen waiting for its model, and is noted.
    bool has(uint16_t id) const { return ready(id) != nullptr; }
    const Entry *entry(uint16_t id) const;
    Entry       *entry(uint16_t id);
    // The same without noting a miss: for a search through the whole table by
    // name, which would otherwise queue every model it passed.
    const Entry *peek(uint16_t id) const { return ready(id); }
    Entry       *peek(uint16_t id) { return const_cast<Entry *>(ready(id)); }

    // The world's whole table, read or not, so that one wanted by its name --
    // what someone wears -- goes ahead of the rest too. named() is its id, 0
    // for a name the table has not got. clear() forgets it.
    void     name_table(const std::vector<std::string> &names);
    bool     has_table() const { return !m_ids.empty(); }
    uint16_t named(const std::string &name) const;

    // The ids entry() was asked for and did not have, each once, oldest
    // first: what is in sight goes ahead of the rest of the table, so a
    // creature or a rail near the player is drawn as itself in a frame or two
    // and not when the reading reaches its number (TODO.md, models at join).
    std::vector<uint16_t> take_wanted();

    ModelStore() = default;
    ~ModelStore() { ModelReader::get().forget(m_owner); }   // the card's things go in clear()
    ModelStore(const ModelStore &)            = delete;
    ModelStore &operator=(const ModelStore &) = delete;

    size_t size() const { return m_by_id.size(); }
    int    refused() const { return m_refused; }

private:
    // Index is the id minus one, and a gap is a model this client has not got.
    std::vector<std::unique_ptr<Entry>> m_by_id;
    int                                 m_refused = 0;
    // Asked for by a draw and not there: the queue, and who was ever queued
    // (so one that cannot be read is tried once, not every frame).
    mutable std::vector<uint16_t> m_wanted;
    mutable std::vector<bool>     m_asked;
    std::unordered_map<std::string, uint16_t> m_ids;

    static uint64_t new_owner();
    uint64_t                   m_owner   = new_owner();   // whose the reading is; another after clear()
    std::vector<bool>          m_sought;                  // by id: asked of the reader
    size_t                     m_waiting = 0;
    std::unique_ptr<ReadModel> m_half;                    // being sent, and how many of its pictures are
    size_t                     m_half_sent = 0;

    bool finish(ReadModel &read, std::string &why);
    static void let_go(ReadModel &read);

    const Entry *ready(uint16_t id) const;
};

} // namespace cnp
