# Il video riepilogativo: scaletta e riprese

Un video che mostra cosa c'è in Cubes and Portals e cosa ci si può fare, girato sulla 0.21.0-alpha.5.
Qui ci sono le decisioni da prendere, la scaletta con ogni ripresa e il comando per arrivarci, e cosa
tenere fuori dall'inquadratura.

## Il mondo per girare

```sh
tools/film.sh                 # la prima volta crea worlds/film/, poi lo riprende
NAME=Giacomo tools/film.sh    # il nome sopra il personaggio, nelle riprese in terza persona
tools/film.sh --fresh         # da capo: mondi e segni cancellati
```

Ha tutto di `tools/track.sh`, separato dal mondo in cui giochi: la piazza, ogni mondo sbloccato e
te come proprietario. C'è anche la mod `film` (`tools/film_mods/film`), che è in ogni stanza:

- l'ora è ferma e il meteo non cambia da solo, quindi una ripresa rifatta dopo mezz'ora ha la stessa
  luce. La luce la scegli con `/time noon|dusk|night|HH:MM`, il meteo con `/weather clear|rain|storm`;
- niente fame e, se muori, la borsa resta con te: non spuntano tombe nell'inquadratura;
- `/mark NOME` tiene il posto e lo sguardo di dove sei, con la stanza; `/shot NOME` o `/shot N` ti
  riporta lì da qualunque stanza. `/shot` li elenca, `/shot next` va al successivo e `/unmark NOME`
  ne cancella uno. Per ogni ripresa qui sotto c'è un nome di segno da usare.
- `/look GRADI [PITCH]` (0 nord, 90 est) e `/lookat X Y Z` girano la vista con esattezza, dove il
  mouse non ci arriva.

`tools/film.sh --server` avvia solo il server, che resta acceso: i client si aprono e chiudono uno
per ripresa. Con `--played` un client a script (`--play-seconds`, `--walk-path`, `--use-at`) si vede
e si sente come una partita, quindi si può filmare: è così che è stata girata la gara contro i bot.

Cose scoperte girando il primo montaggio (2026-12-02):

- `/go STANZA` funziona solo dalla stanza in cui il client è entrato. Da un'altra stanza dice "Could not
  go": per cambiare mondo si chiude il client e lo si riapre, così si riparte dal sandbox.
- L'Inferno e l'arena sono molto bui: per filmarli serve la luminosità al 30-40% (Opzioni > Video).
- Un kart del paddock usato resta dove lo si lascia. Gli slot vuoti (x 110, 116... a z -14) si
  riempiono solo quando il server riparte.

Per riprendere:

| | |
|---|---|
| F1 | toglie mani, barra, mirino e quello che i mondi disegnano sullo schermo. Gli avvisi al centro e la chat restano |
| F11, V | schermo intero, terza persona |
| `/creative on` | voli (F) e non prendi danni: carrellate dall'alto, nessuna morte a metà ripresa |
| `/go STANZA`, `/tp X Y Z` | in una stanza, in un punto (`/go` da solo elenca le stanze) |
| Opzioni > Video | 1920x1080, distanza visiva al massimo, ombre accese, FOV fisso per tutto il video |
| Opzioni > Mouse | sensibilità bassa: le panoramiche lente si girano col mouse, quindi è meglio abbassarla |

## Registrare a mano

Le riprese a script del primo montaggio (vedi sotto) mostrano i mondi ma non il gioco: i colpi vanno
a vuoto, nessun portale sul pannello, nel parkour solo un muro. Il gameplay vero si gira giocando,
con `tools/video/rec.sh`:

```sh
tools/video/rec.sh         # avvia; di nuovo per fermare
tools/video/rec.sh stop    # ferma, se sta registrando
```

- **Il tasto.** Su questo PC è legato a **Pausa** (Cinnamon, Impostazioni > Tastiera > Scorciatoie
  personalizzate, "Registra Cubes and Portals"), e funziona anche col gioco in primo piano: il gioco
  non usa Pausa. Si sente un clic all'avvio e un suono alla fine, che nel video non finiscono.
- **Il video.** Lo schermo su cui c'è la finestra "Cubes and Portals" (con due monitor, quello giusto;
  senza la finestra, il primario), a 60 fps, senza il puntatore. x264 ultrafast a CRF 16: file
  grandi, qualità quasi senza perdita, poco carico sulla CPU.
- **L'audio.** Solo il gioco: lo script crea un'uscita finta `cnp_rec`, ci sposta i flussi di
  `cnp_client`, la rimanda alle casse (la senti come sempre) e registra quella. YouTube, le notifiche
  e i suoni dello script restano fuori. Alla fine il gioco torna sull'uscita predefinita. Il gioco deve
  essere già aperto quando premi: un client avviato dopo suona solo sulle casse, e la clip è muta.
- **I file.** In `~/Video/CubesAndPortals-video/manual/`, col nome dell'ora
  (`clip-20261203-101500.mkv`): non serve dare nomi, i pezzi si scelgono dopo. La cartella si
  cambia con `CNP_VIDEO_DIR`. Se qualcosa va storto, l'errore di ffmpeg è in
  `$XDG_RUNTIME_DIR/cnp-rec/ffmpeg.log`.
- **Serve** X11 (x11grab non funziona su Wayland), `pactl` (PulseAudio o PipeWire), `xdotool` e
  `ffmpeg`.

Come girare:

- il gioco da `tools/film.sh`, così hai l'ora ferma, tutto sbloccato e `/shot` per tornare ai segni;
- premi prima dell'azione e lascia andare: le clip lunghe vanno bene, si taglia al montaggio;
- gioca davvero. Servono soprattutto i mondi che a script non vengono: colpi a segno e demoni che
  cadono nell'arena, un portale sparato su un pannello e attraversato nelle camere di prova, corse sui
  muri e rampino nel parkour, ondate abbattute nello sparatutto da sala;
- per l'arena e l'Inferno la luminosità al 30-40%.

Le clip scelte si montano con `tools/video/edit.py`, come le riprese a script (sotto).

## Il primo montaggio: come è fatto

Girato il 2026-12-02 sulla 0.21.0-alpha.5, 2:45, in `~/Video/CubesAndPortals-video/`:

| Cartella o file | Cosa c'è |
|---|---|
| `raw/NN_nome.mkv` | le riprese: client vero sulla GPU, pilotato con xdotool o a script (`--played`), registrato con ffmpeg (x11grab + l'uscita audio di tutto il PC) |
| `voice/v_NN.wav` | la voce fuori campo, una per segmento |
| `seg/NN.mp4` | i segmenti montati, uno per voce di `SEGS` |
| `CubesAndPortals-overview.mp4` | il video intero |
| `manual/` | le clip girate a mano con `rec.sh` |

Gli script stanno in `tools/video/`:

- **`script.tsv`** il testo della voce, una riga per segmento: `ID<TAB>testo`, in inglese.
- **`voice.py`** fa le voci con Piper (in `~/.local/share/piper`, voce `en_US-ryan-high`, rallentata
  a 1.2), poi abbassa il tono del 10%, dà corpo ai bassi e normalizza a -18 LUFS. Stampa la durata di
  ogni voce: il suo segmento deve durare almeno quella più mezzo secondo.
- **`edit.py`** monta: in `SEGS` ogni segmento è (clip in `raw/`, inizio, durata, voce, titolo).
  `None` al posto della clip dà il titolo su fondo nero, `"END"` la chiusura con titolo e versione
  (la versione è scritta nello script: va aggiornata). I titoli dei mondi entrano in basso a
  sinistra; dissolvenze di 0.4 s; l'audio del gioco al 30% sotto la voce. Poi unisce i segmenti.

Per sostituire una ripresa debole: metti la clip buona in `raw/` (per esempio
`raw/03_arena_mano.mkv`), cambia clip, inizio e durata della sua riga in `SEGS` e rilancia
`python3 tools/video/edit.py`. L'inizio giusto si trova con `ffplay CLIP`, che stampa il tempo nel terminale (frecce: ±10 s). Se la clip è
girata a mano, ha solo l'audio del gioco: niente da togliere.

Cosa è venuto e cosa no nel primo montaggio:

- bene: la gara contro i bot (conto alla rovescia, bonus, inchiostro, fulmine, minimappa, arrivo,
  podio), il gioco a piattaforme, le rovine con la scelta della classe, le isole nel cielo con
  l'uomo-gufo, il tower defense, il volo sulla piazza;
- debole, da rigirare a mano: l'arena (buia, colpi a vuoto), le camere di prova (nessun portale su un
  pannello), il parkour (quasi solo un muro), lo sparatutto da sala (5 secondi);
- l'audio del gioco è stato preso dall'uscita di tutto il PC: se suonava qualcos'altro, è nel video.
  `rec.sh` non ha questo problema.

## Da decidere prima di girare

1. **Durata.** Il gioco ha 15 mondi: a 30 secondi l'uno sono già 7-8 minuti. Ci sono due strade:
   - un video da circa 8 minuti con i capitoli qui sotto;
   - un trailer da circa 2 minuti fatto solo di montaggio, più il video lungo.
2. **Voce.** Una voce fuori campo, in italiano o in inglese, oppure solo testo a schermo. I
   sottotitoli vanno in inglese, italiano e portoghese, come README e CHANGELOG: dai commenti su YouTube
   arriva almeno un giocatore brasiliano.
3. **Musica.** Va scelta con una licenza che YouTube non contesti. Il gioco ha già i suoi suoni,
   che `tools/video/rec.sh` registra da soli, senza il resto del PC.
4. **Multigiocatore.** Per mostrare altri giocatori (una gara fra persone, l'assalto in
   cooperativa, la federazione) serve un secondo client con un'altra persona. Senza, ci sono i bot
   della pista e quelli del fronte.
5. **Il finale.** Mostrare l'Ospite e il laboratorio rivela la fine della storia. Si può fermarsi al
   cancello con le sette chiavi, oppure mostrarne un pezzo senza dire come finisce.

## Scaletta

Per ogni ripresa: cosa si vede, come ci si arriva, il nome del segno.

### 0. Apertura, 15-20 s: i portali

Quattro o cinque inquadrature di due o tre secondi, che fanno capire il gioco senza spiegarlo:

- attraversi un portale della piazza e ti ritrovi in un altro mondo senza stacco (un mondo qualsiasi:
  la pista è la più chiara) — `apre-portale`;
- un kart passa nel portale della pista del portale (`/track portal`, poi giro o gara) — `apre-kart`;
- dalla porticina nella siepe del giardino (piazza, verso 31 20 43) esci alto un sedicesimo, e l'erba
  è grande come una stanza — `apre-giardino`;
- una casetta 3x3 con dentro la sala tascabile 15x15 (porta tascabile: una porta e un rubino in un
  anello di cornici) — `apre-tasca`.

### 1. Cos'è, 20-30 s

Il titolo e una frase. È un gioco a cubi in cui i portali sono veri: ci si vede attraverso, si
attraversano senza caricamento e portano in altri mondi, anche su altri server. Ha 15 mondi
dentro, si gioca in più persone, le mod si scrivono in Luau, è open source ed è in alpha. Sotto,
la carrellata dall'alto sulla piazza in volo creativo — `piazza-alto`.

### 2. La piazza, 30-40 s

- Ogni cancello è costruito come il mondo che c'è dietro: l'arena (28.5 21 64.5), le rovine
  (78.5 21 34.5), le camere di prova (84.5 21 84.5), le backrooms (16.5 21 28.5), il parkour
  (16.5 21 52.5), il fronte (90.5 21 58.5), il tubo verde (40.5 21 26.5) e il cabinato
  (56.5 21 26.5) — `piazza-cancelli`;
- guardando in un portale si vede dentro il mondo, dal vivo (i due portali più vicini) —
  `piazza-finestra`;
- il cancello del laboratorio con i sette piedistalli e gli archi delle uscite sul lato nord —
  `piazza-chiavi`.

### 3. I mondi, 30-45 s l'uno

| Mondo | Cosa riprendere | Come ci si arriva | Segno |
|---|---|---|---|
| Pista | Space alla linea, gara contro i bot, minimappa, bonus (guscio blu alato, proiettile, fulmine), loop e muri, podio con la coppa d'oro; garage (`/garage`); fast food e drive-through | `/track grand`, `/track loops`, `/track portal`, `/track inferno`; `/track power shell` | `pista-via`, `pista-loop`, `pista-podio`, `pista-fastfood` |
| Inferno | caverne di scoria, lava che scorre, fortezze; il guardiano con la barra della vita e il muro di fuoco | `/inferno hall`, `/inferno brazier 1` | `inferno-lava`, `inferno-guardiano` |
| Arena (base) | sparatutto con cinque armi e ondate di demoni, i suoni | `/go arena` | `arena` |
| Rovine (wastes) | gioco di ruolo d'azione isometrico punta e clicca: città, abilità, oggetti rari addosso al personaggio, il Macellaio | `/arpg town`, `/arpg butcher`, `/arpg level 20` | `arpg-citta`, `arpg-boss` |
| Camere di prova | rompicapo coi portali: cubi, ponti di luce, gel, l'imbuto e il pannello inclinato della 18 | `/chamber 4`, `/chamber 16`, `/chamber 18` | `camere-gel`, `camere-imbuto` |
| Backrooms | corridoi gialli, piscine, scivoli, la periferia senza fine, i clown che si muovono quando non li guardi | `/backrooms pool`, `/backrooms suburb`, `/backrooms party` | `back-piscina`, `back-periferia`, `back-clown` |
| Parkour | corsa sui muri, rimbalzi, scivolate, rampino; la torre | `/parkour 1`, `/parkour tower 3`, `/parkour summit` | `parkour-muri`, `parkour-cima` |
| Piattaforme | il gioco visto di lato, i poteri, il boss | `/plat 1-1`, `/plat fire`, `/plat boss` | `plat` |
| Sparatutto da sala | il caccia visto dall'alto, ondate | `/shmup wave 5`, `/shmup power` | `shmup` |
| Tower defense | torrette costruite con quello che hai scavato, ondate dei mostri degli altri mondi | `/defense turrets`, `/defense wave 5` | `defense` |
| Isole nel cielo | villaggi degli uomini-gufo, alianti, la Manta delle nuvole | `/skies village`, `/skies kit`, `/skies manta` | `cielo-alianti`, `cielo-manta` |

### 4. Il sandbox, 60-90 s

- sopravvivenza: scavare, costruire, villaggi (`/town`, `/town city`) — `sandbox-villaggio`;
- eventi di villaggio (`/village siege|feast|caravan`) — `sandbox-assedio`;
- il cielo: `/sky aurora`, `/sky meteors`, `/sky eclipse`, `/sky impact`, `/weather storm`,
  `/season winter` — `cielo-notte`. Qui l'ora ferma aiuta: `/time midnight` e poi l'aurora;
- i trofei e i portali nascosti (`/trophies sites`, `/trophies go well`) — `trofei-portale`;
- la tua stanza: la piattaforma 16x16 nel vuoto, lo scaffale dei trofei con la coppa scelta col
  clic destro — `stanza`;
- la sala tascabile, il giardino in miniatura con la coccinella cavalcata — `tasca`, `giardino`;
- circuiti (cavi, porte, chip), l'album di foto, l'officina dei livelli (`/workshop`) — `circuiti`,
  `officina`.

### 5. La storia, 30-45 s

Le sette chiavi, una per mondo dietro una prova; il laboratorio e l'Ospite, battuto con un po' di
ogni mondo (`/labphase shield|climb|fire|dark|frost|race`); poi il fronte (rossi contro blu, bot,
mezzi, `/vehicle tank|heli|plane`) e l'assalto (quattro fortezze, un boss che diventa gigante, la
fuga in jeep nel tunnel di lava). Vedi la decisione 5: `lab-cancello`, `lab-fuga`, `fronte`,
`assalto-fuga`.

### 6. Il motore, 45-60 s

- i portali: ricorsione, portali che si muovono e girano, stanze più grandi dentro, la stanza che
  porta in sé stessa. È una sessione a parte, in `tools/portallab.sh` (`/lab room`, `/lab loop3`,
  `/lab booth`, `/lab tiny`, `/lab spin`): non è nel mondo delle riprese;
- server amici: un portale d'oro verso un altro server, bando, chat e borsa condivisi. Servono due
  server (README, "A sandbox with two portals... on three servers");
- le mod: Luau, F5 ricarica senza riavviare, il catalogo e gli add-on (la volpe e la lucertola come
  specie). Una ripresa di un editor con una riga cambiata e F5 che la mostra in gioco;
- il launcher, le tre lingue, Linux e Windows.

### 7. Chiusura, 15 s

Dove scaricarlo (GitHub, releases, 0.21.0-alpha.5), che è un'alpha, come dare una mano
(README "Contributing"), e un'ultima inquadratura: la piazza al tramonto (`/time dusk`) —
`chiusura`.

## Cosa tenere fuori dall'inquadratura

- **Dopo un teletrasporto** il terreno lontano ha buchi e macchie nere per circa 4 secondi (a volte
  di più dopo un `/go` o `/shot` verso un'altra stanza). Arrivato, aspetta prima di registrare.
- **I comandi in chat**: digitali prima di avviare la registrazione, oppure taglia. La chat svanisce
  da sola dopo qualche secondo.
- **Gli avvisi al centro** (per esempio "at a start line press Space") restano anche con F1:
  aspetta che spariscano.
- **Il mondo delle riprese non è il gioco che esce**: tutto è sbloccato, sei proprietario e
  l'assalto parte con 100000 crediti. Nel video non va detto che si comincia così.
- **Mezzi pesanti del fronte**: uno da 2500 di massa a terra si muove a fatica. Meglio riprendere
  l'aereo o l'elicottero.
- **Riprese a basso FPS**: per i video serve la build Release (`tools/film.sh` la usa già) e il
  limite degli FPS a 60 in Opzioni > Video, così la registrazione a 60 fps non scatta.

## Dopo

- La miniatura: un fotogramma dall'apertura (il kart nel portale o il giardino).
- Il link al video nel README, nelle tre lingue.
- I commenti che arrivano finiscono in `TODO.md` ("From a player's comment").
