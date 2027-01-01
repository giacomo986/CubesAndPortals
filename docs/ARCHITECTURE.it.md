# Architettura

*[Read in English](ARCHITECTURE.md) · [Leia em português](ARCHITECTURE.pt.md)*

Come è fatto il codice oggi, e dove va una feature nuova. Il perché delle scelte grandi è in
[`DESIGN.it.md`](DESIGN.it.md); il perché delle piccole è quasi sempre nel commento in cima al file.

## Programmi e librerie

```
cnp_client ─┬─ cnp_script ─┬─ cnp_core
            ├─ cnp_net ────┘
            └─ raylib (solo sotto src/client/gfx e src/client/snd)
cnp_server ─── cnp_script, cnp_net, cnp_core      (nessuna GPU, nessuna finestra)
```

| Target | Cosa contiene |
|---|---|
| `cnp_core` | Tutto quello che non ha né socket né GPU: voxel, luce, mesher, mapgen, fisica, portali, registri, oggetti, ECS, media, protocollo e state machine delle sessioni |
| `cnp_net` | Quello che tocca il mondo esterno: transport ENet, cifratura, codec dei chunk, `ClientSession`, SQLite (`storage/world_db`) |
| `cnp_script` | Runtime Luau, `ModHost` (una VM per mod), event bus, codice che un mondo manda al client |
| `cnp_modpack_lib` | Il formato `.cnpmod` |
| `cnp_client` | Finestra, render, input, audio, HUD; gioco locale o connesso |
| `cnp_server` | Server headless |
| `tools/` | `cnp_api_gen` (binding), `cnp_modpack`, `cnp_bake_textures`, `cnp_netshape`, `cnp_clock_skew` |

## Regole che il codice rispetta

- **Niente raylib sopra `gfx.h`, `platform.h` e `snd.h`.** È quello che tiene aperta la
  migrazione a sokol. `src/core` non include mai niente di grafico.
- **Niente stato globale per mondo.** Tutto quello che appartiene a un mondo sta in una
  `Session` del client (`src/client/main.cpp`), e la `Scene` ne tiene più d'una: è così che un
  portale mostra un altro server.
- **Il server è l'autorità, ma non simula la fisica.** Il client muove il corpo e manda un
  claim; il server lo **verifica** (`check_move` in `core/physics/movement.h`, chiamata da
  `net/session.cpp`) e corregge. Scavi, piazzamenti, colpi, casse e craft li decide il server.
- **Una regola si scrive una volta.** Quando client e server devono essere d'accordo (quanto
  dura uno scavo, se una scatola è dentro un blocco, dove si nasce) la funzione sta in `core/` e
  la chiamano tutti e due.
- **Gli id si assegnano in ordine di registrazione; sul filo e su disco viaggiano i nomi.** Il
  client adotta la tabella dei blocchi del server; il file del mondo rifiuta una tabella diversa.
- **I media sono indirizzati per contenuto** (`core/media/content_hash.h`): il nome di un file è
  l'hash dei suoi byte, e la cache del client è una per tutti i mondi.
- **Il motore emette eventi e non ha regole di gioco private.** Proteggere una zona, sostituire un
  blocco, generare minerali: sono mod.

## Mappa di `src/`

### `src/core`

| Cartella | File principali |
|---|---|
| `voxel/` | `chunk` (32³, id + luce + verso), `mesher` (greedy, vertice 12 byte con luce morbida e direzionale), `mesh_pool` (meshing su thread), `light` (flood fill sole e blocchi), `raycast`, `dig` (lato client di uno scavo), `find` |
| `worldgen/` | `worldgen` (stage in ordine, una colonna di chunk alla volta; `world_hash`), `biome`, `noise`, `spawn` (davanti a un'apertura, sulla piazza, o su terra asciutta per un mondo survival) |
| `world/` | `columns` (quali colonne sono in memoria: blocchi, poi luce, poi lasciate), `daylight` (orologio del mondo; `sky_light_at`: sole e luna per il disegno), `modifiers` (ABM/LBM), `node_meta` (cosa ricorda una cella) |
| `registry/` | `node_registry` (blocchi), `node_shape` (scatole di un blocco, ruotate), `core_nodes` (i blocchi del motore), `model_registry` |
| `physics/` | `aabb` (box del giocatore contro il mondo; `TurnedWorld`, il mondo come lo vede un corpo che cade da un'altra parte), `down` (le sei direzioni in cui si cade, e come si passa da una all'altra), `player` (movimento del giocatore: input, gravità, collisione, passo), `movement` (limiti e validazione), `fall`, `rigid` (scatole che rotolano: un mondo Jolt per mondo ECS, i blocchi attorno a ogni scatola come terreno statico, ognuna urta solo il proprio; vicino a un portale piatto il foro tolto e il terreno dell'altro lato aggiunto, `RigidHole`; `core.mob_tumble`) |
| `portal/` | `portal_math` (near plane obliquo, clip plane), `portal_traverse` (dove esce un corpo, orientato come), `portal_clip` (taglio dei solidi), `portal_tuning` (i sei numeri di `config/portal.cfg`, e quelli propri di un'apertura piatta, `portal_tuning_of`); `portal_ray` (una linea di vista attraverso le aperture) |
| `item/` | `item_registry`, `inventory`, `container` (casse), `recipe`, `craft_grid`, `item_codec` (su disco) |
| `ecs/` | `components` (Flecs), `health`, `drop`, `mob`, `lua_ecs` (componenti e sistemi dei mod) |
| `media/` | `content_hash`, `media_set` (lato server), `media_cache` (lato client), `png`, `gltf`, `arm_way` (una mano tenuta fuori dal corpo fra due clip), `texture_pack`, `face_tiles`, `tile_bake` |
| `net/` | `protocol` (messaggi, versione, handshake), `session` (`ServerSessions`: tutto quello che il server fa con un peer, senza socket), `client_session`, `interest` (quali chunk e in che ordine), `chunk_codec`, `transport` (ENet), `crypto`, `bytes` |
| `storage/` | `world_db` (SQLite: chunk, casse, borse, metadati, migrazioni), `column_keeper` (le colonne che entrano, si illuminano e si lasciano; server e client da solo) |
| `ui/` | `panel` (pannelli dichiarati dai mod, layout e hit test) |
| `audio/` `diag/` `math/` | Attenuazione e toni; profiler e stack dump; vettori, matrici, frustum |

### `src/script`

| File | |
|---|---|
| `script.h`, `script_luau.cpp` | Il confine con Luau: VM, quote, interruzione, capability tolte prima che parta il mod, la tabella `script_host` di funzioni che il motore offre |
| `api.luau` → `api_generated.inc` | Le firme dell'API, **una volta sola**; il glue C++, `docs/api.d.luau` e `docs/API.md` sono generati (`cnp_bindings`) |
| `mod_host` | Carica `mod.conf`, versioni e dipendenze, una VM per mod, hot reload, `side = server/client/both` |
| `event_bus` | Eventi con schema, priorità, cancellazione |
| `world_code` | Il codice che un mondo manda al client: nome nei media, pacchetto, tabella host ristretta |

### `src/client`

| File | |
|---|---|
| `main.cpp` | `Session` (un mondo) e `Scene` (tutti i mondi), le funzioni host dei mod lato client (`make_client_host`), `run_interactive` (gioco locale), `run_network` (gioco connesso), `run_bench`, `run_dual_bench`, `run_soak`, `run_verify`, e `main()` con i flag; il menù del titolo e `serve_world` (un mondo proprio, sandbox o survival) |
| `gfx/` `snd/` | Unico punto che include raylib |
| `render/` | `world_render` (chunk e atlas), `portal_render` (target, ricorsione, `draw_closed`: la membrana dei portali chiusi e la sua apertura), `body_render`, `model_render` e `model_store` (glTF), `model_reader` e `model_pictures` (modelli letti e decodificati su un thread loro), `selection`, `mod_pass` (pass dei mod), `shaders.h` |
| `ui/hud.cpp` | Hotbar, borsa, pannelli, barra di scavo, avvisi |

### `src/server/main.cpp`

Flag, creazione del mondo (la regione attorno allo spawn, mod, file), le funzioni host dei mod
lato server, e il tick a 20 Hz: messaggi dei peer, step dei mod e dei sistemi ECS, ABM, colonne
generate o rilette attorno a chi c'è e lasciate dove non c'è nessuno, streaming dei chunk per
interest, entità, salute, tempo, porte fra server.

La **difficoltà** è un numero della stanza (`ServerState::difficulty`, 0 pacifico .. 3 difficile),
tenuto come `<file del mondo>.difficulty` così il menù del titolo lo legge e lo scrive senza server.
Pacifico ha solo due cancelli: lo spawn naturale salta e `host_spawn_mob` rifiuta un tipo che
`fights()`; accenderlo toglie quelli in giro. Facile e difficile scalano il limite di spawn e il colpo
che una creatura dà a un giocatore (il callback hurt di `step_mobs`). Quello che una mod fa nei suoi
combattimenti (assedi, il boss di un altare) lo chiede a `core.peaceful()`, e `core.mob_leave` dà i
drop di un tipo senza creatura. Le **regole** del mondo (`core.rule`) sono nomi e valori che l'engine
tiene in `<file del mondo>.rules` senza dar loro significato: ogni mod legge le sue.

**Il mondo non ha bordo.** Una colonna di chunk entra in memoria quando una sessione le arriva a
quattro colonne: dal file del mondo se c'è, dal generatore se no (core e stage dei mod, scritti
solo dentro la colonna). Ha la luce quando le otto attorno hanno i blocchi, e solo allora si
manda, si salva e la spazzano gli ABM. Esce dopo trenta secondi a più di otto colonne da tutte le
sessioni e da tutto quello che ci sta sopra (stack, mob, cose dei mod): se ha la luce la si tiene
nel file, o in memoria compressa se è cambiata e il file non c'è, e chi ne aveva i chunk riceve
`ChunksGone`. Queste regole sono una classe sola, `core/storage/column_keeper`, usata dal server e
dal client che gioca da solo; cambiano solo gli hook (quali stage, chi avvisare).

## Come scorre una partita

**Locale.** `cnp_client` genera il mondo con lo stesso `Mapgen` del server, carica i mod di
`mods/` nella `Session`, e `run_interactive` fa girare input, `player_update`, mod, meshing e
render nello stesso processo.

**Connesso.** `ClientSession::connect` apre la connessione cifrata e manda `Hello`. Il server
risponde con `Welcome`: seme, hash del mondo, feature, canali dei mod, tabella dei blocchi con
forme e modelli, limiti di movimento. Il client adotta la tabella, scarica i media che non ha,
carica il codice del mondo se non lo rifiuta, e da lì riceve chunk (canale `Chunk`, dove arriva
anche `ChunksGone` con quelli da lasciare), corpi
(`Entity`, non affidabile) ed eventi (`Event`); manda claim di posizione, scavi, piazzamenti,
colpi e click. I canali da `kModChannelBase` (6) in su sono dei mod.

**Attraversare.** Un portale locale sposta il corpo con `portal_traverse`; lo decide il server,
che manda un `Teleport` con la velocità d'uscita (`exit_velocity` in `core/net/session.cpp`): la
velocità d'ingresso girata dalla mappa, con l'energia pareggiata solo fra il punto d'ingresso
mappato attraverso la coppia e il punto d'uscita, mai fra le quote delle due aperture. Un portale verso un
altro server usa un ticket firmato: il client ha già una sessione da osservatore aperta su
quel mondo (per disegnarlo dentro l'apertura) e la promuove a sessione attiva. Se non può, il
server manda un `Redirect` e il client si riconnette.

**Stanze.** Un server può tenere più mondi sulla stessa porta (`--room`, protocollo 56):
ognuno è `serve_room` su un thread suo, e il `Router` passa a ogni stanza gli eventi dei
suoi peer. Una stanza alla volta tiene il lock comune (`TurnLock` in `src/server/main.cpp`)
e lo lascia solo mentre aspetta la rete; il lock si passa **nell'ordine in cui è stato
chiesto**, e una stanza in ritardo sui tick lo lascia comunque una volta per poll. Con un
`std::mutex` una stanza occupata (l'inferno che genera colonne) se lo riprendeva prima che
le altre si svegliassero, e i giocatori della pista restavano senza risposta per più di un
secondo. Ogni stanza scrive nel log quanto l'ha tenuto al massimo. Le bocche di una stanza (fino a
28 dal protocollo 116) sono le sue vie verso le altre.

## Come si disegna la luce

Il server calcola solo i livelli 0..15 (sole e blocchi, flood fill in `core/voxel/light.cpp`)
e li manda con i chunk; tutto il resto è del client, e il gioco (spawn, `core.light`) continua
a leggere i livelli e `daylight_at`.

- **Mesher** (`core/voxel/mesher.cpp`): per ogni angolo di faccia la media delle quattro celle
  che si toccano lì, già passata per `light_curve` (luminosità, non livello). La luce dei blocchi
  è girata verso la faccia: la direzione è la pendenza del flood fill (in salita verso la
  lampada), piena davanti, 0.6 di taglio, 0.25 da dietro (`kGrazing`, `kAway`, `kNormalBias`).
  Per questo lo snapshot ha due celle di bordo e non una. Un blocco luminoso illumina se stesso.
- **Shader del mondo** (`render/shaders.h`): cielo = visibilità del cielo × (ambiente per
  direzione della faccia + sole × N·L × ombra); poi il più chiaro fra cielo e lampade, × AO,
  su un minimo del 2% (`kLightFloor`).
- **Ombre** (`WorldRenderer::draw_shadows`): una shadow map ortografica attorno alla camera,
  ferma sulla griglia dei texel, con le foglie ritagliate dall'alfa dell'atlas. La disegna la
  vista principale e ogni vista dentro un portale per la propria camera virtuale, prima di
  aprire il proprio target (`gfx_shadow_create`: solo profondità, confronto in hardware).
- **Sole e luna** nel pass delle nuvole; **corpi e oggetti in mano** prendono la luce della cella
  (`WorldRenderer::cell_light`).
- **Classica** (`set_classic`, Opzioni → Video, Luce: classica): la formula di prima, dal byte di luce
  impacchettato che il vertice porta ancora; niente ombre né sole.

## Come si scelgono le impostazioni video

"Prova questo PC" (`PcTest` e `pc_test_*` in `src/client/main.cpp`) parte al primo avvio e da
Opzioni > Video. Misura il computer invece di cercarne i componenti in un elenco.

- **La scena** è sempre la stessa: un mondo inventato, largo quanto un server ne manda al massimo, con
  colline, alberi, vetri e un portale col mondo ridisegnato dentro, e un giro intero della telecamera in 3 s.
- **La misura** è il ventesimo più lento dei fotogrammi, aspettando la GPU (`gfx_frame_cost_ms`), con vsync
  e limite FPS spenti. Deve stare in 8 ms (`kPcBudgetMs`), metà di un fotogramma a 60 FPS: creature,
  altri giocatori e codice dei mondi non sono nella scena. Su una Radeon RX 5700 a 1920x1080 la piazza
  costava 3,7 ms a fotogramma e la scena 1,9 (2026-12-23).
- **La ricerca** parte da *alte*: sale finché ci sta, scende finché non ci sta. Se non ci sta niente, *minime*.

| Livello | Risoluzione | Distanza | Ombre | Portali | Nuvole | Tempesta |
|---|---|---|---|---|---|---|
| minime | metà finestra | 64 | no | bassi | no | semplice |
| basse | due terzi | 96 | no | bassi | leggere | semplice |
| medie | della finestra | 128 | no | medi | leggere | semplice |
| alte | della finestra | 256 | basse | medi | complete | semplice |
| massime | della finestra | 512 | alte | alti | complete | vortici |

Il rumore delle nuvole è una texture calcolata una volta sola all'avvio (`cloud_noise.h`), e *leggere* prende 6
campioni nello strato invece di 16. Calcolato nello shader, su quella RX 5700 a 1920x1080, un cielo pieno di
nuvole costava 3,06 ms; letto dalla texture 0,41, leggere 0,28. Ad *alte* questa prova, in una finestra da 1728x972, è passata da 2,86 a
1,45 ms a fotogramma (2026-12-26). *No* toglie anche sole e luna, disegnati nello stesso pass.

Non tocca mai modalità dello schermo, vsync, limite FPS, campo visivo, luminosità e gamma: sono gusti.
Non salva niente finché il giocatore non accetta, tranne al primo avvio, dove non c'è una scelta da
sovrascrivere. L'opzione `pc_tested` è scritta prima del primo fotogramma, così un driver che cade sulla
prova non la ritrova a ogni avvio; un file di opzioni senza quella riga viene da una versione precedente e
al suo proprietario non si chiede niente. In partita la prova è disegnata al posto del mondo e la
connessione continua. Il telefono ha la sua (`tune_frame`, [ANDROID.it.md](ANDROID.it.md)). I risultati
sono nel registro, sotto `graphics test:`. Va provata solo sullo schermo vero: un server X annidato (Xephyr)
disegna via software e i suoi numeri non valgono niente.

Da dove vengono le scelte: una misura dell'hardware che imposta livelli di qualità ([Epic](https://dev.epicgames.com/documentation/en-us/unreal-engine/scalability-and-device-profiles-in-lyra-sample-game-for-unreal-engine)); sempre la
stessa scena impegnativa, senza limite di FPS, sotto i due minuti ([Tom's Hardware](https://www.tomshardware.com/news/what-makes-a-good-game-benchmark)); prima si rinuncia alle ombre,
per ultima alla risoluzione ([GetRightPC](https://www.getrightpc.com/blogs/performance-and-optimization/graphics-settings-lower-first)). Gli 8 ms, i livelli e il ventesimo più lento sono numeri di questo progetto.

## Trappole già incontrate

Ognuna di queste è stata un difetto trovato giocando, e la regola sotto è quello che le impedisce
di tornare. Quando una modifica tocca una di queste, va verificata come dice la riga.

- **La GPU vede il mondo attorno a un'origine vicina all'occhio.** Lontano dal centro un float ha
  pochi bit dopo la virgola (un sedicesimo di nodo a un milione), e un vertice passato per una vista
  che gli toglie un milione andava a zigzag; le ombre venivano a scalini. `gfx_view_set` ricava
  dalla vista un'origine di rendering (l'occhio arrotondato a 4096, 0 vicino al centro) e carica
  `uView * T(O)`, `T(-O) * uModel` e i piani di taglio spostati (`client/gfx/gfx.h`). Quindi uno
  shader porta un punto del mondo a `uView` solo passando per `uModel`, e un uniform nello spazio
  del mondo calcolato dal renderer (un centro, un occhio, una scatola, una matrice) si sposta con
  `gfx_rel_point` / `RelView` dopo `gfx_view_set`. Verifica: `/tp 100000 1000000`, bordi dei
  blocchi dritti e ombre lisce (2026-12-07).
  La vista di una camera si fa con `view_look_to` (occhio in double): la sua copia esatta attorno
  all'origine viene annotata e usata al posto della traslazione in float. Camera, piani di taglio,
  piano obliquo e quadrati di un portale si calcolano dai centri delle aperture, esatti a ogni
  distanza. Verifica: un'apertura vicino allo spawn su una a un milione mostra quello che mostra una
  su x 192.
- **Un posto è un double ovunque tranne che sulla GPU.** `Vec3` è double; lo sono i corpi, le
  creature, gli oggetti a terra, la finestra d'interesse, i corpi di Jolt (`DOUBLE_PRECISION`, le
  forme float attorno al loro corpo), ogni posizione in rete (`f64`, protocollo 135) e una
  coordinata che un mod passa o riceve (il tipo `pos` di `script/api.luau`). `Mat4` resta float per
  la GPU e porta la sua traslazione esatta in `Mat4::t`, creduta solo finché arrotonda ancora a
  `m[12..14]`: `mat4_translate`, `mat4_multiply`, `mat4_invert` e `mat4_look_to` la tengono,
  `gfx_model_set_exact` e `RelView::place` la usano. Un nuovo float che tiene un posto, o un
  modello impostato con `gfx_model_set` da una matrice costruita, riporta il sedicesimo di nodo.
  Verifica: `-Wfloat-conversion` su un file cambiato, e una camminata e un passaggio di portale a
  `/tp 1000000.5 50 1000002.5` (2026-12-07).
  Il warning non vede due strade da cui torna: un `(float)` esplicito su una coordinata (la x di un
  mod, il `c.x + 0.5f` di un blocco) e un int sommato a un float (`x + 0.5f`), che arrotondano
  entrambi a 8 nodi a 1e8; né una chiave che impacca 21 bit di una coordinata assoluta (usare
  `Cell` + `CellHash`). Verifica anche: `grep -rnE "\(float\)\s*[a-z_.>-]*(x|z)\b" src` e
  `-Wconversion` per int verso float.
- **Un frustum si taglia attorno a un punto vicino all'occhio.** I piani estratti da una
  view-projection in float, lontano dal centro, perdono tutto per cancellazione (la normale del
  piano vicino è la differenza di due numeri vicini a 1): a 8,7e7 ogni chunk era scartato un frame
  e disegnato il successivo, e si vedeva il cielo. `view_proj(projection, view)`
  (`core/math/frustum.h`) fa il prodotto attorno all'occhio arrotondato a un nodo, dalla
  traslazione esatta della vista; `frustum_from`, `ViewProj::apply` e i test tolgono quell'origine
  in double. Ogni frustum, rettangolo di apertura e punteggio dei portali passa da lì, mai da
  `mat4_multiply(projection, view)`. Il rumore delle nuvole è periodico (una texture di
  1280 nodi che si ripete; deriva e vortici si avvolgono a 56320, sulla CPU in double), così il suo ingresso resta
  piccolo. Verifica: `/tp 12346500.5 60 -87653500.5`, girarsi: chunk disegnati mai 0, nuvole
  morbide (2026-12-07).
- **rlgl ci stacca lo shader alle spalle.** `rlSetBlendMode`, quando cambia modalità, prima
  disegna il batch di raylib, e se quel batch contiene qualcosa (testo di debug, 2D) finisce con
  `glUseProgram(0)`: il disegno successivo parte senza programma e non finisce da nessuna parte.
  `gfx_state_set` rilega `g.current_shader` subito dopo. Ogni nuova chiamata a rlgl che può
  svuotare il batch (`rlDrawRenderBatch*`, `rlSetBlendMode`, `rlSetShader`) tra il legare uno
  shader e il disegnare deve fare lo stesso. Sintomo: il vetro (il passaggio traslucido) che manca
  in certe scene e non in altre, direttamente e attraverso i portali (2026-11-02). Verifica: il
  vetro delle camere di prova con F3 acceso, e `tools/portallab.sh` `/lab view`.
- **Una rotazione aspetta con il suo blocco.** `core.set_facing` su una colonna che non accetta
  ancora scritture va in coda e si controlla quando viene applicata, sul blocco che c'è allora --
  mai sulla cella com'è prima (l'aria che una porta sostituisce). Sintomo: porte e pezzi di pista
  ogni tanto girati male. Verifica: il log del server di `tools/track.sh` su mondi nuovi non ha
  "is not a turn".
- **Un passaggio ha un solo punto del corpo.** I PIEDI per un pavimento (ci arrivano per primi),
  l'OCCHIO per una parete e per un soffitto (`crossing_point`, `core/portal/portal_traverse.cpp`).
  Misurato ai piedi, un soffitto portava prima la testa 1.6 dentro il blocco. Verifica: `/lab head`,
  un salto sotto il tetto attraversa.
- **L'uscita continua l'immagine.** `exit = trigger + view` (config/portal.cfg) vale per un
  passaggio con l'occhio. Da un pavimento a una parete l'occhio è ancora alla sua altezza sopra il
  piano, quindi l'uscita è dove l'immagine lo mostrava, fin dove un corpo sta nel nodo
  dell'apertura. Verifica: il salto tra dove l'apertura mostrava l'occhio e dove viene messo --
  0.01 da parete a parete, 0.92 da pavimento a parete (il resto è muro); una modifica che ne alza
  uno è una regressione.
- **Tra due aperture orizzontali la direzione resta** (`portal_carry_look`): segue la mappa solo
  l'inclinazione, e il rollio torna in piano (`settle_roll`, morbido, 0.25-0.6 s). A piedi lo
  sguardo non viene mai girato dopo un passaggio; solo l'orizzonte. Verifica: `/lab bounce`, la
  direzione resta quella di prima a ogni passaggio.
- **Un kart rimesso giù in corsa ha le ruote che girano.** Un passaggio o una correzione rifà il
  telaio (`make_vehicle`, uguale su client e server); ruote e motore partono alla velocità del
  telaio. Ferme, frenavano di 2 m/s un kart a 23 m/s e gli abbassavano il muso (2026-11-30).
  Verifica: `physics_box_test`, "a kart put down at speed".
- **Un corpo veloce chiede di passare con il punto in cui il passo ha attraversato.** Il passaggio da
  una bocca manda una posa che il mondo di là controlla contro la profondità dell'apertura
  (`in_portal_bounds`, 1 nodo per una cornice). Un kart a 25 m/s e 13 fps finisce il passo 1,9 m
  oltre il piano e la cornice A lo rifiutava; il client riporta la posa indietro lungo il passo,
  dentro l'apertura (2026-11-30). Verifica: `tools/track.sh --fresh --lap inferno:2`, nessuna
  riga "refused us".
- **Ogni spinta che il server manda va prima ammessa.** Un colpo (`net::Push`) va con
  `sessions.launch`: il client di un kart rimette giù il telaio alla velocità del colpo, e una
  rimessa più veloce del kart del server viene rifiutata. Il colpo di una creatura la mandava da
  sola, e un kart incastrato a un muro tra le creature veniva corretto a ogni colpo (2026-11-30).
  Verifica: ogni `net::Push{` in `src/server/main.cpp` ha un `launch` prima.
- **Il kart di un bot si spinge, non si rimette giù, e lo separa la mod, non il motore.** Il
  `"kart"` di `core.craft` avvolge il kart di un giocatore (vehicle.cpp). Rimesso giù per spingerlo
  (vehicle reset), tornava dritto e cadeva dalla parete del ring; `vehicle_push` aggiunge al telaio
  com'è. E la sagoma di machine.cpp, una scatola piana sul terreno, buttava i kart fuori dai loop:
  il motore non separa una macchina kart né ne spinge fuori un giocatore, lo fa `bumps` di
  track_game, lungo la strada quando un kart è inclinato (2026-11-30). Verifica: `tools/track.sh --fresh --lap ring::bots`,
  poche righe "put back" nel log del server.
- **La tabella degli id dei blocchi di una mod si riempie di nuovo a `core:world_ready`.** Una
  mod che cerca i blocchi di un'altra per nome al caricamento (`core.node_id`) riceve 0 per uno
  registrato da una mod caricata dopo. La tabella delle strade di track_game era vuota nella
  stanza dell'Inferno (inferno_track si carica dopo): ogni kart lì era fuori strada, un bot veniva
  rimesso giù di continuo e il rimesso-in-strada di un giocatore non trovava mai la strada
  (2026-11-30). Verifica: una gara con i bot sulla pista dell'Inferno, nessun "no road near".
- **Un controllo che non dice niente deve essere stato eseguito.** `tools/typecheck.sh` contava le
  righe con "TypeError"; dopo un aggiornamento di Luau il checker rifiutava l'opzione
  `--definitions`, stampava il suo modo d'uso, e lo script ha detto "0 type errors" per otto
  giorni (2026-11-22..30) mentre una globale non dichiarata entrava in track_game. Ora la
  lamentela del checker stesso lo ferma (uscita 2), e i 27 errori che ha poi trovato sono
  corretti. Verifica: `tools/typecheck.sh` su un file con `local x = NOT_A_THING` nomina "Unknown
  global".
- **Un kart tenuto su un loop a qualsiasi velocità è di un bot, mai di un giocatore.**
  `Player::wall_at_any_speed` (vehicle.cpp, la presa sulle pareti anche a passo d'uomo) la imposta
  solo il `"kart"` di `core.craft`; non viene mandata, e il server che rifà il kart di un giocatore
  la ha falsa. Su un giocatore sarebbe un kart corretto dal server per tutto ogni loop.
- **Un corpo remoto si disegna sull'orologio del server.** `glide` (`main.cpp` del client) percorre
  gli ultimi posti detti nei tick a cui si riferiscono, 0,06 s indietro, mai nei momenti in cui
  arrivano: con gli arrivi un corpo a passo costante era disegnato irregolare del 23-33%
  (2026-12-26). Ciò che un mondo disegna attorno a una creatura chiede `core.mob_pos`, che dà il
  posto disegnato e non l'ultimo detto; ciò di cui una mod manda il posto a ogni tick si disegna con
  `passo.luau` (wasteland), non rincorrendolo con un esponenziale.
- **Un giocatore è detto dove è arrivato a quel tick.** Dichiarazioni e tick sono entrambi venti al
  secondo su due orologi: `entities_for` porta avanti ogni giocatore dalla sua ultima dichiarazione
  con la velocità che aveva (`Session::pace`, 0,15 s al massimo, mai dentro un blocco solido), e chi
  guida dice quando la dichiarazione era vera coi passi guidati (`DriveShadow::own_at`): una letta
  tardi da un server occupato non sbaglia di mezzo metro. Prima un tick su dieci trovava il buggy
  fermo e il successivo lo vedeva saltare.
- **Il centro di un'apertura è il mezzo di un nodo.** Lungo il suo fronte, `Portal::center` è il
  centro di un nodo e l'immagine sta sulla faccia lontana di quel nodo (`plane` in
  `config/portal.cfg`). Un centro sul confine tra due nodi mette l'apertura mezzo nodo fuori dal muro
  e l'immagine mezzo nodo dentro: le porte del fronte erano così fino al 2026-11-08 e non ci si
  vedeva attraverso come si deve. Per un'apertura incassata, svuota quel nodo e dai un blocco al
  muro dietro. Verifica: le due porte della tribuna.
- **Una finestra è solo per gli occhi** (`Portal::view`, `core.portal_window`, protocollo 120).
  `view` 1 si guarda attraverso, 2 è ciò da cui guarda e non si disegna da nessuna parte; nessuna
  delle due è attraversata da corpi o creature né tiene un'esenzione del pavimento. Il server manda
  tutto ciò che l'estremità lontana copre in larghezza (`PlayerInterest::Window::radius`, e i corpi
  in `entities_for`); il client dà alla finestra un `PortalLink` e nessun posto in
  `linked_openings`. Verifica: sotto l'estremità lontana della miniatura del fronte il cielo è vuoto,
  e il vetro della tribuna sopra di essa tiene su il corpo.
- **L'apertura di una pistola dei portali è piatta** (`Portal::flat`, `core.portal_flat`,
  protocollo 138). Il vano di `config/portal.cfg` incolla le sue due estremità a `view` (un nodo)
  da dove le disegna, così il nodo di spazio davanti all'estremità lontana non è mai nell'immagine,
  e un corpo veniva tagliato in fondo al vano, dove non arrivava mai: un cubo spinto in un portale
  entrava intero e usciva intero (2026-12-20). Un'apertura piatta ha immagine, mappa, taglio, copia,
  passaggio e uscita su una sola faccia, a entrambe le estremità: `portal_tuning_of` ricava i suoi
  sei numeri da dove sta la faccia (`plane` e `trigger` 0.5 - f, `exit` 0.5 + f, `view` 2f, `clip`
  0) e ogni formula resta quella; l'uscita è lo specchio della mappa (`portal_traverse`), e così
  quella di una scatola che rotola (`cross_mobs`, quando il suo centro passa la faccia). Tra una
  camera e l'immagine non c'è più niente, quindi l'immagine è una scatola profonda 0,25 dietro la
  faccia, con l'altro luogo su tutte le sue facce (`build_opening`, lo "schermo spesso" di Lague);
  altrimenti il frame prima del passaggio mostrava il nodo vuoto. Ognuna è la faccia del nodo in cui
  sta il suo centro, sul lato davanti: i portali della pistola di chambers stanno 0,4 dentro il muro,
  quindi la faccia è quella del muro. Ciò che disegna un pass è tagliato e portato come un corpo
  (`core.render.model`; un `"field"` o un'`"aura"` è tagliato anch'esso alla faccia, vedi sotto), e a
  una scatola vicina a una di esse viene tolto il foro dal terreno e messo dietro questa faccia, con
  la mappa, il terreno davanti alla faccia lontana (`RigidHole`, come Portal di Valve costruisce un
  ambiente del portale in `CPortalSimulator`); ogni scatola urta solo il proprio terreno
  (`OwnGround`, un group filter di Jolt; perciò `rigid.cpp` è compilato senza RTTI, come Jolt), e
  scivola sulle giunture (`mEnhancedInternalEdgeRemoval`). Non fatto: ciò che esce dall'altra
  estremità non spinge le altre scatole lì (i "shadow clone" di Valve). Verifica:
  `tests/portal_math_test` "flat openings"; in chambers 04 un cubo spinto nel blu esce
  dall'arancione, uno lasciato a metà resta con una metà fuori da ciascuno, e un cubo tenuto
  davanti al blu è tenuto fuori dall'arancione (`core.portal_ray`).
- **Visto attraverso un'apertura piatta prima che lo dica il server, e nell'ordine giusto**
  (2026-12-20). Il server decide un passaggio una richiesta dopo il passo e risponde altrettanto
  tardi: per quei frame l'occhio stava un quarto di nodo dentro il pannello, poi scattava avanti.
  `through_before_told` (client) disegna il frame da dove l'immagine dell'apertura ha l'occhio
  appena il punto che passa (`portal_crossing_point`: l'occhio, e per un pavimento piatto ancora
  l'occhio, non i piedi) supera il trigger dentro il foro; i mod che chiedono dov'è il giocatore
  in quei frame (`core.player_pos`/`player_look`) hanno il posto mappato (`Scene::eye_through`),
  così un cubo tenuto non è disegnato al vecchio occhio. Vale qualunque altro mondo raggiungano le
  bocche della stanza: una condizione su `links_elsewhere()` lo spegneva in ogni stanza da cui
  escono le porte della pista, il flash di un cubo enorme a ogni passaggio in gioco e in nessun
  test. All'arrivo `ahead_of_crossing` tiene il posto dell'immagine, anche nel muro attorno a un
  foro piatto a parete, che `portal_traverse` permette (un anello di `SolidExemption`); le
  `floor_exemptions` del server arrivano a 2,5 sotto un pavimento piatto. Ogni pass, quello
  dell'occhio (`render_frame`) e l'immagine di ogni apertura (`render_into`): mondo, corpi,
  modelli dei mod, traslucidi, aperture, **poi la luce** (`core.render.fx`, `Scene::later_fx`,
  `PortalRenderer::set_after_openings`): la luce non scrive profondità, e un'apertura disegnata
  dopo la copriva. Un campo a metà è tagliato per pixel sulla sua sfera solo dentro il foro
  (`FxRenderer::Cut`), e il suo billboard è tirato verso la camera non oltre il lato tenuto,
  altrimenti il near plane dell'immagine lo mangiava. Il corpo del giocatore si vede attraverso
  le aperture (`Scene::own_part`), mai la sua copia attorno all'occhio. Verifica: chambers 04 con
  la pistola, entrando nell'arancione con un cubo tenuto, sotto `tools/track.sh`: nessun frame col
  cubo sull'occhio; il campo intero davanti a un portale, a metà e nell'immagine.
- **I corpi piccoli tengono la scatola sotto i piedi.** `body_box` alza la scatola al massimo di
  `altezza - min(0.1, altezza/2)`; il vecchio "altezza - 0.1" sotto i 0.2 di altezza diventava
  negativo e appendeva la scatola 8 cm sotto i piedi. Una creatura non è mai meno di 0.01 × 0.01
  (`size_mob_kind`, e la scatola di mira del client). Un'apertura che scala più piccola di una porta
  ha ogni profondità altrettanto più piccola (`portal_depth_scale`: vano, piano dell'immagine,
  punto di vista, taglio, innesco, uscita), o un occhio rimpicciolito sta in un tubo otto volte più
  profondo del buco e vede il cielo. La sua uscita fa stare il corpo, alla nuova taglia, dentro il
  buco lontano: un sedicesimo appena fuori centro usciva dalla porticina del giardino mezzo nella
  siepe, incastrato; e `ahead_of_crossing` del client mette il corpo dove lo mostrava l'immagine, dai piedi
  di prima del passo di quel frame (già fatto con le misure nuove del corpo, che arrivano
  appena prima del passaggio), a meno che lì non ci stia. Verifica:
  `/lab tiny`, le formiche del giardino sull'erba, fuori da G fuori centro e ritorno.
- **Una coppia che scala prende solo un corpo che può ridimensionare.** Quella che porterebbe la
  scala di un giocatore fuori da 1/32..4 (`kMinBodyScale`, `kMaxBodyScale`) non lo fa passare: il
  posto sarebbe della coppia e la taglia del limite. Verifica: un salto sulla teca del giardino
  resta sul vetro.
- **I raggi del cielo disfano proiezione e vista separatamente.** `kWaterSkyVS` applica
  `inverse(uView)` a `inverse(uProjection) * punto`. `inverse(P * V)` faceva vibrare le nuvole di
  0,82 blocchi a 1/16 mentre l'occhio si muove; così nella stessa prova in float resta 0,0000.
- **Niente piano vicino obliquo più vicino del piano vicino.** `portal_oblique_near` rinuncia
  quando la telecamera virtuale è più vicina al piano di taglio della destinazione del suo stesso
  piano vicino: un piano obliquo così vicino schiaccia la profondità e l'altro lato esce a righe,
  foglie e cielo alternati. Ciò che sta in mezzo lo taglia già il piano vicino. Una coppia che
  scala porta la telecamera così vicina per un sedicesimo di nodo del cammino dal lato grande, e
  ci cadevano dei fotogrammi (la porticina del giardino, "l'immagine flasha", 2026-11-07).
  Verifica: la porticina con l'occhio fra 40.016 e 40.04 (la sua faccia è a 40), nessuna riga;
  `portal_continuity` 0 pixel.
- **La fisica è scritta con l'alto in y, e un corpo che cade da un'altra parte viene portato in un mondo
  girato** (`core.body_gravity`, protocollo 142, 2027-01-01). Dentro un `TurnedWorld` il suo basso è di nuovo
  -y, quindi camminata, bordi, scale e funi non ne sanno niente. Chi chiede dove un corpo sta, si regge o si
  appende prende un `TurnedWorld`, mai un `World` e un `feet.y - 1`; la scatola nel mondo è `body_box_down`.
  Client e server cambiano basso allo stesso spostamento, il primo mandato con le regole nuove
  (`Session::down`): cambiandolo appena chiesto, i due misuravano lo stesso corpo in due modi. Tutto ciò che
  mette un corpo in un posto (`teleport`, un letto, un sedile, un mezzo) chiama `stand_upright`, perché quel
  posto va bene per chi sta dritto; un portale no. E un occhio non è mai piedi + 1,62: `net::eye_at`,
  `core.player_eye`. Verifica: `ctest -R "down|session"`, e la camera di prova 19 da porta a porta.
- **Una caduta finisce quando il corpo tocca terra, e lo dice `v.ground`** (`movement.cpp`). Prima finiva quando il
  corpo smetteva di scendere, e prima ancora veniva la domanda «è a un bordo?»: rispondeva sì il bordo dello stesso
  pavimento su cui si era atterrati, e così dalla 0.9.0 al 2027-01-01 nessun atterraggio in piano ha fatto male a
  nessuno, e nessuna prova ci cadeva sopra. Ogni cosa nuova che porta giù un corpo senza una caduta lo dice a
  `FallWatch` (`fall_reset`, `fall_lift`, `fall_carry`). Verifica: `ctest -R session`, e nel registro del server
  `fell N nodes, N points`.
- **La bocca di un portale resta tre secondi dopo l'ultimo giocatore vicino** (`kMouthKept` in
  `src/server/main.cpp`). Chi attraversa per un attimo non è in nessuna delle due stanze: restituite subito,
  le bocche di tutte e due sparivano e rinascevano, e la porta da cui si era appena usciti si apriva una
  seconda volta (2026-12-31). Verifica: entrare in casa e tornare, la porta è ancora aperta.
- **Niente legge un file sul thread che disegna.** Un modello lo trova, lo controlla e lo legge
  `model_reader`, che ne decodifica anche le immagini; alla scheda arrivano a strisce. Un limite di 3 ms a
  fotogramma non era servito, perché si guardava fra un modello e l'altro, e un modello ne prendeva fino a
  230. Si misura il fotogramma più lungo, non la media: la porta di casa è passata da 4 a 102 fps nel
  mezzo secondo peggiore, e da 242 a circa 16 ms nel fotogramma più lungo (2026-12-31).
- **La via più corta fra due pose può passare dalla pancia.** Le clip si mescolano per 0,2 s lungo la
  rotazione più corta, che dal fianco al piccone alzato attraversa il corpo. `arm_way` misura busto e braccia
  quando legge un modello e, quando comincia un passaggio, cerca il giro più piccolo attorno. Non si
  aggiusta una clip alla volta: il difetto non è nelle clip. Verifica: `ctest -R arm_way`;
  `cnp_arm_way_test --all` elenca quelli rimasti.
- **Una scena dedicata prima di un'ipotesi.** `tools/portallab.sh` costruisce casi di portale in
  cui ogni numero si può leggere (al sole, senza altre mod). Quando un difetto compare in un gioco
  ma non lì, la differenza tra i due è la causa: elencarla prima di cambiare qualcosa.

## Dove si mette una feature

| Cosa | Dove |
|---|---|
| Una funzione Lua nuova | La firma in `src/script/api.luau`; la funzione host in `src/server/main.cpp` e, se serve anche in locale, in `make_client_host` di `src/client/main.cpp`; due righe in `docs/MODDING.md` (e `MODDING.it.md`, `MODDING.pt.md`). `docs/API.md` si rigenera da solo |
| Un evento del motore | Lo schema fra gli eventi del motore (`define_core_events` nel client, la tabella degli eventi in `main()` del server) e l'`emit` nel punto in cui succede |
| Una regola di gioco | Prima chiedersi se può essere un mod. Se è del motore: la funzione in `src/core/`, chiamata dal server (`net/session.cpp`) e dal client locale |
| Un messaggio di rete | Struttura con `encode`/`decode` in `core/net/protocol.h`, `kProtocol` +1 con una riga che dice cosa cambia, gestione in `net/session.cpp` e `net/client_session.cpp`. Un decoder deve rifiutare input troncato: il test `protocol` lo prova |
| Un dato salvato | `core/storage/world_db`, con `kWorldSchemaVersion` +1 e una migrazione dal formato precedente (il test `migration`) |
| Contenuti (blocchi, oggetti, mapgen, mob) | Un mod in `mods/`, vedi [`MODDING.it.md`](MODDING.it.md) |
| Grafica | `src/client/render/`, attraverso `gfx_*`; se serve una primitiva nuova, in `gfx.h` e `gfx_raylib.cpp` |

## Mod che il gioco include

| Mod | |
|---|---|
| `spike` | Il mod dello spike M0: blocchi, portale che si muove |
| `beacons` | Pilastri luminosi pulsanti, con capability `os` |
| `guard` | Protegge la piazza dei portali cancellando `core:pre_place` |
| `palette` | Venti blocchi colorati e un pennello |
| `console` | Un pannello dichiarato in Lua |
| `chest`, `craft`, `tools` | Casse, ricette, attrezzi con livello e durezza |
| `steps` | Lastra, scala e un blocco disegnato come modello |
| `timber` | Tronchi orientabili, pioli sulla faccia cliccata, muschio con ABM/LBM |
| `cave`, `ore`, `trees`, `lakes`, `ruins` | Grotte collegate, minerali, alberi, laghi e torri diroccate come stage del mapgen, una colonna alla volta |
| `marks` | Segni dorati sopra chi ha una missione da dare (!) o il suo passo successivo (?): lo dicono le altre mod, con l'evento `marks:mark` |
| `depths` | Miniere abbandonate e cripte sotto terra, pianificate per regione e costruite una colonna alla volta |
| `portal` | Portali costruiti a blocchi: una cornice di `portal:frame` attorno a un buco d'aria, in piedi o coricata, apre un'apertura; tasto destro sulla cornice per il menù |
| `furnace` | Una fornace: il carbone fonde il grezzo in lingotti, la sabbia in vetro e il cibo; tiene l'esperienza della fusione e la dà a chi la apre (`furnace:xp`) |
| `creative` | Un inventario creativo su un pannello, col tasto C (`side = both`); chiede il permesso `creative` |
| `doors` | Porte a due blocchi, anche per chi trova una strada (`core.find_path`) |
| `mobs`, `robot` | Zombie, scheletri, il robot che fa da corpo al giocatore |
| `animals`, `pets` | Maiali, mucche, pecore, galline (cibo, lana, uova, pelle, allevamento); gatto, cane, canna da pesca |
| `armor` | Sedici pezzi d'armatura nei quattro slot indossati |
| `infernoportal` | Ossidiana e portale dell'inferno costruito a mano |
| `farm` | Zappa, terra arata, grano in quattro stadi, pane, gambi di anguria e zucca |
| `bed` | Letto: rinascita; di notte ci si sdraia e con tutti a letto è l'alba, non con mostri vicini (`core.player_spawn`, `core.set_time`, `core.monsters_near`) |
| `screwdriver` | Cacciavite: gira un blocco già piazzato (`core.node_turns`) |
| `compact` | Blocchi da nove lingotti, gemme o polveri |
| `cinnabar` | Polvere, leva, pulsante, torcia, ripetitore, comparatore, lampada, pistoni, observer, hopper; il circuito si risolve in Lua con una coda di cambi ritardati |
| `torches`, `cane` | Torce; canna da zucchero sulle rive, carta, libri |
| `hunger` | Fame con saturazione ed esaurimento, barra disegnata dal mod (`side = both`) |
| `enchant` | Esperienza e tavolo da incantamento con estrazione a sorte e indizio (`side = both`) |
| `falls` | Stivali anticaduta, con cui nessuna caduta costa niente, e la regola `fall_damage`; collegato nei mondi fatti di salti, che li mettono addosso a chi arriva |
| `gravity` | Pannelli su cui si cammina su per un muro e sul soffitto, e stivali che fanno di un muro un pavimento (`core.body_gravity`); ce l'hanno anche le camere di prova, con un collegamento alla stessa cartella |
| `gates`, `keys`, `grave` | Le porte dei mondi (sulla piazza, o in un mondo survival i siti sparsi e le loro bocche); le sette chiavi, gli slot e il protocollo dei livelli dietro i siti; la tomba della borsa in un mondo senza piazza |

Un mondo con un modo di gioco suo sta in `games/<nome>/`, con `mods/` e `textures/`
da passare al server (`worlds/` resta ignorata: è dove una partita lascia i suoi
salvataggi). `games/yafps`: l'arena FPS del fork precedente, riscritta —
`yafps_core` (blocchi, arena come stage, movimento) e `yafps_game` (`side = both`:
bersagli, colpo deciso dal server, HUD). `games/track`: la pista coi kart a tempo.
`games/inferno`: caverne di scoria, lava, fortezze, brute, wraith e cinder.
`tools/track.sh` le serve tutte e tre da un solo server, come stanze del sandbox.
