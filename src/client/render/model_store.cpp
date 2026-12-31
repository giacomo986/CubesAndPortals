#include "client/render/model_store.h"

#include "client/gfx/platform.h"

namespace cnp {

const ModelStore::Entry *ModelStore::ready(uint16_t id) const
{
    if (id == 0 || (size_t)id > m_by_id.size()) return nullptr;
    const std::unique_ptr<Entry> &e = m_by_id[(size_t)id - 1];
    return (e && e->ready) ? e.get() : nullptr;
}

const ModelStore::Entry *ModelStore::entry(uint16_t id) const
{
    const Entry *e = ready(id);
    if (e == nullptr && id != 0) {
        if (m_asked.size() <= id) m_asked.resize((size_t)id + 1, false);
        if (!m_asked[id]) {
            m_asked[id] = true;
            m_wanted.push_back(id);
        }
    }
    return e;
}

std::vector<uint16_t> ModelStore::take_wanted()
{
    std::vector<uint16_t> out;
    out.swap(m_wanted);
    return out;
}

ModelStore::Entry *ModelStore::entry(uint16_t id)
{
    return const_cast<Entry *>(static_cast<const ModelStore *>(this)->entry(id));
}

void ModelStore::clear()
{
    for (std::unique_ptr<Entry> &e : m_by_id)
        if (e && e->ready) e->renderer.shutdown();
    m_by_id.clear();
    m_refused = 0;
    if (m_half) let_go(*m_half);
    m_half.reset();
    ModelReader::get().forget(m_owner);
    m_owner   = new_owner();
    m_waiting = 0;
    m_sought.clear();
    m_wanted.clear();
    m_asked.clear();
    m_ids.clear();
}

void ModelStore::name_table(const std::vector<std::string> &names)
{
    for (size_t i = 0; i < names.size(); ++i) m_ids.emplace(names[i], (uint16_t)(i + 1));
}

uint16_t ModelStore::named(const std::string &name) const
{
    const auto it = m_ids.find(name);
    return it == m_ids.end() ? (uint16_t)0 : it->second;
}

uint64_t ModelStore::new_owner()
{
    static uint64_t last = 0;
    return ++last;
}

void ModelStore::let_go(ReadModel &read)
{
    for (const pictures::Named &n : read.pictures) pictures::drop(n.key);
    read.pictures.clear();
}

// Its pictures are on the card: its shape goes there, and it is ready.
bool ModelStore::finish(ReadModel &read, std::string &why)
{
    auto e   = std::make_unique<Entry>();
    e->name  = read.name;
    e->file  = read.file;
    e->model = std::move(read.model);
    if (!e->renderer.init()) {
        why = "the renderer would not start for " + read.name;
        return false;
    }
    if (!e->renderer.upload(e->model, read.pictures, why)) {
        e->renderer.shutdown();
        return false;
    }
    e->ready = true;
    if ((size_t)read.id > m_by_id.size()) m_by_id.resize((size_t)read.id);
    m_by_id[(size_t)read.id - 1] = std::move(e);
    return true;
}

bool ModelStore::put(uint16_t id, const std::string &name, const std::string &path,
                     std::string &why)
{
    if (id == 0) {
        why = "0 is the id of a body wearing nothing, and nothing can be put there";
        return false;
    }
    if ((size_t)id > m_by_id.size()) m_by_id.resize((size_t)id);   // known to have been tried

    ReadModel read;
    read.id   = id;
    read.name = name;
    bool ok   = read_model(path, read, why);
    for (const pictures::Named &n : read.pictures) pictures::send(n.key, 1e30);
    ok = ok && finish(read, why);
    let_go(read);
    return ok;
}

void ModelStore::ask(uint16_t id, const std::string &name, const std::shared_ptr<const ModelSource> &from,
                     bool first)
{
    if (id == 0 || has(id)) return;
    if (m_sought.size() <= id) m_sought.resize((size_t)id + 1, false);
    if (m_sought[id]) {
        if (first) ModelReader::get().hurry(m_owner, id);
        return;
    }
    m_sought[id] = true;
    ++m_waiting;
    ModelReader::get().ask(m_owner, id, name, from, first);
}

void ModelStore::bring_in(double until, const std::function<void(const ReadModel &model)> &settled)
{
    while (m_waiting > 0 && plat_time() < until) {
        if (!m_half) {
            ReadModel read;
            if (!ModelReader::get().take(m_owner, read)) return;
            m_half      = std::make_unique<ReadModel>(std::move(read));
            m_half_sent = 0;
        }
        while (m_half->ok && m_half_sent < m_half->pictures.size()) {
            if (!pictures::send(m_half->pictures[m_half_sent].key, until)) return;
            ++m_half_sent;
            if (plat_time() >= until) return;
        }
        std::string why;
        if (m_half->ok && !finish(*m_half, why)) {
            m_half->ok = false;
            m_half->why += "model '" + m_half->name + "': " + why + "\n";
        }
        if (m_half->refused) ++m_refused;
        --m_waiting;
        let_go(*m_half);
        settled(*m_half);
        m_half.reset();
    }
}

} // namespace cnp
