# La progressione

*[Read in English](PROGRESSION.md) · [Leia em português](PROGRESSION.pt.md)*

Come cresce chi gioca nel sandbox e dietro i portali, e perché i numeri sono quelli. Scritto il
2026-12-09, dopo un'analisi di tutto il gioco: le progressioni del sandbox e dei portali erano due
strade che non si chiedevano niente, i tier dei metalli avevano buchi (l'oro non scavava niente, il
livello 3 del diamante non serviva a niente, il rame non aveva attrezzi), il jetpack volava senza
limiti con 7 lingotti di ferro, i mostri non crescevano e l'economia aveva rubinetti senza fondo.
Qui c'è com'è adesso; dove un numero è una stima e non è ancora stato giocato a mano, lo dice.

## Gli atti

Un principio: **ogni atto ha un materiale nuovo, un mondo che lo mette alla prova e una ricompensa
che serve all'atto dopo**.

| Atto | Tempo indicativo | Dove / d dei portali | Materiale | Cosa apre | I mostri |
|---|---|---|---|---|---|
| 0. Primi passi | 0-30 min | lo spawn, d 1 | legno, pietra | tavolo, letto, il primo portale | base |
| 1. Rame e ferro | 30 min-2 h | fino a 600, d 1-3 | rame, ferro | fornace, carrello, villaggio, i sette portali facili | fino a 1,2x |
| 2. Il profondo | 2-5 h | 600-1200, d 4-6 | oro, diamante, cinabro | le prime chiavi, i circuiti, l'alambicco, il petrolio | 1,2-1,4x |
| 3. Maestria | 5-10 h | 1200-1800, d 7-9 | ossidiana, incantamenti | tutte e sette le chiavi, il laboratorio | 1,4-1,6x |
| 4. Dopo l'Ospite | 10 h e oltre | oltre 1500, d 10 | gli strumenti dei mondi | il fronte, l'assalto | fino a 1,8x |

I tempi sono stime, da misurare giocando.

## I metalli

| Tier | Livello | Piccone (velocità) | Danno della spada | Durata | Armatura (testa/petto/gambe/piedi) |
|---|---|---|---|---|---|
| Legno | 0 | 2 | 3 | 59 | 1/3/2/1 |
| Pietra | 1 | 5 | 4 | 131 | -- |
| **Rame** (nuovo) | 1 | 6,5 | 4 | 190 | 2/4/3/1, durata 10 per unità |
| Ferro | 2 | 9 | 5 | 250 | 2/6/5/2 |
| **Oro** | **2** (era 0) | 15 | 3 | **64** (era 32) | 2/5/3/1, durata **14** per unità (era 7) |
| Diamante | 3 | 12 | 6 | 1561 | 3/8/6/3 |

- **Il rame** sta tra la pietra e il ferro: estratto con la pietra, rende 2-5 per blocco, e ora serve
  ad attrezzi, armatura, pompe, condotte e raffinerie.
- **L'oro** è il metallo "magico": scava come il ferro ma dura poco; incantato prende **sempre** il
  livello pagato (mai quello sotto) e ha il doppio della probabilità di un secondo incantamento.
- **Il diamante** ha uno scopo nel suo livello 3: **l'ossidiana si riprende solo con il diamante**.
  L'ossidiana si fa **versando acqua sulla lava ferma** (una sorgente: le pozze delle grotte, un
  secchio versato), o con **un secchio di lava e uno d'acqua** sul tavolo (due ossidiane, i secchi
  tornano vuoti), non più con otto pietre e un carbone. L'acqua sulla lava che scorre (i fiumi
  dell'Inferno) fa **pietra**, e così la lava versata dove tocca l'acqua (`mods/lakes`, con un sibilo).
  Lava e acqua lasciate accanto dal generatore restano com'erano: si fa roccia solo quando una delle
  due arriva. Serve al tavolo da incantamento (quattro) e al
  portale dell'Inferno fatto a mano.
- **Il profondo** (`--world-depth`): le vene sotto y 0 favoriscono i minerali ricchi quanto più si
  scende (diamante, oro, cinabro, lapislazzuli), il carbone è raro e il rubino non c'è (resta delle
  vette).
- I cristalli delle cavità restano livello 1: le schegge servono presto (pelle di pietra, le
  commissioni). Da decidere se portarli al 3 (`mods/deep/init.luau:29`).

Modelli e icone degli attrezzi e dell'armatura di rame sono quelli di ferro ricolorati.

## L'esperienza

- **Scavare**: carbone 1, **rame 0,5**, **ferro 1**, **oro 2** (prima i tre metalli davano 0),
  cinabro 2, lapislazzuli 3, diamante e rubino 5. **Uccidere**: 3 per la distanza del mostro (sotto).
- **Incantare**: I-III costano L lapislazzuli e L livelli. Il tetto resta III: un oggetto tiene due bit
  per incantamento, ed è un limite del motore.
- **Riparare** (nuovo, il pozzo dell'esperienza): il pulsante **Ripara** del tavolo da incantamento
  rimette a nuovo l'attrezzo o il pezzo d'armatura in mano per 1 livello ogni quarto di durata
  consumata (almeno 1), senza lapislazzuli.

## Il volo

Il jetpack (4 lamiere di ferro, 2 valvole e 1 oro, vedi **I componenti**) ora **brucia carburante**: un serbatoio fino a 600 s di
volo, tenuto per giocatore anche fra un mondo e l'altro. Si consuma solo in aria (non a terra, non
saltando). Quando sta per finire prende da solo dalla borsa:

| Carburante | Secondi di volo |
|---|---|
| Tanica di carburante (`oil:fuel_canister`) | 240 |
| Tanica di biocarburante (`oil:biofuel_canister`) | 240 |
| Secchio di lava (`fire:bucket_lava`), il secchio torna vuoto | 90 |

Avvisi a 15 e 5 s se in borsa non c'è niente da bruciare; a zero il volo si spegne e si cade. Una
barra a destra della hotbar mostra quanto resta. Una tanica in mano con il clic destro la carica
subito. In creativa, e nei mondi che non hanno né lava né taniche (la pista), il volo resta libero.
Il carbone non è un carburante del jetpack, apposta: il jetpack mangerebbe quello della fornace.

## La gravità

| Cosa | Ricetta | Numeri |
|---|---|---|
| Pannello di gravità | `ferro vetro ferro / vetro frammento-di-cristallo vetro / ferro vetro ferro`, 8 pannelli | luce 13; 4 lingotti di ferro, 4 vetri e 1 frammento per 8 |
| Stivali gravitazionali | `pannello stivali-di-ferro pannello / - frammento-di-cristallo -` | 2 punti e 195 usi, come gli stivali di ferro; arrivano a 32 blocchi; contando i pannelli, 5 lingotti di ferro, 1 vetro e 1 frammento e un quarto |

Il frammento (`deep:shard`) viene dai cristalli delle cavità profonde. A differenza del jetpack non bruciano
niente: un pannello porta solo dove qualcuno ha messo dei pannelli, e gli stivali solo dove c'è un muro su
cui stare. Dopo 4 s senza niente sotto le suole gli stivali lasciano andare.

## Le cadute

| Cosa | Ricetta | Numeri |
|---|---|---|
| Stivali anticaduta | `piuma stivali-di-ferro piuma / lana - lana` | nessuna caduta costa niente; niente armatura e niente usura; 4 lingotti di ferro, 2 piume, 2 lane |

Una caduta costa un punto per blocco oltre il terzo, su 20: da 8 blocchi 5 punti, da 23 la vita. Gli stivali prendono
il posto di quelli dell'armatura e di quelli gravitazionali: o gli uni o gli altri.

## Il petrolio

| Cosa | Ricetta (L lamiera di ferro, LR lamiera di rame, I ingranaggio: vedi **I componenti**) | Numeri |
|---|---|---|
| Pozzo | -- | al più uno per riquadro di 512, circa due su tre; pianure e deserto; giacimento da y 2 a 9-16, di raggio 9-13, di circa 2000-4000 celle (una pompa lo raggiunge tutto, prima il greggio), pozza e catrame in superficie; un admin trova il più vicino con `/oilwell` (`/oilwell tp` ci porta) |
| Pompa | `L manometro L / I secchio I / L valvola L` | un secchio ogni 3 s; un carbone, quattro secchi; tubo fino a 96 in giù |
| Tubo di trivellazione | 3 L in colonna, 8 tubi | clic destro sulla pompa: scende di un blocco |
| Condotta | 3 LR in fila, 6 condotte | rete fino a 64 condotte; ognuna si unisce solo alle condotte e macchine accanto |
| Cisterna | `L vetro L / vetro valvola vetro / L vetro L`, 2 cisterne | di vetro, mostra il livello; 16 secchi a blocco, di acqua, lava, greggio, latte, carburante o biocarburante; le cisterne che si toccano faccia a faccia sono una cisterna sola di qualunque forma (fino a 512 blocchi, un liquido, mai mescolato), riempita dal basso uno strato alla volta; un blocco rotto perde ciò che conteneva |
| Tanica vuota | `P P / P P`, 2 taniche | bianca; la raffineria la riempie, e chi brucia una tanica (fornace, pompa, raffineria, jetpack, kart) la restituisce |
| Raffineria | `LR manometro LR / mattone fornace mattone / I serpentina I` | 1 secchio di greggio e 2 taniche vuote: 2 taniche e 1 bitume in 8 s; taniche piene e bitume escono nella sua ultima fila; con una cisterna accanto il carburante viene versato lì (senza taniche vuote: prima una cisterna che ne contiene già, una vuota solo se nessuna ne ha), e un clic destro sulla cisterna con una tanica vuota la riempie; il greggio lo prende anche da una cisterna accanto; tiene 8 secchi; un carbone, due raffinazioni |
| Biocarburante | raccolti nella prima fila della raffineria: grano e fetta di anguria 1 punto, zucca 4, anguria 8 | 16 punti (64 grano, 4 taniche) e 1 tanica vuota: 1 tanica di biocarburante e niente bitume in 8 s, quando non c'è greggio; tiene 64 punti |
| Asfalto | bitume e ghiaia (4) o bitume e 2 ciottoli (2) | si cammina 1,3 volte più svelti |

La pompa estrae greggio e lava (consumandoli) e acqua (infinita da una sorgente con almeno due
sorgenti accanto). La fornace brucia anche le taniche e quelle di biocarburante (16 fusioni) e i secchi di lava (24, il secchio
torna nella riga del prodotto).

**Da fare**: modelli veri per pompa, cisterna e raffineria (oggi cubi con le loro texture), condotte che si uniscono alle vicine, una cisterna
che mostri quanto è piena.

## I componenti

Ciò di cui sono fatte le macchine (`mods/parts`), ciascuno un passo sul banco prima di loro:

| Componente | Ricetta (F lingotto di ferro, R lingotto di rame) | Fa | In |
|---|---|---|---|
| Lamiera di ferro | `F / F` | 1 | pompa, tubo di trivellazione, cisterna, jetpack |
| Lamiera di rame | `R / R` | 1 | condotta, raffineria, valvola, manometro |
| Ingranaggio di ferro | `- F - / F lamiera-di-ferro F / - F -` | 2 | pompa, raffineria, valvola |
| Serpentina di rame | `- R - / R - R / - R -` | 1 | raffineria |
| Valvola | `- ingranaggio - / lamiera-di-rame F lamiera-di-rame` | 1 | pompa, cisterna, jetpack (2) |
| Manometro | `vetro / cinabro / lamiera-di-rame` | 1 | pompa, raffineria |

Una pompa costa 18 ferro oltre al secchio, 6 rame, un vetro e un cinabro; una raffineria 6 ferro, 10
rame, un vetro e un cinabro oltre a fornace e mattoni; un paio di cisterne 12 ferro, 4 rame e 4 vetri;
il jetpack 16 ferro, 8 rame e un oro.

## I mostri

Ogni 300 nodi dallo spawn è un **anello**. Per zombie, corridori, scheletri e lurker del profondo:

- vita x (1 + 0,1 x anello), fino a 1,8x; e per la difficoltà: facile 0,75, normale 1, difficile 1,25;
- colpiscono più spesso: un colpo ogni 1/(1 + 0,06 x anello) del loro tempo, al più spesso 0,65;
- l'esperienza per ucciderli cresce con loro: 3 x il loro moltiplicatore.

Il corridore colpisce per 4 (era 3, come lo zombie, contro il suo commento). Il danno per difficoltà
resta quello del motore (facile la metà, difficile una volta e mezza).

## Le chiavi e i doni dei mondi

In survival le chiavi vengono dai livelli di d 4 o più (da circa 900 nodi dallo spawn), e l'obiettivo
della chiave lo dice. Il **primo** livello di d 4 o più di ogni mondo dà, oltre alla sua cassa, il
**dono** di quel mondo:

| Mondo | Dono | Il raro (5% per gradino di d) |
|---|---|---|
| Pista | 12 binari alimentati | un carrello |
| Inferno | 3 secchi di lava | un diamante |
| Arena | un elmo di diamante | una corazza di diamante (era di ferro) |
| Arpg | 2 pozioni di guarigione e 2 di pelle di pietra | due diamanti |
| Camere di prova | una porta tascabile | quattro lingotti d'oro |
| Backrooms | uno zaino | due diamanti |
| Parkour | 4 taniche di carburante | un jetpack |

## L'economia

I rubinetti chiusi:

| Cosa | Prima | Ora |
|---|---|---|
| Assedio | 5 rubini a difensore anche con la cassa vuota | quello che la cassa paga, al più 5 |
| Scorta delle carovane | pagata anche oltre la cassa | al più quello che la cassa ha |
| Attrezzi venduti ai lavoratori (diamante: zappa/ascia/piccone/pala) | 15/15/15/15 | 11/16/16/6 |
| Attrezzi di ferro | 5 | 2 piccone e ascia, 1 pala e zappa |
| Attrezzi di pietra e di legno | 2-3 | 1 |
| Attrezzi di rame | -- | 1 |
| Torce | 16 per un rubino | 32 |
| Prezzo degli attrezzi e delle torce | fino a 2x con poche scorte | al più il prezzo base, scende con le scorte; con 8 lotti in cassa il lavoratore non compra più |
| Tower defense | pieno a ogni partita | pieno alla prima ogni 20 minuti del suo mondo, poi un quarto e niente diamanti |
| Isole del cielo | 6 ferro, 3 cristalli | 9 ferro, 3 cristalli (15 ferro un diamante) |

Il pozzo nuovo: **l'artigiano del villaggio ripara** a rubini l'attrezzo o l'armatura in mano, per
max(1, valore x parte consumata), con valore legno e pietra 1, rame 2, ferro 3, oro 4, diamante 12;
i rubini vanno nella cassa del villaggio.

Restano aperti, da guardare: i cristalli del cielo non ricrescono ma le isole sono infinite (5
cristalli, un diamante); un attrezzo venduto a un lavoratore vale lo stesso consumato o nuovo.

## Gli obiettivi

Venticinque (erano 21). Nuovi: **attrezzi di rame**, **armatura di ferro**, **ossidiana**,
**carburante**; l'indizio della chiave dice dove sono quelle delle terre.

## Da verificare giocando

Niente di questo è stato giocato a mano: è stato controllato con il controllo dei tipi, con il
caricamento di tutti i mondi (`tests/mods_smoke.sh`) e con prove da script (la catena pompa, cisterna,
condotte e raffineria; la vita dei mostri; la ricetta dell'ossidiana). Da provare con un giocatore:
il jetpack in volo (quando brucia, gli avvisi, la barra), la trivellazione col clic destro, la
pompa su acqua e lava, l'asfalto, il pulsante Ripara, l'artigiano, gli incantamenti sull'oro, il
tower defense dopo i 20 minuti, e i tempi degli atti.

## Dove sono i numeri

| Cosa | File |
|---|---|
| Attrezzi di metallo, combustibili | `mods/furnace/init.luau` (`METALS`, `FUELS`) |
| Armatura | `mods/armor/init.luau` |
| Minerali, vene del profondo | `mods/ore/init.luau` |
| Esperienza, incantamenti, riparazione | `mods/enchant/init.luau` |
| Mostri e anelli | `mods/mobs/init.luau` (`RING`, `HARDER`) |
| Ossidiana | `mods/infernoportal/init.luau` |
| Jetpack | `mods/jetpack/init.luau` |
| Pannello e stivali di gravità | `mods/gravity/init.luau` |
| Cadute e stivali anticaduta | `src/core/physics/fall.h`, `mods/falls/init.luau` |
| Petrolio | `mods/oil/init.luau` |
| Componenti | `mods/parts/init.luau` |
| Ricompense e doni dei portali | `mods/gates/init.luau` (`REWARD`) |
| Prezzi, riparazione dell'artigiano | `mods/villagers/trade.luau` |
| Assedi, carovane | `mods/villagers/events.luau` |
| Tower defense | `games/defense/mods/defense_game/init.luau` |
| Isole del cielo | `games/skies/mods/skies/init.luau` |

Le durate sono scritte due volte, in `mods/enchant` e in `mods/villagers/trade.luau` (il motore non
dice la durata di un oggetto): chi le cambia in `furnace`, `tools` o `armor` le cambia anche lì.
