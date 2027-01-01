# Girare un video del gioco

*[Read in English](VIDEO.md) · [Leia em português](VIDEO.pt.md)*

Come si gira e si monta un video di Cubes and Portals: i passi in breve, il mondo per le riprese, la
registrazione, i due modi di montare, i video già fatti, la scaletta con i comandi per ogni ripresa e
cosa tenere fuori dall'inquadratura.

## In breve

```sh
tools/film.sh                    # 1. il mondo per girare (Release, tutto sbloccato, ora ferma)
#                                  2. nel gioco: F1 senza interfaccia, F3 SPENTO, F11, /time, /shot
tools/video/rec.sh               # 3. Pausa avvia e ferma: clip in ~/Video/CubesAndPortals-video/manual/
python3 tools/video/join.py OUT.mp4 a.mkv b.mkv c.mkv     # 4a. clip intere con le transizioni
python3 tools/video/voice.py && python3 tools/video/edit.py  # 4b. oppure voce e montaggio coi titoli
```

Prima di premere Pausa: il gioco già aperto, il pannello di F3 chiuso, i comandi in chat già scritti e
4 secondi di attesa dopo ogni teletrasporto.

## Il mondo per girare

```sh
tools/film.sh                 # la prima volta crea worlds/film/, poi lo riprende
NAME=Giacomo tools/film.sh    # il nome sopra il personaggio, nelle riprese in terza persona
tools/film.sh --fresh         # da capo: mondi e segni cancellati
tools/film.sh --server        # solo il server, che resta acceso; i client si aprono e chiudono
```

È il mondo di `tools/track.sh`, separato da quello in cui giochi: la piazza, ogni mondo sbloccato e
te come proprietario. In ogni stanza c'è la mod `film` (`tools/film_mods/film`):

| Comando | Cosa fa |
|---|---|
| `/time noon\|dusk\|night\|HH:MM`, `/weather clear\|rain\|storm` | luce e meteo; poi restano fermi, così una ripresa rifatta ha la stessa luce |
| `/mark NOME`, `/shot NOME\|N\|next`, `/shot`, `/unmark NOME` | tiene posto, sguardo e stanza; ci torna da qualunque stanza; li elenca; ne cancella uno |
| `/look GRADI [PITCH]`, `/lookat X Y Z` | gira la vista con esattezza (0 nord, 90 est) |
| `/creative on` + F | voli e non prendi danni |
| `/go STANZA`, `/tp X Y Z` | in una stanza, in un punto (`/go` da solo elenca le stanze) |

Niente fame e, se muori, la borsa resta con te: nessuna tomba nell'inquadratura. Con `--played` un
client a script (`--play-seconds`, `--walk-path`, `--use-at`) si vede e si sente come una partita.

Nel client:

| | |
|---|---|
| F1 | toglie mani, barra, mirino e i disegni dei mondi; avvisi al centro e chat restano |
| F3 | il pannello di debug (FPS, chunk, rete): **deve essere spento**, ha rovinato tutte le clip del 2026-12-05 |
| F11, V | schermo intero, terza persona |
| Opzioni > Video | 1920x1080, distanza visiva al massimo, ombre accese, FOV fisso, FPS limitati a 60 |
| Opzioni > Mouse | sensibilità bassa, per panoramiche lente |

- `/go STANZA` funziona solo dalla stanza in cui il client è entrato: per cambiare mondo si chiude il
  client e lo si riapre.
- L'Inferno e l'arena sono molto bui: luminosità al 30-40%.
- Un kart del paddock usato resta dove lo lasci; gli slot vuoti si riempiono solo quando il server
  riparte.

## Registrare: `rec.sh`

```sh
tools/video/rec.sh         # avvia; di nuovo per fermare
tools/video/rec.sh stop    # ferma, se sta registrando
```

- **Il tasto.** Su questo PC è **Pausa** (Cinnamon, Impostazioni > Tastiera > Scorciatoie
  personalizzate, "Registra Cubes and Portals"): funziona col gioco in primo piano. Un clic
  all'avvio e un suono alla fine, che nel video non finiscono.
- **Il video.** Lo schermo con la finestra "Cubes and Portals", a 60 fps, senza puntatore; x264
  ultrafast CRF 16: file grandi (circa 400 MB al minuto), quasi senza perdita.
- **L'audio.** Solo il gioco, su un'uscita finta `cnp_rec` rimandata alle casse: YouTube e le notifiche
  restano fuori. **Il gioco deve essere già aperto** quando premi, sennò la clip è muta.
- **I file.** `~/Video/CubesAndPortals-video/manual/clip-AAAAMMGG-HHMMSS.mkv` (si cambia con
  `CNP_VIDEO_DIR`). Rinominale col mondo (`arpg.mkv`): il montaggio le prende per nome. Errori di
  ffmpeg in `$XDG_RUNTIME_DIR/cnp-rec/ffmpeg.log`.
- **Serve** X11 (non Wayland), `pactl`, `xdotool`, `ffmpeg`.

Premi prima dell'azione e lascia andare: le clip lunghe vanno bene. Gioca davvero: colpi a segno,
portali sui pannelli, corse sui muri. Le riprese a script mostrano i mondi ma non il gioco.

## Montare

### Clip intere con le transizioni: `join.py`

```sh
cd ~/Video/CubesAndPortals-video/manual
python3 ~/dev/Cubes\ and\ portals/tools/video/join.py ../montaggio.mp4 gara_kart.mkv arpg.mkv fronte.mkv
```

Le clip nell'ordine dato, intere, con 1 s di transizione tra una e l'altra (a giro: fade, smoothleft,
circleopen, fadeblack, dissolve) sull'immagine e sul suono, e una dissolvenza all'inizio e alla fine.
Esce 1080p60 CRF 18: 7 minuti in circa 4 minuti, 770 MB. Per accorciare una clip, tagliala prima:

```sh
ffmpeg -ss 12 -to 70 -i gara_kart.mkv -c copy gara_kart_corta.mkv   # dal secondo 12 al 70
```

Il punto giusto si trova con `ffplay CLIP` (stampa il tempo; frecce ±10 s).

### Voce fuori campo e titoli: `voice.py` e `edit.py`

- **`script.tsv`**: il testo della voce, `ID<TAB>testo` in inglese, una riga per segmento.
- **`voice.py`**: le voci con Piper (`~/.local/share/piper`, voce `en_US-ryan-high`, rallentata a
  1.2), tono -10%, bassi, -18 LUFS. Stampa la durata di ogni voce: il segmento deve durare almeno
  quella più mezzo secondo.
- **`edit.py`**: in `SEGS` ogni segmento è (clip in `raw/`, inizio, durata, voce, titolo). `None`
  dà il titolo su fondo nero, `"END"` la chiusura. Titoli in basso a sinistra, dissolvenze di 0.4 s,
  gioco al 30% sotto la voce. La versione della chiusura è scritta nello script: aggiornala.

Per sostituire una ripresa: la clip in `raw/`, cambia la sua riga in `SEGS`, rilancia `edit.py`.

## I video fatti

| Data | Video | Come | Note |
|---|---|---|---|
| 2026-12-02 | [il primo](https://www.youtube.com/watch?v=WdtsBnpiZpA), 2:45, 0.21.0-alpha.5 | riprese a script, `voice.py` + `edit.py` | bene la gara, le piattaforme, le rovine, il cielo, il tower defense; deboli arena, camere, parkour, sparatutto; l'audio era quello di tutto il PC |
| 2026-12-05 | [il secondo](https://www.youtube.com/watch?v=mxA13AFd6OE), 7:10, 0.21.0-alpha.8 | cinque clip a mano con `rec.sh`, `join.py` | gara, piattaforme, sparatutto, rovine, fronte; il pannello di F3 acceso in tutte |

I file stanno in `~/Video/CubesAndPortals-video/`: `raw/` riprese a script, `manual/` clip a mano,
`voice/`, `seg/` segmenti di `edit.py`.

Ancora da girare, a mano: l'arena con i demoni che cadono, un portale su un pannello nelle camere di
prova, muri e rampino nel parkour, le backrooms, il sandbox, il motore (vedi la scaletta).

## Scaletta

Per un video completo. Ogni ripresa: cosa si vede, come ci si arriva, il nome del segno.

Ancora aperti: una seconda persona per mostrare il multigiocatore (senza, ci sono i bot della pista e
del fronte); quanto mostrare del laboratorio e dell'Ospite senza rivelare la fine; la musica, con una
licenza che YouTube non contesti; i sottotitoli in inglese, italiano e portoghese.

### 0. Apertura, 15-20 s: i portali

- attraversi un portale della piazza e sei in un altro mondo senza stacco — `apre-portale`;
- un kart nel portale della pista del portale (`/track portal`) — `apre-kart`;
- dalla porticina nella siepe del giardino (piazza, verso 31 20 43) esci alto un sedicesimo —
  `apre-giardino`;
- una casetta 3x3 con dentro la sala tascabile 15x15 — `apre-tasca`.

### 1. Cos'è, 20-30 s

Un gioco a cubi in cui i portali sono veri: ci si vede attraverso, si attraversano senza caricamento,
portano in altri mondi, anche su altri server. 15 mondi, più giocatori, mod in Luau, open source, in
alpha. Sotto, la carrellata in volo sulla piazza — `piazza-alto`.

### 2. La piazza, 30-40 s

- i cancelli, costruiti come il loro mondo: arena (28.5 21 64.5), rovine (78.5 21 34.5), camere
  (84.5 21 84.5), backrooms (16.5 21 28.5), parkour (16.5 21 52.5), fronte (90.5 21 58.5), tubo verde
  (40.5 21 26.5), cabinato (56.5 21 26.5) — `piazza-cancelli`;
- in un portale si vede il mondo dal vivo — `piazza-finestra`;
- il cancello del laboratorio, una cornice spenta d'acciaio scuro — `piazza-chiavi`.

### 3. I mondi, 30-45 s l'uno

| Mondo | Cosa riprendere | Comandi | Segno |
|---|---|---|---|
| Pista | gara contro i bot, bonus, loop, podio; garage; fast food | `/track grand\|loops\|portal\|inferno`, `/track power shell`, `/garage` | `pista-via`, `pista-loop`, `pista-podio` |
| Inferno | caverne, lava, fortezze, il guardiano | `/inferno hall`, `/inferno brazier 1` | `inferno-lava`, `inferno-guardiano` |
| Arena | cinque armi, ondate di demoni | `/go arena` | `arena` |
| Rovine | punta e clicca isometrico, città, il Macellaio | `/arpg town`, `/arpg butcher`, `/arpg level 20` | `arpg-citta`, `arpg-boss` |
| Camere di prova | cubi, ponti di luce, gel, imbuto, camminare sui muri | `/chamber 4`, `/chamber 16`, `/chamber 18`, `/chamber 19` | `camere-gel`, `camere-imbuto` |
| Backrooms | piscine, periferia, clown | `/backrooms pool\|suburb\|party` | `back-piscina`, `back-clown` |
| Parkour | muri, scivolate, rampino, la torre | `/parkour 1`, `/parkour tower 3`, `/parkour summit` | `parkour-muri`, `parkour-cima` |
| Piattaforme | visto di lato, poteri, boss | `/plat 1-1`, `/plat fire`, `/plat boss` | `plat` |
| Sparatutto da sala | il caccia dall'alto, ondate | `/shmup wave 5`, `/shmup power` | `shmup` |
| Tower defense | torrette, ondate | `/defense turrets`, `/defense wave 5` | `defense` |
| Isole nel cielo | uomini-gufo, alianti, la Manta | `/skies village\|kit\|manta` | `cielo-alianti`, `cielo-manta` |

### 4. Il sandbox, 60-90 s

- villaggi ed eventi: `/town`, `/town city`, `/village siege|feast|caravan` — `sandbox-villaggio`;
- il cielo: `/time midnight`, `/sky aurora|meteors|eclipse|impact`, `/weather storm`,
  `/season winter` — `cielo-notte`;
- trofei e portali nascosti: `/trophies sites`, `/trophies go well` — `trofei-portale`;
- la tua stanza, la sala tascabile, il giardino con la coccinella — `stanza`, `tasca`, `giardino`;
- circuiti, album di foto, `/workshop` — `circuiti`, `officina`.

### 5. La storia, 30-45 s

Le sette chiavi; il laboratorio e l'Ospite (`/laboratorio 1|2|3|4|fuga|leva`); il fronte
(`/vehicle heli|plane`); l'assalto e la fuga in jeep — `lab-cancello`, `fronte`, `assalto-fuga`.

### 6. Il motore, 45-60 s

- i portali: ricorsione, portali che si muovono, stanze più grandi dentro. Sessione a parte:
  `tools/portallab.sh` (`/lab room`, `/lab loop3`, `/lab tiny`, `/lab spin`);
- server amici: servono due server (README, "A sandbox with two portals... on three servers");
- le mod: un editor, una riga cambiata, F5 che la mostra in gioco;
- il launcher, le tre lingue, Linux, Windows e macOS.

### 7. Chiusura, 15 s

Dove scaricarlo, che è un'alpha, come dare una mano; la piazza al tramonto (`/time dusk`) —
`chiusura`.

## Cosa tenere fuori dall'inquadratura

- **Il pannello di F3.** Copre l'angolo in alto a sinistra e non si toglie al montaggio senza coprire
  anche i punteggi dei mondi.
- **Dopo un teletrasporto** il terreno lontano ha buchi per circa 4 secondi, di più dopo un `/go` o
  `/shot` verso un'altra stanza.
- **I comandi in chat**: scrivili prima di registrare; la chat svanisce da sola.
- **Gli avvisi al centro** restano anche con F1: aspetta che spariscano.
- **Il mondo delle riprese non è il gioco che esce**: tutto sbloccato, sei proprietario, l'assalto
  parte con 100000 crediti. Nel video non va detto che si comincia così.
- **Mezzi pesanti del fronte**: a terra si muovono a fatica; meglio l'aereo o l'elicottero.
- **Riprese a scatti**: build Release (`tools/film.sh` la usa) e FPS limitati a 60.

## Dopo la pubblicazione

- Il link nei tre README, in cima: la miniatura al video nuovo, i vecchi accanto.
- Una riga in "I video fatti", qui e nelle due traduzioni.
- I commenti dei giocatori in `TODO.md`, sotto "From a player's comment".
