--!strict
-- The scripting API, declared once (DESIGN.md 5.4).
--
-- This table is the single source of truth for three files that used to be
-- written by hand and drift apart: the C++ glue, the .d.luau type definitions a
-- mod author's editor reads, and the reference documentation. Adding a function
-- here is six lines; adding one by hand was fifty and a documentation update
-- somebody would forget.
--
-- Argument types are C types, not Lua ones, because the generator has to emit
-- both sides: `int` becomes luaL_checkinteger on the way in and `number` in the
-- type definitions.
--
-- An argument with a `default` becomes optional in Lua and in the .d.luau.

export type Arg = {
    name: string,
    type: string,          -- "int" | "float" | "string" | "bool"
    default: any?,         -- present = optional
    doc: string?,
}

export type Fn = {
    name: string,          -- as seen from Lua: core.<name>
    host: string,          -- the script_host field it calls
    ret: string?,          -- nil = returns nothing; "flag" = a yes or no
                           -- (the host answers 1 or 0; Lua sees true/false from api 2)
    args: { Arg },
    doc: string,
}

local api: { Fn } = {
    {
        name = "set_block",
        host = "set_block",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "id", type = "int", doc = "Block id, as returned by register_node or node_id. 0 is air." },
        },
        doc = "Sets one block. Out-of-world coordinates are ignored, not an error. The "
           .. "cell is left facing 0: this call says which block, not which way round, "
           .. "and a cell keeps no turn of the block that was in it. Say the turn with "
           .. "core.set_facing after it.",
    },
    {
        name = "set_facing",
        host = "set_facing",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "facing", type = "int",
              doc = "0 to core.node_turns(block) - 1; anything else is refused, and the log says so." },
        },
        doc = "Turns one cell. A block with a FRONT wears its pictures moved round by "
           .. "this, and placing one turns the cell to face the player -- so this is the "
           .. "same byte, written by a mod instead. It is on the CELL and not on the "
           .. "block: every cell has one, and it means nothing to a block with no front.",
    },
    {
        name = "get_facing",
        host = "get_facing",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "How far one cell is turned, 0 to core.node_turns(its block) - 1. Zero outside the world, the same answer "
           .. "as for a cell nobody has turned.",
    },
    {
        name = "get_block",
        host = "get_block",
        ret  = "int?",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "Reads one block: its id, air 0. Nil where the column is not in memory (not made yet, or let go): "
           .. "not air, not known. Above and below every layer the world has, air.",
    },
    {
        name = "set_portal",
        host = "set_portal",
        args = {
            { name = "index", type = "int", doc = "0 is portal A, 1 is portal B; 2 to 7 a third to eighth --portal-to." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
        },
        doc = "Moves a portal to a new centre. Every copy of that opening follows -- "
           .. "both ends of the renderer's pair AND the one the body walks through. "
           .. "Miss any of them and the portal is drawn in one place and teleports "
           .. "from another. On a server it places the world's two openings "
           .. "(--portals), and only while the mods load: the pair goes to every "
           .. "client, and one moved afterwards would be the same lie. Later calls "
           .. "are ignored, and said once.",
    },
    {
        name = "get_portal",
        host = "get_portal",
        ret  = "pos",
        args = {
            { name = "index", type = "int", doc = "0 is portal A, 1 is portal B; 2 to 7 a third to eighth --portal-to." },
            { name = "axis", type = "int", doc = "0 is x, 1 is y, 2 is z." },
        },
        doc = "Where a portal is now, one axis at a time. Use it to move a portal "
           .. "RELATIVE to where it already is: a mod that writes absolute "
           .. "coordinates instead is hardcoding the scene it was written against.",
    },
    {
        name = "portal_room",
        host = "portal_room",
        ret  = "string",
        args = {
            { name = "index", type = "int", doc = "One of the world's openings that lead to other worlds (--portal-to), 0 to 27." },
        },
        doc = "The room of this server that opening leads to (--portal-to @ROOM), or an empty "
           .. "string: no such opening, or one onto another server. Known while the mods load, "
           .. "so a mod can build each opening a gate that looks like the world behind it.",
    },
    {
        name = "room",
        host = "room",
        ret  = "string",
        args = {},
        doc = "The name of the room this world is on a server of several (--room NAME), or an "
           .. "empty string: a server of one world, or a player's machine. Known while the mods "
           .. "load, so a mod loaded in two rooms can be something else in each: mods/pocket "
           .. "makes doors in the sandbox and the halls behind them in the room \"pockets\".",
    },
    {
        name = "portal_place",
        host = "portal_place",
        ret  = "flag",
        args = {
            { name = "index", type = "int", doc = "0 to 7: one of the world's openings that lead to other worlds (--portal-to); 2 to 7 only when they do." },
            { name = "x", type = "pos", doc = "The centre of the opening." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "axis", type = "int", doc = "0 XY (it faces along z), 1 YZ (along x)." },
            { name = "sign", type = "int", doc = "1 or -1: which way its front faces." },
            { name = "half_w", type = "float", default = 0.5, doc = "Half its width, up to 16: 0.5 is one node wide." },
            { name = "half_h", type = "float", default = 1.0, doc = "Half its height, up to 16: 1.0 is two nodes tall." },
        },
        doc = "Moves one of the world's two openings while the world runs, on a server: a "
           .. "frame a player built and lit becomes the way to the world that opening leads "
           .. "to, and the old place is a frame with nothing in it. Every player is sent the "
           .. "change, and a crossing from the far world comes out here. Returns 1, or 0 on "
           .. "a world that is not running yet, in a single-process client, or for an index "
           .. "or a shape out of range.",
    },
    {
        name = "portal_open",
        host = "portal_open",
        ret  = "int",
        args = {
            { name = "x", type = "pos", doc = "The centre of the opening." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "axis", type = "int",
              doc = "The plane it lies in: 0 is XY (it faces along z), 1 is YZ (along x), 2 is XZ (a floor or a ceiling)." },
            { name = "sign", type = "int", doc = "1 or -1: which way along that axis its front faces." },
            { name = "rot", type = "int", doc = "0..3 quarter turns of the opening about its front." },
            { name = "half_w", type = "float", doc = "Half its width, along its own right, after the turn. At most 128." },
            { name = "half_h", type = "float", doc = "Half its height, along its own up. At most 128." },
            { name = "colour", type = "int", default = 0,
              doc = "What it shows while it leads nowhere: 0 green (a fixed portal), 1 blue, 2 orange (a portal gun's)." },
        },
        doc = "Opens a portal while the world runs, on a server, and returns its id: the lowest "
           .. "free one -- or, when a portal in the same plane already has this centre, that one, "
           .. "which takes the new shape, so a frame turned or flipped from its menu stays the "
           .. "same portal. It leads to the portal it is linked with (core.portal_link); until "
           .. "something links it, id i leads to i xor 1, so 0 and 1 are a pair, 2 and 3, and "
           .. "so on. A world holds as many as mods open: they are VIRTUAL, and every half "
           .. "second the server gives its 40 openings to the ones within 160 nodes of a "
           .. "player and to whatever those lead to, nearest first; the rest are drawn and "
           .. "crossed by nobody until somebody comes near. So the limit is how many are in "
           .. "use near players at once, and a portal opened is live on the next tick, not "
           .. "the one it was opened in. In a world whose openings 0 and 1 lead to another "
           .. "world (--portal-to), those mouths are not handed out. "
           .. "Returns -1 for a shape out of range, no world to open it in yet (a room's "
           .. "openings exist a few ticks after the first core:tick, so ask again until it "
           .. "opens), or the single-process client, whose two openings are its scene's.",
    },
    {
        name = "portal_link",
        host = "portal_link",
        ret  = "flag",
        args = {
            { name = "a", type = "int", doc = "A portal, as portal_open returned it." },
            { name = "b", type = "int", doc = "The portal it leads to, or -1 for none." },
        },
        doc = "Makes two openings lead to each other, on a server: what is seen in one is "
           .. "seen from the other, and a body walking into one comes out of the other. "
           .. "Whatever either led to before leads nowhere now. An id with no portal yet "
           .. "may be linked, so a mod can link before it opens. Returns 1, or 0 for an "
           .. "index out of range or no server.",
    },
    {
        name = "portal_move",
        host = "portal_move",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A portal, as portal_open returned it." },
            { name = "x", type = "pos", doc = "Its new centre." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "axis", type = "int", default = -1, doc = "A new plane, or -1 to keep it." },
            { name = "sign", type = "int", default = 0, doc = "A new front, 1 or -1, or 0 to keep it." },
            { name = "rot", type = "int", default = -1, doc = "New quarter turns, or -1 to keep them." },
            { name = "nx", type = "float", default = 0, doc = "A front turned freely, any way at all: with ny, nz. All three 0 keeps the plane's." },
            { name = "ny", type = "float", default = 0 },
            { name = "nz", type = "float", default = 0 },
            { name = "ux", type = "float", default = 0, doc = "Its up, with uy, uz: made at right angles to the front. All 0: world up, or north for a front up or down." },
            { name = "uy", type = "float", default = 0 },
            { name = "uz", type = "float", default = 0 },
        },
        doc = "Moves an open portal while the world runs, on a server: a door sliding along a "
           .. "rail, a portal carried by a cart. Called every tick it MOVES -- the same opening, "
           .. "going at the speed of the last two moves, drawn going smoothly on every client, "
           .. "and a body crossing it is handed over relative to it: what goes in at rest comes "
           .. "out at the far end's speed. A move stopped for a fifth of a second stands it still. "
           .. "A new plane, front or turn, or a jump of more than four nodes, puts it there instead, "
           .. "as a portal opened anew. Given a front (nx, ny, nz) it is turned freely, any way at all, "
           .. "and may turn on every tick and stay the same opening; it is crossed by a floor's "
           .. "rules when it faces nearer up or down than sideways. Close it later by its new "
           .. "centre. Returns 1, or 0 for no such portal or no server.",
    },
    {
        name = "portal_scale",
        host = "portal_scale",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A portal, as portal_open returned it." },
            { name = "on", type = "bool", default = true, doc = "false: a hole of its own size again." },
        },
        doc = "Makes an open portal one that SCALES, on a server. Linked to another that scales and "
           .. "is of another size, what crosses comes out as big against the far end as it was "
           .. "against this one -- walked into a door-sized opening on a table, out of one an inch "
           .. "high as a body an inch high (core.body_scale), and back -- and what is seen through "
           .. "it is seen at that scale. Proportions are the far end's half height over this one's; "
           .. "give both the same shape. One that scales stands in the air, as one turned freely. "
           .. "Returns 1, or 0 for no such portal or no server.",
    },
    {
        name = "portal_flat",
        host = "portal_flat",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A portal, as portal_open returned it." },
            { name = "on", type = "bool", default = true, doc = "false: the doorway again." },
        },
        doc = "Makes an open portal FLAT, on a server: the face of the node its centre is in, on "
           .. "the side it faces, and not a doorway a node deep -- a portal gun's opening, its node "
           .. "behind the face hollow (node boxes). The picture, the cut of whatever is halfway "
           .. "through and where it comes out are all on that face at both ends: a box pushed a "
           .. "hand into one shows a hand out of the other, a body is put through when its middle "
           .. "passes the face, and a box that tumbles is let into the hole for real (the wall "
           .. "round it still stops it). Give both ends of a pair the same. Never one turned "
           .. "freely or that scales. core.portal_open at its centre again makes it a doorway. "
           .. "Returns 1, or 0 for no such portal or no server.",
    },
    {
        name = "portal_ready",
        host = "portal_ready",
        ret  = "flag",
        args = {
            { name = "x", type = "pos", doc = "The centre of an opening onto another room or world, within a node." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
        },
        doc = "On a player's machine: whether what is through that opening can be looked at now -- the "
           .. "place on the other side here with its blocks, models and code, the opening drawn and the "
           .. "green over it gone. For a door that is opened only onto a finished place (mods/miccia's). "
           .. "False again when the opening is no longer among the nearest, which are the only ones "
           .. "looked into. Of the world stood in: one seen through an opening (core.render.eye) keeps the "
           .. "answers it had when it was left. Always false on a server.",
    },
    {
        name = "portal_ray",
        host = "portal_ray",
        rets = { "pos", "pos", "pos", "float", "float", "float", "int", "float" },
        args = {
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "dx", type = "float" },
            { name = "dy", type = "float" },
            { name = "dz", type = "float", doc = "The direction; it need not be of length 1." },
            { name = "len", type = "float", doc = "How far it goes, along the line bent by every opening." },
        },
        doc = "A line that goes on through the open portals it meets: from x, y, z along dx, dy, dz "
           .. "for `len`, and at an opening's picture, met from the front, on out of the other end "
           .. "as what is seen through it is (up to four times). Returns where it ends and the "
           .. "way it runs there, how many openings it went through, and how far along it met "
           .. "the first (`len` for none). Blocks are not looked at: core.raycast along each "
           .. "leg -- the first from x, y, z for that far, the last back from the end. What a "
           .. "thing held up to a portal is carried by: the hands are here, the thing wherever "
           .. "the line of sight goes. On a server its portals (core.portal_open, linked); on a "
           .. "player's machine the openings of its world it sees through.",
    },
    {
        name = "portal_window",
        host = "portal_window",
        ret  = "flag",
        args = {
            { name = "a", type = "int", doc = "The portal to look through, as portal_open returned it." },
            { name = "b", type = "int", doc = "The portal it looks out of." },
        },
        doc = "Links a to b as a WINDOW, on a server: a shows what b faces, and b is drawn from "
           .. "nowhere, so whoever is over there sees nothing; nothing crosses either, and a "
           .. "window lets solid blocks stand in front of it. The player near a is sent all of "
           .. "what b is as wide as (chunks and bodies), and core.portal_scale on both makes it a "
           .. "miniature. Returns 1, or 0 for no such portals or no server.",
    },
    {
        name = "portal_close",
        host = "portal_close",
        ret  = "int",
        args = {
            { name = "x", type = "pos", doc = "The centre portal_open was given." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
        },
        doc = "Closes the opening with that centre, on a server: nothing is drawn in it or "
           .. "crosses it, and the other end leads nowhere until something is opened again. "
           .. "By centre and not by id, so a mod closes the portal it opened and not "
           .. "whatever has taken that id since. Returns which portal it was, or -1.",
    },
    {
        name = "portal_seal",
        host = "portal_seal",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
            { name = "index", type = "int", doc = "A mouth onto another room (--portal-to), 0..15." },
            { name = "sealed", type = "bool" },
        },
        doc = "Shuts one mouth to one player, or opens it again, on a server: sealed, that "
           .. "player sees a red membrane across it and does not walk through; opened, the "
           .. "membrane parts onto the world behind it. Everybody else is not touched -- a way "
           .. "out that opens for whoever passed the trial behind it. Forgotten when the player "
           .. "leaves this world: seal again on arrival. Returns 1, or 0 for no such player or "
           .. "an index that is not a mouth.",
    },
    {
        name = "far_portal_set",
        host = "far_portal_set",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "What friends see it called: 1 to 96 printable characters, one per room." },
            { name = "x", type = "pos", doc = "The centre of the hole." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "axis", type = "int", doc = "0 XY (it faces along z), 1 YZ (along x): it stands up." },
            { name = "sign", type = "int", doc = "1 or -1: which way its front faces." },
            { name = "half_w", type = "float", doc = "Half its width, up to 16." },
            { name = "half_h", type = "float", doc = "Half its height, up to 16." },
            { name = "offered", type = "string", doc = "The friend servers (/friend) it is offered to, comma separated; empty for none." },
            { name = "ignore", type = "string", default = "", doc = "Checks this portal does without, comma separated: offline (the friend need not have been heard from, and a link asked for waits for it for ever), protocol (no protocol in common), size (holes of two sizes). Each one makes a link easier and a crossing likelier to fail." },
        },
        doc = "Opens or reshapes a portal to another server, on a server with --federation: "
           .. "it is offered to those friend servers (the ones sharing portals), whose portals "
           .. "offered to this server core.far_portals lists, and leads nowhere -- no opening at "
           .. "all -- until core.far_portal_link links it to one of them and that server takes "
           .. "the link. Then it is one of the world's mouths: an opening onto the other server, "
           .. "crossed on a ticket this server signs, and the far server's key is checked by "
           .. "the client. A link made is kept in the world file and outlives either server "
           .. "being off; it comes undone when either side unlinks, closes, stops offering or "
           .. "resizes its portal, or when either server's signing key changes. Returns 1, or "
           .. "0 for a bad name, a lying shape or no server.",
    },
    {
        name = "far_portal_close",
        host = "far_portal_close",
        ret  = "flag",
        args = {
            { name = "name", type = "string" },
        },
        doc = "Closes a portal to another server: its link goes, on both servers, and its mouth "
           .. "is given back. Returns 1, or 0 for no such portal.",
    },
    {
        name = "far_portal_link",
        host = "far_portal_link",
        ret  = "string",
        args = {
            { name = "name", type = "string", doc = "One of this room's, as far_portal_set named it." },
            { name = "server", type = "string", doc = "The friend server, as /friend named it; empty unlinks." },
            { name = "room", type = "string", doc = "Its room the portal is in, as core.far_portals says." },
            { name = "far_name", type = "string" },
        },
        doc = "Links a portal to another server to one a friend offers this server, after every "
           .. "check that can be made from here: the friend shares portals and was heard from "
           .. "in the last 90 s, this portal is offered to it, its portal is offered here and "
           .. "linked to no other, some protocol is spoken by both servers, and the two holes "
           .. "are the same size -- less what far_portal_set's `ignore` leaves out. Asked for, "
           .. "the link is made when the friend takes it -- it checks the same on its side, by "
           .. "its own portal's `ignore`, and says why when it refuses -- and comes undone if it "
           .. "does not within a minute, unless `offline` is ignored: then it waits "
           .. "(core.far_portal_state). Returns \"\" when asked for or unlinked, or why not.",
    },
    {
        name = "far_portal_state",
        host = "far_portal_state",
        ret  = "string",
        args = {
            { name = "name", type = "string" },
        },
        doc = "Where a portal to another server leads: \"none\" (then a tab and why, when a link "
           .. "came undone), \"asking FRIEND\\tROOM\\tNAME\" while the friend has not taken it, "
           .. "or \"linked FRIEND\\tROOM\\tNAME\".",
    },
    {
        name = "far_portals",
        host = "far_portals",
        ret  = "string",
        args = {
            { name = "name", type = "string", default = "", doc = "This room's portal the list is for: each far one then says whether it fits it." },
        },
        doc = "The friend servers sharing portals and what each offers this server, a line each. "
           .. "\"S\\tFRIEND\\tok\\tENGINE\" for a friend that can be linked to, or a reason "
           .. "instead of ok (not heard from, no protocol in common); \"P\\tFRIEND\\tROOM\\tNAME"
           .. "\\tSTATE\\tWHY\" for each of its portals, STATE free, busy (linked to another) or "
           .. "yours (linked to `name`), WHY empty when `name` could be linked to it.",
    },
    {
        name = "room_portal_set",
        host = "room_portal_set",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "What it is called in this room: 1 to 96 printable characters." },
            { name = "x", type = "pos", doc = "The centre of the hole." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "axis", type = "int", doc = "0 XY (it faces along z), 1 YZ (along x): it stands up." },
            { name = "sign", type = "int", doc = "1 or -1: which way its front faces." },
            { name = "half_w", type = "float", doc = "Half its width, up to 16." },
            { name = "half_h", type = "float", doc = "Half its height, up to 16." },
            { name = "flat", type = "bool", default = false, doc = "true: the face of the node its centre is in, on "
              .. "the side it faces, and not a doorway a node deep (core.portal_flat). Say the same at both ends." },
        },
        doc = "Sets or reshapes a portal to another room of this server, made while it runs. It "
           .. "leads nowhere, and is no opening at all, until core.room_portal_link links it to "
           .. "one in another room. Linked, it holds none of the world's mouths until a player is "
           .. "within 160 nodes of either end: the server gives the mouths it has to spare -- "
           .. "those past the world's own (--portal-to) and its own that are parked "
           .. "(core.portal_park) -- to the linked portals nearest a player, and takes them back "
           .. "from the rest. So a world holds as many as are built; what is bounded is how many "
           .. "are in use near players at once. Nothing is kept across a restart: the mod says "
           .. "its portals and their links again. Another size than it had, or flat where it was "
           .. "not, unlinks it. Returns "
           .. "1, or 0 for a bad name, a lying shape or no server.",
    },
    {
        name = "room_portal_close",
        host = "room_portal_close",
        ret  = "flag",
        args = {
            { name = "name", type = "string" },
        },
        doc = "Closes a portal to another room: what it led to leads nowhere, and its mouth is "
           .. "given back. Returns 1, or 0 for no such portal.",
    },
    {
        name = "room_portal_link",
        host = "room_portal_link",
        ret  = "string",
        args = {
            { name = "name", type = "string", doc = "One of this room's, as room_portal_set named it." },
            { name = "room", type = "string", doc = "The other room, as --room named it; empty unlinks." },
            { name = "far_name", type = "string", doc = "Its portal there." },
        },
        doc = "Links a portal to another room to one of that room's: each leads to the other, and "
           .. "whatever either led to before leads nowhere. The two holes are the same size. When "
           .. "the far one is not there yet -- its room's mod has not set it again after a "
           .. "restart -- the link waits, and is made when it comes. Returns \"\" when linked, "
           .. "waiting or unlinked, or why not.",
    },
    {
        name = "room_portal_state",
        host = "room_portal_state",
        ret  = "string",
        args = {
            { name = "name", type = "string" },
        },
        doc = "Where a portal to another room leads: \"none\", \"waiting ROOM\\tNAME\" while the far "
           .. "one is not there or leads elsewhere, or \"linked ROOM\\tNAME\\tlive\" with a mouth "
           .. "at both ends now, \"...\\tidle\" with nobody near or no mouth to spare.",
    },
    {
        name = "room_portals",
        host = "room_portals",
        ret  = "string",
        args = {
            { name = "name", type = "string", default = "", doc = "This room's portal the list is for: each far one then says whether it fits it." },
        },
        doc = "The other rooms of this server and their portals, a line each: \"R\\tROOM\" for a "
           .. "room, then \"P\\tROOM\\tNAME\\tSTATE\\tWHY\" for each of its portals, STATE free, busy "
           .. "(linked to another) or yours (linked to `name`), WHY empty when `name` could be "
           .. "linked to it.",
    },
    {
        name = "room_access",
        host = "room_access",
        ret  = "flag",
        args = {
            { name = "room", type = "string", doc = "A room of this server, up or not." },
            { name = "who", type = "string",
              doc = "\"*\" for everybody else, \"name:NAME\" for a player by name, \"key:HEX\" for one by the start of their key (core.player_key without its colons)." },
            { name = "look", type = "bool", doc = "May see into the room through a portal: without it the portal is a red membrane to them." },
            { name = "enter", type = "bool", doc = "May go in: without it the portal shows the room and does not take them." },
        },
        doc = "Who may look into a room of this server and who may go in, kept by the server for "
           .. "its life whether the room is up or not: a player's own room (mods/home) says it. A room "
           .. "with no rule is open to everybody; the first call makes one, \"*\" its default "
           .. "(look and enter until set). Whoever has the `portals` permission may always do both. "
           .. "Checked at the portals of every room that lead there and by the room itself. "
           .. "Returns 1, or 0 for a bad room or `who`.",
    },
    {
        name = "room_access_clear",
        host = "room_access_clear",
        ret  = "flag",
        args = {
            { name = "room", type = "string" },
        },
        doc = "Takes a room's rule away (core.room_access): open to everybody again. Returns 1, or 0 "
           .. "when it had none.",
    },
    {
        name = "room_send",
        host = "room_send",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
            { name = "room", type = "string", default = "", doc = "Another room of this server; \"\" is its first." },
        },
        doc = "Sends a player to another room of this server, at its spawn: the way out of a room "
           .. "whose way in is gone, or the way into one with none (a workshop). A room the rooms file "
           .. "names that is down, or one its template makes, is started for it, the player waiting "
           .. "for it as at a portal. The player arrives as through a portal, on a ticket this room "
           .. "signs, after a countdown of at least 3 s on their screen while what is round that spawn "
           .. "is sent to them (longer while it is still coming, 12 s at most); they play on here "
           .. "meanwhile. Returns 1, or 0 for no such player, a player only looking in, or no such room.",
    },
    {
        name = "portal_park",
        host = "portal_park",
        ret  = "flag",
        args = {
            { name = "index", type = "int", doc = "One of the world's own mouths (--portal-to), 0 on." },
        },
        doc = "Says one of the world's own mouths is not in use now -- a second way in nobody is "
           .. "near, a door's mouth with no door to stand in -- instead of putting it out of sight. "
           .. "Its opening goes, and until core.portal_place puts it somewhere again the mouth may "
           .. "be lent to a portal between rooms (core.room_portal_set); placed again, whatever "
           .. "borrowed it gives it back at once. A seal on it (core.portal_seal) does not hold "
           .. "for the borrower. Returns 1, or 0 for an index that is not one of the world's own "
           .. "or no server.",
    },
    {
        name = "log",
        host = "log",
        args = {
            { name = "message", type = "string" },
        },
        doc = "Writes a line to the engine log, prefixed with the mod's name.",
    },
    {
        name = "register_node",
        host = "register_node",
        ret  = "int",
        args = {
            { name = "name", type = "string", doc = "Namespaced, like \"mymod:copper\"." },
            { name = "r", type = "int", default = 180 },
            { name = "g", type = "int", default = 180 },
            { name = "b", type = "int", default = 180 },
            { name = "solid", type = "bool", default = true, doc = "Stops movement and light." },
            { name = "light_source", type = "int", default = 0, doc = "0..15, block light emitted, of the block's own colour (r, g, b), paler." },
            { name = "turn", type = "string", default = "",
              doc = "What a cell's facing byte MEANS for this block, and nothing means it "
                 .. "does not turn. \"upright\": 0..3 quarter turns about the vertical, "
                 .. "which is a chest or a furnace. \"facedir\": 0..23, any orientation of "
                 .. "a cube -- a log lying down, a stair. \"wallmounted\": 0..5, the FACE "
                 .. "the block's front points at -- a ladder, a sign. Placing a block turns "
                 .. "the cell to face whoever put it down, or, for a wallmounted one, out of "
                 .. "the face they clicked; core.set_facing writes the byte and "
                 .. "core.get_facing reads it. The id in the world is the one this call "
                 .. "returned whichever way the block faces, so a handler compares against "
                 .. "it directly. An unknown word is a load error, not a block that quietly "
                 .. "does not turn." },
            { name = "dig_level", type = "int", default = 0,
              doc = "What a hand must be holding for this to come out at all. 0 is a bare "
                 .. "hand, which is what every block is unless it says otherwise; a block "
                 .. "asking for 2 does not break for a level 1 tool however long anybody "
                 .. "holds the button. A LEVEL and not a kind: a level 2 axe digs this as "
                 .. "well as a level 2 pick does. Separate from breakable -- the floor of "
                 .. "the world is not a very hard block, and no tool ever takes it out." },
            { name = "hardness", type = "float", default = 0.0,
              doc = "How many SECONDS this takes to dig with a bare hand, divided by the "
                 .. "tool's dig_speed. Zero is instant, which is what every block is unless "
                 .. "it says otherwise. The player holds the button; the server times it." },
            { name = "material", type = "string", default = "",
              doc = "What this block is MADE of -- \"stone\", \"soil\", \"wood\" -- which is "
                 .. "what a tool is for. A tool's dig_level and dig_speed count against the "
                 .. "material it names in register_item's `digs` and are a bare hand's "
                 .. "against everything else, so a shovel is quick through soil and no help "
                 .. "at all in front of stone. Empty is a block that does not say, and it is "
                 .. "dug by any tool for whatever that tool is worth." },
        },
        doc = "Declares a block and returns its id. Registering the same name again "
           .. "keeps the id, which is what makes a hot reload possible without "
           .. "renumbering a world.",
    },
    {
        name = "node_model",
        host = "node_model",
        ret  = "int",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "model", type = "int",
              doc = "A model id from core.register_model, or 0 to put the block back to "
                 .. "being drawn from its own table." },
        },
        doc = "Draws a block as a MODEL -- the same glTF a body wears -- and returns the "
           .. "model it now wears, or 0 if the world has no such model.\n\n"
           .. "The model is the picture and the boxes are the block: a body is stopped by "
           .. "core.node_box's boxes and a ray finds those, never the mesh, because a mesh "
           .. "is a thousand triangles and a collision is a handful of boxes. A block that "
           .. "wants a shape under its model declares both.\n\n"
           .. "It is turned about the middle of its cell by the cell's facing byte, like a "
           .. "box is, so a model authored inside the unit cube with its feet at 0 stands "
           .. "where the block is and faces the way it was put down. A client that has not "
           .. "got the file draws the boxes instead, and a block with none draws nothing: "
           .. "never a cube, because a cube is what it is not.",
    },
    {
        name = "node_drop",
        host = "node_drop",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "as", type = "int",
              doc = "The block whose item breaking it gives, or 0 for its own." },
        },
        doc = "What breaking a block gives, when that is another block's item: half of a "
           .. "double chest gives a chest, a lit furnace gives a furnace. A block that drops "
           .. "as another has no item of its own -- nobody can hold one, and the creative "
           .. "page does not list it. Returns 1, or 0 for an id that is not a block.",
    },
    {
        name = "node_drop_item",
        host = "node_drop_item",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "item", type = "string", doc = "The item breaking it gives, by name." },
        },
        doc = "What breaking a block gives, when that is an item and not a block: diamond ore "
           .. "gives a diamond. Like node_drop, the block then has no item of its own. Returns "
           .. "1, or 0 for an id that is not a block.",
    },
    {
        name = "watch_cell",
        host = "watch_cell",
        ret  = "flag",
        args = {
            { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" },
            { name = "on", type = "bool", default = true },
        },
        doc = "Asks to hear when anything writes that cell: a mod (water running into it, wheat "
           .. "growing in it), a player placing or breaking, the engine (a door a creature "
           .. "opens). Heard as core:watched {x, y, z}, once per cell per tick, at the start of "
           .. "the next core:tick. Watches are this process's and not saved: ask again when the "
           .. "chunk loads (an LBM). Returns 1.",
    },
    {
        name = "node_solid",
        host = "node_solid",
        ret  = "flag",
        args = {
            { name = "id", type = "int", default = -1, doc = "A block id, or nil: what core.get_block answers where it does not know." },
        },
        doc = "1 if that block stops bodies and light (register_node's solid), 0 if not or no block. "
           .. "Nil (a column not in memory) is solid: nothing falls, walks or is put into what is not known.",
    },
    {
        name = "is_liquid",
        host = "is_liquid",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A block id." },
        },
        doc = "1 if that block is a liquid (core.node_liquid), 0 if not or no block: a cell the "
           .. "dark's creatures do not come out in.",
    },
    {
        name = "ride",
        host = "ride",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "Who sits." },
            { name = "host", type = "int", doc = "Whose body they sit on, a player id; 0 gets off." },
            { name = "x", type = "pos", default = 0, doc = "The seat, to the host's right." },
            { name = "y", type = "pos", default = 0, doc = "Up from its feet." },
            { name = "z", type = "pos", default = 0, doc = "To its front. Each within 8 nodes." },
        },
        doc = "A seat: puts `player` on `host`'s body and keeps them there, turning with it -- "
           .. "one player on another's shoulders. While seated their "
           .. "keys move nothing; they look about, dig, build and use as ever. 0 for the host "
           .. "lets them off where they are, walking. Let off by itself when the host leaves "
           .. "or gets a seat of their own. Returns 1, or 0 refused: no such player, one on "
           .. "themselves, a host who is seated, a seat too far out. On a server; a world "
           .. "with one player has nobody to carry.",
    },
    {
        name = "loaded",
        host = "loaded",
        ret  = "flag",
        args = {
            { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" },
        },
        doc = "1 if the blocks of that cell are in memory, 0 if not: its column has not been "
           .. "made or read yet, or was let go. core.get_block answers nil for such a cell.",
    },
    {
        name = "keep_loaded",
        host = "keep_loaded",
        ret  = "int",
        args = {
            { name = "x", type = "int" }, { name = "z", type = "int" },
            { name = "r", type = "int", default = 0, doc = "Cells round (x, z), at most 48." },
        },
        doc = "Keeps the columns over that square in memory for thirty seconds, made or read "
           .. "back if they are not, with nobody near: ask again to keep them longer. What a "
           .. "robot working far from every player stands on and walks to. All the mods of a "
           .. "server together keep at most 256 columns: past that a column already kept is kept "
           .. "on and a new one is not. Returns how many columns it keeps; 0 where nothing is "
           .. "let go (the single-process client), or where every column asked for is new and "
           .. "the 256 are taken.",
    },
    {
        name = "stream_ahead",
        host = "stream_ahead",
        ret  = "bool",
        args = {
            { name = "player", type = "int" }, { name = "slot", type = "int", doc = "1 to 4: which of theirs this is. Given again, the slot's old place is let go." },
            { name = "x", type = "float" }, { name = "y", type = "float" }, { name = "z", type = "float" },
            { name = "chunks", type = "int", default = 4, doc = "How far round it, in chunks of 32 cells, 1 to 4; 0 empties the slot." },
        },
        doc = "Makes a place and sends it to a player while they are still away from it, and keeps it sent: "
           .. "after everything round themselves, so what they stand in never waits for it. For what would "
           .. "otherwise be seen arriving a piece at a time -- the far side of a portal, a castle across a "
           .. "void. Kept until the slot is emptied or they leave the world. False where nothing is streamed "
           .. "(the single-process client) or there is no such player.",
    },
    {
        name = "no_fall",
        host = "no_fall",
        ret  = "bool",
        args = {
            { name = "player", type = "int" },
            { name = "seconds", type = "float", doc = "From now, up to 60; 0 ends it." },
        },
        doc = "For that long no fall of that player's costs them health: a drop the mod means them to take, "
           .. "from however high. A fall that has begun and is not over by then counts from where it is then. "
           .. "Not needed for coming down from a core.player_launch, as high as it threw them, after "
           .. "core.player_place, or through an opening: none of those is a fall. "
           .. "False where the server does not watch falls (the single-process client) or there is no such player.",
    },
    {
        name = "node_colour",
        host = "node_colour",
        ret  = "int",
        args = { { name = "id", type = "int", doc = "A block id." } },
        doc = "The colour a block was registered with, as 0xRRGGBB; 0 for none. What a player's "
           .. "machine may not know of a block only the server registers: a ghost's colour.",
    },
    {
        name = "node_turns",
        host = "node_turns",
        ret  = "int",
        args = {
            { name = "id", type = "int", doc = "A block id." },
        },
        doc = "How many turns a cell of that block may be in: core.set_facing takes 0 to "
           .. "this minus one. 1 for a block with no front, 4 for an upright one, 6 for a "
           .. "wallmounted one (a face each), 24 for one that lies any way. 0 for no block. "
           .. "What a screwdriver cycles through.",
    },
    {
        name = "light",
        host = "light",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "How lit that cell is now, 0 to 15: the brighter of the light blocks give it and "
           .. "the sky's, the sky's scaled by the hour (full at noon, a fifth at midnight) and "
           .. "none under a world_sky. What a crop needs to grow and a creature to come out "
           .. "is read against this. 0 for a cell not in memory or inside a solid block.",
    },
    {
        name = "block_light",
        host = "block_light",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "The light the light blocks give that cell, 0 to 15, the sky left out: what "
           .. "it has at midnight. A creature comes out of the dark only where the light is "
           .. "7 or less. 0 for a cell not in memory or inside a solid block.",
    },
    {
        name = "node_alias",
        host = "node_alias",
        ret  = "flag",
        args = {
            { name = "old", type = "string", doc = "The name a saved world may still hold." },
            { name = "name", type = "string", doc = "The block that stands for it now." },
        },
        doc = "A block renamed: cells a world file saved under the old name load as this "
           .. "block instead of a magenta placeholder. Only a saved world's table reads it. "
           .. "Returns 1.",
    },
    {
        name = "item_alias",
        host = "item_alias",
        ret  = "flag",
        args = {
            { name = "old", type = "string", doc = "The name a saved bag or chest may still hold." },
            { name = "name", type = "string", doc = "The item that stands for it now." },
        },
        doc = "An item renamed, or gone: stacks a world file saved under the old name load as "
           .. "this item instead of one nothing can use. Only saved stacks read it. Returns 1.",
    },
    {
        name = "player_regen",
        host = "player_regen",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", doc = "false: health no longer comes back on its own." },
        },
        doc = "Whether this player's health comes back on its own, as it does unless a mod says "
           .. "otherwise -- a hunger that has to be fed first. Returns 1, or 0 for nobody.",
    },
    {
        name = "player_max_health",
        host = "player_max_health",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "max", type = "int", doc = "Points of a full body, 1 to 1000; the engine's own is 20." },
        },
        doc = "How much health a full body of this player has: a world whose characters grow "
           .. "sturdier as they rise. What they have now is kept, and cut to the new maximum if "
           .. "it is over it; a death brings them back with all of it. In memory only, for as "
           .. "long as they are in this world: walking into another room of the server they have "
           .. "the engine's 20 again, with the same share of it, and the first call there after "
           .. "they arrive keeps that share (300 of 340 left, 18 of 20 in between, 306 back). "
           .. "Returns 1, or 0 for nobody or a number out of range.",
    },
    {
        name = "time_of_day",
        host = "time_of_day",
        ret  = "float",
        args = {},
        doc = "The world's clock, 0 to 1: 0 midnight, 0.25 dawn, 0.5 noon, 0.75 dusk.",
    },
    {
        name = "set_time",
        host = "set_time",
        ret  = "flag",
        args = {
            { name = "t", type = "float", doc = "0 to 1, as time_of_day reads it; wrapped." },
        },
        doc = "Sets the world's clock, and every client hears it at once: a bed that ends "
           .. "the night. Returns 1.",
    },
    {
        name = "player_spawn",
        host = "player_spawn",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "x", type = "pos", doc = "Where their feet go when they die." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "on", type = "bool", default = true,
              doc = "false forgets it: they come back at the world's spawn again." },
        },
        doc = "Where this player comes back after dying, instead of the world's spawn -- a "
           .. "bed. Kept while they are connected; a mod that wants it across a restart "
           .. "stores it and sets it again. Returns 1, or 0 for nobody.",
    },
    {
        name = "node_climbable",
        host = "node_climbable",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "on", type = "bool", default = true },
        },
        doc = "A body in a cell of this block climbs: no gravity, up while jump is held or "
           .. "while it walks into the ladder or its wall, still while crouching, sliding "
           .. "slowly down otherwise -- a ladder. Give it a thin "
           .. "core.node_box against the wall so a body can stand in its cell. Falling off one "
           .. "counts from where it let go. Creatures climb it too, and a way through the "
           .. "world (core.find_path) goes up and down it.",
    },
    {
        name = "node_conveyor",
        host = "node_conveyor",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned: an \"upright\" one." },
            { name = "speed", type = "float", default = 1.0, doc = "m/s. 0 makes it no belt again." },
            { name = "height", type = "float", default = 1.0,
              doc = "Its top over the cell's floor where things come in, in nodes." },
            { name = "rise", type = "float", default = 0.0,
              doc = "How much higher its top is where things leave: 1 a ramp up a block, -1 down one." },
            { name = "rail", type = "bool", default = false,
              doc = "A rail: it carries nothing standing on it, and a body in a cart (core.body_cart) rides "
                 .. "it as a slide -- level, up or down, turning where a rail on its own level or one up "
                 .. "runs into its side -- brought to `speed` (0 a brake, forward held pushes off it), "
                 .. "sped down a slope and slowed up one, up to 12 m/s. Protocol 110." },
        },
        doc = "A conveyor belt: a stack, a player or a creature standing on a cell of this block "
           .. "is carried the way the cell runs -- away from whoever put it down, which is facing "
           .. "0 heading -z, 1 -x, 2 +z, 3 +x. A stack is also drawn to the middle of the belt "
           .. "across, so it follows a belt that turns a corner, and held on its top, so it goes "
           .. "up and down a ramp; something solid ahead stops it, off the end it falls. A ramp's "
           .. "top may stand out of its cell (height + rise over 1): give it core.node_box steps a "
           .. "body can walk up. A ramp down at 3 m/s or more is a slide: a player is not carried "
           .. "but rides it, sat on its line -- straight, or round a quarter circle where the slide a "
           .. "cell up comes into its side -- gathering speed up to `speed`, and flies off its end; "
           .. "make it not solid, so its boxes are not in the way. Returns 1, or 0 for an id that is "
           .. "not a block.",
    },
    {
        name = "node_door",
        host = "node_door",
        ret  = "flag",
        args = {
            { name = "shut", type = "int", doc = "The door shut, by the id register_node returned." },
            { name = "open", type = "int", doc = "The same door open." },
        },
        doc = "Two blocks that are one door, shut and open: opening one is putting the other "
           .. "in its cell. A way through the world (core.find_path) goes through an open door "
           .. "and treats a shut one as a wall, unless the body can open doors -- then it goes "
           .. "through for a little more, and a creature that opens doors (register_mob) opens "
           .. "it when it gets there, and shuts it behind it once it has gone through and "
           .. "nobody stands in it. A body a door's box is shut on is let out of it. Each half "
           .. "of a door two cells tall is its own pair. "
           .. "Returns 1, or 0 for ids that are not two different blocks.",
    },
    {
        name = "node_piece",
        host = "node_piece",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block that is the piece, by the id register_node returned." },
            { name = "fill", type = "int",
              doc = "The block its other cells are: the boxes under its road that a foot stands on. "
                 .. "Never drawn; breaking one breaks the piece. Several pieces may share one." },
            { name = "plan", type = "int",
              doc = "1 a straight, 2 a quarter turn to the right, 3 a chicane one square across to the "
                 .. "right and 4 to the left, 5 a quarter turn to the left, 6 a loop that comes out a road's "
                 .. "width to the left of where it went in and 7 to the right (2 or 3 squares long, flat, "
                 .. "no curbs; up 8.5 nodes on one lane, 16.9 on one lane three squares long, 11.1 on two), 8 a wide road down to its right "
                 .. "lane and 9 to its left (width 2, unbanked; put down the other way round it opens "
                 .. "one lane out into two)." },
            { name = "size", type = "int",
              doc = "Squares of 8 nodes, 1 to 3: a straight's length, a turn's radius, a chicane's "
                 .. "length (2 or 3)." },
            { name = "climb", type = "int", default = 0, doc = "Nodes the road rises from its entry to its exit." },
            { name = "grade0", type = "int", default = 0,
              doc = "How steeply it leaves the entry, in nodes per square: 2 is 14 degrees, 4 is 27." },
            { name = "grade1", type = "int", default = 0, doc = "And how steeply it arrives at the exit." },
            { name = "bank0", type = "int", default = 0,
              doc = "Nodes the left edge stands above the right at the entry (negative: the right is higher). "
                 .. "On 8 nodes of road 2 is 14 degrees, 4 is 27." },
            { name = "bank1", type = "int", default = 0, doc = "And at the exit." },
            { name = "curbs", type = "bool", default = true, doc = "A raised edge either side; false is a platform." },
            { name = "wall", type = "bool", default = false,
              doc = "A wall ride, straights only: bank0 and bank1 are then degrees the road is rolled "
                 .. "about its own middle, 90 standing it up as a wall with its left edge four nodes "
                 .. "up and its right four down, -90 the other way. A kart stays on a road steeper "
                 .. "than 50 degrees while it is fast: pressed to it from 10 m/s, fully from 16." },
            { name = "width", type = "int", default = 1,
              doc = "Squares across: 1, or 2 for a road twice as wide -- straights and turns (a turn's "
                 .. "size at least its width), not chicanes or wall rides. A wide piece is put down by "
                 .. "the square of its right lane." },
        },
        doc = "Makes a block a piece of a track, as stunt racers build them: a smooth road on a grid of "
           .. "8 nodes that a kart drives on, joined to the next piece where their ends meet. A player "
           .. "puts one down like any block -- it snaps to the grid and runs away from them, or turned "
           .. "a quarter for each Z (left) or X (right) they pressed with it in hand, and never over a "
           .. "body -- and breaking any of its cells takes the whole piece. A slope down is a slope up put down the "
           .. "other way round. Returns 1, or 0 for a shape that is no piece (it would leave the 18 "
           .. "cells above its corner, or dip under it).",
    },
    {
        name = "place_piece",
        host = "place_piece",
        ret  = "flag",
        args = {
            { name = "x", type = "int", doc = "Any cell of the grid square the piece is entered by." },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "id", type = "int", doc = "A block core.node_piece made a piece." },
            { name = "facing", type = "int",
              doc = "0 to 3, as a player's placement writes it: 2 is entered from -z heading +z, and "
                 .. "each step turns it a quarter the other way round (1 heads -x, 0 heads -z, 3 heads +x)." },
        },
        doc = "Puts a track piece down the way a player does: entered by the grid square holding (x, z), "
           .. "at height y, running the way `facing` says. It takes the place of whatever is in its "
           .. "cells, ground or blocks, and empties the 3 cells over its road. Returns 1, or 0 when "
           .. "another track piece is in the way.",
    },
    {
        name = "piece_entry",
        host = "piece_entry",
        rets = { "int", "int", "int", "int", "int" },
        args = {
            { name = "x", type = "int", doc = "Any cell of a track piece." },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "Where the track piece that cell belongs to is entered: the corner cell of its entry "
           .. "square (its right lane on a wide road), its height, its block and its facing -- the "
           .. "x, y, z, id and facing core.place_piece would put it down with again. Returns NOTHING "
           .. "for a cell of no piece.",
    },
    {
        name = "take_piece",
        host = "take_piece",
        ret  = "int",
        args = {
            { name = "x", type = "int", doc = "Any cell of a track piece." },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "Takes a whole track piece away, as breaking any of its cells does, and gives nothing "
           .. "to anybody. Returns the piece's block, or 0 for a cell of no piece.",
    },
    {
        name = "node_box",
        host = "node_box",
        ret  = "int",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "x0", type = "pos", doc = "Corner of the box in node space: 0 is one wall of the cell, 1 the opposite one." },
            { name = "y0", type = "pos" },
            { name = "z0", type = "pos" },
            { name = "x1", type = "pos" },
            { name = "y1", type = "pos" },
            { name = "z1", type = "pos" },
            { name = "part", type = "string", default = "",
              doc = "What this box IS, by a name the mod chooses -- \"lid\", \"door\". Empty "
                 .. "for a box that is simply part of the shape.\n\n"
                 .. "A NAMED box is a piece that MOVES: it swings up about its own "
                 .. "back-bottom edge while somebody has that cell open, and back down when "
                 .. "the last of them closes it. The engine never learns what a lid is -- it "
                 .. "only asks whether a box was given a name." },
        },
        doc = "Adds a box to a block's shape and returns how many it now has. A block with "
           .. "any boxes is no longer drawn as a cube: the mesher leaves its cell alone and "
           .. "the boxes are drawn on their own, so it also stops hiding its neighbours' "
           .. "faces.\n\n"
           .. "Call it once per box, after register_node. Boxes are in node space and may "
           .. "leave the cell, though nothing yet draws a neighbour's cell for it -- a box "
           .. "that sticks out is drawn and is not lit by the cell it sticks into, and a "
           .. "body in that cell is stopped by it.\n\n"
           .. "The boxes are the block: a body is stopped by them and not by the cell, a "
           .. "ray finds them and passes through the rest of the cell, a dropped item rests "
           .. "on them, and the outline a player sees is drawn around them. So a block half "
           .. "a cell tall is stood on half a node up, and the other half of its cell is air "
           .. "to walk through.\n\n"
           .. "A body WALKS onto one up to 0.55 of a node high, which is what makes a "
           .. "stair a stair; higher than that has to be jumped, and a whole node always "
           .. "does.",
    },
    {
        name = "node_name",
        host = "node_name",
        ret  = "string",
        args = {
            { name = "id", type = "int", default = -1 },
        },
        doc = "The name a block id was registered under. Empty for an id nobody registered, and for nil "
           .. "(core.get_block where it does not know). "
           .. "Useful in a log line: an id is meaningless to the person reading it.",
    },
    {
        name = "node_yield",
        host = "node_yield",
        ret  = "string",
        args = {
            { name = "id", type = "int" },
        },
        doc = "The item breaking a block of this id gives, by name, as a player breaking it "
           .. "gets it (core.node_drop, core.node_drop_item): diamond ore gives a diamond. "
           .. "Empty for air and for a block that gives nothing.",
    },
    {
        name = "node_id",
        host = "node_id",
        ret  = "int",
        args = {
            { name = "name", type = "string" },
        },
        doc = "Looks up a block registered by somebody else. Returns 0 if there is no such block, "
           .. "so a mod that needs another mod's blocks should declare `depends` in its manifest.",
    },
    {
        name = "terrain_height",
        host = "terrain_height",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "The generator's own ground height at a column: the y of the first cell of AIR "
           .. "above the terrain, so a tree goes at this y and the block it stands on is at "
           .. "this y minus one. Meant for a mapgen stage, and it answers outside one too -- "
           .. "the terrain is a function of the seed and the column, not of when it is asked.\n\n"
           .. "Here so that a mod does not re-derive the noise. A mod computing its own height "
           .. "is a second opinion about where the ground is, and the day the generator changes "
           .. "only one of the two follows it.",
    },
    {
        name = "water_level",
        host = "water_level",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "Where the generator puts water over a column: the y of the first cell above it -- "
           .. "18 over the sea, a river or a low lake, a lake's own level up in the hills -- or "
           .. "core.terrain_height where the column is dry. 0 where there is no generator to ask. "
           .. "mods/lakes fills the cells from the ground up to it.",
    },
    {
        name = "biome",
        host = "biome",
        ret  = "string",
        args = {
            { name = "x", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "The climate the generator gave a column, by name: `core:plains`, `core:desert`, "
           .. "`core:tundra` or `core:peaks`; or, where the ground lies against the water, "
           .. "`core:ocean`, `core:sea`, `core:river`, `core:lake`, `core:beach` or `core:gorge`. Empty where "
           .. "there is no generator to ask.\n\n"
           .. "Like core.terrain_height, a function of the seed and the column and not of the "
           .. "world, so a mapgen stage may ask it about a column that has not been generated yet "
           .. "-- which is what a tree standing in the next column, with its crown in this one, "
           .. "needs to know.",
    },
    {
        name = "node_falls",
        host = "node_falls",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "on", type = "bool", default = true },
        },
        doc = "Makes a block fall, as the classic block game's sand and gravel do: whenever its cell or the cell "
           .. "under it is written -- a dig, a placing, a mod, a piston -- and nothing solid is "
           .. "under it, it lets go (core.fall), and a column of them goes together. Not while "
           .. "the world is generated. Returns 1, or 0 for an id that is not a block.",
    },
    {
        name = "node_glass",
        host = "node_glass",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "opacity", type = "int", default = 160,
              doc = "How much of what is behind it is hidden, 0..254: drawn in the alpha pass, "
                 .. "as glass is (core:glass is 110)." },
            { name = "tint", type = "bool", default = false,
              doc = "Whether lamplight going through it takes the block's colour, as through "
                 .. "stained glass. Daylight passes white." },
        },
        doc = "Lets light through a block and shows what is behind it: ice, a pane, a cobweb. It "
           .. "still stops a body if it is solid. Returns 1, or 0 for an id that is not a block.",
    },
    {
        name = "node_liquid",
        host = "node_liquid",
        ret  = "flag",
        args = {
            { name = "id", type = "int" },
            { name = "opacity", type = "int", default = 150,
              doc = "0..254: how much of what is behind it is hidden at its surface. 0 hides "
                 .. "nothing. Also the most its picture may cover: a texture file's alpha is "
                 .. "capped at it." },
            { name = "fill", type = "int", default = 8,
              doc = "How full a cell of it is, in eighths: 8 is a whole cell. Water running off "
                 .. "a source is a block per level with less in each, and a client draws each "
                 .. "at its own height with the surface sloping between neighbours." },
        },
        doc = "Makes a registered block a liquid: a body goes through it and swims in it -- it "
           .. "sinks slowly, rises while jump is held, and moves at half its pace -- light passes "
           .. "through it, it is drawn see-through, and nothing digs it out. Returns 1, or 0 for "
           .. "an id nobody registered.\n\n"
           .. "Its surface ripples a little and its faces sway, a full column's too. Seen through, what lies behind it fades with how "
           .. "much of it is in the way: water to a blue murk, a liquid that gives light (lava) "
           .. "to its own colour and much sooner -- a node of it lets most through, eight hide "
           .. "all. Far from the eye a glowing one is drawn opaque.\n\n"
           .. "The server tells every client that joins what each block does to a body, so a "
           .. "client without the mod swims in the lake too.",
    },
    {
        name = "movement",
        host = "movement",
        ret  = "flag",
        args = {
            { name = "walk", type = "float", default = 4.8, doc = "m/s on the ground." },
            { name = "sprint", type = "float", default = 8.0,
              doc = "m/s on the ground with sprint held." },
            { name = "fly", type = "float", default = 14.0,
              doc = "m/s flying. Doubled while sprint is held, as it is with the engine's own number." },
            { name = "jump", type = "float", default = 8.0,
              doc = "m/s upwards, the moment a jump leaves the ground." },
            { name = "gravity", type = "float", default = -25.0,
              doc = "m/s^2. Negative is down; upwards is refused." },
        },
        doc = "Says how a body moves in THIS world: how fast it walks, sprints, flies and "
           .. "jumps, and how hard it falls. Returns 1 when the numbers were taken and 0 when "
           .. "they were refused, with the reason in the log.\n\n"
           .. "Per world and not per player. Every client that joins is told these numbers in "
           .. "the welcome and moves by them, and what the server accepts as a position is "
           .. "worked out from them -- so a body faster than the engine's own numbers is not "
           .. "a cheat in a world that declared it, and a body faster than THESE is.\n\n"
           .. "Call it while the mod loads. The numbers go out in the handshake, so a call "
           .. "once the mod directory has loaded -- from a tick, say -- is refused rather than "
           .. "applied to some players and not others. Two mods that both call it: the one "
           .. "loaded last wins, and the log names the one it replaced.\n\n"
           .. "Refused: a speed that is negative, not a number, or over 256 m/s; a gravity that "
           .. "is not a number or points up. The terminal fall speed, 60 m/s, is the engine's "
           .. "and is not declared here: it is what bounds a fall however strong the gravity. "
           .. "Also refused, with the log saying so, in the code a connected world sends its "
           .. "clients: there the welcome's numbers are the ones, and so for core.drive, "
           .. "core.body_movement and core.body_drive.",
    },
    {
        name = "drive",
        host = "drive",
        ret  = "flag",
        args = {
            { name = "accel", type = "float", default = 0.0,
              doc = "m/s^2 with the throttle down. 0 is a body on foot." },
            { name = "brake", type = "float", default = 0.0,
              doc = "m/s^2 braking, before the body reverses." },
            { name = "turn", type = "float", default = 0.0,
              doc = "rad/s the wheel asks for at full lock, from 4 m/s up to half the top speed; "
                 .. "half of it at the top speed. The tyres may give less." },
            { name = "drag", type = "float", default = 0.0,
              doc = "1/s: how fast the speed fades with nothing pressed." },
        },
        doc = "Makes every body in THIS world drive: a kart on four wheels with springs, "
           .. "simulated as a rigid body (core.body_width says how wide and long). The keys stop "
           .. "setting a velocity: W is the throttle up to core.movement's sprint, S brakes and "
           .. "then reverses up to its walk, A and D turn the wheel -- not at all standing still, "
           .. "and less and less past half the top speed. The tyres decide how much of the turn "
           .. "the kart takes: driven into a bend too fast it slides wide and loses speed, and it "
           .. "pitches under braking and leans in the bend. Walls stop it, the drag fades the "
           .. "speed with nothing pressed, and nobody flies.\n\n"
           .. "A chassis is kept within 26 degrees of upright and its wheels take nothing "
           .. "steeper than 50 degrees as ground, so a kart that grazes a wall does not lie "
           .. "against it and drive up it.\n\n"
           .. "Checked by the server: a body is allowed its top speed and no flight, and it may "
           .. "rest against what it has driven into -- only its middle being inside a block is "
           .. "refused (core.body_width). NOT checked: "
           .. "how fast the speed grows, and the turn -- the server sees when a claim arrives and "
           .. "not when it was sent, and a check built on that let an instant 0 to 24 m/s "
           .. "through while correcting honest drivers on a jittery link (TODO.md OPEN-47).\n\n"
           .. "Call it while the mod loads, like core.movement, and it goes out in the same "
           .. "welcome. Refused: a number that is negative or not a number, an accel or a brake "
           .. "over 256, a turn over 12.57 (two turns a second), a drag over 20.",
    },
    {
        name = "body_width",
        host = "body_width",
        ret  = "flag",
        args = {
            { name = "width", type = "float", default = 0.6,
              doc = "Nodes: the side of the square box a body on foot collides with, and the "
                 .. "width of a body that drives." },
            { name = "length", type = "float", default = 0.0,
              doc = "Nodes, nose to tail, of a body that drives (core.drive). 0 is as long as "
                 .. "it is wide." },
        },
        doc = "Says how big a body is in THIS world. On foot, the side of the square box it "
           .. "collides with, whichever way it faces; the height stays the engine's 1.8. A body "
           .. "that drives is a chassis `width` by `length` on four wheels, which turns with it: "
           .. "a kart 1.4 wide and 2.6 long is core.body_width(1.4, 2.6).\n\n"
           .. "The server checks positions with a square box: `width` on foot, and for a body "
           .. "that drives the square that fits inside the chassis however it is turned, "
           .. "`width` / 1.41. Being INSIDE a block is the one question it asks differently: a "
           .. "body on foot is refused by that box, a body that drives by its middle alone. A "
           .. "chassis turns, tips and carries its wheels outside its box, so the two ends "
           .. "disagree about touching, and a refusal that puts a kart back where the server's "
           .. "box is clear leaves the chassis inside the wall it was scraping -- which the "
           .. "server then refuses again, every claim (TODO.md). A kart may rest against a wall; "
           .. "one whose middle is inside it is still put back.\n\n"
           .. "An arrival out of a portal is pushed clear of the wall beside it "
           .. "by the width. Call it while the mod loads, like core.movement: it goes out in the "
           .. "same welcome. core.movement and core.body_movement keep it. Refused: a width under "
           .. "0.2 or over 4, a length that is not 0 and under 0.2 or over 8, or not a number.",
    },
    {
        name = "eye_height",
        host = "eye_height",
        ret  = "flag",
        args = {
            { name = "height", type = "float",
              doc = "Nodes over the feet. The engine's is 1.62, in a body 1.8 tall." },
        },
        doc = "Says how high a body's eye is in THIS world: where the camera is in first "
           .. "person, and what reach and every ray a hand casts are measured from, on the "
           .. "client and on the server alike -- so it goes out in the welcome and has to be "
           .. "said while the mod loads, like core.movement. A world whose player model is "
           .. "not 1.8 tall says where that model's eyes are. The body's box stays 1.8 tall. "
           .. "Refused: under 0.2, over 1.8, or not a number.",
    },
    {
        name = "parkour",
        host = "parkour",
        ret  = "flag",
        args = {
            { name = "on", type = "bool", default = true },
        },
        doc = "Says that bodies in THIS world do parkour: in the air, forward held fast along a "
           .. "wall beside them, they run along it level for up to 5 nodes, and a run stopped by "
           .. "a wall across its way (an inside corner) turns onto that wall at a jump within "
           .. "0.4 s of meeting it, or pressed up to 1.5 nodes before it, running on along it away from the first; jump against a wall "
           .. "in the air kicks off it, away and up, so two walls are climbed by kicking from one "
           .. "to the other; crouch pressed at a run slides on the back, under a block; jump "
           .. "with back held is a backflip, onto a block two high behind; and core.rope hangs "
           .. "a body on a rope. Bodies there always run at core.movement's sprint, and hands grab "
           .. "ledges as anywhere else. The server allows what those do. "
           .. "It goes out in the welcome, "
           .. "so it is said while the mod loads, like core.movement. Returns 1, or 0 too late.",
    },
    {
        name = "ledges",
        host = "ledges",
        ret  = "flag",
        args = {
            { name = "on", type = "bool", default = true },
        },
        doc = "Whether hands grab a ledge in THIS world: in the air against a wall whose top "
           .. "they reach, a body hangs from it and pulls itself up. On unless a world says "
           .. "false -- one seen from above, where a body hanging off a wall is stuck halfway "
           .. "up it. In the welcome, so said while the mod loads. Returns 1, or 0 too late.",
    },
    {
        name = "side",
        host = "side",
        ret  = "string",
        args = {},
        doc = "Which side of a world this code is running on: \"server\"; \"client\", which is a "
           .. "world's code on a player's machine; or \"both\", a process that is its own server. "
           .. "A mod whose mod.conf says `side = both` runs in two places and asks this to know "
           .. "which half it is (TODO.md OPEN-49).",
    },
    {
        name = "body_scale",
        host = "body_scale",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "scale", type = "float", default = 1.0, doc = "How big against a body at 1: 1/32 to 4." },
        },
        doc = "Makes ONE player's body small or big, at any time: its box, steps, eye, speeds, "
           .. "jump, gravity and fall all scale together, as do the ledges its hands take and how "
           .. "far under one it hangs, the camera's near plane and its "
           .. "reach, and everybody sees it drawn that big -- so a body at 1/16 goes through a "
           .. "world of blocks as a body at 1 would through one sixteen times bigger. Speeds a mod "
           .. "gives it later (core.body_movement) are a body at 1's and shrink with it. Returns 1, "
           .. "or 0 when refused (a size out of range, no such player), the reason in the log.",
    },
    {
        name = "body_size",
        host = "body_size",
        ret  = "float",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
        },
        doc = "How big ONE player's body is now against a body at 1, as core.body_scale or a "
           .. "scaling portal (core.portal_scale) made it; 0 for nobody.",
    },
    {
        name = "body_gravity",
        host = "body_gravity",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "x", type = "float", default = 0.0, doc = "The way it falls from now on, any length: 1, 0, 0 has it stand on a wall to the east." },
            { name = "y", type = "float", default = -1.0, doc = "1 has it stand on a ceiling; -1 is the world's own." },
            { name = "z", type = "float", default = 0.0, doc = "And to the south." },
        },
        doc = "Which way ONE player's body falls, at any time: the one of the six ways along the "
           .. "axes nearest to x, y, z. All it does on a floor it does there -- walk, jump, climb "
           .. "a ladder, hang from a ledge, take a fall -- the view turns to it, and everybody "
           .. "sees it stand that way. How strongly it falls stays core.body_movement's. It "
           .. "turns about its middle and is moved clear of what is in the way.\n\n"
           .. "Returns 1, or 0 when refused: no such player, no room to stand that way, a body "
           .. "that drives, or a client older than protocol 142. Asked for the way it falls "
           .. "already it does nothing and returns 1, so a mod may call it every tick. A body "
           .. "goes back to the world's down when it dies, or leaves for another world.",
    },
    {
        name = "body_down",
        host = "body_down",
        rets = { "float", "float", "float" },
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "Which way that player's body falls, as core.body_gravity left it: a direction of "
           .. "length 1, 0, -1, 0 for one nobody turned. core.player_look is a direction in the "
           .. "world, and core.player_eye a place in it, whichever way they stand.\n\n"
           .. "Returns NOTHING for a player who is not in this world.",
    },
    {
        name = "body_movement",
        host = "body_movement",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "walk", type = "float", default = 4.8, doc = "m/s on the ground." },
            { name = "sprint", type = "float", default = 8.0, doc = "m/s on the ground with sprint held." },
            { name = "fly", type = "float", default = 14.0, doc = "m/s flying, doubled while sprint is held." },
            { name = "jump", type = "float", default = 8.0, doc = "m/s upwards as a jump leaves the ground." },
            { name = "gravity", type = "float", default = -25.0, doc = "m/s^2; negative is down, upwards is refused." },
            { name = "rise", type = "float", default = -1.0,
              doc = "How far above where it last stood this body may be, in nodes, when it cannot "
                 .. "fly; at most 64. Negative is the top of its jump. A kart meets it as a ceiling "
                 .. "and bounces off it." },
        },
        doc = "Gives ONE player's body numbers of its own -- a runner, a power-up, a slowed "
           .. "prisoner -- and returns 1, or 0 when refused with the reason in the log. Unlike "
           .. "core.movement this may be called at any time: it is one body, and that player is "
           .. "sent the numbers in a message of their own.\n\n"
           .. "The server checks that body against the new numbers at once, and for a second "
           .. "against whichever of the old and the new are faster, because the player's client "
           .. "goes on moving by the old ones until the message arrives: slowing somebody down "
           .. "does not correct the steps they had already taken.\n\n"
           .. "The defaults are the engine's own numbers, not the world's: to put a body back to "
           .. "what the world declared, pass those. Refused: the numbers core.movement refuses, a "
           .. "player who is not in this world, and somebody only watching.",
    },
    {
        name = "body_drive",
        host = "body_drive",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "accel", type = "float", default = 0.0,
              doc = "m/s^2 with the throttle down. 0 puts this body back on foot." },
            { name = "brake", type = "float", default = 0.0,
              doc = "m/s^2 braking, before the body reverses." },
            { name = "turn", type = "float", default = 0.0,
              doc = "rad/s the wheel asks for at full lock, as core.drive." },
            { name = "drag", type = "float", default = 0.0,
              doc = "1/s: how fast the speed fades with nothing pressed." },
            { name = "width", type = "float", default = 0.6, doc = "Nodes across, as core.body_width." },
            { name = "length", type = "float", default = 0.0,
              doc = "Nodes nose to tail while it drives; 0 is as long as it is wide." },
        },
        doc = "Puts ONE player in a kart, or back on foot: core.drive and core.body_width for a "
           .. "single body, and like core.body_movement it may be called at any time. Returns 1, "
           .. "or 0 when refused with the reason in the log.\n\n"
           .. "The body keeps its speeds -- core.movement's sprint is still its top speed and its "
           .. "walk still the top speed in reverse -- and changes what it IS: four wheels and a "
           .. "chassis `width` by `length` while `accel` is above zero, a body on foot at 0. The "
           .. "player is sent the same message core.body_movement sends, and the server checks "
           .. "them by the new numbers from then on.\n\n"
           .. "A world where everybody drives says core.drive instead, once, and one where you "
           .. "walk up to a kart and get in says this. Refused: the numbers core.drive and "
           .. "core.body_width refuse, and a player who is not in this world.",
    },
    {
        name = "body_boat",
        host = "body_boat",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", default = true, doc = "false puts them back to swimming." },
        },
        doc = "Puts ONE player in a boat, or out of it, at any time like core.body_movement. On a "
           .. "liquid the body then floats with its feet a third of a node under the top: W and S "
           .. "row it along its heading, ahead up to its sprint and astern at half its walk, A and D "
           .. "steer it (the view turns with it) and the keel takes off a sideways drift; jump does "
           .. "nothing. Off a "
           .. "liquid it walks as ever: getting out, and what the boat looks like (core.player_wear, "
           .. "core.player_clip), are the mod's. Returns 1, or 0 for a player who is not in this world.",
    },
    {
        name = "body_cart",
        host = "body_cart",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", default = true, doc = "false and rails are nothing to them." },
        },
        doc = "Puts ONE player in a cart, or out of it, at any time like core.body_movement: on a rail "
           .. "(core.node_conveyor's `rail`) the body rides it, sat on its line. Jump gets off it; off "
           .. "its end the body flies on. Getting out, and what the cart looks like, are the mod's. "
           .. "Returns 1, or 0 for a player who is not in this world.",
    },
    {
        name = "body_mount",
        host = "body_mount",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", default = true, doc = "false puts them back on their feet." },
        },
        doc = "Puts ONE player astride a mount, or off it, at any time like core.body_movement: the "
           .. "body is steered, not strafed -- it goes where the rider looks, A and D turn it (the "
           .. "view turns with it), backwards at under half its walk -- and gathers and loses pace "
           .. "slowly, with the weight of an animal under it. How fast it goes and how high it jumps "
           .. "are core.body_movement's; what it looks like (core.player_wear, core.player_clip) and "
           .. "getting off are the mod's. Returns 1, or 0 for a player who is not in this world.",
    },
    {
        name = "body_glide",
        host = "body_glide",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", default = true, doc = "false and a fall is a fall." },
        },
        doc = "Puts a glider over ONE player, or takes it off, at any time like core.body_movement. "
           .. "Falling faster than 2 m/s, the wing takes the body: it is carried where it looks at 9 "
           .. "m/s sinking 1.6, diving up to 18 m/s and 6.6 down looking straight down, slowed "
           .. "towards 4 looking up; crouch folds it and it falls, the ground ends it. What the "
           .. "glider looks like is the mod's. With core.body_balloon on too it is neither, but something with "
           .. "wings the body sits astride of: off the ground it flies where it looks, up as well as down, "
           .. "at 13 m/s, 22 diving, and holds its height looking level; crouch does nothing, getting off is "
           .. "the mod's (both off). Returns 1, or 0 for a player who is not in this world.",
    },
    {
        name = "fed_send",
        host = "fed_send",
        ret  = "flag",
        args = {
            { name = "server", type = "string", doc = "A friend server, as /friend named it." },
            { name = "text", type = "string", doc = "Up to 4000 bytes." },
        },
        doc = "Sends a line to the mod of the same name on a friend server (--federation, /friend), "
           .. "which hears it as core:fed_message in its first room. Only to a friend that shares "
           .. "\"mods\" (new friends do; one added before is added again to). Sealed and signed as "
           .. "every line between friends, but not kept: a friend that is down never hears it. "
           .. "Returns 1 if it went, 0 for no such friend, no mods shared, a line too long, or a "
           .. "player's machine.",
    },
    {
        name = "body_parkour",
        host = "body_parkour",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", default = true, doc = "false and the body walks as the world's others." },
        },
        doc = "core.parkour for ONE player, at any time like core.body_movement: walls to run along and to "
           .. "kick off, slides, backflips and core.rope, for a stretch of a world that is not all "
           .. "parkour. core.body_movement keeps it. Returns 1, or 0 for a player who is not in this "
           .. "world.",
    },
    {
        name = "body_rope",
        host = "body_rope",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", default = true, doc = "false and core.rope does nothing for them." },
        },
        doc = "Lets ONE player hang on a rope (core.rope) in a world that does not do parkour, at "
           .. "any time like core.body_movement: a rope gun. Only the rope: no running along walls, "
           .. "no slides or flips. Jump lets go, crouch lets the rope out and sprint takes it in, and "
           .. "the server allows the swing (faster than a sprint, any height). Returns 1, or 0 for a "
           .. "player who is not in this world.",
    },
    {
        name = "body_balloon",
        host = "body_balloon",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "on", type = "bool", default = true, doc = "false puts them back on their feet." },
        },
        doc = "Puts ONE player in a balloon's basket, or out of it, at any time like "
           .. "core.body_movement. Jump held lifts it at 2.5 m/s, crouch lets it down at 3, and "
           .. "otherwise it sinks at 0.25; the keys push it along at 2.5 and the wind carries it "
           .. "0.8 m/s towards +x. Any height. On the ground it walks. What the balloon looks like "
           .. "and getting out are the mod's. With core.body_glide on too, something with wings: see there. Returns 1, or 0 for a player who is not in this world.",
    },
    {
        name = "register_item",
        host = "register_item",
        ret  = "int",
        args = {
            { name = "name", type = "string", doc = "Namespaced, like \"mymod:pick\"." },
            { name = "max_stack", type = "int", default = 64,
              doc = "How many fit in one slot. A tool sets 1." },
            { name = "places", type = "string", default = "",
              doc = "The block this puts down, by name. Empty for an item that places nothing." },
            { name = "dig_level", type = "int", default = 0,
              doc = "How hard a block this digs, against NodeDef's dig_level. 0 is what a "
                 .. "bare hand does, and it is what an item that is really a block form is: "
                 .. "a stack of stone in the hand digs no better than the hand." },
            { name = "dig_speed", type = "float", default = 1.0,
              doc = "How many times faster than a bare hand this digs, against a block's "
                 .. "hardness. One is a bare hand. Zero or less reads as one: a tool that "
                 .. "dug in no time at all would be a tool with no rule." },
            { name = "digs", type = "string", default = "",
              doc = "What this tool is FOR, by the same names a block uses in `material`: a "
                 .. "pick digs \"stone\", a shovel digs \"soil\". Its dig_level and dig_speed "
                 .. "are its own against that material and a bare hand's against anything "
                 .. "else -- which is the whole of what makes an axe not a pickaxe. Empty is "
                 .. "a general tool, worth its level and speed everywhere, and that is what "
                 .. "every item that says nothing is." },
            { name = "damage", type = "int", default = 0,
              doc = "How many points a hit takes off a body while this is in the hand. 0 is "
                 .. "a fist's, and it is what every item that says nothing hits for." },
            { name = "wear", type = "string", default = "",
              doc = "Where on a body this is worn: \"head\", \"chest\", \"legs\", \"feet\" or "
                 .. "\"back\", which is the worn square of the bag it goes in. Empty is not worn." },
            { name = "armor", type = "int", default = 0,
              doc = "Armour points while worn. Each takes 4% off a blow, up to 20 (80%); a "
                 .. "fall is not armoured." },
            { name = "durability", type = "int", default = 0,
              doc = "How much use it takes before it is gone: a worn piece spends a quarter "
                 .. "of every blow, at least 1. 0 never wears out." },
            { name = "arms", type = "int", default = 0,
              doc = "For a piece worn on the back: how many arm squares of the bag it opens "
                 .. "while worn, 0 to 2, each holding one tool more (mods/armpack). It cannot "
                 .. "come off while they hold anything." },
        },
        doc = "Declares an item and returns its id. Every registered block already has an item "
           .. "form of its own name, so this is for the things that are NOT blocks -- a tool, a "
           .. "stick, a bucket. Registering the same name again keeps the id, so a hot reload "
           .. "does not empty anybody's inventory.",
    },
    {
        name = "register_model",
        host = "register_model",
        ret  = "int",
        args = {
            { name = "name", type = "string", doc = "Namespaced, like \"mymod:persona\"." },
            { name = "file", type = "string",
              doc = "The .gltf, beside this mod's init.luau. What a client CANNOT see: it "
                 .. "resolves the name into a file of its own, in its own models folder." },
        },
        doc = "Declares a model and returns its id. The name is what travels -- a body on the "
           .. "wire carries the id, and the world sends the table of names once -- and the file "
           .. "is where the model is on THIS machine. Registering the same name again keeps the "
           .. "id, so a reload does not undress the bodies wearing it. A client that has not got "
           .. "the model draws the box it drew before, never a hole.",
    },
    {
        name = "model_id",
        host = "model_id",
        ret  = "int",
        args = {
            { name = "name", type = "string" },
        },
        doc = "Looks up a model registered by somebody else, as core.node_id looks up a block. "
           .. "Returns 0 if there is no such model, so a mod that dresses a body in another "
           .. "mod\'s model should declare `depends` in its manifest.",
    },
    {
        name = "player_model",
        host = "player_model",
        args = {
            { name = "model", type = "int", doc = "An id from register_model. 0 is a box." },
        },
        doc = "What a player's body looks like in this world. One model for everybody: there is "
           .. "nothing yet that makes one player look different from another.",
    },
    {
        name = "body_model",
        host = "body_model",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "model", type = "int", default = 0, doc = "An id from core.register_model. 0 is a box." },
        },
        doc = "What ONE player's body looks like, at any time: core.player_model for a single "
           .. "body, and what a world where you walk up to a kart and get in draws the "
           .. "difference with. Returns 1, or 0 when there is no such player here.\n\n"
           .. "Everybody else sees it at once. What the PLAYER sees of their own body, when the "
           .. "camera is behind it (core.view), is still core.player_model's: the one model the "
           .. "welcome carries.",
    },
    {
        name = "body_block",
        host = "body_block",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "block", type = "int", default = 0, doc = "A block's id (core.node_id); 0, air, draws their model again." },
        },
        doc = "Draws ONE player's body as a block instead of their model, for everybody else: a "
           .. "cube of that block's tiles, or its boxes for a block made of boxes (a slab is half "
           .. "a cube), its bottom at their feet and square with the grid whichever way they "
           .. "face. They are aimed at and struck (a blow, an arrow) in that block and nowhere "
           .. "else: not in the air over it. The "
           .. "box they walk in stays the engine's, so "
           .. "they walk and are stopped as ever, and what they hold and wear is not drawn. "
           .. "On a player's machine only their own id, which their own drawing of the body "
           .. "(core.view) wears. Protocol 116. Returns 1, or 0 for a player who is not here or "
           .. "no such block.",
    },
    {
        name = "view",
        host = "view",
        ret  = "float",
        args = {
            { name = "distance", type = "float", default = 0.0,
              doc = "Nodes behind the player's head; 0 is the eye. At most 16." },
        },
        doc = "Where a player's camera sits in THIS world: at the eye, or behind and a little "
           .. "above it -- pulled in when a block is in the way -- with the player's own body "
           .. "drawn, wearing what core.player_model says. For a world's code on a player's "
           .. "machine; the key V switches it too, and a server has no camera to move.\n\n"
           .. "Per world: a crossing into a world that said nothing is the eye again. Returns the "
           .. "distance it was, the key V's included: a scope that goes to the eye puts it back.",
    },
    {
        name = "iso_view",
        host = "iso_view",
        args = {
            { name = "distance", type = "float", default = 0.0,
              doc = "Nodes from the player's head to the camera; 0 turns it off. At most 40." },
            { name = "yaw", type = "float", default = 45.0,
              doc = "Degrees round from looking down -Z, as a player's yaw." },
            { name = "pitch", type = "float", default = 50.0, doc = "Degrees down from level, -40 (from below) to 89." },
            { name = "fov", type = "float", default = 0.0,
              doc = "Its vertical field of view in degrees, 10 to 100; 0 is the engine's 70. Narrow "
                 .. "and far flattens the picture." },
            { name = "seconds", type = "float", default = 0.0,
              doc = "How long the camera takes to rise out of the eye to there, or back down to it "
                 .. "when distance is 0, eased at both ends; 0 is a cut. At most 10." },
        },
        doc = "A camera that looks down on the player from one fixed direction, as in isometric action RPGs, "
           .. "or (distance 0) back to the eye: "
           .. "the mouse does not turn it, the cursor is free over the world (core.cursor_ray "
           .. "says what is under it) and W A S D walk along the screen's axes, not the body's. "
           .. "The body is drawn and turns to the way it walks. For a world's code on a "
           .. "player's machine; per world, as core.view.",
    },
    {
        name = "fixed_view",
        host = "fixed_view",
        args = {
            { name = "x", type = "pos", doc = "The point the camera looks at, in the world." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "distance", type = "float", default = 0.0,
              doc = "Nodes from the point to the camera; 0 goes back to the eye. At most 40." },
            { name = "yaw", type = "float", default = 0.0,
              doc = "Degrees round from looking down -Z, as a player's yaw." },
            { name = "pitch", type = "float", default = 50.0, doc = "Degrees down from level, 10 to 89." },
            { name = "fov", type = "float", default = 0.0,
              doc = "Its vertical field of view in degrees, 10 to 100; 0 is the engine's 70." },
            { name = "seconds", type = "float", default = 0.0,
              doc = "How long the camera takes to fly from the eye to there, or back, eased at both "
                 .. "ends; 0 is a cut. At most 10." },
        },
        doc = "A camera that leaves the eye and looks at one point from one fixed direction -- a "
           .. "board on a table, a map on a wall -- or (distance 0) flies back to the eye. "
           .. "core.iso_view's camera, held on the point instead of the head: the cursor is free "
           .. "(core.cursor_ray) and the body stands still, the keys walk nowhere. For a world's "
           .. "code on a player's machine; per world, as core.view.",
    },
    {
        name = "register_key",
        host = "register_key",
        ret  = "bool",
        args = {
            { name = "name", type = "string",
              doc = "What it is heard as: core:input's action is \"key_\" .. name when it goes down "
                 .. "and \"key_\" .. name .. \"_up\" when it comes up. Lower case letters, digits, "
                 .. "_ : and . -- best begun with the mod's name (\"mymod:dash\"), 1 to 40 of them." },
            { name = "key", type = "string",
              doc = "The key it starts as, by what is printed on it: \"G\", \"7\", \"F9\", \"SPACE\", "
                 .. "\"TAB\", \"ALT\", \"KP1\", \"-\"..., or a mouse button: \"MOUSE3\" the middle, "
                 .. "\"MOUSE4\" and \"MOUSE5\" the side ones. \"\" for none until the player picks one." },
            { name = "label", type = "string", default = "",
              doc = "What the Controls page calls it, translated as any text is; empty is the name." },
        },
        doc = "A key of the mod's own, in the player's Options > Controls beside the game's, where "
           .. "the player can move it to another key; the choice is kept between runs. Pressed "
           .. "and let go, it reaches the world's code on the player's machine as core:input, as "
           .. "the game's own keys do (\"key_w\"...) -- heard only, it takes the key from nothing "
           .. "else. Called again with the same name it changes the label and the starting key, "
           .. "and leaves a key the player moved where it is. False for a name or a key it does "
           .. "not take. For a world's code on a player's machine; on a server it does nothing "
           .. "and is false.",
    },
    {
        name = "side_view",
        host = "side_view",
        args = {
            { name = "distance", type = "float", default = 0.0,
              doc = "Nodes from the player's head to the camera; 0 goes back to the eye. At most 40." },
            { name = "yaw", type = "float", default = 0.0,
              doc = "Which way the camera looks, in degrees round from -Z as a player's yaw: 0 puts "
                 .. "+X on the right of the picture." },
            { name = "fov", type = "float", default = 0.0,
              doc = "Its vertical field of view in degrees, 10 to 100; 0 is the engine's 70." },
            { name = "seconds", type = "float", default = 0.0,
              doc = "How long the camera takes to swing out of the eye to there, or back; 0 is a "
                 .. "cut. At most 10." },
        },
        doc = "A camera level with the player and to one side of them, as in a platform game seen "
           .. "from the side, or (distance 0) back to the eye. It is core.iso_view's camera with "
           .. "no tilt, and other keys: A and D walk along the picture and turn the body that "
           .. "way, W jumps as the jump key does, S crouches, and nothing walks into the picture "
           .. "or out of it -- the body is kept on the plane across the camera's look that it "
           .. "stood on when this was first called, and walked back to it when something pushes "
           .. "it off. Called again while it is on, it moves the camera and keeps the plane. The "
           .. "picture follows the body as a platform game's screen does: the body moves a little "
           .. "either way before it scrolls, and then it scrolls smoothly; a jump moves it less than "
           .. "a fall, and a body put far away (a pipe, a portal) is followed at once. The "
           .. "level is the world's to build along that plane. For a world's code on a player's "
           .. "machine; per world, as core.view.",
    },
    {
        name = "top_view",
        host = "top_view",
        args = {
            { name = "distance", type = "float", default = 0.0,
              doc = "Nodes from the player's head up to the camera; 0 goes back to the eye. At most 40." },
            { name = "yaw", type = "float", default = 0.0,
              doc = "Which way the top of the screen is, in degrees round from -Z as a player's yaw." },
            { name = "fov", type = "float", default = 0.0,
              doc = "Its vertical field of view in degrees, 10 to 100; 0 is the engine's 70." },
            { name = "seconds", type = "float", default = 0.0,
              doc = "How long the camera takes to rise out of the eye to there, or back; 0 is a "
                 .. "cut. At most 10." },
        },
        doc = "A camera straight over the player, as over the fighter of an arcade cabinet, or "
           .. "(distance 0) back to the eye. It is core.iso_view's camera looking down, and other "
           .. "keys: the body goes on facing the top of the screen whatever is pressed, and W A S "
           .. "D slide it up, left, down and right without turning it. Where the world flies "
           .. "(core.movement) the body flies while this is on, level: the jump and crouch keys "
           .. "neither climb nor dive, so a mod hears them (core:input) for what it likes. For a "
           .. "world's code on a player's machine; per world, as core.view.",
    },
    {
        name = "top_view_at",
        host = "top_view_at",
        args = {
            { name = "x", type = "pos", doc = "The point the camera stays over, in the world." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "distance", type = "float", default = 0.0,
              doc = "Nodes from the point up to the camera; 0 goes back to the eye. At most 40." },
            { name = "yaw", type = "float", default = 0.0,
              doc = "Which way the top of the screen is, in degrees round from -Z as a player's yaw." },
            { name = "fov", type = "float", default = 0.0,
              doc = "Its vertical field of view in degrees, 10 to 100; 0 is the engine's 70." },
            { name = "seconds", type = "float", default = 0.0,
              doc = "How long the camera takes to fly from the eye to there, or back; 0 is a cut. At most 10." },
        },
        doc = "core.top_view's camera held over one point instead of over the head: a whole "
           .. "field on one screen that does not scroll, as an arcade cabinet's, the body sliding "
           .. "about under it with the same keys. Unlike core.fixed_view the body moves and is "
           .. "drawn. Keeping it inside the picture is the mod's (core.player_place, or walls). "
           .. "For a world's code on a player's machine; per world, as core.view.",
    },
    {
        name = "cursor_ray",
        host = "cursor_ray",
        rets = { "pos", "pos", "pos", "float", "float", "float" },
        args = {},
        doc = "The ray under the mouse cursor -- through the middle of the screen, the crosshair, while the game holds the mouse: where it starts (the camera) and its direction, "
           .. "length 1. With core.raycast it finds the cell clicked. NOTHING when there is no "
           .. "camera yet. For a world's code on a player's machine.",
    },
    {
        name = "view_mouse",
        host = "view_mouse",
        rets = { "float", "float" },
        args = {
            { name = "hold", type = "bool", doc = "Whether the game keeps the mouse while the camera is core.iso_view's." },
        },
        doc = "Keeps the mouse under core.iso_view's camera, as in first person: no cursor is shown, it does "
           .. "not leave the window, and what it does is the mod's -- which turns the camera with it, or not. "
           .. "Returns how far it was moved since the last call, in degrees at the player's own mouse speed: to "
           .. "the right, and down. With false the cursor is free again, as it is until this is called. For a "
           .. "world's code on a player's machine; per world, as core.view.",
    },
    {
        name = "view_free",
        host = "view_free",
        rets = { "float", "float" },
        args = {
            { name = "on", type = "bool", doc = "Whether the mouse turns the camera round a body that drives." },
            { name = "lift", type = "float", default = 0.0,
              doc = "Nodes the camera is put higher by meanwhile, so that what is driven is not under the crosshair. At most 4." },
            { name = "rest", type = "float", default = 0.0,
              doc = "Where the camera goes back to, in degrees to the right of straight behind: what one drives round stays in the picture. At most 120 either way; asked every frame it follows." },
        },
        doc = "In a world, or for a body, that drives (core.body_drive), where the keys steer and the mouse would "
           .. "only look up and down: with true it turns the camera all the way round too, and the body goes "
           .. "on where it was going. What is looked at stays in the picture through a bend; two and a half "
           .. "seconds after the mouse was last moved the camera goes back behind, or to `rest`, and level, if the body moves. Returns how far round "
           .. "it is from straight behind, in degrees to the right, and the seconds since the mouse was last "
           .. "moved. What is under the crosshair is core.cursor_ray's. For a world's code on a player's machine; per "
           .. "world, as core.view.",
    },
    {
        name = "view_roll",
        host = "view_roll",
        args = {
            { name = "degrees", type = "float", doc = "How far the picture is turned about its middle; 180 is upside down, 0 level." },
            { name = "eye", type = "bool", default = false, doc = "Turns the picture seen from the eye instead: a room that tips over with whoever is in it. The two are kept apart." },
        },
        doc = "Turns core.iso_view's camera, and core.fixed_view's, about the way it looks: at 180 what was "
           .. "the ground is over the picture's top. Asked every frame it is a turn the mod makes itself. Only "
           .. "what is seen: the keys and the body are as they were. For a world's code on a player's "
           .. "machine; per world, as core.view.",
    },
    {
        name = "body_turn",
        host = "body_turn",
        args = {
            { name = "pitch", type = "float", doc = "Degrees, the nose up." },
            { name = "roll", type = "float", default = 0.0, doc = "Degrees, the right side down." },
        },
        doc = "Draws this player's own body turned over about its middle, in the clip it is in: somebody "
           .. "falling head over heels under core.iso_view's camera. Only what this machine draws of its own "
           .. "player: what it stands on and what everybody else sees do not change. 0, 0 sets it upright. "
           .. "For a world's code on a player's machine; per world, as core.view.",
    },
    {
        name = "cursor_creature",
        host = "cursor_creature",
        ret = "float",
        args = {},
        doc = "The creature under the mouse cursor (core.cursor_ray's ray, the nearest it passes "
           .. "through, in the box its model stands in): its id as a server's core.mob_ids "
           .. "gives it, or 0 for none. For a world's code on a player's machine.",
    },
    {
        name = "outline",
        host = "outline",
        args = {
            { name = "id", type = "float", doc = "A creature, by the id core.mob_ids and core.cursor_creature give." },
            { name = "r", type = "int", default = 255 },
            { name = "g", type = "int", default = 255 },
            { name = "b", type = "int", default = 255 },
            { name = "px", type = "float", default = 3.0,
              doc = "How wide the rim is on the screen, in pixels (at most 12)." },
            { name = "a", type = "int", default = 255 },
        },
        doc = "Draws a rim of one colour round that creature's model, the same width wherever "
           .. "it stands: the one under the cursor, the one being fought. Lasts a fifth of a "
           .. "second, so a mod calls it every frame it wants it (core.hud.pass); a second call "
           .. "for the same creature replaces the first. For a world's code on a player's machine.",
    },
    {
        name = "view_cut",
        host = "view_cut",
        args = {
            { name = "x", type = "pos", default = 0.0 },
            { name = "y", type = "pos", default = 0.0, doc = "The point kept in sight: a body's feet." },
            { name = "z", type = "pos", default = 0.0 },
            { name = "radius", type = "float", default = 0.0,
              doc = "How far round the line from the camera to it the blocks thin out, in nodes at the "
                 .. "point -- a cone from the camera, a circle round it on the screen -- at most 32; 0 "
                 .. "turns it off." },
        },
        doc = "Makes the blocks that stand between the camera and that point see-through, so a wall "
           .. "does not hide the player and what is round them: those inside the cone from the camera "
           .. "to a node over the point, nearer the camera than it and more than a "
           .. "node above its feet, are drawn as a sparse screen, thinnest on the line and whole at "
           .. "the edge. Bodies and creatures are never cut. Only the player's own view, not an "
           .. "opening's. Stays until changed: call it each frame with where the player is. Nothing "
           .. "else changes -- core.raycast still meets those blocks. For a world's code on a "
           .. "player's machine; per machine.",
    },
    {
        name = "walk",
        host = "walk",
        args = {
            { name = "dx", type = "float", default = 0.0, doc = "Which way, across the world; any length." },
            { name = "dz", type = "float", default = 0.0 },
            { name = "speed", type = "float", default = 1.0,
              doc = "0 to 1 of the world's walk; under 1 is for the last steps before a stop." },
        },
        doc = "Walks this machine's body that way, as if a key were held, and turns it to face "
           .. "where it goes, until said otherwise; dx and dz both 0 stops it and gives the "
           .. "body back to the keys. A click-to-move world calls it every frame towards where "
           .. "it was clicked. For a world's code on a player's machine.",
    },
    {
        name = "engine_hud",
        host = "engine_hud",
        args = {
            { name = "on", type = "bool", default = true },
        },
        doc = "false hides the engine's hotbar, health and armour bars in THIS world, for a "
           .. "world that draws its own (core.hud.pass); the bag still opens. Per world. For a "
           .. "world's code on a player's machine.",
    },
    {
        name = "engine_hud_on",
        host = "engine_hud_on",
        ret = "bool",
        args = {},
        doc = "Whether the engine's hotbar and bars are drawn in this world now: a mod that "
           .. "draws a bar beside them (hunger, experience) hides it with them, when a world's "
           .. "code has said core.engine_hud(false). True where there is no screen.",
    },
    {
        name = "arms_clip",
        host = "arms_clip",
        args = {
            { name = "clip", type = "string", doc = "A clip of the first-person arms, by name; \"\" stops one playing." },
        },
        doc = "Plays that clip of the arms seen in first person once, from its start, even when "
           .. "it is already playing -- a shot, a reload, something brought up -- and then "
           .. "leaves the arms to the engine again (idle, a swing, a climb). A name the arms "
           .. "have no clip for does nothing. For a world's code on a player's machine.",
    },
    {
        name = "zoom",
        host = "zoom",
        args = {
            { name = "factor", type = "float", default = 1,
              doc = "The field of view over the engine's 70 degrees, 0.2 to 1.5; 1 is back to it." },
        },
        doc = "Narrows or widens this machine's view: a bow drawn, a spyglass. Called as often as "
           .. "it changes, so a mod eases it in and out. For a world's code on a player's machine.",
    },
    {
        name = "rope",
        host = "rope",
        ret  = "int",
        args = {
            { name = "on", type = "bool", default = true },
        },
        doc = "Shoots this machine's rope from the eye along the look, up to 40 nodes, into the "
           .. "first solid block, and hangs the body on it: it swings about where it holds, the "
           .. "keys pump the swing, crouch lets rope out and sprint takes it in, jump lets go. "
           .. "false lets go. Only where the world does parkour (core.parkour). Returns 1 on a "
           .. "rope, 0 when nothing was hit or this world has no parkour. For a world's code on "
           .. "a player's machine. The server is told where the rope holds and when it is let go, "
           .. "checks the hook (a solid block within the rope's reach) and does not count the swing "
           .. "down as a fall; anything that moves the body (a respawn, core.player_place) lets go.",
    },
    {
        name = "held_model",
        host = "held_model",
        args = {
            { name = "name", type = "string", default = "",
              doc = "A model by name, as register_model; \"\" is the item's own \"<item>_held\"." },
        },
        doc = "What the hand holds in first person, instead of the held item's own model: a bow "
           .. "as it bends while it is drawn. For a world's code on a player's machine.",
    },
    {
        name = "world_sky",
        host = "world_sky",
        args = {
            { name = "r", type = "int", doc = "0..255" },
            { name = "g", type = "int" },
            { name = "b", type = "int" },
        },
        doc = "A sky that is always this colour and has no sun: the Inferno's, a cave world's. "
           .. "The clock still runs, but nothing is lit by it -- light comes from blocks alone "
           .. "-- and the sky and the fog in the distance are this colour at every hour. "
           .. "Told to every client in the welcome (protocol 57). Call it while the mod loads.",
    },
    {
        name = "world_storm",
        host = "world_storm",
        args = {
            { name = "r", type = "int", doc = "0..255" },
            { name = "g", type = "int" },
            { name = "b", type = "int" },
        },
        doc = "A sky of this colour that keeps its sun and its hours -- lit by day, dark by "
           .. "night -- under clouds of the same colour, turning in whirls here and there: a "
           .. "world under a curse. The fog in the distance is the sky's. Told to every client "
           .. "in the welcome (protocol 108). Call it while the mod loads.",
    },
    {
        name = "storm_funnel",
        host = "storm_funnel",
        args = {
            { name = "slot", type = "int", doc = "0..3: which of the four" },
            { name = "x", type = "pos" },
            { name = "y", type = "pos", doc = "the ground under it: where its foot is" },
            { name = "z", type = "pos" },
            { name = "on", type = "bool", default = true },
        },
        doc = "Draws a twister in this world's sky: a funnel of the clouds' colour coming "
           .. "down out of them to the ground at x, y, z, wide at the top and narrow at the "
           .. "foot, turning, with dust whirled up round its foot. Up to four at once; false "
           .. "takes that one away. Only drawn, nothing is pulled: what it does is the mod's. "
           .. "Called as it moves. For a world's code on a player's machine.",
    },
    {
        name = "ghost_cell",
        host = "ghost_cell",
        ret  = "flag",
        args = {
            { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" },
            { name = "colour", type = "int",
              doc = "0xRRGGBB (core.node_colour of the block it stands for); 0 takes that cell's ghost away." },
        },
        doc = "A block drawn seen through, in a colour, where it would go: a blueprint laid "
           .. "out before it is built. Only drawn, nothing is there. At most 32768 cells. "
           .. "Returns 1, or 0 when refused. For a world's code on a player's machine.",
    },
    {
        name = "ghost_clear",
        host = "ghost_clear",
        args = {},
        doc = "Takes every ghost cell (core.ghost_cell) away. For a world's code on a player's machine.",
    },
    {
        name = "cell_look",
        host = "cell_look",
        ret  = "flag",
        args = {
            { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" },
            { name = "tint", type = "int", default = 0,
              doc = "Its tint_1..3 colours and its pieces', five bits each, as core.player_wear's." },
            { name = "pieces", type = "string", default = "",
              doc = "Model ids, space apart, drawn on its bones as worn pieces; one named for it "
                 .. "(\"<model>_<part>_<variant>\") takes the place of its bones of that part." },
        },
        doc = "Dresses the model the block in that cell is drawn as (core.node_model) the way "
           .. "core.ui_model dresses one: painted by the tint and wearing the pieces. A parked "
           .. "kart drawn as its last driver had it (track_game). Only drawn, and only while "
           .. "the cell's block wears a model; tint 0 and no pieces take the look away. At most "
           .. "4096 cells. Returns 1, or 0 when refused. For a world's code on a player's machine.",
    },
    {
        name = "night_sight",
        host = "night_sight",
        args = {
            { name = "amount", type = "float", doc = "0 none .. 1 the dark as bright as dusk; clamped" },
        },
        doc = "How much this player sees in the dark: every block and creature drawn at least "
           .. "this bright, whatever the hour or the cave. A potion's, a lamp worn on the head. "
           .. "0 takes it away. Only drawn: no creature or crop reads it. For a world's code on "
           .. "a player's machine.",
    },
    {
        name = "world_glow",
        host = "world_glow",
        args = {
            { name = "r", type = "float", doc = "0..1; clamped" },
            { name = "g", type = "float", doc = "0..1; clamped" },
            { name = "b", type = "float", doc = "0..1; clamped" },
        },
        doc = "This world's own least light, a colour: every block and creature in it drawn at "
           .. "least as lit as this, wherever no lamp or sky reaches -- a cave's lava glow, a "
           .. "base's emergency lights. 0, 0, 0 (the default) takes it away. As core.night_sight "
           .. "but the world's and not the player's, and tinted. Around 0.1 to 0.25 is dim; "
           .. "only drawn. For a world's code on a player's machine.",
    },
    {
        name = "light_beam",
        host = "light_beam",
        args = {
            { name = "x", type = "pos", doc = "Where the beam starts" },
            { name = "y", type = "pos", doc = "" },
            { name = "z", type = "pos", doc = "" },
            { name = "dx", type = "pos", doc = "Which way it points, any length" },
            { name = "dy", type = "pos", doc = "" },
            { name = "dz", type = "pos", doc = "" },
            { name = "reach", type = "float", doc = "How far it lights, 0 to put it out; at most 64" },
            { name = "angle", type = "float", doc = "From its middle to its edge, radians; 0.02 .. 1.5" },
            { name = "r", type = "int", doc = "0..255" },
            { name = "g", type = "int", doc = "0..255" },
            { name = "b", type = "int", doc = "0..255" },
        },
        doc = "A torch's beam: every block and creature in that cone is drawn lit by it, softly at "
           .. "its edge and less the farther it is. One for this player's own torch, theirs only: "
           .. "nothing stops it, and from their own eyes nothing needs to. It stays until it is "
           .. "called again, so a mod calls it every frame in a render pass, with a reach of 0 when "
           .. "the torch is put away. Only drawn: core.light does not read it. Its light in the air "
           .. "is core.render.fx's cone. For a world's code on a player's machine.",
    },
    {
        name = "overcast",
        host = "overcast",
        args = {
            { name = "amount", type = "float", doc = "0 a clear sky .. 1 a heavy one; clamped" },
        },
        doc = "Weather over this world's sky: the sky and its clouds go grey by this much, the "
           .. "sun's light on the ground weaker and its shadows fainter, the hours kept. 0 takes "
           .. "it away. Called as it changes, so a mod fades it in, on a player's machine. On a "
           .. "server it darkens the day the creatures and core.light read: at 1 the sun's share "
           .. "is 0.4 of the hour's, so the dark's creatures come out in a storm and do not burn.",
    },
    {
        name = "cloud_sea",
        host = "cloud_sea",
        args = {
            { name = "base", type = "float", doc = "The sea's flat bottom, in nodes" },
            { name = "top", type = "float", doc = "Its tallest tops; at or under base, no sea" },
        },
        doc = "A sea of cloud under this world: the sky's own layer of cumulus drawn a second "
           .. "time between these heights, drifting with the same wind, lit by the same sun, "
           .. "hiding what is under it from above -- for a world of islands in the sky "
           .. "(games/skies). Only drawn: it stops nothing. Kept until called again. For a "
           .. "world's code on a player's machine.",
    },
    {
        name = "mist",
        host = "mist",
        args = {
            { name = "r", type = "float", doc = "0..1; clamped" },
            { name = "g", type = "float", doc = "0..1; clamped" },
            { name = "b", type = "float", doc = "0..1; clamped" },
            { name = "thickness", type = "float", doc = "How thick it is everywhere, per node: 0.01 hides half of what is 70 nodes away; 0..1" },
            { name = "top", type = "float", default = 0, doc = "The height under which a thicker bank lies" },
            { name = "bank", type = "float", default = 0, doc = "How much thicker, per node; 0 for no bank; 0..1" },
            { name = "soft", type = "float", default = 8, doc = "Over how many nodes the bank thins out above its top; 8 by default" },
        },
        doc = "A mist over this world: what is far goes into its colour, blocks, creatures, models and "
           .. "the sky alike, and a bank of it can lie under a height, with slow billows on it. "
           .. "Give the world a core.world_sky of nearly the same colour. The lights of "
           .. "core.mist_beam and core.mist_light show in it. Thickness and bank 0 take it away. "
           .. "Kept until called again; called as it changes, so a mod fades it. For a world's "
           .. "code on a player's machine.",
    },
    {
        name = "mist_beam",
        host = "mist_beam",
        args = {
            { name = "x", type = "float" },
            { name = "y", type = "float" },
            { name = "z", type = "float" },
            { name = "dx", type = "float", doc = "Which way it points" },
            { name = "dy", type = "float" },
            { name = "dz", type = "float" },
            { name = "degrees", type = "float", doc = "From its middle to its rim, 0.5..60" },
            { name = "reach", type = "float", doc = "How far it goes, in nodes; 0 puts it out" },
            { name = "r", type = "float", default = 1, doc = "Its colour times its strength: 0..8, 1 by default" },
            { name = "g", type = "float", default = 1 },
            { name = "b", type = "float", default = 1 },
        },
        doc = "The beam of a lamp in this world, one at a time: a lighthouse's. It lights what it "
           .. "falls on and is seen in the air on the way there, stopped by the balls of "
           .. "core.mist_shade -- not by blocks or models. Only drawn: who it finds is the mod's "
           .. "to work out. Kept until called again. For a world's code on a player's machine.",
    },
    {
        name = "mist_shade",
        host = "mist_shade",
        args = {
            { name = "slot", type = "int", doc = "1..8" },
            { name = "x", type = "float" },
            { name = "y", type = "float" },
            { name = "z", type = "float" },
            { name = "radius", type = "float", doc = "0 takes it away" },
        },
        doc = "A ball that stops core.mist_beam's light: put one where a wreck, a rock or a wall "
           .. "is, and there is a shadow behind it, on what is there and in the air. For a "
           .. "world's code on a player's machine.",
    },
    {
        name = "mist_light",
        host = "mist_light",
        args = {
            { name = "slot", type = "int", doc = "1..8" },
            { name = "x", type = "float" },
            { name = "y", type = "float" },
            { name = "z", type = "float" },
            { name = "reach", type = "float", doc = "How far it lights, in nodes; 0 puts it out" },
            { name = "r", type = "float", default = 1, doc = "Its colour times its strength: 0..8, 1 by default" },
            { name = "g", type = "float", default = 1 },
            { name = "b", type = "float", default = 1 },
        },
        doc = "A lamp or a fire that moves: it lights the blocks, the creatures and the models round "
           .. "it, through walls, with a halo in the mist. Eight at most, for the few that matter "
           .. "-- a block that gives light (core.node) costs nothing and stops at walls. For a "
           .. "world's code on a player's machine.",
    },
    {
        name = "sky_flash",
        host = "sky_flash",
        args = {
            { name = "amount", type = "float", doc = "0 none .. 1 a bolt's whole flash; clamped" },
        },
        doc = "Lights this world as a bolt does, this frame: the land as bright as at noon and the "
           .. "sky towards a pale blue by this much, by night too. Called every frame it lasts. "
           .. "For a world's code on a player's machine.",
    },
    {
        name = "sky_cosmos",
        host = "sky_cosmos",
        args = {
            { name = "amount", type = "float", doc = "0 none of it .. 1 nothing else; clamped" },
            { name = "x", type = "pos", default = 0, doc = "Which way the planet hangs, any length;" },
            { name = "y", type = "pos", default = 0, doc = "0, 0, 0 leaves it where it was" },
            { name = "z", type = "pos", default = 0, doc = "" },
        },
        doc = "Another sky, over this world's own by this much: nebulae and stars, five other "
           .. "universes seen through round holes in this one, and a planet cut in two with its "
           .. "layers showing, from which a wave goes out over everything now and then. Behind "
           .. "all that is drawn; it lights nothing (core.world_glow does). 0 takes it away. "
           .. "Called as it changes, so a mod fades it in. For a world's code on a player's machine.",
    },
    {
        name = "sky_eclipse",
        host = "sky_eclipse",
        args = {
            { name = "amount", type = "float", doc = "0 none .. 1 the sun wholly hidden; clamped" },
        },
        doc = "An eclipse over this world, by this much: the sun's disc goes black inside a "
           .. "pale ring, the sky towards a dusk blue, the sun's light and the sky's on the land "
           .. "nearly gone. Kept until called again, so a mod fades it in and out. Only what "
           .. "this machine draws: the server's day, which the creatures read, is core.overcast's. "
           .. "For a world's code on a player's machine.",
    },
    {
        name = "node_foliage",
        host = "node_foliage",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by its id (core.node_id)." },
            { name = "on", type = "bool", default = true },
        },
        doc = "Marks a block as foliage: it takes the colour core.foliage gives -- leaves that "
           .. "turn in autumn. Only drawn; the world around is drawn again with it. Returns 1, or "
           .. "0 for an id that is not a block. For a world's code on a player's machine.",
    },
    {
        name = "node_up_face",
        host = "node_up_face",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by its id (core.node_id): a whole cube." },
            { name = "r", type = "int", doc = "0..255" },
            { name = "g", type = "int" },
            { name = "b", type = "int" },
        },
        doc = "Draws the face of that block that is up in another colour, its picture's brightness in "
           .. "this one. Up for whoever looks: each player sees the face up along the way THEIR body "
           .. "stands (core.body_gravity), and it moves to another face as they turn. Only drawn. "
           .. "Returns 1, or 0 for an id that is not a block or a ninth colour in one world. For a "
           .. "world's code on a player's machine.",
    },
    {
        name = "foliage",
        host = "foliage",
        args = {
            { name = "r", type = "int", doc = "0..255: the colour foliage turns, over its own shading" },
            { name = "g", type = "int" },
            { name = "b", type = "int" },
            { name = "amount", type = "float", doc = "0 its own colour .. 1 all the season's" },
        },
        doc = "The season's colour on every block marked by core.node_foliage: its picture's "
           .. "brightness in this colour, mixed in by `amount`. Called as it changes, so a mod "
           .. "fades it. For a world's code on a player's machine.",
    },
    {
        name = "mapgen_core",
        host = "mapgen_core",
        args = {
            { name = "on", type = "bool" },
        },
        doc = "false: the engine makes no ground of its own (core:terrain) and "
           .. "the world is whatever the mods' stages (register_mapgen) write into air. The "
           .. "region the engine had already made before the mods loaded is emptied first. "
           .. "Only while the mod loads; afterwards it is refused and said.",
    },
    {
        name = "mapgen_only",
        host = "mapgen_only",
        args = {
            { name = "mod", type = "string" },
        },
        doc = "Only the stages (register_mapgen) of the mods named this way make this world's "
           .. "ground, one mod per call; the stages of every other mod loaded here are dropped "
           .. "and said. Without a call every stage runs. For a world that loads the sandbox's "
           .. "mods for their items -- the Inferno -- without their lakes, trees and ores. "
           .. "Only while the mod loads.",
    },
    {
        name = "own_bag",
        host = "own_bag",
        args = {
            { name = "mod", type = "string" },
        },
        doc = "A bag of this world's own, for the items of the mods named this way, one mod per "
           .. "call: a player who comes in finds the bag they carry set aside, untouched, and an "
           .. "empty one of this world's, where whatever they are given here goes; going out, "
           .. "that one is left behind and the one they carry is theirs again. What they were "
           .. "given here that is not of those mods (a key won here) goes out with them into the "
           .. "bag they carry, and core.bag_count counts it there too while they are here. A "
           .. "game's room whose guns must not take the sandbox's squares, nor find them full. "
           .. "Only while the mod loads.",
    },
    {
        name = "mob_model",
        host = "mob_model",
        args = {
            { name = "model", type = "int", doc = "An id from register_model. 0 is a box." },
        },
        doc = "What a creature looks like. Read when one is spawned, so a mod that declares this "
           .. "after the world is full of mobs has dressed the next one and nobody else.",
    },
    {
        name = "register_mob",
        host = "register_mob",
        ret  = "int",
        args = {
            { name = "name", type = "string", doc = "Namespaced, like \"mymod:zombie\"." },
            { name = "model", type = "int", doc = "What it wears: an id from register_model, 0 a box." },
            { name = "health", type = "int", default = 20 },
            { name = "speed", type = "float", default = 2.0, doc = "m/s walking at a player." },
            { name = "fight", type = "string", default = "melee",
              doc = "\"melee\": walks up and hits. \"archer\": keeps its distance and shoots "
                 .. "arrows while it can see the player. \"pet\": fights nobody, comes out by "
                 .. "day and is tamed (core.mob_tame). \"worker\": fights nobody, never comes "
                 .. "out or goes on its own; its mod spawns it and drives it (core.mob_goto, "
                 .. "core.mob_act)." },
            { name = "damage", type = "int", default = 2, doc = "A blow, or an arrow." },
            { name = "reach", type = "float", default = 1.6,
              doc = "How close a blow lands; how far an archer shoots." },
            { name = "every", type = "float", default = 1.0, doc = "Seconds between blows or arrows." },
            { name = "drop", type = "string", default = "", doc = "An item by name it leaves when it dies." },
            { name = "drop_count", type = "int", default = 1 },
            { name = "shot_model", type = "int", default = 0, doc = "What an archer's arrow wears." },
            { name = "opens_doors", type = "bool", default = false,
              doc = "Opens a shut door (core.node_door) on its way instead of going round it. "
                 .. "A zombie that does not is a door that keeps it out." },
            { name = "hover", type = "float", default = 0.0,
              doc = "Flies this high over whoever it goes for, and holds its height with nobody "
                 .. "about: no gravity, straight at them, no way round what is in between. 0 walks." },
            { name = "fireball", type = "bool", default = false,
              doc = "An archer whose shots fly straight and slower, not falling, and are gone "
                 .. "where they land." },
            { name = "spawn_on", type = "string", default = "",
              doc = "Comes out of the dark only standing on this block, by name -- a fortress's "
                 .. "bricks. Empty is anywhere." },
        },
        doc = "A kind of creature. Creatures of every registered kind come out in the dark "
           .. "(light 7 or less) 18 to 40 nodes from a player, up to six near each, and go when "
           .. "no player is within 72, and burn a point a second under the open sky by day. "
           .. "They go for the nearest player within 16; a blow knocks them back, and theirs "
           .. "knock the player back. The model's "
           .. "clips are played by name like a player's -- idle, walk, run, jump_loop, swim -- "
           .. "and, while it swings or draws, \"attack\" or \"shoot\". Registering a name again "
           .. "replaces that kind. Returns the kind's number, or 0 if refused. The same in a "
           .. "local world as on a server. Its sounds are files beside the mod's init.luau, named "
           .. "after the kind: <thing>_say.ogg now and then, _hurt, _death, _attack as a blow "
           .. "lands and _shoot as an arrow leaves (\"mobs:zombie\" -> mods/mobs/zombie_hurt.ogg); "
           .. "one that is missing is silent. And its steps after its model: _step_dirt, _step_stone, "
           .. "_step_wood (\"villagers:mole\" -> mods/villagers/mole_step_dirt.ogg).",
    },
    {
        name = "mob_tame",
        host = "mob_tame",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob, fight \"pet\"." },
            { name = "item", type = "string", doc = "The item, by name, that tames it." },
            { name = "tamed_model", type = "int", default = 0,
              doc = "What it wears once tamed (a collar); 0 keeps its own." },
        },
        doc = "What tames a pet. A pet (register_mob with fight \"pet\") comes out by day on "
           .. "sunlit ground (spawn_on, if given), up to six near each player, strolls and "
           .. "fights nobody. A player who right clicks it holding this item spends one and "
           .. "it is theirs: it follows them, is put beside them when they get more than 14 "
           .. "away, never goes, is kept in the world file across restarts, and sits (its "
           .. "\"sit\" clip) or stands up again at their "
           .. "right click. Returns 1, or 0 for a kind nobody registered or one that is not "
           .. "a pet.",
    },
    {
        name = "mob_shear",
        host = "mob_shear",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "item", type = "string", doc = "What shears it, by name. Not spent: a shearing uses one of its durability, if it has any." },
            { name = "drop", type = "string", doc = "What it leaves on the ground when shorn, by name." },
            { name = "count", type = "int", default = 1 },
            { name = "shorn_model", type = "int", default = 0,
              doc = "What it wears until it grows back; 0 keeps its own." },
            { name = "regrow", type = "float", default = 300,
              doc = "Seconds until it can be shorn again." },
        },
        doc = "What shears a creature. A player who right clicks it holding this item "
           .. "leaves `drop` on the ground where it stands; it wears its shorn model and "
           .. "cannot be shorn again for `regrow` seconds, and a wild pet panics -- runs "
           .. "from them for a few seconds, as it does from a blow. Returns 1, or 0 for a "
           .. "kind nobody registered.",
    },
    {
        name = "mob_lays",
        host = "mob_lays",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "item", type = "string", doc = "What it lays, by name." },
            { name = "min_s", type = "float", doc = "Seconds between two, at least." },
            { name = "max_s", type = "float", doc = "And at most." },
        },
        doc = "What a creature lays: one on the ground where it stands every min_s to max_s "
           .. "seconds, and one more among its drops when it dies. Returns 1, or 0 for a "
           .. "kind nobody registered.",
    },
    {
        name = "mob_drop",
        host = "mob_drop",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "item", type = "string", doc = "What else it leaves, by name." },
            { name = "max", type = "int", doc = "0 to this many of it, 64 at most." },
        },
        doc = "One more thing a creature leaves when it dies, beside register_mob's drop: 0 to "
           .. "max of it -- a cow's leather. A young one leaves nothing. Returns 1, or 0 for a "
           .. "kind nobody registered.",
    },
    {
        name = "mob_sight",
        host = "mob_sight",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "nodes", type = "float", doc = "How far, 1 to 128. 16 when never said." },
        },
        doc = "How far off a creature of that kind notices a player and goes for them. An "
           .. "arena's demons that hunt the whole floor say 64. Returns 1, or 0 for a kind "
           .. "nobody registered.",
    },
    {
        name = "node_selection_box",
        host = "node_selection_box",
        ret  = "int",
        args = {
            { name = "id", type = "int", doc = "A block from register_node." },
            { name = "x0", type = "pos", doc = "The box in the cell's own coordinates, 0 to 1 (a bit more to stick out)." },
            { name = "y0", type = "pos", doc = "" },
            { name = "z0", type = "pos", doc = "" },
            { name = "x1", type = "pos", doc = "" },
            { name = "y1", type = "pos", doc = "" },
            { name = "z1", type = "pos", doc = "" },
        },
        doc = "Adds a box to what the crosshair finds on this block and outlines, apart from the "
           .. "boxes bodies collide with (core.node_box): a thin lever easy to point at, a "
           .. "flower to hit anywhere in its cell. It turns with the block. Call it before the "
           .. "world starts. Returns how many it has now, or 0 for a block that does not exist.",
    },
    {
        name = "mob_say_every",
        host = "mob_say_every",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "factor", type = "float", doc = "1 as usual (one sound every 6 to 20 seconds), 5 five times as seldom. 0.1 to 100." },
        },
        doc = "How seldom a kind makes a sound of its own, for creatures that live in crowds. "
           .. "Blows and deaths are heard as ever. Returns 1, or 0 for a kind nobody registered.",
    },
    {
        name = "mob_climbs",
        host = "mob_climbs",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "nodes", type = "float", doc = "The highest wall it goes up, 0 to 32. 0 when never said: it climbs none." },
        },
        doc = "Lets a creature of that kind go up a sheer wall after whoever it is hunting, when "
           .. "they stand higher and it has no way round or they are close. It plays its \"climb\" "
           .. "clip, and lets go at that height or under a ceiling. Returns 1, or 0 for a kind "
           .. "nobody registered.",
    },
    {
        name = "mob_share",
        host = "mob_share",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "share", type = "float", doc = "Of those that come out in the dark, 0 to 1. 0 when never said: an even chance with the others." },
        },
        doc = "How many of the creatures that come out in the dark are of that kind: 0.1 is about "
           .. "one in ten, however many other kinds there are. Returns 1, or 0 for a kind nobody "
           .. "registered.",
    },
    {
        name = "mob_lunge",
        host = "mob_lunge",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "nodes", type = "float", doc = "From how far it dives, 3 to 16. 0 when never said: it does not." },
        },
        doc = "Lets a melee creature of that kind dive at whoever it hunts: from the ground, with "
           .. "them in sight, every few seconds, flying flat at them and striking half as hard "
           .. "again if it reaches them. A model with a \"lunge\" clip plays it in the air. Returns "
           .. "1, or 0 for a kind nobody registered.",
    },
    {
        name = "mob_close",
        host = "mob_close",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "damage", type = "int", doc = "How hard the blow is; 0 for none." },
            { name = "reach", type = "float", doc = "From how near, 1 to 4 nodes." },
        },
        doc = "Gives a creature that shoots a blow as well, for whoever comes within reach: it "
           .. "strikes them instead of backing off to shoot, and its model plays \"attack\" "
           .. "(\"shoot\" while it draws). Returns 1, or 0 for a kind nobody registered.",
    },
    {
        name = "mob_homing",
        host = "mob_homing",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "turn", type = "float", doc = "How fast its shots turn, radians a second, 0 to 6; 0 straight on." },
            { name = "speed", type = "float", default = 0, doc = "How fast they fly, 4 to 40 m/s; 0 the usual (12 for a fireball, 22 for an arrow)." },
        },
        doc = "Makes the shots of a creature that shoots seek the player they were loosed at: "
           .. "turned towards them every moment of the flight, at the same speed, so a step aside "
           .. "is not enough and a wall between is. With turn 2 and speed 16 (yafps's harrower) a "
           .. "player running across their way at a robot's full speed is struck about one time in "
           .. "four; standing, every time. "
           .. "Returns 1, or 0 for a kind nobody registered.",
    },
    {
        name = "shoot",
        host = "shoot",
        rets = { "float", "bool" },
        args = {
            { name = "x", type = "pos" }, { name = "y", type = "pos" }, { name = "z", type = "pos" },
            { name = "dx", type = "float" }, { name = "dy", type = "float" },
            { name = "dz", type = "float", doc = "The direction; it need not be of length 1." },
            { name = "max", type = "float", doc = "How far, at most 256." },
            { name = "damage", type = "int", doc = "Points it takes off, 1 to 1000." },
        },
        doc = "A bullet: the first body that can be hurt -- a creature, or a mod's entity with "
           .. "core.ecs.health -- that a ray from x, y, z meets before a solid block and within "
           .. "`max` loses `damage`, and a creature is knocked back from where it came. Returns "
           .. "how far along the ray it was struck and whether that killed it, or NOTHING when "
           .. "it struck no body. Never a player. On a server.",
    },
    {
        name = "replace_nodes",
        host = "replace_nodes",
        ret  = "int",
        args = {
            { name = "x1", type = "int" }, { name = "y1", type = "int" }, { name = "z1", type = "int" },
            { name = "x2", type = "int" }, { name = "y2", type = "int" }, { name = "z2", type = "int" },
            { name = "from", type = "int", doc = "The block to replace, by id." },
            { name = "to", type = "int", doc = "What it becomes, by id." },
            { name = "round", type = "bool", default = false,
              doc = "Only inside the ellipsoid the box holds: a blob of granite, a pocket of gravel." },
        },
        doc = "Every cell of `from` in the box (corners included) becomes `to`, as core.set_block "
           .. "would make it -- in a mapgen stage only in the column being made -- and the count "
           .. "comes back. One call where a stage would make one per cell: a host call costs "
           .. "microseconds, and a pocket is hundreds of cells.",
    },
    {
        name = "fall",
        host = "fall",
        ret  = "flag",
        args = { { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" } },
        doc = "The block in that cell lets go and falls, as the classic block game's sand does: the cell is air at "
           .. "once, and the block drops through air, water and anything else a body walks "
           .. "through, drawn whole on the way, until something solid stops it. It is put back "
           .. "there, turned as it was, or left as its item when that cell is taken; then "
           .. "core:landed says where and how many nodes it fell. Returns 1, or 0 for air, the "
           .. "floor of the world, or a cell not taking writes. On a server.",
    },
    {
        name = "repair_held",
        host = "repair_held",
        ret  = "int",
        args = { { name = "player", type = "int" }, { name = "points", type = "int" } },
        doc = "Gives back up to `points` of the durability the item in a player's hand has spent: "
           .. "an anvil's work. Returns how much it had spent before, 0 for an item that is new or "
           .. "never wears, or -1 for somebody who is not in this world.",
    },
    {
        name = "shoot_arrow",
        host = "shoot_arrow",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "speed", type = "float", doc = "m/s as it leaves the string, at most 100. The classic block game's full draw is 60." },
            { name = "damage", type = "int", doc = "Points it takes off what it strikes, 1 to 1000." },
            { name = "model", type = "int", default = 0, doc = "What it looks like in flight; 0 a box." },
            { name = "item", type = "string", default = "",
              doc = "What it is picked up as once it has landed; \"\" nothing." },
        },
        doc = "Looses an arrow from a player's eye the way they are looking, as the classic block game's: it "
           .. "falls and slows, strikes the first creature or other player in its way -- never "
           .. "whoever loosed it -- and stays a minute where it lands, for anybody who walks up "
           .. "to it to pick up as `item`. The item in their hand spends one of its durability, "
           .. "as a bow does. Returns 1, or 0 for somebody who is not in this world. Taking the "
           .. "arrow out of the bag is the mod's (core.take_item).",
    },
    {
        name = "blast",
        host = "blast",
        ret  = "int",
        args = {
            { name = "x", type = "pos" }, { name = "y", type = "pos" }, { name = "z", type = "pos" },
            { name = "r", type = "float", doc = "How far it reaches, at most 32." },
            { name = "damage", type = "int", doc = "Points at the centre; half of it at the edge." },
        },
        doc = "A burst: every creature and every mod entity with health whose middle is within r "
           .. "loses `damage`, less further off, and a creature is thrown away from it. Walls "
           .. "do not shelter it. Returns how many it killed. Never a player. On a server.",
    },
    {
        name = "push_mobs",
        host = "push_mobs",
        ret  = "int",
        args = {
            { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" },
            { name = "dx", type = "int" }, { name = "dy", type = "int" }, { name = "dz", type = "int" },
        },
        doc = "Moves every creature whose feet are in that cell by (dx, dy, dz): a piston's push. "
           .. "Returns how many moved.",
    },
    {
        name = "monsters_near",
        host = "monsters_near",
        ret  = "int",
        args = {
            { name = "x", type = "pos" }, { name = "y", type = "pos" }, { name = "z", type = "pos" },
            { name = "r", type = "float", doc = "How far, in nodes." },
        },
        doc = "How many creatures that fight -- any kind registered with a fight other than "
           .. "\"pet\" -- have their feet within r of x, y, z. A bed asks it before letting "
           .. "anybody sleep.",
    },
    {
        name = "mobs_near",
        host = "mobs_near",
        ret  = "pos[]",
        ret_max = 96,   -- 32 creatures, three numbers each
        args = {
            { name = "x", type = "pos" }, { name = "y", type = "pos" }, { name = "z", type = "pos" },
            { name = "r", type = "float", doc = "How far, in nodes." },
        },
        doc = "Where the creatures that fight (as core.monsters_near counts them) have their "
           .. "feet within r of x, y, z, the nearest first, as a FLAT list x, y, z, x, y, z ...; "
           .. "at most 32. What a click on a creature, or a spell that leaps from one to the "
           .. "next, aims with.",
    },
    {
        name = "mob_ids",
        host = "mob_ids",
        ret  = "int[]",
        args = {
            { name = "x", type = "pos" }, { name = "y", type = "pos" }, { name = "z", type = "pos" },
            { name = "r", type = "float", doc = "How far, in nodes." },
            { name = "all", type = "bool", default = false,
              doc = "true: every creature, the animals and workers too (core.mob_kind tells them apart)." },
        },
        doc = "The creatures core.mobs_near finds, by id, nearest first; at most 32. An id "
           .. "stays the same creature while it lives, so a mod can follow the one it chose "
           .. "with core.mob_pos.",
    },
    {
        name = "mob_pos",
        host = "mob_pos",
        rets = { "pos", "pos", "pos" },
        args = {
            { name = "id", type = "int", doc = "From core.mob_ids." },
        },
        doc = "Where that creature's feet are, or NOTHING once it is dead or gone. On a player's machine "
           .. "connected to a server, where that machine draws it: what a label over it follows.",
    },
    {
        name = "mob_hand",
        host = "mob_hand",
        rets = { "pos", "pos", "pos" },
        args = {
            { name = "id", type = "int", doc = "From core.mob_ids, or sent by the world's own server half." },
        },
        doc = "On a player's machine: where that creature's right fist is, whatever clip it is playing, as it was "
           .. "last drawn there -- what a rope or a chain drawn by a mod hangs from. NOTHING for one not drawn in "
           .. "the last tenth of a second (out of view, or gone), for a model with no hand_R, and on a server.",
    },
    {
        name = "body_spot",
        host = "body_spot",
        rets = { "pos", "pos", "pos", "float", "float", "float" },
        args = {
            { name = "id", type = "int", doc = "0, this machine's own body; or a creature's id, from core.mob_ids." },
            { name = "right", type = "float", default = 0.0, doc = "Where on its model, in metres from the middle of its foot: to its right," },
            { name = "up", type = "float", default = 0.0, doc = "up," },
            { name = "ahead", type = "float", default = 0.0, doc = "and ahead." },
            { name = "yaw", type = "float", default = 0.0, doc = "How what stands there is turned from it, radians, as core.render.model turns a model: to the left," },
            { name = "pitch", type = "float", default = 0.0, doc = "its nose up," },
            { name = "roll", type = "float", default = 0.0, doc = "and tipped to the left." },
        },
        doc = "On a player's machine, inside a render pass: that place of a body as it is drawn in this very picture, "
           .. "tipped and leaning with it (x, y, z), and the yaw, pitch and roll to give core.render.model for what "
           .. "is fixed to it there. A gun on a buggy's roof or a passenger on its back are drawn so, and never slide "
           .. "off it, whatever it drives over. NOTHING for a body not in the picture (one's own, seen from its eyes), "
           .. "and on a server.",
    },
    {
        name = "mob_goto",
        host = "mob_goto",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "x", type = "int" }, { name = "y", type = "int", doc = "The cell its feet go in." },
            { name = "z", type = "int" },
        },
        doc = "Sends a worker (register_mob with fight \"worker\") to that cell, along a way "
           .. "core.find_path finds, opening doors if its kind does; it stops in the middle of "
           .. "it. Where there is no way it walks as near as it can and keeps trying: "
           .. "core.mob_going says when it is there. Returns 1, or 0 for one that is gone or "
           .. "not a worker.",
    },
    {
        name = "mob_going",
        host = "mob_going",
        ret  = "flag",
        args = { { name = "id", type = "int" } },
        doc = "1 while a worker is still on its way to where core.mob_goto sent it; 0 once "
           .. "it is there, and for one that is gone.",
    },
    {
        name = "mob_act",
        host = "mob_act",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "clip", type = "string", doc = "A clip of its model, by name; \"\" walks and stands as usual." },
            { name = "item", type = "string", default = "", doc = "What it holds, by name; \"\" nothing." },
        },
        doc = "What a worker is seen doing: its model plays that clip, looping, in place of "
           .. "idle and walk until it is told \"\", and the item is drawn in its hand as a "
           .. "player's is. Every client near it sees it (protocol 81). Returns 1, or 0 for "
           .. "one that is gone or not a worker.",
    },
    {
        name = "mob_ride",
        host = "mob_ride",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "thing", type = "pos", doc = "A mod's thing (core.ecs.spawn): a machine, or a part mounted on one. 0 lets the worker go." },
            { name = "x", type = "pos", default = 0, doc = "To the thing's right." },
            { name = "y", type = "pos", default = 0, doc = "Up, where its feet go." },
            { name = "z", type = "pos", default = 0, doc = "Ahead of the thing." },
        },
        doc = "Carries a worker on a thing, at that place in the thing's frame, put there by the "
           .. "engine every tick right after the machines move (core.craft): a soldier seated in a "
           .. "jeep goes with it in the same tick, where a core.mob_place from the mod comes a tick "
           .. "behind. Its own walking is undone each tick; it still turns (core.mob_face) and acts "
           .. "(core.mob_act). Ends when the thing or the worker is gone. Returns 1, or 0 for no such "
           .. "thing.",
    },
    {
        name = "mob_place",
        host = "mob_place",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "x", type = "pos" }, { name = "y", type = "pos", doc = "Where its feet go." },
            { name = "z", type = "pos" },
        },
        doc = "Puts a worker there at once, stopped and off any errand: what climbs a shaft "
           .. "a step at a time, or brings one back from where its mod lost it. Nothing is "
           .. "checked: the cell is the mod's to have made room in. Returns 1, or 0 for one "
           .. "that is gone or not a worker.",
    },
    {
        name = "mob_velocity",
        host = "mob_velocity",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "vx", type = "float" }, { name = "vy", type = "float", doc = "m/s, up positive." },
            { name = "vz", type = "float" },
        },
        doc = "Sets a worker going at that speed: a thrown thing, flying on and falling as a "
           .. "knock does, and spent on the ground. Off any errand. Through one of the world's own "
           .. "openings it comes out of the other with its speed turned. Returns 1, or 0 for one "
           .. "that is gone or not a worker.",
    },
    {
        name = "mob_tumble",
        host = "mob_tumble",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "on", type = "bool", default = true, doc = "false stands it upright again, a creature as before." },
            { name = "mass", type = "float", default = 25, doc = "Its weight in kg: how hard a shove moves it." },
        },
        doc = "Makes a worker a rigid box the size of its kind's body, which the server moves with "
           .. "Jolt (protocol 114): it falls, slides, tips over an edge, rolls and bounces, and lies "
           .. "the way it lands -- a storage cube. All of a world's meet each other and stack. Thrown "
           .. "or knocked (core.mob_velocity, a blow), the push is given over its middle, so it turns "
           .. "over as it goes. Players stand on it and are kept out of it as out of a machine's "
           .. "hull, and one going at a player knocks them and bounces off. core.mob_place and a "
           .. "portal put it as they put "
           .. "any creature, a portal turning it and its spin with it. Its feet (core.mob_pos) are "
           .. "its middle less half its height, and every client draws it turned as it lies. "
           .. "Returns 1, or 0 for one that is gone or not a worker, or on a client.",
    },
    {
        name = "mob_unseen",
        host = "mob_unseen",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "player", type = "int", doc = "The player whose client is not sent it; 0 sends it to everybody again." },
        },
        doc = "Leaves a worker out of one player's world: everybody else sees it, that player's "
           .. "client is told it is held and draws nothing for it (protocol 91) -- a thing they "
           .. "carry, which the world's code on their machine draws where their eye is, so it "
           .. "does not trail behind their view; held and not gone, so no death plays where it "
           .. "was picked up. Nor does it stand in that player's way: a tumbling one "
           .. "(core.mob_tumble) held up close is no wall to them and never knocks them, "
           .. "however fast the mod moves it. "
           .. "Returns 1, or 0 for one that is gone or not a worker.",
    },
    {
        name = "peaceful",
        host = "peaceful",
        ret  = "bool",
        args = {},
        doc = "Whether this world is peaceful (core.difficulty \"peaceful\": --peaceful, /difficulty, "
           .. "the title screen's world settings): no creature that fights (register_mob fight \"melee\" or \"archer\") comes "
           .. "out of the dark or is put in the world -- core.spawn_mob gives 0 for one. What a mod "
           .. "that makes fights of its own asks first, and what it asks to give what only those "
           .. "creatures leave some other way. False off a server.",
    },
    {
        name = "set_peaceful",
        host = "set_peaceful",
        ret  = "int",
        args = { { name = "on", type = "bool", default = true } },
        doc = "core.set_difficulty(\"peaceful\"), or \"normal\" for false. Returns how many "
           .. "creatures went.",
    },
    {
        name = "difficulty",
        host = "difficulty",
        ret  = "string",
        args = {},
        doc = "How hard this world is: \"peaceful\", \"easy\", \"normal\" or \"hard\" (--difficulty, "
           .. "/difficulty, the title screen's world settings). Peaceful is core.peaceful; easy halves a "
           .. "creature's blow on a player and how many come out near each (3), hard adds half to both "
           .. "(9; normal 6). What a mod scales its own by -- hunger, a siege. Empty off a server.",
    },
    {
        name = "set_difficulty",
        host = "set_difficulty",
        ret  = "int",
        args = { { name = "name", type = "string", doc = "peaceful, easy, normal or hard." } },
        doc = "Makes this world that hard, at once and across restarts (the world file's "
           .. "<file>.difficulty, which the title screen reads). Peaceful, every creature that fights "
           .. "goes, playing no death and leaving nothing. Returns how many went, or -1 for a name "
           .. "that is no difficulty.",
    },
    {
        name = "rule",
        host = "rule",
        ret  = "string",
        args = { { name = "name", type = "string" } },
        doc = "One of this world's rules, as core.set_rule left it, or an empty string for one "
           .. "never set: what each mod then takes as its default. Every mod of the world reads the "
           .. "same rules (mods/rules lists the game's: keep_bag, day_cycle, weather_cycle, hunger). "
           .. "Empty off a server.",
    },
    {
        name = "set_rule",
        host = "set_rule",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "1 to 32 of a-z, 0-9 and _." },
            { name = "value", type = "string", doc = "At most 64 characters, one line; empty forgets it." },
        },
        doc = "Sets one of this world's rules, at once and across restarts (the world file's "
           .. "<file>.rules, `name = value` a line, which the title screen reads too). The engine "
           .. "gives a rule no meaning: the mod that reads it does. Returns 1, or 0 for a bad name "
           .. "or value.",
    },
    {
        name = "day_cycle",
        host = "day_cycle",
        ret  = "bool",
        args = {},
        doc = "Whether the world's clock goes: false once core.set_day_cycle(false) stopped it. "
           .. "True off a server.",
    },
    {
        name = "set_day_cycle",
        host = "set_day_cycle",
        ret  = "flag",
        args = { { name = "on", type = "bool", default = true } },
        doc = "Stops the clock where it is, or starts it again at the world's day length "
           .. "(--day-length): every client sees the sky stand still, as it mirrors the server's "
           .. "hour. Not kept by the engine across restarts: a mod that wants it so sets it at "
           .. "its first core:tick (before, there is no clock yet). Returns 1, 0 off a server.",
    },
    {
        name = "mob_leave",
        host = "mob_leave",
        ret  = "int",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "x", type = "pos" }, { name = "y", type = "pos" }, { name = "z", type = "pos" },
        },
        doc = "Puts down at x, y, z what one creature of that kind leaves when it dies -- its drop "
           .. "and a roll of its core.mob_drop -- with no creature: how a peaceful world still gives "
           .. "what only creatures that fight leave (a dungeon's quiet spawner). Returns how many "
           .. "items, 0 for a kind nobody registered.",
    },
    {
        name = "mob_remove",
        host = "mob_remove",
        ret  = "flag",
        args = { { name = "id", type = "int" } },
        doc = "Takes a creature out of the world at once, leaving nothing and playing no death: "
           .. "its mod taking it back, a mount taken up. Returns 1, or 0 for one that is gone or "
           .. "no creature.",
    },
    {
        name = "player_crouching",
        host = "player_crouching",
        ret  = "bool",
        args = { { name = "player", type = "int" } },
        doc = "Whether that player's body is crouched (Ctrl held on foot), as their client last "
           .. "said: how a rider gets off a mount. False for somebody not here.",
    },
    {
        name = "body_player",
        host = "body_player",
        ret  = "int",
        args = { { name = "id", type = "int", doc = "A body's id, as core:hit's target." } },
        doc = "The player whose body that is, or 0 for a creature, a thing or nothing: who "
           .. "was struck, when core:hit's target is a player. On a server.",
    },
    {
        name = "player_body",
        host = "player_body",
        ret  = "int",
        args = { { name = "player", type = "int", doc = "A player here, from core.players." } },
        doc = "That player's body, by the number everybody else's machine knows it by, or 0 for "
           .. "somebody who is not here: sent to the others, core.body_spot and core.mob_pos find "
           .. "it there (their own body is 0 there, whatever this says). A rope or a gun of another "
           .. "player's is drawn from it. On a server.",
    },
    {
        name = "mob_kind",
        host = "mob_kind",
        ret  = "string",
        args = { { name = "id", type = "int" } },
        doc = "What kind a creature is, by the name it was registered under (register_mob), "
           .. "or an empty string for one that is gone or no creature. What a mod answering "
           .. "core:used_mob reads to know a cow from a sheep.",
    },
    {
        name = "mob_love",
        host = "mob_love",
        ret  = "flag",
        args = { { name = "id", type = "int" } },
        doc = "Puts a creature in love as if a player had fed it its food (core.mob_breed): "
           .. "only a grown one, not in love already and not within five minutes of its last "
           .. "young. A trough, a robot tending a pen. Returns 1 if it is in love now.",
    },
    {
        name = "mob_keep",
        host = "mob_keep",
        ret  = "flag",
        args = { { name = "id", type = "int" }, { name = "on", type = "bool", default = true } },
        doc = "Keeps a wild animal (a \"pet\" kind nobody owns): it is not sent away when no "
           .. "player is near, and it is saved with the world as a tamed pet is -- a stable's. "
           .. "Its young are kept too. false lets it go wild again. Returns 1, or 0 for one "
           .. "that is not a wild pet.",
    },
    {
        name = "mob_shear_now",
        host = "mob_shear_now",
        ret  = "int",
        args = { { name = "id", type = "int" },
                 { name = "drop", type = "bool", default = true,
                   doc = "false: nothing on the ground, the caller gives the fleece (a robot's bag)." } },
        doc = "Shears a creature as its shears would (core.mob_shear): its fleece on the "
           .. "ground at its feet, its shorn model until it grows back. Returns how many of "
           .. "its fleece that was, or 0 for one that is not shorn or is shorn already.",
    },
    {
        name = "mob_become",
        host = "mob_become",
        ret  = "flag",
        args = { { name = "id", type = "int" }, { name = "kind", type = "string", doc = "A kind from register_mob." } },
        doc = "Turns a creature into another kind where it stands, keeping its health, its "
           .. "age, how long until its fleece is back and whether a stable keeps it: a sheep "
           .. "dyed. What it leaves, how it is shorn and bred and what it wears become the new "
           .. "kind's. Only between kinds that fight alike. Returns 1, or 0 when refused.",
    },
    {
        name = "mob_voice",
        host = "mob_voice",
        ret  = "flag",
        args = { { name = "name", type = "string", doc = "A kind from register_mob." },
                 { name = "voice", type = "string", doc = "Another kind, whose sound files it uses." } },
        doc = "Whose sounds a kind makes: \"herding:sheep_red\" with the voice "
           .. "\"animals:sheep\" plays mods/animals/sheep_say.ogg and the rest. Returns 1, or 0 "
           .. "for a kind nobody registered.",
    },
    {
        name = "item_returns",
        host = "item_returns",
        ret  = "flag",
        args = { { name = "item", type = "string" }, { name = "back", type = "string" } },
        doc = "What is left of `item` when a recipe spends it: `back`, in the square it was in, "
           .. "when it was the last of it there. A bucket of milk in a cake leaves the bucket. "
           .. "Returns 1.",
    },
    {
        name = "item_counts_as",
        host = "item_counts_as",
        ret  = "flag",
        args = { { name = "item", type = "string" }, { name = "kind", type = "string", doc = "\"tool\", \"weapon\", or \"\" to leave it to its numbers." } },
        doc = "Says what sort of thing an item is when its numbers cannot: a bow, a gun or a glove whose "
           .. "use is a mod's own code neither digs nor strikes, and core.item_kind would call it \"item\". "
           .. "Call it after core.register_item, on the server. Whoever asks for a tool or a weapon goes by it: the creative "
           .. "tabs, and the graveyard of the last battle, where only those two fight. Returns 1, or 0 "
           .. "for an item nobody registered or another word.",
    },
    {
        name = "mob_health",
        host = "mob_health",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "From core.spawn_mob or core.mob_ids." },
            { name = "hp", type = "int", doc = "1 to 60000: what it has now, and its whole." },
        },
        doc = "Sets one living creature's health and its whole to hp: one of a kind made sturdier "
           .. "than core.register_mob made it, as a harder level's guardian. Returns 1, or 0 for "
           .. "one that is gone or dead. On a server.",
    },
    {
        name = "mob_life",
        host = "mob_life",
        rets = { "int", "int" },
        args = {
            { name = "id", type = "int", doc = "From core.spawn_mob or core.mob_ids." },
        },
        doc = "What one living creature has left and its whole: a boss's health bar (the "
           .. "Inferno's guardian). Returns NOTHING for one that is gone or dead, or on a client.",
    },
    {
        name = "mob_undying",
        host = "mob_undying",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "From core.spawn_mob or core.mob_ids." },
            { name = "on", type = "bool", default = true, doc = "false: it can die again." },
        },
        doc = "A creature that cannot die: no blow, burst or sun takes its last point, so its "
           .. "death clip never plays and it leaves nothing. Every blow still counts "
           .. "(core.mob_blows) and still knocks it back; core.mob_remove takes it away. The "
           .. "cursed groom, who leaves a dying copy of himself at each hit. Returns 1, or 0 for "
           .. "one that is gone or dead. On a server.",
    },
    {
        name = "mob_blows",
        host = "mob_blows",
        ret  = "int",
        args = {
            { name = "id", type = "int", doc = "From core.spawn_mob or core.mob_ids." },
        },
        doc = "How many blows that took anything one creature has had since it came to be, "
           .. "whatever dealt them: a player's hand, a gun, core.shoot, core.mob_hurt, a burst, "
           .. "the sun. A mod that keeps the last count and asks each tick hears every hit, "
           .. "which core:hit (a player's hand only) does not. Stops at 65535. -1 for one that "
           .. "is gone; 0 on a client.",
    },
    {
        name = "mob_hurt",
        host = "mob_hurt",
        ret  = "int",
        args = {
            { name = "id", type = "int", doc = "From core.spawn_mob or core.mob_ids." },
            { name = "damage", type = "int", doc = "Points it takes off, 1 to 1000." },
            { name = "from_x", type = "pos", doc = "Where the blow came from, to knock it away." },
            { name = "from_z", type = "pos" },
        },
        doc = "One creature, by id, loses `damage` as core.shoot would take it off and is knocked "
           .. "back: a mod's own bullet that picked its target itself, such as a team's that "
           .. "passes its friends. Returns 2 when that killed it, 1 when struck, 0 for one that is "
           .. "gone or already dead. On a server.",
    },
    {
        name = "mob_face",
        host = "mob_face",
        ret  = "flag",
        args = {
            { name = "id", type = "int" },
            { name = "x", type = "pos" }, { name = "z", type = "pos" },
        },
        doc = "Turns a worker to look at x, z: the water it fishes, the furnace it cooks at.",
    },
    {
        name = "mob_hunt",
        host = "mob_hunt",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "player", type = "int", doc = "Who it goes for; 0 calls it off." },
        },
        doc = "Sends a worker after a player, fighting as its kind was registered: it walks up "
           .. "and strikes with its damage, reach and every -- or, for a kind given a shot_model, "
           .. "keeps its distance and shoots. It forgets any errand (core.mob_goto) while it hunts, "
           .. "and stands where it is once called off or once that player is not in this world. "
           .. "A village's guards. Returns 1, or 0 for one that is gone or not a worker.",
    },
    {
        name = "mob_blow_every",
        host = "mob_blow_every",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A creature, from core.spawn_mob or core.mob_ids." },
            { name = "factor", type = "float", doc = "Of its kind's time between blows, 0.25 to 4: 2 strikes half as often." },
        },
        doc = "How often this one creature strikes or shoots, against the rest of its kind: the "
           .. "weak of a world's first places. For as long as it lives. Returns 1, or 0 for one "
           .. "that is gone. On a server.",
    },
    {
        name = "mob_pose",
        host = "mob_pose",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A creature, from core.spawn_mob or core.mob_ids." },
            { name = "clip", type = "string", doc = "A clip of its model, by name." },
            { name = "seconds", type = "float", doc = "How long, up to 30." },
        },
        doc = "A move of the mod's own for one creature: for that long it stands where it is, "
           .. "facing whoever it was after, neither strikes nor shoots, and every client sees its "
           .. "model play the clip. What the move does is the mod's: yafps's Guardian opens the "
           .. "rack on its back and the mod looses the missiles. Returns 1, or 0 for one that is "
           .. "gone. On a server.",
    },
    {
        name = "slow_mobs",
        host = "slow_mobs",
        ret  = "int",
        args = {
            { name = "x", type = "pos" }, { name = "y", type = "pos" }, { name = "z", type = "pos" },
            { name = "r", type = "float", doc = "How far, in nodes." },
            { name = "factor", type = "float", doc = "Of their pace, 0.05 to 1: 0.4 is less than half." },
            { name = "seconds", type = "float", doc = "For how long, at most 60." },
        },
        doc = "The creatures that fight within r walk and strike at `factor` of their pace for "
           .. "a while: a frost spell. Returns how many.",
    },
    {
        name = "mob_breed",
        host = "mob_breed",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob, fight \"pet\"." },
            { name = "item", type = "string", doc = "What it is fed to breed, by name. One is spent." },
            { name = "baby_model", type = "int", default = 0,
              doc = "What a young one wears; 0 its kind's own. Its body is half the size either way." },
            { name = "grow", type = "float", default = 1200,
              doc = "Seconds until a young one is grown up." },
            { name = "hearts_model", type = "int", default = 0,
              doc = "Drawn over its head, turning, while it is in love; 0 nothing." },
        },
        doc = "What breeds a wild pet. A player who right clicks a grown one holding this item "
           .. "spends one and it is in love for 30 s: it goes to another of its kind in love "
           .. "within 8 nodes, and where they meet a young one comes out. Neither is in love "
           .. "again for 300 s. A young one is half the size, keeps near the one that came to "
           .. "it first, leaves nothing when it dies, is "
           .. "not shorn and lays nothing until it grows up. Returns 1, or 0 for a kind nobody "
           .. "registered.",
    },
    {
        name = "spawn_mob",
        host = "spawn_mob",
        ret  = "int",
        args = {
            { name = "name", type = "string", doc = "A kind from register_mob." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos", doc = "Where the feet go." },
            { name = "z", type = "pos" },
        },
        doc = "One creature of that kind, standing there. Returns its id -- the same number "
           .. "core.mob_ids and core.mob_pos use, and core:used_mob's target -- or 0 for a "
           .. "kind nobody registered or a world that is not running yet.",
    },
    {
        name = "ui_define",
        host = "ui_define",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "Namespaced, like a block: 'mymod:menu'." },
            { name = "w", type = "float", doc = "Width in cells. A cell is a hotbar slot; a panel is at most 30 across." },
            { name = "h", type = "float", doc = "Height in cells. A panel too big for the screen is drawn with smaller cells until it fits." },
        },
        doc = "Declares a panel, empty. Declaring the same name again starts it empty again, which is what a reload wants. Returns 1, or 0 with the reason in the log. A panel belongs to the mod that declared it and no other mod may touch it.",
    },
    {
        name = "ui_label",
        host = "ui_label",
        ret  = "flag",
        args = {
            { name = "panel", type = "string" },
            { name = "x", type = "pos", doc = "Cells from the panel's left edge." },
            { name = "y", type = "pos", doc = "Cells from its top edge." },
            { name = "text", type = "string" },
        },
        doc = "Puts text on a panel. A label is not clickable: a caption that answered clicks would send this mod events for something it never made clickable.",
    },
    {
        name = "ui_item",
        host = "ui_item",
        ret  = "flag",
        args = {
            { name = "panel", type = "string" },
            { name = "id", type = "string", doc = "What core:ui_click carries back. Empty: a picture only, "
                                                  .. "not clicked and with no tooltip -- a mark drawn over "
                                                  .. "another item, which keeps the pointer." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "w", type = "float" },
            { name = "h", type = "float" },
            { name = "item", type = "string", doc = "The item whose picture it shows, by name." },
        },
        doc = "Puts an item's picture on a panel, in a square like a slot of the bag, with its "
           .. "name as a tooltip under the pointer. Clicking it emits core:ui_click with this id, "
           .. "as a button does.",
    },
    {
        name = "ui_model",
        host = "ui_model",
        ret  = "flag",
        args = {
            { name = "panel", type = "string" },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "w", type = "float" },
            { name = "h", type = "float" },
            { name = "model", type = "int", doc = "A model from register_model (core.model_id)." },
            { name = "tint", type = "int", default = 0,
              doc = "Its tint_1..3 colours and its pieces', five bits each, as core.player_wear's." },
            { name = "pieces", type = "string", default = "",
              doc = "Model ids, space apart, drawn on its bones as worn pieces; one named for it "
                 .. "(\"<model>_<part>_<variant>\") takes the place of its bones of that part." },
        },
        doc = "Puts a model on a panel, turning slowly in a box of its own, lit and dressed as "
           .. "everybody would see it: a preview of what a panel changes (track_game's garage). "
           .. "Not clickable.",
    },
    {
        name = "ui_button",
        host = "ui_button",
        ret  = "flag",
        args = {
            { name = "panel", type = "string" },
            { name = "id", type = "string", doc = "What core:ui_click carries back. A button without one is refused." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "w", type = "float" },
            { name = "h", type = "float" },
            { name = "text", type = "string" },
        },
        doc = "Puts a button on a panel. Clicking it emits core:ui_click with the panel's name and this id.",
    },
    {
        name = "ui_field",
        host = "ui_field",
        ret  = "flag",
        args = {
            { name = "panel", type = "string" },
            { name = "id", type = "string", doc = "What core:ui_click carries back. A field without one is refused." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "w", type = "float" },
            { name = "h", type = "float" },
            { name = "text", type = "string", doc = "What it holds before anybody types. At most 128 bytes." },
        },
        doc = "Puts a line of text the player may edit on a panel. A click puts the keyboard in it -- the game's keys stop answering until Enter, Esc or a click elsewhere -- and Enter emits core:ui_click with this id and what it holds in `text`. Whatever a player sends is theirs: a mod reading it reads untrusted text, up to 128 bytes.",
    },
    {
        name = "ui_box",
        host = "ui_box",
        ret  = "flag",
        args = {
            { name = "panel", type = "string" },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "w", type = "float" },
            { name = "h", type = "float" },
            { name = "r", type = "int", default = 60 },
            { name = "g", type = "int", default = 62 },
            { name = "b", type = "int", default = 70 },
        },
        doc = "A rectangle of colour, for grouping. Not clickable, for the same reason a label is not.",
    },
    {
        name = "ui_show",
        host = "ui_show",
        ret  = "flag",
        args = {
            { name = "name", type = "string" },
            { name = "open", type = "bool", default = true },
            { name = "player", type = "int", default = 0 },
        },
        doc = "Puts a panel on one player's screen, or takes it off. `player` is the id the events carry -- 0 means every player in the world, which is a server notice and not somebody's chest. One panel is drawn at a time PER PLAYER: the one shown to them most recently. Only its own mod may open or close it.",
    },
    {
        name = "container_make",
        host = "container_make",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "slots", type = "int" },
        },
        doc = "The container at that cell exists, made with that many slots if it was not "
           .. "there. Nobody is shown anything. Making a chest and looking into one are two "
           .. "acts and this is the first: a loot chest filled before the world is opened, or "
           .. "a dispenser stocked by the mod that placed it, has no player to show it to. An "
           .. "existing container is never made smaller; asking for more slots than it has "
           .. "grows it, every stack staying in its slot -- how a chest becomes half of a "
           .. "double chest.",
    },
    {
        name = "container_add",
        host = "container_add",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "item", type = "int" },
            { name = "count", type = "int" },
            { name = "role", type = "string", default = "",
              doc = "Only into squares of that role (core.container_roles): \"store\", \"raw\", "
                 .. "\"fuel\", \"product\". None: any square but a product one." },
        },
        doc = "Puts items into the container at that cell, filling partial stacks of the same "
           .. "item before taking an empty slot. Returns what did NOT fit, so a full chest "
           .. "hands the remainder back rather than swallowing it -- and a cell with no "
           .. "container hands back all of it. Anybody looking into the chest sees the change. "
           .. "What a block makes goes in with role \"product\": nothing else puts things there.",
    },
    {
        name = "container_roles",
        host = "container_roles",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "roles", type = "string",
              doc = "One word a square, in order, split by spaces; squares past the last are \"store\"." },
        },
        doc = "What each square of a container in a cell of this block is for. \"raw\" (materia "
           .. "prima) what it works on, \"fuel\" (materiale di consumo) what it burns doing it, "
           .. "\"product\" (prodotto finito) what it made, \"store\" (magazzino) anything. "
           .. "\"source\" a catalogue's square: a player takes a copy and it keeps its own, and "
           .. "what is put into it is gone; \"trash\" a bin: what is put into it is gone. A "
           .. "carried container (y at or below -1073741824) takes the roles of the block whose "
           .. "id is its z. "
           .. "Machinery goes by it: things are taken out of only store and product squares "
           .. "(core.container_drop, core.container_move's source, a mod's extractor) and put "
           .. "into any but product ones (container_add with no role, container_move's target, "
           .. "collect_drops, a player's shift-click); and nobody puts anything into a product "
           .. "square by hand. A player sees each square tinted by its role. Returns 1, or 0 "
           .. "for an id that is not a block or a word that is not a role.",
    },
    {
        name = "container_accepts",
        host = "container_accepts",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "role", type = "string", doc = "\"store\", \"raw\", \"fuel\" or \"product\"." },
            { name = "items", type = "string",
              doc = "Item names split by spaces; \"\" takes anything again. A name nobody registered is kept and matches nothing." },
        },
        doc = "What the squares of that role in a container of this block take: a furnace's ore "
           .. "row only what smelts, its coal row only what burns. Nothing else goes in -- not by "
           .. "a player's hand, a shift-click, a hopper or core.container_add. What is already "
           .. "there stays. Returns 1, or 0 for an id that is not a block or a role that is not one.",
    },
    {
        name = "container_progress",
        host = "container_progress",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "seconds", type = "float", doc = "How long it takes from now. 0: nothing going on." },
        },
        doc = "Something going on in the container at that cell -- a furnace smelting -- that "
           .. "takes that long from now: whoever has it open sees a bar under its squares fill "
           .. "over those seconds, full at the end. Returns 1, or 0 for a cell with no container.",
    },
    {
        name = "container_scroll",
        host = "container_scroll",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "pos", type = "float", doc = "Where the squares on show start in the whole list, 0..1." },
            { name = "size", type = "float", doc = "How much of the list they are, 0..1. 0: no scrollbar." },
        },
        doc = "A scrollbar beside the container at that cell, for a catalogue longer than its "
           .. "squares (mods/creative): whoever has it open sees where in the list they are. "
           .. "Returns 1, or 0 for a cell with no container.",
    },
    {
        name = "container_search",
        host = "container_search",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "text", type = "string", doc = "What the box holds." },
        },
        doc = "A search box beside the container at that cell (mods/creative). What a player "
           .. "types in it comes back on every key as core:ui_click with panel \"core:chest\", "
           .. "id \"search\" and the text. Gone with the container (core.container_clear). "
           .. "Returns 1, or 0 for a cell with no container.",
    },
    {
        name = "container_tabs",
        host = "container_tabs",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "labels", type = "string", doc = "The tabs' labels split by '|', as they are drawn (translated); empty for none." },
            { name = "active", type = "int", default = 1, doc = "The one lit, from 1." },
        },
        doc = "A column of tabs beside the container at that cell, under its search box "
           .. "(mods/creative). A click on one comes back as core:ui_click with panel "
           .. "\"core:chest\", id \"tab\" and the tab's number from 1 as the text. Returns 1, "
           .. "or 0 for a cell with no container.",
    },
    {
        name = "node_keeps_drops",
        host = "node_keeps_drops",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "The block, by the id register_node returned." },
            { name = "on", type = "bool", default = true },
        },
        doc = "A stack lying on this block does not grow older, and is not gone after five "
           .. "minutes as one on the ground is -- a sorter, where things wait their turn. One on "
           .. "a belt (core.node_conveyor) never grows older anyway. Returns 1, or 0 for an id "
           .. "that is not a block.",
    },
    {
        name = "container_show",
        host = "container_show",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "slots", type = "int" },
            { name = "player", type = "int" },
        },
        doc = "Opens the container at that cell on one player's screen, making it if there is "
           .. "not one. An existing container is never made smaller, and grows when asked for "
           .. "more (see container_make). The chest is at "
           .. "the CELL and not in the player: two people can have it open at once and both "
           .. "reach into it. `player` is the id the events carry, and 0 is nobody -- there is "
           .. "no chest for the world.\n\n"
           .. "A cell at y -1073741824 or below is not in the world: a container there is "
           .. "CARRIED and never closes for being out of reach -- how mods/backpack keeps one "
           .. "per player.",
    },
    {
        name = "container_close",
        host = "container_close",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
        },
        doc = "Takes whatever container that player has open off their screen. What is in it "
           .. "stays where it is, and anybody else looking at it goes on looking at it.",
    },
    {
        name = "container_count",
        host = "container_count",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "item", type = "int" },
            { name = "role", type = "string", default = "",
              doc = "Only squares of that role (core.container_roles). None: every square." },
        },
        doc = "How many of an item the container at that cell holds, across every slot. Zero "
           .. "for a cell with no container, which is also the answer for a container that "
           .. "holds none.",
    },
    {
        name = "container_fill",
        host = "container_fill",
        ret  = "float",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "How full the container at that cell is, 0 to 1: each slot counts as its stack "
           .. "over the most that item stacks to, as the classic block game's comparator reads a chest. -1 "
           .. "for a cell with no container.",
    },
    {
        name = "container_revision",
        host = "container_revision",
        ret  = "int",
        args = {
            { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" },
        },
        doc = "A number that changes whenever what is in the container at that cell changes, by "
           .. "hand or by a mod; 0 for no container. A comparator watches it.",
    },
    {
        name = "container_move",
        host = "container_move",
        ret  = "int",
        args = {
            { name = "fx", type = "int" }, { name = "fy", type = "int" }, { name = "fz", type = "int" },
            { name = "tx", type = "int" }, { name = "ty", type = "int" }, { name = "tz", type = "int" },
            { name = "count", type = "int", default = 1 },
        },
        doc = "Moves up to `count` of the first stack in one container into another, as it is -- "
           .. "worn or enchanted -- the way a hopper passes things on. Returns how many moved.",
    },
    {
        name = "drop_at",
        host = "drop_at",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "The item id of the first stack lying in that cell, or 0 for none: what a sorter "
           .. "looks at before it decides where a stack goes (core.item_name names it).",
    },
    {
        name = "drop_send",
        host = "drop_send",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "tx", type = "pos", doc = "Where it goes: a point, not a cell." },
            { name = "ty", type = "pos" },
            { name = "tz", type = "pos" },
        },
        doc = "Moves the first stack lying in cell (x, y, z) -- the one core.drop_at names -- to "
           .. "a point, as it is (worn, enchanted), falling from there onto whatever is under it. "
           .. "Returns its item id, or 0 when the cell had none.",
    },
    {
        name = "container_item",
        host = "container_item",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "slot", type = "int", doc = "From 1." },
        },
        doc = "The item id in one slot of the container at that cell, or 0 for an empty slot, "
           .. "no such slot or no container: a filter a player set by putting a thing in a square.",
    },
    {
        name = "container_drop",
        host = "container_drop",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "tx", type = "pos", doc = "Where it goes: a point, not a cell." },
            { name = "ty", type = "pos" },
            { name = "tz", type = "pos" },
            { name = "count", type = "int", default = 1 },
        },
        doc = "Takes up to `count` of the first stack in the container at that cell and lays it "
           .. "on the ground at a point, as it is (worn, enchanted), falling from there -- what "
           .. "loads a belt out of a chest. Nobody may pick it up for a second. Returns how many.",
    },
    {
        name = "collect_drops",
        host = "collect_drops",
        ret  = "int",
        args = {
            { name = "x", type = "int" }, { name = "y", type = "int" }, { name = "z", type = "int" },
            { name = "tx", type = "int" }, { name = "ty", type = "int" }, { name = "tz", type = "int" },
        },
        doc = "Puts the stacks lying in cell (x, y, z) into the container at (tx, ty, tz), as much "
           .. "of each as fits: a hopper taking in what falls on it. Returns how many items went in.",
    },
    {
        name = "container_take",
        host = "container_take",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "item", type = "int" },
            { name = "count", type = "int", default = 1 },
            { name = "role", type = "string", default = "",
              doc = "Only out of squares of that role (core.container_roles). None: any square." },
        },
        doc = "Takes up to that many of an item out of the container at that cell, from the "
           .. "first slot on, and returns how many it took. Zero for a cell with no container. "
           .. "What a block that uses what is put in it -- a furnace eating its fuel -- needs, "
           .. "and what container_clear, which takes everything, is not.",
    },
    {
        name = "container_spill",
        host = "container_spill",
        ret  = "int",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "from", type = "int", default = 0,
              doc = "The first slot that falls. Past 0 the container is also cut to that "
                 .. "many slots -- how half of a double chest goes back to a chest." },
        },
        doc = "Everything in the container at that cell, on the ground where the cell is. "
           .. "Returns how many stacks fell. The container stays and is left EMPTY -- spilling "
           .. "and taking the chest away are two acts, so a mod that is breaking the block "
           .. "spills first and clears after. A stack on the ground is gone in five minutes, "
           .. "like any other drop.",
    },
    {
        name = "drop_item",
        host = "drop_item",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "item", type = "int" },
            { name = "count", type = "int" },
        },
        doc = "One stack, on the ground at the middle of that cell, falling from there. Nobody "
           .. "may pick it up for a second and it is gone in five minutes. Returns 1 if it was "
           .. "dropped. This is what a dispenser is made of, and what a mod uses to put the "
           .. "contents of something it is destroying where a player can get them back.",
    },
    {
        name = "show_item",
        host = "show_item",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "item", type = "int", doc = "0 shows nothing there any more." },
        },
        doc = "Shows an item hanging in the middle of that cell, twice the size of a stack on the "
           .. "ground, bobbing and turning -- what a pedestal holds, put in the cell over it. "
           .. "Nobody picks it up and it never goes; one per cell, so showing another replaces "
           .. "it. Kept while the world runs, not saved: a mod shows it again when it starts. "
           .. "Protocol 112. Returns 1, or 0 for no item by that id.",
    },
    {
        name = "craft_show",
        host = "craft_show",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "player", type = "int" },
        },
        doc = "Makes that player's craft grid a three-by-three, at that cell -- a crafting "
           .. "table. Their own grid is two-by-two and always there, in the corner of their "
           .. "bag; this is what standing at a table changes it to, and walking out of reach "
           .. "changes it back. The grid is EMPTIED both ways: the same nine squares are read "
           .. "as a 2x2 or a 3x3, so anything left in one would come out of the resize "
           .. "somewhere else. What was in it goes back in the bag, and what will not fit "
           .. "falls on the ground.",
    },
    {
        name = "craft_close",
        host = "craft_close",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
        },
        doc = "Back to the two-by-two in that player's own bag, emptying it the same way. What "
           .. "a player does by pressing escape; a mod does it when whatever it was they were "
           .. "standing at stops being a table.",
    },
    {
        name = "damage",
        host = "damage",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "amount", type = "int" },
        },
        doc = "Takes that many points off that player, and kills them if it empties them. "
           .. "Returns what they have LEFT, so a zero is how a mod knows it was the killing "
           .. "blow -- there is no second answer to read. A player who dies comes back at the "
           .. "world's spawn with a full bar and their bag: dying costs the place and not "
           .. "what they were carrying. Nothing happens to somebody who is only watching.",
    },
    {
        name = "heal",
        host = "heal",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "amount", type = "int" },
        },
        doc = "Gives points back, never above the maximum. Returns what they have after. A "
           .. "body left alone heals itself anyway, slowly; this is for whatever a mod thinks "
           .. "should be faster than that.",
    },
    {
        name = "health",
        host = "health",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
        },
        doc = "What that player has left, without changing it. Zero for somebody who is not "
           .. "here and for somebody who is only watching -- both of which are 'no body', not "
           .. "'a dead one'.",
    },
    {
        name = "container_clear",
        host = "container_clear",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "The container at that cell, gone, and what was in it with it. For a block that "
           .. "stopped being a chest. What was inside is NOT dropped: a mod that wants it on "
           .. "the ground takes it out first.",
    },
    {
        name = "recipe_shaped",
        host = "recipe_shaped",
        ret  = "flag",
        args = {
            { name = "makes", type = "string" },
            { name = "count", type = "int" },
            { name = "row1", type = "string" },
            { name = "row2", type = "string", default = "" },
            { name = "row3", type = "string", default = "" },
        },
        doc = "A recipe with a shape. Each row is item names separated by spaces, and `-` is a "
           .. "cell that must be EMPTY -- a hole in the middle of a pattern is part of the "
           .. "shape. The pattern matches ANYWHERE in the grid, so it is written where it is "
           .. "convenient rather than in a corner; its mirror is a different shape. A row left "
           .. "short is padded with holes. Registering the same shape twice is refused, unless "
           .. "it is your own recipe coming back through a reload.",
    },
    {
        name = "recipe_shapeless",
        host = "recipe_shapeless",
        ret  = "flag",
        args = {
            { name = "makes", type = "string" },
            { name = "count", type = "int" },
            { name = "items", type = "string" },
        },
        doc = "A recipe with no shape: those things, that many cells, anywhere in the grid. "
           .. "Names separated by spaces, and naming one twice means two cells of it. The same "
           .. "things in another order are the same recipe and are refused as one.",
    },
    {
        name = "recipe_count",
        host = "recipe_count",
        ret  = "int",
        args = {},
        doc = "How many recipes there are, every mod's: core.recipe_result, recipe_yield and "
           .. "recipe_items read them one by one, from 1. What a machine that crafts for a "
           .. "player needs to know what it could make (mods/pipes' request pipe).",
    },
    {
        name = "recipe_result",
        host = "recipe_result",
        ret  = "string",
        args = { { name = "i", type = "int", doc = "1 to core.recipe_count()." } },
        doc = "The name of what that recipe makes, empty for no such recipe.",
    },
    {
        name = "recipe_yield",
        host = "recipe_yield",
        ret  = "int",
        args = { { name = "i", type = "int", doc = "1 to core.recipe_count()." } },
        doc = "How many that recipe makes at a time, 0 for no such recipe.",
    },
    {
        name = "recipe_items",
        host = "recipe_items",
        ret  = "string",
        args = { { name = "i", type = "int", doc = "1 to core.recipe_count()." } },
        doc = "What that recipe spends, by name separated by spaces: one word a cell of the "
           .. "grid, so a thing named twice is two of it. The shape and the empty cells are "
           .. "left out -- what is needed, not where. Empty for no such recipe.",
    },
    {
        name = "item_leaves",
        host = "item_leaves",
        ret  = "string",
        args = { { name = "item", type = "string" } },
        doc = "What is left of that item when a recipe spends it, by name (core.item_returns set it): "
           .. "a bucket of milk leaves a bucket. Empty for an item that leaves nothing. What a "
           .. "machine that crafts gives back (mods/pipes).",
    },
    {
        name = "recipe_dye",
        host = "recipe_dye",
        ret  = "flag",
        args = { { name = "item", type = "string" } },
        doc = "Makes a thing take colours at a table: it and one to three dyes (core.item_dye), "
           .. "anywhere in the grid, make the same one again -- its tag kept, so a thing with "
           .. "contents keeps them -- with its first colours those dyes in reading order and "
           .. "the rest as they were. Three colours a thing, each one of the sixteen; its "
           .. "models draw them on materials named tint_1, tint_2 and tint_3, and a slot shows "
           .. "them as three marks. Returns 1.",
    },
    {
        name = "item_dye",
        host = "item_dye",
        ret  = "flag",
        args = {
            { name = "item", type = "string" },
            { name = "dye", type = "int",
              doc = "Which of the sixteen, 1 to 16: white, orange, magenta, light blue, yellow, "
                 .. "lime, pink, gray, light gray, cyan, purple, blue, brown, green, red, black." },
        },
        doc = "Makes an item a dye for core.recipe_dye. Returns 1, or 0 for a dye out of range.",
    },
    {
        name = "find_nodes",
        host = "find_nodes",
        ret  = "int[]",
        ret_max = 1536,   -- 512 positions, three numbers each
        args = {
            { name = "x1", type = "int" },
            { name = "y1", type = "int" },
            { name = "z1", type = "int" },
            { name = "x2", type = "int" },
            { name = "y2", type = "int" },
            { name = "z2", type = "int" },
            { name = "name", type = "string", doc = "A block name, like \"core:stone\"; one ending in * "
                                                .. "is every block whose name starts so, like \"cinnabar:dust*\"." },
        },
        doc = "Every cell in that box holding that block, as a FLAT list of numbers: x, y, z, "
           .. "x, y, z. `#found // 3` is how many there are.\n\n"
           .. "Flat and not a list of tables because a table per cell is an allocation per "
           .. "cell, on the one call a mod makes over a whole region.\n\n"
           .. "This is what a mod uses to find cells a PLAYER placed -- the original engine's equivalent "
           .. "is an LBM. A mod that put its own blocks down could as easily have remembered "
           .. "where they went; this is for the ones it did not put down.\n\n"
           .. "Two limits, both stated rather than hidden. At most 512 positions come back, so "
           .. "a search that returns exactly 512 has probably found more and should be run over "
           .. "a smaller box. And a box of more than a million cells is REFUSED -- nothing "
           .. "comes back and the log says so -- because the search happens inside the tick "
           .. "and the interrupt budget that stops a runaway mod does not count time spent in "
           .. "the engine.",
    },
    {
        name = "find_path",
        host = "find_path",
        ret  = "int[]",
        ret_max = 1536,   -- 512 cells, three numbers each
        args = {
            { name = "x1", type = "int" }, { name = "y1", type = "int" }, { name = "z1", type = "int" },
            { name = "x2", type = "int" }, { name = "y2", type = "int" }, { name = "z2", type = "int" },
            { name = "height", type = "int", default = 2, doc = "Cells of room the body needs, feet up." },
            { name = "step_up", type = "int", default = 1, doc = "Cells it climbs in one move." },
            { name = "drop", type = "int", default = 3, doc = "Cells it will fall." },
            { name = "swim", type = "bool", default = true, doc = "Whether water holds it up; if not, water is a wall." },
            { name = "max_nodes", type = "int", default = 2000, doc = "Cells looked at before giving up, at most 20000." },
            { name = "hurry", type = "float", default = 1.0,
              doc = "1 is the shortest way. More gives up shortness for speed: 1.5 looks at "
                 .. "about a twelfth of the cells for a way a few percent longer. At most 4." },
            { name = "smooth", type = "bool", default = false,
              doc = "Only the corners: the cells where walking straight on from the last one "
                 .. "would leave the level or cross a cell the body cannot stand in. For a body "
                 .. "that steers at points rather than stepping cell by cell." },
        },
        doc = "A way a body that walks could take from one cell to another, as a FLAT list: x, "
           .. "y, z of every cell its feet pass through after the first, the last being where "
           .. "it ends. Both ends are first dropped onto the ground under them. Moves go to the "
           .. "eight cells around, level, up to `step_up` higher or `drop` lower, never through "
           .. "the corner of a wall. With no way, or when `max_nodes` runs out, the list is the "
           .. "way to the cell that came CLOSEST -- check whether it ends where you asked. "
           .. "Empty when the start has no ground under it. The creatures chase players with "
           .. "this (core/voxel/pathfind.h), hurry 1.5 and smooth; about 0.35 us per cell looked at.",
    },
    {
        name = "players",
        host = "players",
        ret  = "int[]",
        args = {},
        doc = "Everybody who is in this world with a body, as a list of the ids every event "
           .. "carries in its `player` field. An observer -- a portal looking in -- is NOT in "
           .. "it: DESIGN.md 4.4 gives them no avatar and no inventory, so there is nobody there "
           .. "to stand on a button or be handed anything.\n\n"
           .. "The list is this moment's. Somebody in it may have left by the time the mod asks "
           .. "where they are, which is why core.player_pos answers with nothing rather than "
           .. "with the origin.",
    },
    {
        name = "player_pos",
        host = "player_pos",
        rets = { "pos", "pos", "pos" },
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "Where that player's FEET are -- the same position the server's movement "
           .. "authority accepted, not a claim a client made. Their eyes are about 1.6 above it "
           .. "and their box is half a node wide.\n\n"
           .. "Returns NOTHING for a player who is not in this world, so `local x, y, z = "
           .. "core.player_pos(id)` gives nil and not 0 0 0 -- the origin is a real place, and a "
           .. "mod that measured a distance to it would find everybody standing on a button in "
           .. "the corner of the world.",
    },
    {
        name = "player_key",
        host = "player_key",
        ret  = "string",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "The fingerprint of the key that player proved at the door, or an empty string for "
           .. "somebody who came without one (or is not here). On a world with a file a name "
           .. "belongs to the key that first joined under it, so a name with a key behind it is "
           .. "an identity; a mod that hands out something to keep -- land, say -- asks for one.",
    },
    {
        name = "world_spawn",
        host = "world_spawn",
        rets = { "pos", "pos", "pos" },
        args = {},
        doc = "Where a player arrives in this world, and comes back after dying without a bed. "
           .. "On a server it answers while the mods load too in a world without a plaza "
           .. "(--survival), whose spawn is known before they do; elsewhere only once it runs.",
    },
    {
        name = "world_height",
        host = "world_height",
        ret  = "int",
        args = {},
        doc = "How high this world is: the first cell over its top (64 unless --world-top). Kept "
           .. "with the world's file from when it was made, so a mod that builds high up asks "
           .. "rather than assumes (games/backrooms's suburb needs 96). 0 on a client.",
    },
    {
        name = "seed",
        host = "world_seed",
        ret  = "int",
        args = {},
        doc = "This world's seed, its low 31 bits, anywhere and at any time -- a mapgen stage's "
           .. "ctx.seed is the whole of it. For a mod that places things as a function of the "
           .. "seed outside a stage, and wants the same answer every start. 0 where there is "
           .. "no generator.",
    },
    {
        name = "map_cell",
        host = "map_cell",
        rets = { "int", "int", "int", "int" },
        args = {
            { name = "x", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "What a map shows of one column, on a player's machine: the height of its highest "
           .. "block (water counts, a grass tuft or a torch does not) and the mean colour of "
           .. "that block's top, red, green and blue 0-255. Nothing for a column this machine "
           .. "has not got, and on a server.",
    },
    {
        name = "plaza",
        host = "plaza",
        rets = { "int", "int" },
        args = {},
        doc = "The flat square the portal gates stand on, as the lowest and highest x (and z) "
           .. "of it -- 20, 100 -- or nil in a world without one (--survival) or a process that "
           .. "does not generate the world. What a mod asks instead of which mode a world is "
           .. "in: something kept off the plaza, or built on it, follows the answer.",
    },
    {
        name = "player_name",
        host = "player_name",
        ret  = "string",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "The name that player joined with, or an empty string for somebody who is not in "
           .. "this world. A label and not an identity -- two players may pick the same one -- "
           .. "but it is what a mod can show on a screen, and what it can keep a lap time under "
           .. "across a rejoin: the id is a connection's, and a rejoin is a new connection.",
    },
    {
        name = "player_carry",
        host = "player_carry",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
            { name = "text", type = "string", doc = "At most 256 bytes; empty forgets it." },
        },
        doc = "A line this world keeps about a player's body, on a server of several rooms: "
           .. "when the player walks into an opening that leads to another room of the same "
           .. "server, the line goes with them and that room reads it with core.player_carried "
           .. "-- a lap in progress, or by which way out they left. A body that drives goes too, "
           .. "still driving, at its speed, into a room that knows the model it wears. "
           .. "In memory only. Returns 0 for a player with no body here, or a line too long.",
    },
    {
        name = "player_carried",
        host = "player_carried",
        ret  = "string",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "The line core.player_carry keeps about that player's body -- here, or brought "
           .. "along from the room it drove in from -- or an empty string.",
    },
    {
        name = "body_taken",
        host = "body_taken",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "1 when that player's body left this world with them: it drove into another room "
           .. "of this server, which took it (see core.player_carry), and what is left here is "
           .. "a window onto this world. 0 for a player who walked out on foot, left the server "
           .. "or is still here. For a mod that puts a kart back where a driver disappeared: "
           .. "not when the kart went too.",
    },
    {
        name = "player_eye",
        host = "player_eye",
        rets = { "pos", "pos", "pos" },
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "Where that player's eye is: over their feet (core.player_pos) by as much as this "
           .. "world and their size have it (core.eye_height, core.body_scale), and along THEIR up when "
           .. "they fall another way (core.body_gravity). With core.player_look it is the line they aim "
           .. "along: core.raycast(ex, ey, ez, lx, ly, lz, reach) is the block they have in front.\n\n"
           .. "Returns NOTHING for a player who is not in this world or has not moved yet.",
    },
    {
        name = "player_look",
        host = "player_look",
        rets = { "float", "float", "float" },
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "Which way that player is looking, as a direction of length 1. On a server it is "
           .. "the look that came with their last ACCEPTED position, so a shot a mod fires along "
           .. "it goes where the server believes and not where a client says. Their eye is "
           .. "core.player_eye.\n\n"
           .. "Returns NOTHING for a player who is not in this world or has not moved yet.",
    },
    {
        name = "player_tilt",
        host = "player_tilt",
        rets = { "float", "float", "float", "float", "float" },
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
        },
        doc = "How the kart that player drives sits, as the server's own copy of its chassis has it "
           .. "and every client draws it: its pitch (radians, the nose up) and roll (radians, the "
           .. "right side down), and where the bottom of its model is from core.player_pos (dx, "
           .. "dy, dz). What a ghost kart needs to tip as the real one did (games/track).\n\n"
           .. "Returns NOTHING for a player not driving, or on a client.",
    },
    {
        name = "player_launch",
        host = "player_launch",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "vx", type = "float" }, { name = "vy", type = "float", doc = "m/s, up positive; at most 16 on any axis." },
            { name = "vz", type = "float" },
            { name = "seconds", type = "float", default = 2.0,
              doc = "How long the server lets the body fly faster and higher than it could, 0..10." },
            { name = "add", type = "bool", default = false,
              doc = "Adds that to the body's speed instead: a bump, not a throw." },
        },
        doc = "Throws a player: their body's speed becomes that, whatever it was (protocol 84), "
           .. "and for `seconds` the server lets them move as fast and as high as a crossing's "
           .. "grace does -- an launch plate. A body in a kart too: its chassis is put down "
           .. "afresh where it is at that speed, along the ground (a kart's bump into another, "
           .. "games/track). Returns 1, or 0 for a player with no body here or a speed out of "
           .. "range.",
    },
    {
        name = "player_place",
        host = "player_place",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
            { name = "x", type = "pos", doc = "Where the feet go." },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "look_x", type = "float", default = 0.0,
              doc = "Which way they face afterwards; any length. All three 0 keeps the look they have." },
            { name = "look_y", type = "float", default = 0.0 },
            { name = "look_z", type = "float", default = 0.0 },
        },
        doc = "Moves a player's body and turns it, the way a portal does: the server puts them "
           .. "there and gives them a second in which their movement is not checked, for the "
           .. "frames before their client knows. Getting into a parked kart is this call -- the "
           .. "body goes where the kart stood, facing the way it faced. Returns 1, or 0 for a "
           .. "player who is not in this world or somebody only watching.\n\n"
           .. "On a server the move goes out at the end of the tick, after the blocks the mods "
           .. "changed in it: a body put where a block was just taken away arrives to find it "
           .. "gone. Nothing checks the place is clear: put a body where it fits. "
           .. "One that fell another way (core.body_gravity) arrives upright.",
    },
    {
        name = "player_lie",
        host = "player_lie",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
            { name = "on", type = "bool", doc = "true lays them down; false gets them up where they are." },
            { name = "x", type = "pos", default = 0.0,
              doc = "The middle of the body, on what it lies on: y is that surface." },
            { name = "y", type = "pos", default = 0.0 },
            { name = "z", type = "pos", default = 0.0 },
            { name = "head_x", type = "float", default = 0.0,
              doc = "Which way the head points, level; any length." },
            { name = "head_z", type = "float", default = 0.0 },
        },
        doc = "Lays a player on their back, as in a bed: the body is put there as core.player_place "
           .. "puts it, drawn lying with its head the way (head_x, head_z) says -- to them and to "
           .. "everybody -- and their eye goes down to the pillow. They look about as they like. "
           .. "Walking off gets them up on their own screen; the mod says so to everybody else with "
           .. "on = false, which is also how a mod gets them up. Returns 1, or 0 for a player who "
           .. "is not in this world, is carried (core.ride), or somebody only watching.",
    },
    {
        name = "player_clip",
        host = "player_clip",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
            { name = "clip", type = "string", default = "",
              doc = "A clip of the player model (and of its _arms), at most 32 bytes; \"\" for none." },
            { name = "dx", type = "float", default = 0.0,
              doc = "With dz, the way the body faces while it plays the clip, whatever it looks at: "
                 .. "sat on a chair. 0, 0 faces where it looks." },
            { name = "dz", type = "float", default = 0.0 },
        },
        doc = "Has a body play a clip until told otherwise, \"\" to stop: holding cards at a table. "
           .. "On a server everybody else sees the body play it, over the walk and the idle; on a "
           .. "player's machine (only their own id) the arms seen in first person play the clip of "
           .. "the same name in the player model's _arms, and go on holding it while the camera "
           .. "is on a point at the eye (core.fixed_view with a distance under 0.1). Returns 1, "
           .. "or 0 for a player who is not here.",
    },
    {
        name = "player_wear",
        host = "player_wear",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "An id from core.players, or from an event." },
            { name = "slot", type = "int", doc = "1 to 10: which of the pieces a mod dresses them in." },
            { name = "model", type = "int", default = 0,
              doc = "A model from register_model, made on the player model's rig; 0 takes the piece off." },
            { name = "tint", type = "int", default = 0,
              doc = "Its tint_1..3 colours, five bits each from the lowest, 0 for the model's own or 1..16 a dye." },
        },
        doc = "Dresses a body in a model of a mod's own, drawn on their skeleton bone by bone as a worn "
           .. "piece is, for everybody to see (protocol 102): a sword bound whole to hand_R, a helm to "
           .. "head. Up to ten, apart from what the engine's bag has them wear; they stay until "
           .. "taken off or the player leaves. On a server everybody else sees them; on a player's "
           .. "machine (only their own id) its own drawing of the body wears them. In first person the "
           .. "arms wear \"<model>_arms\", made on the rig of the player model's _arms, when the world "
           .. "has one. A body of another species wears the world's \"<model>_<species>\" (human, mole, frog) when there is one, "
           .. "refitted to it. Returns 1, or 0 "
           .. "for a player who is not here, a slot out of range or a model nobody registered.",
    },
    {
        name = "mob_wear",
        host = "mob_wear",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, by the id core.spawn_mob gave." },
            { name = "slot", type = "int", doc = "1 to 10, as core.player_wear's." },
            { name = "model", type = "int", default = 0,
              doc = "A model from register_model made on the worker's rig; 0 takes the piece off." },
            { name = "tint", type = "int", default = 0, doc = "As core.player_wear's." },
        },
        doc = "Dresses a worker as core.player_wear dresses a player, for everybody to see "
           .. "(protocol 131): a hireling in the armour it was handed. A body of another "
           .. "species is not a worker's, so the robot's piece is drawn. Returns 1, or 0 for one "
           .. "that is gone or not a worker, a slot out of range or a model nobody registered. "
           .. "On a server.",
    },
    {
        name = "play_sound",
        host = "play_sound",
        ret  = "flag",
        args = {
            { name = "name", type = "string",
              doc = "\"mymod:bell\": lower case, digits and _, one colon." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
        },
        doc = "Plays a sound at a place, for everybody in this world, quieter with distance and "
           .. "heard through a portal the way round. Each client turns the name into a file of its "
           .. "own: mods/<mod>/<thing>.ogg (or .wav) beside the mod's init.luau, then "
           .. "assets/sounds/<mod>_<thing>.ogg. A client without the file hears nothing. Returns "
           .. "1, or 0 for a name that is not \"mod:thing\".",
    },
    {
        name = "sound_loop",
        host = "sound_loop",
        ret  = "int",
        args = {
            { name = "name", type = "string",
              doc = "\"mymod:rain\": lower case, digits and _, one colon. The file has to loop cleanly by itself." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "range", type = "float", default = 24.0,
              doc = "Nodes, 1 to 256: silent at this distance, a quarter as loud at half of it." },
            { name = "gain", type = "float", default = 1.0, doc = "0 to 1, its own loudness before distance." },
        },
        doc = "Keeps a sound going round at a place for everybody in this world until "
           .. "core.sound_loop_stop (protocol 116): rain, lava, an engine, music in a hall. Found "
           .. "as core.play_sound finds its file; a player who comes in later hears it too. "
           .. "Several loops of one name are one voice, as loud as the nearest of them: a lake of "
           .. "lava in thirty places sounds like one lake. Up to 64 a world. Returns the loop's "
           .. "id, or 0 for a name that is not \"mod:thing\", a range or gain out of bounds or "
           .. "a 65th loop.",
    },
    {
        name = "sound_loop_move",
        host = "sound_loop_move",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "From core.sound_loop." },
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
        },
        doc = "Moves a loop, as an engine goes with its kart. Said every tick it is fine: players "
           .. "hear where it is ten times a second. Returns 1, or 0 for an id not going round.",
    },
    {
        name = "sound_loop_gain",
        host = "sound_loop_gain",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "From core.sound_loop." },
            { name = "gain", type = "float", doc = "0 to 1, as core.sound_loop's." },
        },
        doc = "Changes how loud a loop is while it goes round, as an engine louder the faster "
           .. "its kart goes: no new start, no step. Said every tick it is fine; players hear it "
           .. "ten times a second. Returns 1, or 0 for an id not going round or a gain out of 0..1.",
    },
    {
        name = "sound_loop_pitch",
        host = "sound_loop_pitch",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "From core.sound_loop." },
            { name = "pitch", type = "float", doc = "How fast it plays, 0.25 to 4: 1 as recorded, 2 an octave up." },
        },
        doc = "Changes how high a loop sounds while it goes round, as an engine that climbs with "
           .. "its kart's speed and stays as loud (protocol 132; a client on 131 hears it as "
           .. "recorded). Several loops of one name are one voice: it plays at the nearest one's "
           .. "pitch. Said every tick it is fine. Returns 1, or 0 for an id not going round or a "
           .. "pitch out of 0.25..4.",
    },
    {
        name = "sound_loop_stop",
        host = "sound_loop_stop",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "From core.sound_loop." },
        },
        doc = "Stops a loop for everybody. Returns 1, or 0 for an id not going round.",
    },
    {
        name = "raycast",
        host = "raycast",
        rets = { "int", "int", "int", "float" },
        args = {
            { name = "x", type = "pos" },
            { name = "y", type = "pos" },
            { name = "z", type = "pos" },
            { name = "dx", type = "float" },
            { name = "dy", type = "float" },
            { name = "dz", type = "float", doc = "The direction; it need not be of length 1." },
            { name = "max", type = "float", default = 64, doc = "How far to look, at most 256." },
        },
        doc = "The first solid block a ray from x, y, z along dx, dy, dz runs into within `max`: "
           .. "its cell and how far along the ray. Returns NOTHING when it meets none.\n\n"
           .. "Blocks only. A body or a mod's entity is the mod's to test, against the distance "
           .. "this returns: a target behind a wall is further than the wall.",
    },
    {
        name = "held_item",
        host = "held_item",
        ret  = "string",
        args = {
            { name = "player", type = "int" },
        },
        doc = "The item in the square of the hotbar a player has chosen, by name, or an empty "
           .. "string for an empty hand or somebody who is not in this world. What they would "
           .. "click with now -- a rod whose line is out, put away, is a line to reel in.\n\n"
           .. "On a player's machine, world code included, it answers for that machine's own "
           .. "player (id 1) and nobody else: what the hand already shows there.",
    },
    {
        name = "worn_item",
        host = "worn_item",
        ret  = "string",
        args = {
            { name = "player", type = "int" },
            { name = "square", type = "string",
              doc = "\"head\", \"chest\", \"legs\", \"feet\" or \"back\": the worn square asked about; "
                 .. "\"offhand\" for what is in the left hand." },
        },
        doc = "What a player wears in one worn square of their bag, by name, or an empty string "
           .. "for an empty square, a square that is not one of the five (or the left hand), or "
           .. "somebody who is not in this world.",
    },
    {
        name = "worn_take",
        host = "worn_take",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "square", type = "string", doc = "As core.worn_item's: a worn square or \"offhand\"." },
            { name = "count", type = "int", default = 1 },
        },
        doc = "Takes up to that many out of one worn square, or out of the left hand (\"offhand\"), "
           .. "and returns how many it took: core.take_item never reaches those squares. A torch "
           .. "put down from the left hand (mods/torches). The player's bag is sent again on the "
           .. "next tick. 0 on a client.",
    },
    {
        name = "wear_item",
        host = "wear_item",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "item", type = "string", doc = "One with a worn square (core.register_item's `wear`)." },
        },
        doc = "Puts one of that item on a player, new, in the square it is worn in. Returns 1, or 0 when "
           .. "something is worn there already, for an item that is not worn, or for somebody not here: "
           .. "nothing is taken off, and nothing goes in the bag (core.give_item).",
    },
    {
        name = "held_id",
        host = "held_id",
        ret  = "int",
        args = { { name = "player", type = "int" } },
        doc = "Which one the thing in a player's hand is: the number a mod gave it with "
           .. "held_set_id, 0 for one nobody numbered or an empty hand. As worn_id, it goes "
           .. "wherever the thing goes. mods/blueprints keeps a blueprint's blocks under it.",
    },
    {
        name = "held_set_id",
        host = "held_set_id",
        ret  = "flag",
        args = { { name = "player", type = "int" }, { name = "id", type = "int", doc = "1 to 131071; 0 none." } },
        doc = "Numbers the stack in a player's hand (all of it). Returns 1, or 0 for an empty "
           .. "hand, a number out of range or somebody not here.",
    },
    {
        name = "worn_id",
        host = "worn_id",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "square", type = "string" },
        },
        doc = "Which one a worn thing is: the number a mod gave it with worn_set_id, 0 for one "
           .. "nobody numbered, an empty square or somebody not here. The number goes wherever "
           .. "the thing goes -- a chest, the ground, another player -- and is kept when it is "
           .. "dyed. mods/backpack keeps a backpack's contents under it.",
    },
    {
        name = "worn_set_id",
        host = "worn_set_id",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "square", type = "string" },
            { name = "id", type = "int", doc = "1 to 131071; 0 takes the number off." },
        },
        doc = "Numbers a worn thing, its colours kept. Returns 1, or 0 for an empty square, "
           .. "somebody not here, or a number out of range.",
    },
    {
        name = "player_fly",
        host = "player_fly",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "allowed", type = "bool", default = true },
        },
        doc = "Whether one player may fly. Not allowed, their flying speed is kept aside and "
           .. "they are sent a speed of 0: F does nothing and a player in the air falls. Allowed "
           .. "again, the speed they had comes back. It holds across core.body_movement: while "
           .. "a player may not fly, the flying speed a mod gives them is the one kept aside. "
           .. "In memory only, like body_movement. Returns 1, or 0 for somebody with no body "
           .. "here.",
    },
    {
        name = "mob_attack",
        host = "mob_attack",
        ret  = "flag",
        args = {
            { name = "id", type = "int", doc = "A worker, from core.spawn_mob." },
            { name = "mob", type = "int", doc = "The creature it goes for, from core.mob_ids; 0 calls it off." },
        },
        doc = "Sends a worker after another creature, fighting as core.mob_hunt does: blows, or for "
           .. "a kind given a shot_model arrows that strike creatures. A player it is hunting comes "
           .. "first; it lets go once the creature is dead. The watch of a village against what "
           .. "comes out of the dark. Returns 1, or 0 for one that is gone or not a worker.",
    },
    {
        name = "mob_pierce",
        host = "mob_pierce",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "A kind, as register_mob named it." },
            { name = "part", type = "float", doc = "0 to 1." },
        },
        doc = "How much of a kind's blows and arrows armour does not take: 0.6 of a guard's sword "
           .. "goes through a diamond chestplate as if it were not there. Call it after "
           .. "register_mob, which forgets it. Returns 1, or 0 for a kind nobody registered.",
    },
    {
        name = "owned_area",
        host = "owned_area",
        ret  = "flag",
        args = {
            { name = "x1", type = "int" }, { name = "z1", type = "int" },
            { name = "x2", type = "int" }, { name = "z2", type = "int" },
            { name = "tag", type = "int", doc = "1 to 131071; 0 takes the area away." },
        },
        doc = "Ground that belongs to somebody, every height of it: what a player takes from a "
           .. "container there, what they break there and what a container broken there spills "
           .. "comes out with this number as its tag (core.worn_id's), and so does not stack with "
           .. "the same thing come by honestly. A village's goods, marked stolen. In memory only: a "
           .. "mod says it again after the world loads. The same corners again change the number. "
           .. "Returns 1, or 0 for a number out of range.",
    },
    {
        name = "owned_cell",
        host = "owned_cell",
        ret  = "flag",
        args = {
            { name = "x", type = "int" }, { name = "z", type = "int" },
            { name = "tag", type = "int", doc = "1 to 131071; 0 takes the column away." },
        },
        doc = "One column that belongs to somebody, as core.owned_area's ground, and before any "
           .. "area: a player's territory grown a cell at a time, or their lot inside a village. "
           .. "In memory only. Returns 1, or 0 for a number out of range.",
    },
    {
        name = "owned_at",
        host = "owned_at",
        ret  = "int",
        args = { { name = "x", type = "int" }, { name = "z", type = "int" } },
        doc = "Whose a column is: the number core.owned_cell or core.owned_area gave it, a cell "
           .. "before an area, or 0 for nobody's.",
    },
    {
        name = "owned_member",
        host = "owned_member",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "tag", type = "int", doc = "1 to 131071." },
            { name = "on", type = "bool", doc = "false: no longer one of its owners." },
        },
        doc = "Makes a player one of the owners of the ground with that number: what they take, "
           .. "break or open there is not marked. Until they leave; a mod says it again when they "
           .. "come back. Returns 1, or 0 for nobody.",
    },
    {
        name = "player_factors",
        host = "player_factors",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "walk", type = "float", doc = "Walking and sprinting, 0.25 to 4." },
            { name = "dig", type = "float", doc = "Digging, 0.1 to 10." },
            { name = "hurt", type = "float", doc = "Blows taken, after armour, 0 to 10." },
            { name = "regen", type = "float", doc = "Health coming back, 0 (none) to 10." },
            { name = "source", type = "string", default = "",
              doc = "Whose these are: a territory's, a potion's. Each source keeps its own four "
                 .. "and the body gets their product, so a potion drunk on owned ground does "
                 .. "not undo the ground's, nor the ground the potion's. All four 1 forgets it." },
        },
        doc = "How this player moves, digs, takes blows and heals against everybody else, 1 for "
           .. "as they are: on top of core.body_movement, core.player_regen and their tools, so a "
           .. "mod that slows them for a moment does not undo it. Their client is told walk and "
           .. "dig. The product of the sources is held to the same ranges. In memory only. "
           .. "Returns 1, or 0 for nobody or a number out of range.",
    },
    {
        name = "swap_item",
        host = "swap_item",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "from", type = "string", doc = "One of it comes out, a marked stack first." },
            { name = "to", type = "string" },
            { name = "n", type = "int", doc = "How many of `to` go in, 1 to 64." },
        },
        doc = "What a broken block turns into in the bag (stone to cobblestone), keeping the stack's "
           .. "tag: something stolen stays stolen. Returns how many of `to` fit -- the rest is the "
           .. "mod's to drop -- or -1 when there was no `from` (or nobody).",
    },
    {
        name = "bag_tagged",
        host = "bag_tagged",
        ret  = "int[]",
        ret_max = 96,
        args = {
            { name = "player", type = "int" },
            { name = "tag", type = "int" },
        },
        doc = "What a player carries with that tag, as a FLAT list item id, count, item id, count "
           .. "... (core.item_name names each), a stack at a time. Empty for nothing, or somebody "
           .. "not in this world.",
    },
    {
        name = "take_tagged",
        host = "take_tagged",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "tag", type = "int", doc = "1 to 131071." },
        },
        doc = "Takes every stack with that tag out of a player's bag, worn squares included, and "
           .. "returns how many things it took. Giving back what was stolen.",
    },
    {
        name = "bag_to_container",
        host = "bag_to_container",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
        },
        doc = "Moves the 36 squares of a player's bag into the container at that cell, every "
           .. "stack as it is (worn, enchanted, tagged); the worn squares stay on them. What "
           .. "does not fit stays in the bag. Returns how many stacks moved: what a grave does "
           .. "with a death. Make the container first (core.container_make).",
    },
    {
        name = "bag_count",
        host = "bag_count",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "item", type = "string", doc = "By name, like \"core:stone\"." },
        },
        doc = "How many of that item a player's bag holds, worn squares included, without "
           .. "taking any: 0 for none, an unknown item or somebody who is not in this world.",
    },
    {
        name = "take_item",
        host = "take_item",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "item", type = "string", doc = "By name, like \"core:stone\"." },
            { name = "count", type = "int", default = 1 },
        },
        doc = "Takes that many of that item out of a player's bag and returns how many it "
           .. "actually took -- fewer than asked when they did not have that many, and 0 when "
           .. "they had none.\n\n"
           .. "The hand first: the slot the player is holding is taken from before any other, "
           .. "so a mod answering a click takes the thing that was clicked with.\n\n"
           .. "Up to `count` rather than all-or-nothing, and a mod that needs all of it checks "
           .. "the number: giving back what it took is one call it can see, where an engine that "
           .. "decided for it would be a rule nobody can read from Lua.\n\n"
           .. "The player is told: their bag is sent again on the next tick, so what a mod took "
           .. "does not go on being drawn in their hand.",
    },
    {
        name = "wear_held",
        host = "wear_held",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "amount", type = "int", default = 1, doc = "How many uses it spends." },
        },
        doc = "Spends uses of what the player is holding, as a dig or a blow does, and it is "
           .. "gone when its durability runs out (Unbreaking spares some, as it does there). "
           .. "For a tool whose use is a mod's -- a hoe tilling. Returns 1 if the hand held "
           .. "something that wears, 0 otherwise.",
    },
    {
        name = "enchant_held",
        host = "enchant_held",
        ret  = "int",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
            { name = "level", type = "int", doc = "0 to 3; 0 takes an enchantment away." },
            { name = "kind", type = "int", default = 1,
              doc = "1 Efficiency (digs 1 + 0.5 a level faster), 2 Sharpness (a point harder a "
                 .. "level), 3 Unbreaking (wears one use in level + 1), 4 Protection (a point of "
                 .. "armour a level, worn). A thing keeps each kind's level apart." },
        },
        doc = "Sets one kind of enchantment on what the player is holding, if it is one thing, "
           .. "keeping the others. The stack keeps them, in a bag, a chest or on the ground. "
           .. "Returns that kind's level now, or -1 for nothing enchantable in the hand.",
    },
    {
        name = "held_enchant",
        host = "held_enchant",
        ret  = "int",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field." },
        },
        doc = "The enchantments of what the player holds, two bits a kind: kind k's level is "
           .. "(value // 4^(k-1)) % 4. 0 for none, -1 for an empty hand.",
    },
    {
        name = "give_item",
        host = "give_item",
        ret  = "int",
        args = {
            { name = "player", type = "int" },
            { name = "item", type = "string" },
            { name = "count", type = "int", default = 1 },
            { name = "id", type = "int", default = 0,
              doc = "The number the stack goes in with (core.held_id reads it back): which "
                 .. "blueprint it is. 0 none." },
        },
        doc = "Puts that many of that item in a player's bag and returns how many FIT. An "
           .. "partial stack of the item is topped up first, then an empty hand, then the first "
           .. "empty slot -- so "
           .. "taking the held item and giving another swaps what is in the hand. What "
           .. "does not fit is not dropped and not lost: nothing happens to it, and the mod "
           .. "decides -- core.drop_item puts it on the ground where a broken block's stack "
           .. "goes, and doing nothing leaves the player to make room. An engine that dropped "
           .. "it would be deciding for every mod at once.",
    },
    {
        name = "meta_set",
        host = "meta_set",
        ret  = "flag",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "key", type = "string", doc = "1 to 64 bytes. What the cell calls this." },
            { name = "value", type = "string",
              doc = "At most 256 bytes. An EMPTY value erases the field -- which is what "
                 .. "reading a field nobody wrote gives back, so there is one way to say "
                 .. "\"there is nothing here\" rather than two a reader would have to tell apart." },
        },
        doc = "What a cell remembers, written down. Survives the world being closed and opened, "
           .. "and is thrown away when the cell becomes air -- breaking a block takes its state "
           .. "with it, so the next block placed there does not inherit it.\n\n"
           .. "Strings, and only strings, on purpose: a pedestal that stores item id 41 is "
           .. "storing whatever 41 means the next time the world is opened, because ids are "
           .. "handed out in registration order. A NAME survives a mod being added. A mod that "
           .. "wants a number writes tostring and reads tonumber, which is a conversion it can "
           .. "see.\n\n"
           .. "Returns 0 when the write is refused -- a field name or value too long, more than "
           .. "16 fields on one cell, or a world already remembering 65536 cells -- and says "
           .. "which in the log.",
    },
    {
        name = "meta_get",
        host = "meta_get",
        ret  = "string",
        args = {
            { name = "x", type = "int" },
            { name = "y", type = "int" },
            { name = "z", type = "int" },
            { name = "key", type = "string" },
        },
        doc = "What that cell remembers under that name, or an empty string if it remembers "
           .. "nothing. Not an error: most cells remember nothing and that is the right answer "
           .. "for them.",
    },
    {
        name = "notice",
        host = "notice",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field; 0 is everybody in this world." },
            { name = "text", type = "string", doc = "At most 512 bytes." },
        },
        doc = "Puts a sentence on a player's screen for a few seconds, where the reason for a "
           .. "refused edit goes. For a mod that changed what somebody did -- a block placed "
           .. "that came out as another one -- and wants them to know why, which cancelling "
           .. "says by itself and substituting does not. Returns 0 for nobody to tell or a "
           .. "sentence too long.",
    },
    {
        name = "chat",
        host = "chat",
        ret  = "flag",
        args = {
            { name = "player", type = "int", doc = "The id every event carries in its `player` field; 0 is everybody in this world." },
            { name = "text", type = "string", doc = "At most 512 bytes, one line." },
        },
        doc = "Puts a line in a player's chat, the one T opens, as it is: the engine adds no "
           .. "name in front. For an answer to a /command, or news everybody in the world "
           .. "should be able to read back. Returns 0 for nobody to tell or a line too long.",
    },
    {
        name = "command",
        host = "command",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "1 to 32 of a-z, 0-9, _ and -, without the slash." },
            { name = "help", type = "string", doc = "One line for /help; may be empty." },
            { name = "perm", type = "string", default = "",
              doc = "What a player needs to run it: a permission (kick, ban, mute, creative...) "
                 .. "or a role (helper, moderator, admin, owner). Empty for anybody." },
        },
        doc = "Declares a chat command, /name, for this mod. When a player types it, this mod "
           .. "and only this mod hears core:command with the player, the name and the rest of "
           .. "the line; the mod answers with core.chat. A player below `perm` is told no and "
           .. "the mod hears nothing. Returns 0 for a bad name, one the engine keeps (help, "
           .. "list, the admin commands), one another mod already declared, or a `perm` "
           .. "nobody has heard of. The single-process client ignores `perm`: its one player "
           .. "owns the world.",
    },
    {
        name = "has_perm",
        host = "has_perm",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "perm", type = "string", doc = "A permission or a role, as for core.command." },
        },
        doc = "1 when this player's role on this server reaches `perm`, else 0. Roles go "
           .. "guest (no identity), player, helper, moderator, admin, owner, and are given "
           .. "with /role. In the single-process client its one player owns the world: always 1.",
    },
    {
        name = "role",
        host = "role",
        ret  = "string",
        args = {
            { name = "player", type = "int" },
        },
        doc = "This player's role on this server: guest, player, helper, moderator, admin or "
           .. "owner; empty for nobody. \"owner\" in the single-process client.",
    },
    {
        name = "page_register",
        host = "page_register",
        ret  = "flag",
        args = {
            { name = "name", type = "string", doc = "1 to 32 of a-z, 0-9, _ and -: what /page NAME and page:NAME links open." },
            { name = "title", type = "string", doc = "The page's title bar, and its line in /page." },
            { name = "perm", type = "string", default = "",
              doc = "Who may open it, as for core.command; empty for anybody." },
        },
        doc = "Offers a page, the in-game web page: /page lists it and a page:NAME link opens "
           .. "it. When a player opens it this mod alone hears core:page_open with the player "
           .. "and the name, and answers with core.page_show. Returns 0 for a bad name, one the "
           .. "engine keeps (pages, admin, bans, whitelist, roles, perms, server, mods, here), "
           .. "one another mod registered, or a `perm` nobody has heard of.",
    },
    {
        name = "page_show",
        host = "page_show",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
            { name = "name", type = "string", doc = "The page's name: a registered one shows its title." },
            { name = "markup", type = "string",
              doc = "At most 16 KiB. One construct a line: `# heading`, `## subheading`, text "
                 .. "with `[label](target)` links, `| a | b |` table rows, `?[hint](target)` a "
                 .. "field, `> quieter text`, `---` a rule, an empty line a gap." },
        },
        doc = "Puts a page on one player's screen, laid out by the engine: wrapped text, "
           .. "buttons, tables, fields, and back/next when it runs past one screen. A link's "
           .. "target says what a click does: `page:NAME` opens another page, `cmd:/line` runs "
           .. "a chat command as that player (their role decides, as if they had typed it), "
           .. "and `act:ID` tells this mod core:page_action. A field's target has `{text}` "
           .. "replaced by what was typed, on Enter. After a cmd: link the page is opened "
           .. "again, so it shows what the command changed. ESC or x closes it. Returns 0 for "
           .. "nobody to show it to or markup too long. In the single-process client the page is "
           .. "shown the same way; in a connected world's code, always 0: its pages are the server's.",
    },
    {
        name = "is_muted",
        host = "is_muted",
        ret  = "flag",
        args = {
            { name = "player", type = "int" },
        },
        doc = "1 when this player's chat is held (/mute). The engine already holds what a "
           .. "muted player's command makes a mod core.chat to anybody else; this is for an "
           .. "answer that says why, as /msg gives. 0 in the single-process client.",
    },
    {
        name = "storage_set",
        host = "storage_set",
        ret  = "flag",
        args = {
            { name = "key", type = "string", doc = "1 to 64 bytes." },
            { name = "value", type = "string",
              doc = "At most 4096 bytes. An EMPTY value erases the key, as with core.meta_set." },
        },
        doc = "What this mod keeps across a restart: a string under a name, the mod's own -- "
           .. "another mod cannot read or write it. Saved in the world file with the chunks, "
           .. "only the keys that changed; a server with no world file, and the single-process "
           .. "client, keep it until they stop.\n\n"
           .. "What was kept is read before the mods load, so a mod finds it while it loads "
           .. "-- enough to decide something only a loading mod can (core.mapgen_core) -- and "
           .. "what it writes then is kept too. Returns 0 when refused -- a key or value "
           .. "too long, or more than 4 MiB of keys and values -- and says which in the log; and in a world's "
           .. "code on a player's machine, which keeps nothing.",
    },
    {
        name = "storage_get",
        host = "storage_get",
        ret  = "string",
        args = {
            { name = "key", type = "string" },
        },
        doc = "What this mod kept under that name, or an empty string if nothing.",
    },
    {
        name = "shared_storage_set",
        host = "shared_storage_set",
        ret  = "flag",
        args = {
            { name = "key", type = "string" },
            { name = "value", type = "string" },
        },
        doc = "storage_set, kept once for every room of the server instead of once per world: "
           .. "in the first room's file (--room order; the sandbox's), which every room reads and "
           .. "writes. For what belongs to a player wherever they are -- hunger, experience, a "
           .. "counter that numbers things carried between worlds -- and not for what belongs "
           .. "to a place, which stays in storage_set. On a server of one world it is the same "
           .. "store. Same limits and return as storage_set.",
    },
    {
        name = "shared_storage_get",
        host = "shared_storage_get",
        ret  = "string",
        args = {
            { name = "key", type = "string" },
        },
        doc = "What this mod kept under that name with shared_storage_set, or an empty string.",
    },
    {
        name = "item_id",
        host = "item_id",
        ret  = "int",
        args = {
            { name = "name", type = "string" },
        },
        doc = "Looks up an item by name, including the item form of a block. Returns 0 for "
           .. "nothing, which is also the id an empty inventory slot holds.",
    },
    {
        name = "item_count",
        host = "item_count",
        ret  = "int",
        args = {},
        doc = "How many item ids this world has handed out, so a mod can walk 1 to this and "
           .. "ask what each one is. It grows while mods load and does not shrink: an item "
           .. "whose mod went away keeps its id (ItemRegistry orphans it) so that a stack of "
           .. "it in somebody's chest still means what it meant.\n\n"
           .. "Here because a mod cannot otherwise know what EXISTS -- item_id answers about a "
           .. "name it already has. A creative inventory, a search box or a mod that lists "
           .. "what a world holds needs the other direction.",
    },
    {
        name = "item_name",
        host = "item_name",
        ret  = "string",
        args = {
            { name = "id", type = "int" },
        },
        doc = "The name an item id was registered under, empty for an id nobody registered "
           .. "and for one whose mod is gone. Walking 1 to item_count and skipping the empty "
           .. "answers is every item a player could be handed.",
    },
    {
        name = "item_stack",
        host = "item_stack",
        ret  = "int",
        args = {
            { name = "id", type = "int" },
        },
        doc = "How many of that item fit in one slot -- 64 for most things, 1 for a tool. "
           .. "What a mod handing over a full stack has to ask, rather than writing 64 and "
           .. "being wrong about every tool.",
    },
    {
        name = "item_kind",
        host = "item_kind",
        ret  = "string",
        args = {
            { name = "id", type = "int" },
        },
        doc = "What sort of thing the item is, from what it does: \"block\" (it places one), "
           .. "\"wear\" (it is worn), \"tool\" (it digs, or wears out with use), \"weapon\" (it strikes and does not "
           .. "dig), what its mod said it is (core.item_counts_as) or \"item\"; empty for no item or an orphan. What a catalogue sorts by.",
    },
}

return api
