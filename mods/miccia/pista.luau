--!strict
-- The kart track: to whoever drives most of a lap the wrong way round
-- (track_game/contromano.luau), in the bay before the line. Pepe has put his
-- bomb on a kart, to go back so fast that one is before again. It goes, with
-- nobody on it, nose first and the wrong way round (kart_via.luau).
local S = require("./scena")
local T = require("./talk")
local VIA = require("./kart_via")
local KART = VIA.way[1]
local GONE = 94                                   -- ticks it takes to the end of its way (botti.luau has its speed)
local there, ticks = false, 0                     -- it stands in the bay, which is said every two seconds: somebody may come late

local function steps(s: S.Show, new: boolean): { T.Step }
    return S.join({
        { who = "pepe", look = "happy", say = "Anche tu al contrario? Allora non siamo noi che sbagliamo!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Siamo noi, Pepe." },
    }, if new then S.WHO else {
        { who = "pepe", look = "happy", say = "Ma sei tu! Lo dicevo che sai guidare." },
    }, S.counts(s), {
        { who = "pepe", look = "happy", say = "L'ho montata sul kart. Se vai indietro abbastanza forte, torni a prima!" },
        { who = "bruno", to = "pepe", look = "plain", say = "Prima di cosa?" },
        { who = "pepe", to = "bruno", look = "sad", say = "Prima. Prima e basta." },
        { ask = {
            { "Funziona così?", {
                { who = "pepe", look = "happy", say = "Se vai avanti diventi vecchio. Quindi se vai indietro..." },
                { who = "bruno", look = "plain", say = "Sbatti." },
            } },
            { "Posso salirci io?", {
                { who = "pepe", look = "scared", say = "No! È una cosa che devo fare io." },
                { who = "bruno", to = "pepe", look = "sad", say = "Di solito la fa lui e io chiudo gli occhi." },
            } },
        }, silent = { { who = "pepe", look = "plain", say = "I freni li ho tolti. Pesavano." } } },
        { who = "pepe", look = "happy", say = "Tre, due, uno, via!", run = function()
            S.act(s, "pepe", "")
            S.tell("kart_lit")
        end },
        { who = "pepe", look = "happy", wait = GONE + 12, run = function()
            there = false
            S.tell("kart_go")
            S.sound("turbo", KART[1], s.y + 1, KART[2])
            S.act(s, "pepe", "bom_esulta")
            S.after(GONE, function()
                S.act(s, "pepe", "")
                S.tell("far", 19.7, s.y, 78)
                S.sound("botto", 24, s.y + 1, 30)
            end)
        end },
        { who = "bruno", to = "pepe", look = "plain", say = "Pepe. Dovevi esserci sopra." },
        { who = "pepe", to = "bruno", look = "scared", say = "...Ecco cosa mancava." },
    }, S.QUASI, {
        { who = "pepe", to = "away", look = "sad", say = "Se tornavo a prima, stavolta facevo attenzione." },
        { who = "bruno", to = "pepe", look = "sad", say = "A cosa?" },
        { who = "pepe", to = "away", look = "sad", say = "A tutto." },
        { who = "bruno", to = "pepe", look = "sad", say = "Prima però non c'ero io." },
        { who = "pepe", to = "bruno", look = "scared", wait = 24 },
        { who = "pepe", to = "bruno", look = "happy", say = "...Allora no. Restiamo qui." },
        { ask = {
            { "Avanti si va benissimo.", {
                { who = "pepe", look = "happy", say = "Vero! E poi avanti ci sono le altre bombe." },
                { who = "bruno", look = "sad", say = "Non glielo ricordare." },
            } },
            { "E il kart?", {
                { who = "bruno", look = "sad", say = "Era a noleggio." },
                { who = "pepe", to = "bruno", look = "scared", say = "Bruno, corri." },
            } },
        }, silent = { { who = "bruno", look = "plain", say = "Tu intanto girati. Arrivano gli altri." } } },
        S.hint(),
    }, S.APRI)
end

return {
    place = "pista", rift = true, lamp = { 0.9, 1.9, 1 }, near = 9, slow = true,
    stands = { pepe = { 0.4, 0.9 }, bruno = { 0.4, -0.9 } }, exit = { -0.6, 0 },
    notice = "Un botto dalla piazzola, prima del traguardo. E due voci contromano.",
    calls = { { "pepe", "happy", "Di qua! Si gira di qua!" }, { "bruno", "plain", "Di là, Pepe. Tutti gli altri vanno di là." } },
    chases = {},
    laid = function(_) there, ticks = true, -12 end,
    every = function(s)
        ticks += 1
        if there and ticks % 40 == 0 then S.tell("kart", KART[1], s.y, KART[2]) end
    end,
    ends = function(_)
        there = false
        S.tell("kart_no")
    end,
    steps = steps,
} :: S.Play
