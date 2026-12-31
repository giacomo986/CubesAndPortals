# La Secca

*[Read in English](README.md) · [Leia em português](README.pt.md)*

Il mare di nebbia dove aspetta la **Lanterna**, la sentinella che si è presa la famiglia di Vela: un pesce
abissale fatto di relitti, con un faro per esca. Una mod, `mods/secca`: `layout.luau` il luogo,
`forma.luau` la forma del pesce, `lotta.luau` la battaglia (server), `scene.luau` Vela prima e dopo;
sullo schermo `nave.luau` la nave e i comandi, `mare.luau` tutto quello che si vede, `arrivo.luau` l'arrivo
e `passaggio.luau` quello che c'è fra un mondo e l'altro (lo stesso file sta nell'add-on `morsalto`). La storia e le
scelte sono in `docs/SECCA.it.md`.

## Come arrivarci

I portali qui non arrivano, la Morsalto sì, e solo con Vela a bordo: è il suo urlo che apre la strada. Nel
sandbox, con gli add-on `morsalto` e `vela`: `/morsalto`, la nave si affianca e lancia una corda (clic destro
per salire), poi clic destro su **Nina**, a prua. Parte chi è sul ponte: Vela urla, il varco si apre, la nave
ci entra, e fra un mondo e l'altro c'è un tratto da attraversare. Un clic salta l'arrivo. Vela riporta a casa chi glielo chiede, prima
della battaglia e dopo. I pezzi della nave migliorati con Ferro valgono anche qui (`mods/shipyard`).

`tools/secca.sh --viaggio` prova il viaggio; `tools/secca.sh` da solo comincia già a bordo.

## La battaglia

Si parla con Vela, a prua (clic destro). Nessuno muore: chi va giù riprende dalla parte in cui era.

| parte | che cosa si fa | comandi |
|---|---|---|
| La luce | Il faro gira a caso e cerca a orecchio: vele piene, cannonate e scatti lo fanno voltare, tanto più in fretta quanto più forte è il rumore. Chi resta nel fascio non riesce a mirare e vede il mare farsi rosso: lì mordono i relitti. Il cerchio azzurro segna l'ombra della carcassa più vicina: lì il faro non vede, e da lì si spara. Due colpi e si cambia posto. Quattro colpi rompono una catena, le catene sono tre. | W S vele, A D timone, Spazio scatto, clic sinistro cannoni, mouse per guardare |
| L'abbordaggio | Il mostro è stordito: piano, nel cerchio azzurro accanto alla coda, si lanciano i rampini. Poi a piedi, dalla coda al faro, da un riparo all'altro mentre la luce gira: il cerchio azzurro segna il prossimo, e una scritta avvisa quando la luce arriva. Quando si scrolla ci si abbassa. In cima si spegne. | clic sinistro i rampini; poi come sempre, Ctrl per abbassarsi, clic in cima |
| Il buio | Caccia a orecchio: a vele piene arriva prima. Quando carica, l'urlo di Vela la mostra e le fa aprire la bocca, dove c'è il cuore: le scritte dicono quando urlare e quando sparare. Colpita affonda, ma batte la coda nel cerchio rosso; poi torna da un'altra parte, fra ombre false. Cinque colpi. | clic destro l'urlo, clic sinistro cannoni, Spazio scatto |

Le voci azzurre nella nebbia mentono; quella di Vela no.

`/secca 1 | abbordo | 2 | 3 | fine | capo` (admin): da quella parte (`abbordo`: con le catene già spezzate), il finale, tutto da capo.
