# The threshold

*[Leggi in italiano](README.it.md) · [Leia em português](README.pt.md)*

Where the last enemy is fought. A ring of stone in the black, its four-dimensional body in the middle, and seven portals to
as many worlds, each with a slice of the body and one of its nine notches. Hold the left button to shoot: the purple
seams open the core, the core gives the notch. That world then closes: its blow goes on to the other worlds, and
whoever fought there comes to help. The arenas are provisional and the last two notches are not there yet.

`tools/soglia.sh`; `/battaglia` (admin): `capo` (from the start), `0`-`7` (the ring, a world), `apri N` (bare its core),
`togli N` (take its notch), `ferma`, `via` (its blows off, on). The body alone, to look at and measure: `/entita` `1`-`6`,
`0`, `giro`, `misura`.

One mod, `mods/soglia`: `corpo.luau` the body and its cuts, `mondi.luau` the seven worlds, `layout.luau` the ground,
`battaglia.luau` the fight, `mostra.luau` and `schermo.luau` the screen. The sounds are copies of those of `laboratorio`,
`secca` and `wasteland`. No other world leads here. The choices are in `docs/SOGLIA.it.md` (Italian).
