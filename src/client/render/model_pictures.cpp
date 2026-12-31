#include "client/render/model_pictures.h"

#include <algorithm>
#include <mutex>
#include <unordered_map>

#include "client/gfx/platform.h"

namespace cnp::pictures {
namespace {

struct Shared {
    int            users = 0;
    int            w = 0, h = 0;
    int            rows = 0;         // how many of them are on the card
    unsigned char *px   = nullptr;   // decoded and not all sent yet
    gfx_filter     filter = GFX_FILTER_LINEAR;
    bool           sent = false;
    gfx_texture    tex{0};
};

// The lock is for the table and for `users`, `px` and `sent`; the rest is only
// ever touched by the thread that draws. That thread alone takes entries out,
// and an unordered_map leaves the others where they are, so it may hold on to
// one while it is not holding the lock.
struct Table {
    std::mutex                             mu;
    std::unordered_map<uint64_t, Shared>   all;
    std::unordered_map<uint32_t, uint64_t> by_texture;
};
Table &table()
{
    static Table t;
    return t;
}

constexpr int kStrip = 512 * 1024;   // bytes sent at a time: about a tenth of a millisecond

} // namespace

gfx_filter base_filter(const SkinnedModel &model, const ModelMaterial &mat)
{
    return model.baked ? GFX_FILTER_LINEAR_MIP : mat.pixels ? GFX_FILTER_PIXELS : GFX_FILTER_LINEAR;
}

std::vector<Named> of(const SkinnedModel &model)
{
    std::vector<Named> out;
    const auto         want = [&](const std::string &path, gfx_filter filter) {
        if (path.empty()) return;
        for (const Named &n : out)
            if (n.path == path && n.filter == filter) return;
        out.push_back({path, filter});
    };
    for (const std::string &room : model.room) want(room, GFX_FILTER_LINEAR_MIP);
    for (const ModelPart &part : model.parts) {
        if (part.material < 0 || (size_t)part.material >= model.materials.size()) continue;
        const ModelMaterial &mat = model.materials[(size_t)part.material];
        want(mat.texture, base_filter(model, mat));
        if (!model.baked) continue;
        for (const std::string &light : mat.light) want(light, GFX_FILTER_LINEAR);
        want(mat.normal, GFX_FILTER_LINEAR_MIP);
    }
    return out;
}

bool hold(const std::vector<uint8_t> &bytes, gfx_filter filter, uint64_t &key, size_t *fresh)
{
    uint64_t h = 1469598103934665603ull + (uint64_t)filter;
    for (uint8_t b : bytes) h = (h ^ b) * 1099511628211ull;

    Table &t = table();
    {
        std::lock_guard<std::mutex> lock(t.mu);
        const auto                  it = t.all.find(h);
        if (it != t.all.end() && (it->second.px != nullptr || it->second.sent)) {
            ++it->second.users;
            key = h;
            return true;
        }
    }

    int            w = 0, tall = 0;
    unsigned char *px = gfx_image_decode_rgba(bytes.data(), (int)bytes.size(), &w, &tall);
    if (px == nullptr) return false;

    std::lock_guard<std::mutex> lock(t.mu);
    Shared                     &s = t.all[h];
    ++s.users;
    key = h;
    if (s.px != nullptr || s.sent) {   // somebody else was at it too
        gfx_image_free(px);
        return true;
    }
    s.w    = w;
    s.h    = tall;
    s.px   = px;
    s.filter = filter;
    if (fresh) *fresh += (size_t)w * (size_t)tall * 4;
    return true;
}

bool send(uint64_t key, double until)
{
    Table  &t = table();
    Shared *s = nullptr;
    {
        std::lock_guard<std::mutex> lock(t.mu);
        const auto                  it = t.all.find(key);
        if (it == t.all.end()) return true;   // nothing to wait for: texture() says there is none
        s = &it->second;
        if (s->sent) return true;
    }

    if (s->tex.id == 0) {
        s->tex  = gfx_texture_reserve(s->w, s->h, GFX_PF_RGBA8);
        s->rows = 0;
    }
    const int strip = std::max(1, kStrip / (s->w * 4));
    while (s->rows < s->h && s->tex.id != 0) {
        const int n = std::min(strip, s->h - s->rows);
        gfx_texture_update(s->tex, s->px + (size_t)s->rows * (size_t)s->w * 4, 0, s->rows, s->w, n, GFX_PF_RGBA8);
        s->rows += n;
        if (s->rows < s->h && plat_time() >= until) return false;
    }
    if (s->tex.id != 0) gfx_texture_filter(s->tex, s->w, s->h, GFX_PF_RGBA8, s->filter);

    std::lock_guard<std::mutex> lock(t.mu);
    gfx_image_free(s->px);
    s->px   = nullptr;
    s->sent = true;
    if (s->tex.id != 0) t.by_texture[s->tex.id] = key;
    return true;
}

gfx_texture texture(uint64_t key)
{
    Table                      &t = table();
    std::lock_guard<std::mutex> lock(t.mu);
    const auto                  it = t.all.find(key);
    if (it == t.all.end() || it->second.tex.id == 0) return gfx_texture{0};
    ++it->second.users;
    return it->second.tex;
}

void drop(uint64_t key)
{
    Table                      &t = table();
    std::lock_guard<std::mutex> lock(t.mu);
    const auto                  it = t.all.find(key);
    if (it == t.all.end() || --it->second.users > 0) return;
    if (it->second.tex.id != 0) {
        t.by_texture.erase(it->second.tex.id);
        gfx_texture_destroy(it->second.tex);
    }
    gfx_image_free(it->second.px);
    t.all.erase(it);
}

void drop(gfx_texture tex)
{
    uint64_t key = 0;
    {
        Table                      &t = table();
        std::lock_guard<std::mutex> lock(t.mu);
        const auto                  it = t.by_texture.find(tex.id);
        if (it == t.by_texture.end()) return;
        key = it->second;
    }
    drop(key);
}

} // namespace cnp::pictures
