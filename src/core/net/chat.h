#pragma once

#include <map>
#include <cctype>
#include <string>
#include <vector>

// What a server and the single-process client both do with a line of chat that
// starts with '/': find the command, or say it is not there. Two hosts, one
// rule, so /help reads the same whichever side answers it.

namespace cnp {
namespace net {

// A /command a mod declared (core.command). Only `owner` hears it.
struct ChatCommand {
    std::string owner;
    std::string help;
    std::string perm;   // what a player needs to run it (src/server/admin.h); "" anybody
};
using ChatCommands = std::map<std::string, ChatCommand>;

// The engine's own, which no mod may take.
inline bool chat_builtin(const std::string &name) { return name == "help" || name == "list"; }

// 1 to 32 of a-z, 0-9, '_' and '-': what a player can type without guessing.
inline bool chat_command_name_ok(const std::string &name)
{
    if (name.empty() || name.size() > 32) return false;
    for (const char c : name)
        if (!((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c == '_' || c == '-'))
            return false;
    return true;
}

// "/tp 1 2 3" is "tp" and "1 2 3". False for a line that is not a command.
inline bool chat_split(const std::string &line, std::string &name, std::string &args)
{
    if (line.size() < 2 || line[0] != '/') return false;
    const size_t space = line.find(' ');
    name               = line.substr(1, space == std::string::npos ? std::string::npos : space - 1);
    args               = space == std::string::npos ? "" : line.substr(space + 1);
    args.erase(0, args.find_first_not_of(' '));
    return true;
}

// What /help answers, one line each.
inline std::vector<std::string> chat_help(const ChatCommands &mods)
{
    std::vector<std::string> out = {"/help [WORD] -- this list, or the lines with WORD in them",
                                    "/list -- who is in this world"};
    for (const auto &[name, c] : mods)
        out.push_back("/" + name + (c.help.empty() ? "" : " " + c.help));
    return out;
}

// /help WORD: the lines with WORD in them, case aside -- forty commands are
// more than the chat shows at once. All of them for no word; for a word in
// none, a line that says so.
inline std::vector<std::string> chat_help_with(std::vector<std::string> lines, const std::string &word)
{
    std::string w = word.substr(0, word.find(' '));
    if (w.empty()) return lines;
    if (w[0] == '/') w.erase(0, 1);
    const auto low = [](std::string t) {
        for (char &c : t) c = (char)std::tolower((unsigned char)c);
        return t;
    };
    const std::string lw = low(w);
    std::vector<std::string> out;
    for (std::string &l : lines)
        if (low(l).find(lw) != std::string::npos) out.push_back(std::move(l));
    if (out.empty()) out.push_back("No command with '" + w + "' in it -- /help lists them all");
    return out;
}

} // namespace net
} // namespace cnp
