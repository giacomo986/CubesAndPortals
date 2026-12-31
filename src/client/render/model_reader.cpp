#include "client/render/model_reader.h"

#include <condition_variable>
#include <deque>
#include <filesystem>
#include <fstream>
#include <iterator>
#include <mutex>
#include <thread>

#include "core/media/media_cache.h"
#include "core/os.h"
#include "core/registry/model_registry.h"

namespace cnp {
namespace {

bool read_file(const std::string &path, std::vector<uint8_t> &out)
{
    std::FILE *f = std::fopen(path.c_str(), "rb");
    if (!f) return false;
    std::fseek(f, 0, SEEK_END);
    const long n = std::ftell(f);
    std::fseek(f, 0, SEEK_SET);
    out.resize(n > 0 ? (size_t)n : 0);
    const bool ok = n > 0 && std::fread(out.data(), 1, (size_t)n, f) == (size_t)n;
    std::fclose(f);
    return ok;
}

// Left alone when it is already what it should be: a house is 64 MB, and it
// was written again at every visit.
bool write_beside(const std::string &path, const std::vector<uint8_t> &bytes)
{
    std::error_code ec;
    if (std::filesystem::file_size(path, ec) == bytes.size() && !ec)
        if (std::vector<uint8_t> had; read_file(path, had) && had == bytes) return true;
    std::ofstream f(path, std::ios::binary | std::ios::trunc);
    if (!f) return false;
    f.write((const char *)bytes.data(), (std::streamsize)bytes.size());
    return (bool)f;
}

// Out of the world's media. A model is rebuilt as a directory named by what its
// .gltf IS: two worlds serving the same character rebuild one folder, and a
// model that changes gets a new one. False when the world serves none of that
// name (nothing said) or not the whole of it (said).
bool read_served(const std::string &name, const ModelSource &from, ReadModel &out)
{
    const auto fetch = [&](const std::string &file, std::vector<uint8_t> &bytes) {
        const auto it = from.served.find(model_media_name(name, file));
        if (it == from.served.end()) return false;
        const bool ok = MediaCache::read(from.cache, it->second, bytes);
        (ok ? out.used : out.spoilt).push_back(it->second);
        return ok;
    };
    const auto fail = [&](const std::string &said) {
        out.why += "model '" + name + "': " + said + "\n";
        return false;
    };

    std::vector<uint8_t> bytes;
    if (from.cache.empty() || !fetch(kModelMediaEntry, bytes)) return false;
    const std::string dir = from.built + "/" + hash_content(bytes).hex();

    std::error_code ec;
    std::filesystem::create_directories(dir, ec);
    const std::string file = dir + "/" + kModelMediaEntry;
    if (ec || !write_beside(file, bytes)) return fail("could not write it into " + dir);

    // What else it is made of, asked of the .gltf itself rather than guessed:
    // the names it calls its buffer and its images by are the only names the
    // loader will look for, and they are refused there if any of them could
    // climb out of this directory.
    std::vector<std::string> beside;
    std::string              said;
    if (!gltf_files_beside(file, beside, said)) return fail(said);
    for (const std::string &f : beside)   // half a model is a character with a hole in it
        if (!fetch(f, bytes) || !write_beside(dir + "/" + f, bytes))
            return fail("this world did not serve " + f + ", which its .gltf names");

    if (!read_model(file, out, said)) return fail(said);
    return true;
}

} // namespace

bool read_model(const std::string &path, ReadModel &out, std::string &why)
{
    out.file  = path;
    out.model = SkinnedModel{};
    if (!load_gltf(path, out.model, why)) return false;
    add_part_clips(out.model);
    measure_reach(out.model);
    std::vector<uint8_t> bytes;
    for (pictures::Named &n : pictures::of(out.model)) {
        // Refused rather than drawn white. A character with a missing texture is
        // a white silhouette, and silently drawing one is how a broken asset
        // path ships.
        const bool there = read_file(n.path, bytes);
        if (there && pictures::hold(bytes, n.filter, n.key, &out.bytes)) {
            out.pictures.push_back(std::move(n));
            continue;
        }
        why = (there ? "a texture this model names is not a picture: "
                     : "a texture this model names could not be read: ") + n.path;
        return false;   // what is held already is let go with the rest, by who takes it
    }
    return true;
}

struct ModelReader::Impl {
    struct Job {
        uint64_t                           owner = 0;
        uint16_t                           id    = 0;
        std::string                        name;
        std::shared_ptr<const ModelSource> from;
        bool                               first = false;
    };
    // Read ahead of the card by this much and no further, for each world: the
    // house is 700 MB of pixels.
    static constexpr size_t kAhead = 32u * 1024u * 1024u;

    std::mutex                           mu;
    std::condition_variable              woken;
    std::deque<Job>                      jobs;
    std::deque<ReadModel>                done;
    std::unordered_map<uint64_t, size_t> ahead;   // bytes read for each owner and not taken
    uint64_t                             favoured = 0;
    uint64_t                             reading  = 0;   // whose is being read; 0 for nobody's, or let go
    bool                                 quit     = false;
    std::thread                          thread;

    size_t next()   // the job to do now, or how many there are
    {
        size_t best = jobs.size();
        int    rank = 4;
        for (size_t i = 0; i < jobs.size() && rank > 0; ++i) {
            const Job &j = jobs[i];
            const int  r = (j.owner == favoured ? 0 : 2) + (j.first ? 0 : 1);
            if (r >= rank) continue;
            if (const auto it = ahead.find(j.owner); it != ahead.end() && it->second >= kAhead) continue;
            best = i;
            rank = r;
        }
        return best;
    }

    void run()
    {
        this_thread_gives_way();
        std::unique_lock<std::mutex> lock(mu);
        for (;;) {
            size_t at = 0;
            woken.wait(lock, [&] { return quit || (at = next()) < jobs.size(); });
            if (quit) return;
            const Job job = std::move(jobs[at]);
            jobs.erase(jobs.begin() + (long)at);
            reading = job.owner;
            lock.unlock();

            ReadModel out;
            out.owner = job.owner;
            out.id    = job.id;
            out.name  = job.name;
            std::string file, said;
            if (model_media_name(job.name, kModelMediaEntry).empty()) {
                out.refused = true;
                out.why     = "model '" + job.name + "' is not a name a file can be served under\n";
            } else if (read_served(job.name, *job.from, out)) {
                out.ok = out.from_wire = true;
            } else if (!job.from->folder.empty()) {
                // The player's own, for whatever the world did not serve. Not
                // having it is not an error: a world may name a model this
                // player has never had, and that body is drawn as a box.
                if (!model_file_name(job.name, file)) {
                    out.refused = true;
                    out.why += "model '" + job.name + "' is not a name a file can be called\n";
                } else if (read_model(job.from->folder + "/" + file, out, said)) {
                    out.ok = true;
                } else {
                    out.why += "model '" + job.name + "': " + said + "\n";
                }
            }

            lock.lock();
            if (reading == 0) out.owner = 0;   // let go of meanwhile: forget() clears it away
            else ahead[out.owner] += out.bytes;
            reading = 0;
            done.push_back(std::move(out));
        }
    }
};

ModelReader::ModelReader() : m_impl(std::make_unique<Impl>())
{
    m_impl->thread = std::thread([this] { m_impl->run(); });
}

ModelReader::~ModelReader()
{
    {
        std::lock_guard<std::mutex> lock(m_impl->mu);
        m_impl->quit = true;
    }
    m_impl->woken.notify_all();
    m_impl->thread.join();
}

ModelReader &ModelReader::get()
{
    pictures::drop(uint64_t{0});   // its table is made first, and so outlives the thread
    static ModelReader reader;
    return reader;
}

void ModelReader::ask(uint64_t owner, uint16_t id, const std::string &name,
                      std::shared_ptr<const ModelSource> from, bool first)
{
    {
        std::lock_guard<std::mutex> lock(m_impl->mu);
        m_impl->jobs.push_back({owner, id, name, std::move(from), first});
    }
    m_impl->woken.notify_one();
}

void ModelReader::hurry(uint64_t owner, uint16_t id)
{
    std::lock_guard<std::mutex> lock(m_impl->mu);
    for (Impl::Job &j : m_impl->jobs)
        if (j.owner == owner && j.id == id) j.first = true;
}

bool ModelReader::take(uint64_t owner, ReadModel &out)
{
    {
        std::lock_guard<std::mutex> lock(m_impl->mu);
        auto                        it = m_impl->done.begin();
        while (it != m_impl->done.end() && it->owner != owner) ++it;
        if (it == m_impl->done.end()) return false;
        out = std::move(*it);
        m_impl->done.erase(it);
        m_impl->ahead[owner] -= out.bytes;
    }
    m_impl->woken.notify_one();   // there may be room to read on
    return true;
}

void ModelReader::favour(uint64_t owner)
{
    std::lock_guard<std::mutex> lock(m_impl->mu);
    m_impl->favoured = owner;
}

void ModelReader::forget(uint64_t owner)
{
    std::vector<ReadModel> gone;
    {
        std::lock_guard<std::mutex> lock(m_impl->mu);
        std::erase_if(m_impl->jobs, [&](const Impl::Job &j) { return j.owner == owner; });
        for (auto it = m_impl->done.begin(); it != m_impl->done.end();) {
            if (it->owner != owner && it->owner != 0) {
                ++it;
                continue;
            }
            gone.push_back(std::move(*it));
            it = m_impl->done.erase(it);
        }
        m_impl->ahead.erase(owner);
        if (m_impl->reading == owner) m_impl->reading = 0;
    }
    for (const ReadModel &r : gone)
        for (const pictures::Named &n : r.pictures) pictures::drop(n.key);
}

} // namespace cnp
