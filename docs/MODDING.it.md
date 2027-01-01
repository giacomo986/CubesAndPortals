# Scrivere un mod

*[Read in English](MODDING.md) · [Leia em português](MODDING.pt.md)*

Fare un add-on fuori dal gioco, passo per passo per ogni tipo: [la guida agli add-on](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/GUIDE.it.md).

Stato: M2 in corso. Questo documento descrive quello che **funziona oggi**, non
quello che è previsto; per il piano completo vedi `DESIGN.md` §5 e §6.

Un mod è una directory dentro `mods/` con due file:

```
mods/beacons/
    mod.conf      <- il manifest
    init.luau     <- il codice
```

Nessuna toolchain. `init.luau` è un file di testo che si apre in un editor e
gira. `--!strict` in cima abilita i tipi, ma non è richiesto (DESIGN.md §5.5).

---

## mod.conf

Formato `chiave = valore`, righe che iniziano con `#` sono commenti.

| chiave | default | significato |
|---|---|---|
| `name` | — (obbligatoria) | nome del mod, e namespace dei suoi blocchi |
| `version` | `0.0.0` | `1`, `1.2` o `1.2.3`; quello che manca è zero |
| `api` | la più vecchia servita | numero intero della API mod per cui il mod è scritto |
| `description` | vuoto | una riga |
| `entry` | `init.luau` | file caricato |
| `enabled` | `true` | `false` = presente ma non caricato |
| `capabilities` | vuoto | elenco separato da virgole, vedi sotto |
| `depends` | vuoto | mod che devono essere caricati prima, con o senza versione |
| `memory_kb` | 32768 | tetto dell'heap della VM |
| `interrupt_budget` | 2000000 | safepoint per singola chiamata |
| `rooms` | — | `all`: un mod del giocatore dato a una stanza di un server si carica anche in tutte le altre; oppure un elenco di nomi di stanze, `backrooms, pocket`: anche in quelle (vedi sotto) |

**Una chiave sconosciuta è un errore di caricamento, non un avviso.** Scritto
`capabilties = os` per sbaglio, il mod non parte: un manifest che si legge come
"nessuna capability" per via di un refuso è esattamente il modo in cui un
sistema di permessi finisce per mentire.

Una directory senza `mod.conf` non è un mod che ottiene tutto: non è un mod.

**`rooms = all`.** I mod del giocatore (`--user-mods`) vanno alle stanze a cui sono dati: un mondo
avviato dal menù del titolo li dà al sandbox e alle sale tascabili, così un mod fatto per il sandbox
non gira nell'arena o sulla pista. Uno che dice `rooms = all` -- una specie di un add-on, che va
disegnata in ogni mondo in cui il giocatore entra -- il server lo carica anche in tutte le altre
stanze, quel mod soltanto (`--add-mod DIR`, che scrive da sé): il resto della cartella resta dove è
stato dato, e un mod che il mondo spegne (`--no-mod`) non viene portato. Il log dice
`server: mod 'lizard' in every room (rooms = all)`.

Un elenco di nomi al posto di `all` (`rooms = backrooms` o `rooms = backrooms, sandbox`, i nomi che
dà `core.room()`) porta il mod solo nelle stanze nominate, avviate ora o dopo; il log dice
`server: mod 'incontro_vela' in the rooms backrooms as well`. Un nome vuoto, o `all` dentro un
elenco, è un errore del manifest.

---

## Versioni

`version` è **tre numeri**, non una stringa libera: `1`, `1.2` e `1.2.3` sono
tutte versioni, e quello che non è scritto vale zero. Tutto il resto — una
lettera, un componente vuoto, un quarto numero — è un errore di caricamento.

Il motivo è che una versione serve per essere **confrontata**. Come stringa
`1.10` viene prima di `1.9`, che è il contrario di quello che chiede chi scrive
`>= 1.9`.

### `depends`, con o senza versione

```
depends = spike >= 0.2, guard
```

Un nome da solo significa "qualsiasi versione", ed è quello che ogni `depends`
di questo repository voleva dire prima che le versioni fossero confrontabili.
Gli operatori sono cinque: `>=`, `>`, `=`, `<=`, `<`. Spazi a piacere:
`spike>=0.2`, `spike >=0.2` e `spike >= 0.2` sono la stessa cosa.

Due rifiuti diversi, perché sono due problemi diversi:

```
mod 'beacons' not loaded: depends on 'spike', which is not loaded
mod 'beacons' not loaded: depends on spike >= 2.0.0, and the one loaded is 0.2.0
```

Il primo manda a installare un mod, il secondo ad aggiornare quello che c'è.
Dire il primo quando la verità è il secondo è un pomeriggio perso.

### `api`, cioè per quale motore è scritto il mod

`api` è **un numero intero**, non una versione. Dice per quale versione della API
mod il mod è stato scritto. Questa build ne serve due, `api = 1` e `api = 2`, e
rifiuta qualsiasi altra:

```
mod 'futuro' not loaded: written for mod API 3, and this build serves 1 to 2
```

| `api` | cosa cambia |
|---|---|
| 1 | una chiamata che risponde sì o no risponde **1 o 0** -- e in Luau 0 è vero, quindi va confrontata: `core.loaded(x, y, z) == 1` |
| 2 | le stesse chiamate rispondono **true o false**: `if core.loaded(x, y, z) then`. `docs/api.d.luau` le tipizza così (`flag` in `src/script/api.luau`, una nota sotto ciascuna in [API.md](API.md)) |

Un mod scritto per la 1 continua a caricarsi e a ricevere numeri. Portarlo alla 2 è la riga `api` e
ogni confronto con 1 o 0 di quelle chiamate -- il type checker li elenca tutti, come "Cannot compare
unrelated types 'boolean' and 'number'".

Un mod che non lo dichiara viene preso per la **più vecchia** che questa build
serve. È l'unica assunzione che non possa promuovere di nascosto un mod vecchio
su una API nuova: il giorno in cui la più vecchia servita sale, quel mod viene
rifiutato e gli viene detto di dichiarare cosa vuole, invece di fallire alla
riga 40.

La riga di log lo dice, e dice anche quando non gliel'ha detto nessuno:

```
mod 'cave' 0.1.0 (api 2) loaded, capabilities: none
mod 'vecchio' 0.1.0 (api 1, assumed) loaded, capabilities: none
```

La stessa regola vale al reload: un `mod.conf` modificato in una API che questa
build non serve **non** viene caricato, e continua a girare la versione di prima.

---

## Cose che accadono alle celle da sole

Due tipi, e non sono la stessa cosa:

```lua
-- ABM: ogni `interval` secondi, ogni cella caricata che contiene uno di questi
-- blocchi ha una probabilità di uno su `chance` che l'azione parta.
core.register_abm("timber:moss", {"timber:log"}, 2.0, 4, function(cell)
    core.set_block(cell.x, cell.y, cell.z, MOSSY)
end)

-- LBM: una volta per cella corrispondente **quando il chunk viene caricato**, e
-- mai più. È quello che serve per sistemare un mondo scritto da una versione
-- vecchia del mod.
core.register_lbm("timber:clean", {"timber:mossy_log"}, function(cell)
    core.set_block(cell.x, cell.y, cell.z, LOG)
end)
```

L'azione riceve **una tabella** — `cell.x`, `cell.y`, `cell.z`, `cell.id` — che
è la forma di ogni handler di questo engine, da un evento a uno stage di mapgen.
L'elenco dei blocchi può essere una tabella o una stringa sola.

**Si registrano mentre il mod carica**, come `core.register_mapgen`: chiederne
uno da un handler di tick è rifiutato, perché sarebbe un modificatore che non
gira mai. Un nome già preso è rifiutato, e ABM e LBM condividono lo spazio dei
nomi. Un `interval` non positivo o una `chance` sotto uno sono rifiutati. Un
blocco che nessun mod ha registrato **disabilita** quel modificatore e lo dice
in log nominando il nome: un ABM su un blocco che non esiste spazzerebbe il
mondo per sempre senza trovare niente.

**Cosa costa, e perché non può far tardare il tick.** Un mondo da 512 sono 512
chunk e 16,7 milioni di celle. Un ABM non le legge: ogni chunk porta un bit per
id di blocco *modulo 64*, quindi un chunk che non può contenere i blocchi
dell'ABM viene saltato con un AND. Quello che resta viene letto cella per cella,
e ogni step ha un **budget di 2 ms**: se la spazzata non ci sta, si ferma dov'è
e riprende al tick dopo, e l'intervallo riparte solo da una spazzata
**finita**. Un mod che chiede più di così gira più lentamente di quanto ha
chiesto invece di far tardare il server, e il log lo dice:

```
modifiers: 3 action(s) over 262144 cell(s) in 0.008 s, 0 sweep(s) still going
  timber:moss           3 fired of     262144 tested, 0.008 s
```

**Determinismo.** La probabilità è un **hash** di seme, numero della spazzata e
coordinate della cella, non un generatore il cui stato dipende da come il budget
ha tagliato la spazzata. Due run dello stesso seme fanno la stessa cosa, e i
chunk si visitano in ordine ordinato per lo stesso motivo.

**Un'azione che va in errore costa il suo mod**, come un handler di evento, e
quel modificatore non viene più chiamato. Gli altri continuano nello stesso
step.

**Quello che un LBM non garantisce:** se il budget finisce a metà dei
modificatori di un chunk, quel chunk torna in coda e quelli che avevano già
girato ci girano di nuovo. Un LBM va scritto in modo che girare due volte su una
cella già sistemata sia innocuo — che è cosa vuol dire «caricamento» per un
modificatore che può essere interrotto.

---

## Blocchi che si girano

Un blocco dichiara **cosa significa** il byte di orientamento della cella, e
non significa niente se non lo dichiara:

| `turn` | valori | cosa è |
|---|---|---|
| — (niente) | 0 | non si gira |
| `upright` | 0..3 | quarti di giro attorno alla verticale: una cassa, una fornace |
| `facedir` | 0..23 | una qualsiasi delle ventiquattro orientazioni di un cubo: un tronco coricato, una scala |
| `wallmounted` | 0..5 | la **faccia** verso cui punta il davanti: una scaletta, un cartello |

```lua
local LOG = core.register_node("timber:log", 126, 92, 54, true, 0, "facedir", 0, 1.6, "wood")
core.set_block(x, y, z, LOG)
core.set_facing(x, y, z, 12)     -- coricato lungo x
```

`facedir` è `asse * 4 + giro`, dove l'asse dice **dove finisce il +Y del
blocco** — 0 +Y, 1 +Z, 2 -Z, 3 +X, 4 -X, 5 -Y — e il giro sono quarti di giro
attorno a quel nuovo alto. **0..3 sono esattamente i quattro giri che
esistevano**, perché l'asse 0 non inclina niente: ogni byte in ogni file di
mondo mantiene il significato che aveva. L'ordine degli assi è quello di
`param2` facedir dell'engine di partenza, che è l'engine da cui questo progetto viene: una
convenzione già provata, presa perché è buona. Il layer di compatibilità per cui
era stata scelta non si fa più (DESIGN.md §7.5), e l'ordine resta comunque questo
— cambiarlo adesso vorrebbe dire riscrivere il byte di ogni cella girata in ogni
file di mondo.

`wallmounted` è un **indice di faccia** in quest'ordine: 0 +X, 1 -X, 2 +Y,
3 -Y, 4 +Z, 5 -Z. Una cella che nessuno ha girato vale 0, cioè +X; il
piazzamento scrive sempre la faccia cliccata, quindi lo si vede solo su una
cella scritta con `core.set_block` e mai girata.

**Il piazzamento dà quattro giri, non ventiquattro.** Un blocco `upright` o
`facedir` messo giù da un giocatore si gira verso di lui, dalla sua
**posizione** (il server ha quella e non lo sguardo); un `wallmounted` punta
fuori dalla faccia che è stata cliccata. Le altre venti orientazioni esistono
per un mod — `core.set_facing` — e per l'attrezzo che gira una cella già
piazzata (`mods/screwdriver`).

**Un byte che il blocco non ammette viene rifiutato**, non mascherato: una
cassa girata a 7 è un errore di chi scrive il mod, e `core.set_facing` lo dice
in log con il nome del mod. Al disegno, una cella con un byte che il suo blocco
non ammette si disegna **non girata** invece di leggere fuori da una tabella.

**L'id non cambia mai.** Un blocco che si gira è **un** blocco: l'id che
`register_node` ha restituito è quello che c'è nel mondo comunque sia girato,
quindi un handler confronta `ev.id` direttamente.

**Le parti si girano con lo stesso giro delle facce.** Un blocco fatto di scatole
(`core.node_box`) coricato ha le scatole ruotate dalla stessa matrice che decide
quale immagine va su quale faccia: forma e immagini non possono dissentire su
come è messo.

---

## Un mod in più file: `require`

Il file d'ingresso di un mod (`init.luau`) può affidare parti di sé ad altri file dello stesso mod:

```lua
local ricette = require("@self/ricette")  -- da init.luau: ricette.luau, accanto
local ui      = require("@self/ui")       -- ui.luau, o ui/init.luau se ui è una cartella
local strada  = require("../strada")      -- da un file dentro ui/: quello sopra
```

Ogni file è **un chunk a sé**, quindi ha le sue 200 variabili locali: il limite che Luau mette al
corpo principale di un chunk, e che un mod lungo raggiunge (`mods/villagers` l'ha raggiunto). I file
condividono le variabili globali del mod e la sua VM: la stessa quota, lo stesso budget, lo stesso
`core`.

**Un secondo file rallenta tutto il mod.** Con un file solo Luau chiama `math.*` e `bit32.*` per una
scorciatoia; il primo `require` la toglie a tutti i file del mod. Dividere `games/inferno` ha portato le sue
colonne da 79 a 143 ms, alcune oltre il budget di interrupt: il mod veniva spento mentre si giocava, lontano
dallo spawn (2026-12-29). Un mod con un `core.register_mapgen` pesante resta in un file solo, con blocchi
`do ... end` per risparmiare variabili locali.

- **I percorsi sono quelli di Luau** (require-by-string): `./` e `../` dal file che chiede, `.luau`
  aggiunto, una cartella vuol dire il suo `init.luau`, e **`@self/` per "dentro di me"**: da un
  `init.luau` la sua cartella, da `a.luau` la cartella `a/`. Un editor che conosce Luau li segue
  anche lui. **Da un `init.luau` scrivete `@self/`**: Luau ora legge `./` lì come la cartella sopra,
  quindi `require("./x")` nel gioco si carica (il motore l'ha sempre letto come accanto al file, e
  continua a farlo) e in un editor è "Unknown require". Un percorso senza `./`, `../` o `@self/` è
  rifiutato: non c'è altro posto dove cercare.
- **Un file eseguito per quello che fa** -- registra, riempie una tabella condivisa -- **finisce con
  `return nil`**. Il motore prende il niente per `true` in ogni caso; il type checker si rifiuta di
  fare `require` di un file che non restituisce esattamente un valore.
- **Solo dentro la cartella del mod.** Un percorso che ne esce è rifiutato, comunque sia scritto.
- **Un file gira una volta sola.** Il secondo `require` riceve quello che ha ricevuto il primo: quello
  che il file ha restituito con `return` (`true` se non ha restituito niente).
- **Due file che si chiedono a vicenda** mentre girano ancora tutti e due sono un errore che nomina
  il file, non una tabella costruita a metà.
- **Modificare un file richiesto ricarica il mod** come modificare il suo ingresso.
- Viaggia: un pacchetto, e il codice che un mondo manda alla macchina di un giocatore, sono l'intera
  cartella.
- **Un file può essere un link** a uno di un altro mod, ed è così che due giochi condividono il
  sorgente: il `battle.luau` dell'assalto è un link a quello del fronte
  (`games/front/mods/front_game/battle.luau`), e tutti e due fanno `require("@self/battle")`. Si
  legge attraverso il link, e si impacchetta -- e arriva alla macchina di un giocatore -- col nome
  che ha nel mod. Ogni mod ne ha comunque una copia sua: si condivide il testo, non una tabella.

## Un mod come un file solo

Una directory non è una cosa che si possa dare a qualcuno: niente dice quali
file ne fanno parte, niente dice che sono arrivati tutti, e niente si può
controllare prima di eseguire il Lua di un altro. Un **pacchetto** è quel file.

```sh
cnp_modpack pack   mods/ore            # ore-0.1.0.cnpmod, dal mod.conf che c'è dentro
cnp_modpack list   ore-0.1.0.cnpmod    # cosa contiene, e se è integro
cnp_modpack unpack ore-0.1.0.cnpmod ./ore
```

Un `.cnpmod` messo nella cartella dei mod si carica come una directory:

```
mods/
    cave/                 <- una directory
    ore-0.1.0.cnpmod      <- un pacchetto
```

Il motore lo verifica **intero**, lo scompatta in una cartella di appoggio e da
lì in poi è un mod come gli altri — stesso manifest, stesso ordine, stessi
rifiuti. Mezzo mod è peggio di nessun mod: registrerebbe metà dei suoi blocchi e
lascerebbe un mondo pieno di quelli, e chi lo guarda non può sapere quale metà.

Il formato, per intero, sta in [`src/modpack/mod_package.h`](../src/modpack/mod_package.h).
Quello che conta sapendo scrivere mod:

- **Il nome del mod non è scritto sul pacchetto**: sta nel `mod.conf` dentro,
  che è l'unico posto da cui si legge un manifest. Il nome del *file* lo decide
  il tool a partire da lì. Un nome fuori è un nome che può mentire.
- **Un pacchetto è canonico**: i file sono ordinati per percorso e i loro byte
  sono contigui, quindi impacchettare due volte lo stesso mod dà lo stesso file
  byte per byte. Misurato: `mods/ore` dà lo stesso `.cnpmod` a ogni giro.
- **Un percorso che esce dal mod è rifiutato** — `..`, un percorso assoluto, una
  barra rovesciata, due punti — e lo è tre volte: quando il pacchetto si scrive,
  quando si legge e quando si scompatta.
- **Cosa non c'è dentro**: i file che iniziano con un punto, a ogni livello. Un
  `.git` non fa parte di un mod.
- **Un pacchetto non si ricarica a caldo.** L'hot reload guarda i tempi di
  modifica dei file scompattati, che non cambiano: si edita una directory, si
  spedisce un pacchetto.
- **Due mod non possono avere lo stesso nome.** Un pacchetto accanto alla
  directory dello stesso mod sono due copie che registrano gli stessi blocchi:
  la seconda viene rifiutata dicendo da dove viene la prima.

---

## Capability

Luau parte già molto più piccolo di Lua: **non esistono** `io`, `package`,
`loadstring`, `dofile`, `os.execute`, `os.getenv`. Non c'è niente da rimuovere
perché non c'erano. Quello che resta e che un mod non ottiene per default:

| capability | cosa concede | stato |
|---|---|---|
| `os` | `os.clock`, `os.date`, `os.difftime`, `os.time` | concessa |
| `debug` | la tabella `debug` | concessa |
| `native`, `exec`, `fs:read <dir>`, `net:http <host>` | — | **rifiutate**: questa build non le concede a nessuno |

Una capability sconosciuta è un errore di caricamento. Una dichiarata ma non
concedibile è un errore di caricamento **con il nome dentro il messaggio** — non
un caricamento riuscito con una sorpresa a runtime.

Le globali non concesse vengono **rimosse dalla tabella globale prima che la
sandbox venga congelata** e prima che una riga di mod giri. Non sono nascoste né
vuote: sono assenti. Un mod può verificarlo da sé:

```lua
assert(os == nil, "questo mod non ha dichiarato os")
```

`os` è dietro una capability perché il tick deve poter essere deterministico per
seed + input (DESIGN.md §5.7), e un mod che legge l'orologio non lo è.

---

## Una VM per mod

Ogni mod ha la sua `lua_State`, la sua quota di memoria e il suo budget di
interruzione. Le conseguenze sono verificate da `tests/script_isolation_test.cpp`
(gira in `ctest`, senza GPU):

- Un mod che va in **loop infinito** viene interrotto (`script exceeded its
  interrupt budget`) e disabilitato. Gli altri continuano a girare **nello stesso
  tick**. Capita anche a uno il cui lavoro è soltanto lungo: tante ricerche di un lotto nello stesso tick
  spegnevano gli abitanti. Il lavoro che può crescere va in una coda e si fa un pezzo a tick, in una coroutine
  (`find_lot` in `mods/villagers/land.luau`).
- Un mod che **esaurisce la memoria** riceve un errore Lua, non fa morire il
  processo. È la lezione del mondo 512 di M1, dove l'OOM killer arrivò prima.
- Le **globali non sono condivise**: due mod possono avere entrambi `elapsed` e
  `on_step` senza vedersi.
- Un mod che fallisce viene disabilitato una volta, non ritentato ogni frame.

Il timeout di 60 s sul test non è burocrazia: se l'interrupt smette di scattare,
il test non fallisce — gira per sempre dentro il `while true do end` del mod
cattivo. Verificato mettendo a zero quel budget.

---

## Ordine di caricamento

Alfabetico, poi riordinato per `depends`. Serve davvero: `beacons` viene prima di
`spike` in ordine alfabetico, e alla prima esecuzione con due mod
`core.node_id("spike:copper")` ha restituito `0`. Con `depends = spike` restituisce
l'id giusto.

Una dipendenza assente è un rifiuto che la nomina. Un ciclo non blocca il
caricamento: i mod coinvolti vengono rifiutati uno per uno, ciascuno dicendo cosa
stava aspettando.

### I mod del giocatore

Oltre a `mods/` del gioco, un mondo avviato dalla schermata del titolo carica i mod nella
cartella dei mod del giocatore -- `~/.cubes-and-portals/mods`, nascosta nella home, su Linux e macOS,
`%APPDATA%/cubes-and-portals/mods` su Windows -- cartelle o file `.cnpmod`, solo nella sua
sandbox (i mondi tematici sono del gioco). Un server prende lo stesso con `--user-mods DIR`. Le
due cartelle sono **un solo insieme**: un mod lì può avere `depends` su uno del gioco, e un mod
con il nome di uno del gioco viene rifiutato, dicendo da dove viene il primo.

Un mondo può avere mod suoi e spegnere quelli globali. Nella cartella del mondo
(`~/.local/share/cubes-and-portals/worlds/<mondo>/`):

```
mods/             <- mod solo di questo mondo, come sopra
mods.conf         <- off = un_mod, altro_mod
```

La stessa riga `off = ...` in `~/.cubes-and-portals/mods.conf` (accanto alla cartella dei mod)
spegne un mod in ogni mondo. La pagina **Mod** del launcher scrive tutti e due: elenca i mod del
gioco (sola lettura), i tuoi ovunque e quelli di un mondo, dice cosa serve a ciascuno e cosa
chiede, li spegne o li accende, li toglie, e ne aggiunge uno trascinato sulla sua finestra (una
cartella o un `.cnpmod`), copiato o, per una cartella su cui si lavora, collegato.

**Altre cartelle di mod.** La pagina **Percorsi** del launcher tiene delle cartelle i cui mod si
caricano in ogni mondo come i tuoi -- un checkout di add-on, per esempio -- una per riga in
`~/.cubes-and-portals/mod_paths`; il gioco dà ognuna al mondo che avvia come un `--user-mods` in più.
Una cartella dentro una di queste che non ha né un `mod.conf` né un `.luau` (un texture pack, un
`.git`, le `mods/` di una stanza) viene saltata senza dire niente, dal launcher come dal server.
Percorsi apre anche la cartella dei tuoi mod, i tuoi mondi e il log del gioco.

**Due copie dello stesso mod.** Lo stesso mod raggiunto due volte -- un link nella tua cartella dei
mod a una cartella che sta anche in un percorso, una copia vecchia accanto a una nuova -- si carica
una volta, scelto allo stesso modo dal server e dal launcher (`mod_copy_wins`): quello del gioco
sempre; altrimenti la versione più nuova; altrimenti la cartella data per prima (la tua, poi
Percorsi, poi quella del mondo). Il log del server dice
`mods: 'decor' is here twice: 0.2.0 <percorso> loads, 0.1.0 <percorso> is left out`, o per un link
`... is a folder already given (...), loaded once`; la pagina Mod del launcher segna la copia lasciata
fuori con `!` e quella che si carica con `(si carica; una copia resta fuori)`, e la sua pagina nomina
l'altra. Un mod trascinato su Mod il cui nome è già nella cartella di quella vista non viene aggiunto
accanto: **Sostituisci** toglie prima la copia vecchia (`cnp_launcher --add-mod PERCORSO --replace`
senza finestra).

Un mod spento è nominato nel log (`mod 'x' left out by this world`) e non viene caricato; un
server lo prende come `--no-mod NOME`, e `--user-mods` più di una volta. I suoi blocchi già nel
mondo diventano segnaposto magenta finché non viene riacceso, e poi tornano quelli di prima.

---

## Hot reload

Modifica un file di un mod e salva: entro mezzo secondo il mod viene ricaricato,
**senza riavviare il gioco e senza rigenerare il mondo**. `F5` forza il reload di
tutti i mod.

Cosa garantisce il reload:

- **Il codice nuovo gira, quello vecchio sparisce.** VM nuova, globali nuove.
- **Una versione che non compila non ti costa il mod.** La VM nuova viene
  costruita e fatta girare *prima* che la vecchia venga distrutta: se fallisce,
  continua a girare la versione che funzionava, e l'errore va in log.
- **Gli id dei blocchi restano gli stessi.** Il mondo è pieno di quei blocchi;
  rinumerarli vorrebbe dire riscrivere ogni chunk.
- **Un blocco che il mod non definisce più diventa orfano**: id conservato,
  texture magenta acceso, ancora solido (nessuno deve cadere attraverso un
  pavimento che c'era). Lo stesso patto che fanno i classici giochi a blocchi.
- **Le capability non si allargano da sole.** Il manifest viene riletto e
  rivalutato: aggiungere `capabilities = native` e salvare fa fallire il reload,
  non lo concede.
- **Gli altri mod non vengono toccati**: stessa VM, stesso stato, nessun tick
  perso.

### Stato che sopravvive al reload

```lua
function on_save(): string
    return tostring(counter)      -- il mod decide cosa sia il suo stato
end

function on_load(state: string?)
    counter = tonumber(state) or 0
end
```

Una stringa, non una tabella: un serializzatore generico dovrebbe avere
un'opinione su funzioni, cicli e userdata, e sarebbe sbagliata su tutte e tre.
Il limite è 64 KB, e superarlo è un errore — non un troncamento silenzioso.

---

## Event bus tipizzato

Lo schema di un evento si **dichiara**. Emettere un campo sbagliato è un errore
che nomina il campo, non un `nil` che qualcuno legge tre handler dopo.

```lua
core.event.define("guard:alarm", {
    fields = { x = "number", y = "number", z = "number" },
    cancellable = false,
})

core.event.on("core:pre_place", 10, function(ev)
    if ev.x >= 36 and ev.x <= 46 then
        ev.cancel = true                       -- annulla
    elseif ev.id == core.node_id("core:grass") then
        ev.id = core.node_id("core:stone")     -- modifica
    end
end)

core.event.emit("guard:alarm", { x = 40, y = 21, z = 40 })
```

Tipi ammessi nei campi: `number`, `string`, `boolean`. Tre, non uno qualunque:
un bus che trasporta qualsiasi cosa è un bus il cui schema non significa niente.

- **Priorità**: numero, default 0, si esegue dal più basso al più alto; a parità
  vince chi si è registrato prima. Dichiararla è il punto — l'ordine di
  caricamento non è un ordine.
- **Annullare** ferma gli handler *successivi*. Chi veniva prima ha già parlato.
- **Modificare** il payload lo cambia per gli handler dopo **e per il motore**:
  `core:pre_place` con `ev.id` riscritto piazza il blocco riscritto.
- **Cross-VM**: un mod emette, un altro ascolta, nessuno dei due chiama l'altro.
- Un handler che va in errore **disabilita il suo mod e basta**: l'evento
  prosegue verso gli altri handler.
- Ascoltare un evento che nessuno ha dichiarato è un errore di caricamento che
  lo nomina. Ridichiarare l'evento di un altro mod è rifiutato.
- Un evento emesso vuole **tutti** i suoi campi (`event 'gates:ask' takes 5 field(s), got 4`).

### Eventi del motore

Il core usa lo stesso bus, con gli stessi schemi, senza percorsi privilegiati
(DESIGN.md §6.3).

| evento | campi | annullabile |
|---|---|---|
| `core:pre_place` | `x, y, z, id, player` | sì |
| `core:placed` | `x, y, z, id, player` | no |
| `core:pre_break` | `x, y, z, id, player` | sì |
| `core:broken` | `x, y, z, id, player` | no |
| `core:ui_click` | `panel, id, player, text` | no |
| `core:used` | `x, y, z, id, player, held` | sì |
| `core:tick` | `dt` | no |
| `core:hit` | `player, target, damage, killed` | no |
| `core:watched` | `x, y, z` | no |
| `core:world_ready` | — | no |
| `core:net_message` | `player, mod, text` | no |
| `core:command` | `player, name, args` | no — solo al mod che l'ha dichiarato |
| `core:page_open` | `player, page` | no — solo al mod che ha registrato la pagina |
| `core:page_action` | `player, page, id, text` | no — solo al mod che ha mostrato la pagina |
| `core:input` | `action, player` | sì — solo su un client |
| `core:far_moved` | `index, x, y, z, axis, sign, half_w, half_h` | no — solo su un server a stanze |
| `core:arrived` | `player, from` | no — solo su un server; un portale l'ha portato dentro con un biglietto del server amico `from` (col nome dato da /friend) |
| `core:fed_message` | `server, mod, text` | no — solo su un server, solo al mod con quel nome, nella prima stanza; `core.fed_send` sull'amico `server` |
| `core:died` | `player, x, y, z` | no — solo su un server; il corpo è già tornato al letto o allo spawn, x y z è dove è morto |
| `core:hurt` | `player, damage` | no — su un server e in un mondo da soli; il colpo di una creatura o una freccia ha raggiunto quel giocatore, `damage` prima dell'armatura |
| `core:burst` | `x, y, z, nx, ny, nz` | no — solo su un server; una palla di fuoco di una creatura è scoppiata sul blocco a x y z, sulla faccia con normale nx ny nz |

`core:used` è un click destro su un blocco a portata, **con qualsiasi cosa in
mano**. Nomina il blocco colpito, non la faccia accanto, ed è emesso **prima**
del piazzamento: un handler che mette `ev.cancel = true` ha **reclamato** il
click, e il piazzamento dietro non avviene. È così che un baule si apre con un
blocco in mano invece di costringere a posarlo — e senza quel `cancel` lo stesso
click aprirebbe il baule e costruirebbe sopra. Con **Shift** premuto e un blocco
in mano che si può posare, `core:used` non viene emesso: il click piazza e basta,
anche contro un baule o un tavolo.

`held` è quello che chi ha cliccato **aveva in mano**, per nome, vuoto a mani
vuote — e `id` è il blocco **cliccato**. Un pedestal che leggeva `id` per sapere
cosa gli veniva offerto stava leggendo sé stesso. Il click è l'unico momento in
cui il motore sa cosa c'è in mano: `Inventory` tiene uno slot selezionato, ma sul
server viene scritto solo quando un piazzamento riesce, quindi fra due
piazzamenti è lo slot dell'ultimo e non la mano. Per questo `held` sta
sull'evento e non è una chiamata `core.held_item(player)` che risponderebbe con
qualcosa di vero un po' di tempo fa.

`text` è quello che il giocatore ha scritto in un campo (`core.ui_field`) quando
ha premuto Invio, `""` per un bottone: testo di un client, fino a 128 byte, da
trattare come non fidato.

`player` è chi l'ha fatto: un numero da ripassare a `core.ui_show` per mettere
un pannello su **quello** schermo e su nessun altro. Un mod non se lo inventa e
non tiene una tabella di giocatori. Nel client in un solo processo il campo c'è
lo stesso e vale sempre lo stesso valore, così un mod scritto per un server gira
lì senza sapere dove sta.

`core:tick` è l'hook di tick per chi preferisce sottoscriversi invece di
definire una globale `on_step`. Dal 2026-10-06 arriva anche al codice di un mondo
sulla macchina di un giocatore collegato, una volta per frame col suo `dt` (un
orologio da mostrare, un primo messaggio al server appena c'è); `on_step` e il
resto restano del server. Un mod `both` che registra un tick solo per il server lo
mette dentro `if serving`. Un emit senza handler costa una ricerca hash e
un vettore vuoto.

`core:world_ready` è **dove va messo tutto ciò che guarda il mondo**, e non è
una comodità. Un mod si carica **prima** che il file del mondo venga aperto — il
file viene controllato contro la tabella dei blocchi *finale*, quindi non si può
aprire finché ogni mod non ha registrato i suoi — perciò un mod che legge il
mondo mentre si carica sta leggendo quello che ha fatto il mapgen, non quello
salvato. Un clock che leggeva il proprio conteggio al caricamento leggeva zero
ogni volta, e vedendo che non c'era niente ricostruiva sopra ciò che stava per
essergli caricato addosso. `core:world_ready` è il motore che dice: adesso il
mondo è quello che sarà. Viene emesso una volta sola, e anche su un server senza
file del mondo — un mod che lo aspetta non deve aspettarlo per sempre.

Quello che un mod ha conservato con `core.storage_set` è l'eccezione: viene letto dal file *prima*
che le mod si carichino, quindi un mod lo trova mentre si carica -- `mods/home` decide lì se il
terreno di una stanza è del motore (`core.mapgen_core`, solo durante il caricamento) -- e quello che
scrive in quel momento viene salvato.

`core:net_message` è quello che è arrivato **sul canale di un mod** — vedi
`core.net` più sotto. Il campo `mod` è il canale riletto come nome. L'evento
arriva **solo agli handler del mod di quel canale** (dal 2026-09-25): un messaggio
mandato da `hunger` non lo sente `enchant`. Prima arrivava a tutti, e sul client
le barre di `mods/hunger` e `mods/enchant` si scambiavano i valori.

`core:hit` è un colpo di un giocatore **andato a segno** su un corpo (una
creatura, un'entità di un mod con salute): `target` è l'id del corpo, quello che dà
`core.spawn_mob` e che prendono `core.body_player` e le chiamate `core.mob_*`, `damage` i
punti tolti, `killed` se era l'ultimo. Emesso dopo il fatto, sul server e nel
client che è server di sé stesso. `mods/hunger` lo conta come fatica,
`mods/enchant` come esperienza per un'uccisione.

`core:far_moved`: un'apertura di un'altra stanza dello stesso server, che porta
all'apertura `index` di questo mondo, è stata spostata con `core.portal_place`;
gli altri campi sono la sua nuova forma. Arriva all'inizio del tick successivo.
Serve a spostare anche questo capo (`games/inferno` costruisce così il telaio
corrispondente). Un server su un altro indirizzo non lo sente. Le colonne attorno
a ogni apertura vengono sempre generate, anche senza giocatori vicini.

`core:watched` è una scrittura su una cella che il mod ha chiesto di osservare con
`core.watch_cell` — vedi più sotto. Arriva all'inizio del tick successivo, una
volta per cella per tick.

`core:died`: un giocatore è morto a `x, y, z` ed è già stato rimesso al suo letto o allo spawn, con
la borsa ancora addosso (`ServerSessions::kill_body` dice perché); un mod che vuole che una morte
costi qualcosa la prende qui (`mods/grave`, `core.bag_to_container`).

Limite noto: se una versione di un mod chiama `define` e poi fallisce il
caricamento, lo schema modificato resta. Gli handler no — quelli vengono tolti
con la VM che li aveva registrati (senza quel passaggio il processo va in
segfault al primo emit dopo un reload; verificato).

---

## L'API disponibile oggi

**Riferimento completo: [API.md](API.md)** — generato, con firme, tipi e default.
Per il type checker dell'editor: [api.d.luau](api.d.luau). Il repository è già impostato:
`.luaurc` rende ogni file `--!strict`, e `.vscode/settings.json` punta l'estensione Luau Language
Server (luau-lsp) a `docs/api.d.luau` -- aprite la cartella e l'editor mostra quello che riporta
`tools/typecheck.sh`. Un altro editor con luau-lsp prende lo stesso file come file di definizioni.

```lua
core.set_block(x, y, z, id)
core.get_block(x, y, z) -> id | nil  -- nil: la sua colonna non è in memoria
core.register_node(nome, r?, g?, b?, solido?, luce?, girevole?, livello?, durezza?) -> id
core.node_id(nome) -> id            -- 0 se non esiste
core.node_name(id) -> nome
core.set_facing(x, y, z, giro)      -- 0 .. core.node_turns(id) - 1
core.node_turns(id) -> n            -- 1, 4, 6 o 24: quanti giri ha quel blocco
core.loaded(x, y, z) -> bool       -- 0: colonna non in memoria, get_block risponde nil
core.light(x, y, z) -> 0..15        -- luce ora: dei blocchi, o del cielo per l'ora
core.get_facing(x, y, z) -> giro
core.set_portal(indice, x, y, z)    -- sul server: le aperture del mondo, solo mentre i mod caricano
core.portal_open(x, y, z, asse, verso, giro, mezza_l, mezza_a, colore?) -> id|-1  -- sul server, quando ascolta: -1 prima, riprovare; quanti se ne vuole: le 40 aperture vanno ai più vicini ai giocatori
                                    -- colore: com'è chiusa finché non porta da nessuna parte: 0 verde (fissa, default), 1 blu, 2 arancione (portal gun)
core.portal_close(x, y, z) -> 0..15|-1                             -- per centro, non per indice
core.portal_move(id, x, y, z, asse?, verso?, giro?) -> bool         -- a ogni tick: si muove (disegnata fluida, attraversata relativa a lei); nuovo piano/giro o salto > 4 la mette lì
core.portal_move(id, x, y, z, -1, 0, -1, nx, ny, nz, ux?, uy?, uz?)   -- girata liberamente: fronte n, alto u, in ogni verso; può girare a ogni tick
core.portal_scale(id, on?) -> bool   -- le due estremità di una coppia di taglie diverse: chi passa esce scalato di alta/bassa (un giocatore che porterebbe oltre 1/32..4 non passa)
                                     --   (giocatori, creature e scatole che rotolano, sempre tra 1/32 e 4 della loro specie)
core.body_scale(player, s?) -> bool  -- un corpo grande 1/32..4: riquadro, gradini, occhio, velocità, gravità, portata, disegnato così
core.body_size(player) -> s         -- quanto è grande ora (body_scale, un portale che scala); 0 per nessuno
core.portal_link(a, b) -> bool       -- a e b portano l'una all'altra; b = -1 scollega a
core.portal_window(a, b) -> bool     -- una finestra, a senso unico e solo per gli occhi: a mostra ciò che b guarda, b non si disegna da nessuna parte, non si attraversa nessuna delle due (con portal_scale su entrambe: una miniatura)
core.portal_flat(id, on?) -> bool    -- un portale in un muro: immagine, taglio, copia e passaggio sulla faccia del suo nodo (entrambe le estremità; vedi sotto)
core.portal_ready(x, y, z) -> bool   -- sulla macchina di un giocatore: ciò che sta oltre l'apertura lì è tutto pronto da guardare (vedi sotto)
core.portal_ray(x, y, z, dx, dy, dz, len) -> (x, y, z, dx, dy, dz, through, at)  -- una linea di vista che prosegue attraverso le aperture che incontra
core.log(messaggio)
core.play_sound("mod:cosa", x, y, z) -> bool  -- a tutti nel mondo; file mods/<mod>/<cosa>.ogg sul client
core.sound_loop("mod:cosa", x, y, z, range?, gain?) -> id|0  -- in loop finché non lo si ferma; lo sente anche chi entra dopo; si sente attraverso portali e finestre come core.play_sound; si ferma per tutti quando il mod che l'ha avviato va in errore, viene ricaricato o chiude
core.sound_loop_move(id, x, y, z) -> bool      core.sound_loop_stop(id) -> bool

core.take_item(player, nome, quanti?) -> presi   -- fino a `quanti`, dice quanti
core.give_item(player, nome, quanti?) -> entrati -- quello che non entra resta al mod
core.bag_to_container(player, x, y, z) -> spostati  -- le 36 caselle della borsa, così come sono, in un contenitore

core.players() -> { id }                         -- chi ha un corpo in questo mondo
core.player_pos(id) -> (x, y, z) | nil           -- i PIEDI, o niente se non c'e'
core.player_name(id) -> nome                     -- "" se non c'e'; resta uguale a un rientro, l'id no
core.player_look(id) -> (dx, dy, dz) | nil       -- dove guarda, lunghezza 1
core.player_tilt(id) -> (pitch, roll, dx, dy, dz) | nil -- come sta il kart che guida (il fantasma di games/track)
core.player_place(id, x, y, z, dx?, dy?, dz?) -> bool  -- sposta e gira un corpo, come un portale
core.ride(id, host, x?, y?, z?) -> bool         -- seduto sul corpo di host; host 0 = scende
core.monsters_near(x, y, z, r) -> n              -- creature che combattono entro r
core.mob_health(id, hp) -> bool                 -- la salute di una creatura e il suo massimo
core.mob_life(id) -> (hp, whole) | nil          -- quanto resta a una creatura: la barra di un boss
core.world_height() -> n                        -- la prima cella sopra la cima del mondo (64, o --world-top)
core.raycast(x, y, z, dx, dy, dz, max?) -> (bx, by, bz, distanza) | nil

core.meta_set(x, y, z, chiave, valore) -> bool   -- valore vuoto = cancella
core.meta_get(x, y, z, chiave) -> stringa        -- "" se non c'è niente
core.storage_set(chiave, valore) -> bool         -- del mod, nel world file; vuoto = cancella
core.storage_get(chiave) -> stringa              -- "" se non c'è niente
core.shared_storage_set(chiave, valore) -> bool  -- lo stesso, uno per tutte le stanze (sempre del mod)
core.shared_storage_get(chiave) -> stringa
core.notice(player, testo) -> bool              -- una frase sullo schermo; 0 = tutti
core.chat(player, testo) -> bool                -- una riga nella chat (T); 0 = tutti
core.command(nome, aiuto, perm?) -> bool       -- dichiara /nome; arriva come core:command
core.has_perm(player, perm) -> bool            -- il ruolo del giocatore arriva a perm?
core.role(player) -> stringa                     -- guest, player, helper, moderator, admin, owner
core.is_muted(player) -> bool                   -- la sua chat è bloccata (/mute)?
core.page_register(nome, titolo, perm?) -> bool -- una pagina che /page NOME apre
core.page_show(player, nome, markup) -> bool    -- mostra una pagina a un giocatore

core.find_nodes(x1,y1,z1, x2,y2,z2, nome) -> { x,y,z, x,y,z, ... }

core.register_mapgen(nome, fn)                   -- al caricamento, non dopo
core.terrain_height(x, z) -> y                   -- il suolo secondo il generatore
core.water_level(x, z) -> y                      -- fin dove sta l'acqua: 18 sul mare, un lago in quota il suo;
                                                 -- il suolo dove la colonna è asciutta, 0 senza generatore
core.biome(x, z) -> nome                         -- il clima della colonna, secondo il generatore:
                                                 -- core:plains/desert/tundra/peaks, o dove il suolo sta
                                                 -- rispetto al mare: core:ocean/sea/river/lake/beach,
                                                 -- o core:gorge
core.seed() -> n                                 -- il seme del mondo (i suoi 31 bit bassi), ovunque
core.plaza() -> lo, hi | nil                     -- i limiti della piazza, nil in un mondo senza
core.world_spawn() -> x, y, z | nil              -- dove arriva un giocatore
core.node_liquid(id, opacità?) -> bool          -- ci si nuota dentro, e ci passa la luce

core.container_take(x, y, z, item, quanti?) -> presi  -- da un contenitore, dal primo slot

core.ecs.component(nome, { "campo", ... })       -- campi numerici, dichiarati
core.ecs.phase(nome, ordine)                     -- un punto nel tick, e un numero
core.ecs.system(nome, fase, componente, fn)      -- fn(batch), una volta per molte
core.ecs.spawn(componente, x, y, z) -> id | nil
core.ecs.set(id, campo, valore) -> bool          -- "x"/"y"/"z" o un campo del mod
core.ecs.get(id, campo) -> numero | nil
core.ecs.kill(id) -> bool
core.ecs.clip(id, nome) -> bool                  -- una clip del suo modello; "" la ridà al movimento
core.ecs.wear(id, slot, modello, tinta) -> bool  -- vestita come core.mob_wear veste un lavoratore; il suo stesso modello indossato è la vernice (protocollo 132)
core.ecs.livery(id, giocatore) -> bool          -- l'aspetto di un giocatore: la sua specie e i suoi colori; 0 lo toglie (protocollo 133)
core.ecs.box(id, mezza, alta) -> bool            -- quanto è grande per un colpo
core.ecs.count(componente) -> quante

core.net.open() -> canale | nil                  -- al caricamento, non dopo
core.net.send(player, testo) -> bool             -- 0 = tutti in questo mondo

core.render.pass(nome, ordine, fn)               -- solo su un client
core.render.box(x, y, z, w, h, d, r, g, b, a)    -- solo dentro un pass
core.render.model(id, x, y, z, yaw?, scala?, pitch?, roll?, dissolve?, alpha?, tint?, clip?, tempo?, clip2?, tempo2?, misura?, addosso?)   -- un modello del mondo, solo dentro un pass; in posa da una sua clip a quel tempo
core.render.fx(tipo, x, y, z, misura?, r?, g?, b?, a?, t?, x2?, y2?, z2?)   -- un effetto di luce, solo dentro un pass
core.render.camera(id, x, y, z, yaw?, pitch?, fov?, still?)   -- l'immagine di una telecamera, disegnata ogni tanto (still: una volta)
core.render.camera_drop(id)                      -- e dimenticata
core.render.slice(id, x, y, z, nx, ny, nz, radius, r?, g?, b?, depth?)   -- modelli a metà in uno squarcio: non disegnati oltre; (id) da solo lo toglie
core.render.blocks(id, x, y, z, yaw?, scale?, w?, h?, l?, blocks?)   -- un corpo di blocchi, con texture e luce come il mondo, in ogni momento; (id) da solo lo toglie
core.render.screen(id, x, y, z, yaw?, w?, h?, plain?)   -- l'immagine di una telecamera su un rettangolo, solo dentro un pass
core.render.mirror(x, y, z, yaw?, w?, h?)                -- uno specchio, solo dentro un pass
core.render.text(text, x, y, z, yaw?, size?, r?, g?, b?, a?, max_w?, max_h?)   -- scritte nel mondo, solo dentro un pass
core.render.camera_read(id)                      -- la sua ultima immagine, 64 x 64 in base64 ("" se non ancora)
core.render.photo(id, dati)                      -- una telecamera fatta di quell'immagine, mai disegnata
core.render.player(x, y, z, yaw?, scala?, pitch?, roll?, alpha?, clip?, tempo?, clip2?, tempo2?, misto?, alto?, chi?, indossa?)   -- l'aspetto di un giocatore (specie, colori, extra, ciò che indossa), a mani vuote, in posa con una clip del modello del giocatore; `alto` gli allunga le ossa, 0 com'è, 1 la copia più alta di games/soglia; `chi` 0 è questo giocatore, altrimenti l'id di uno che si vede; `indossa` un altro modello portato sopra
core.render.as_player(creatura, sì?, alto?, largo?, spesso?)  -- una creatura disegnata, su questa macchina, con l'aspetto di questo giocatore sopra le sue clip: ognuno combatte contro sé stesso (games/soglia); largo e spesso, 1 se non detti, la appiattiscono: a 0,02 è un foglio
core.render.world_pieces(pezzi?)                 -- i blocchi di questo mondo disegnati a pezzi, ognuno spostato, girato e ingrandito tutto insieme: una lista piatta, 16 numeri a pezzo, x0, z0, x1, z1 (il terreno che prende, a ogni altezza) e tre righe da quattro (dove va un punto). Quello che non sta in nessun pezzo non si vede; senza niente il mondo torna com'era. Solo i blocchi interi, e solo da vedere: corpi, blocchi con un modello, ombre del sole e il terreno su cui si cammina restano dove sono. Si chiama quando cambia, 256 pezzi al massimo (games/soglia, alto_piega.luau)
core.render.own_body(x, y, z, yaw?, scala?, pitch?, roll?)   -- il corpo di questo giocatore com'è adesso, vestito, dipinto e in posa, con ciò che guida, disegnato ancora altrove; girato come fa render.model
core.render.eye() -> x, y, z, qui, lx, ly, lz    -- dentro un pass: l'occhio nel mondo disegnato (da un portale, il suo capo lontano; qui false allora) e dove guarda
core.render.time() -> secondi                    -- l'orologio di questa macchina, per animare ciò che un pass disegna (un mondo visto da un portale non riceve tick)
core.overcast(quanto)                            -- cielo e nuvole grigi, 0..1: il meteo (mods/weather)
core.sky_flash(quanto)                           -- la luce di un fulmine su terra e cielo, in questo frame
core.sky_eclipse(quanto)                         -- il sole nero in un anello, cielo e terra scuri, 0..1
core.sky_cosmos(quanto, x, y, z)                 -- altri universi per cielo e un pianeta tagliato in due da quella parte, 0..1
core.cloud_sea(base, top)                        -- le nuvole del cielo di nuovo tra queste altezze: un mare sotto le isole (games/skies)
core.node_foliage(id, on?)                       -- un blocco che prende il colore della stagione
core.foliage(r, g, b, quanto)                    -- il colore della stagione sul fogliame, 0..1
core.node_up_face(id, r, g, b)                   -- la sua faccia in su, per chi guarda, di un colore
core.world_glow(r, g, b)                         -- la luce minima di questo mondo, un colore 0..1: fioco, non nero (l'inferno, yafps)
core.mist(r, g, b, thickness, top, bank)          -- una nebbia su questo mondo, con un banco più fitto sotto una quota (secca)
core.mist_beam(x, y, z, dx, dy, dz, degrees, reach, r, g, b) -- il fascio di un faro, che si vede nella nebbia; uno alla volta, reach 0 lo spegne
core.mist_shade(slot, x, y, z, radius)           -- una palla che ferma quel fascio e fa ombra dietro di sé; 1..8
core.mist_light(slot, x, y, z, reach, r, g, b)   -- una lampada o un fuoco che si muove, con il suo alone; 1..8
core.light_beam(x, y, z, dx, dy, dz, portata, angolo, r, g, b)  -- il fascio della torcia di questo giocatore su blocchi e creature; portata 0 lo spegne

core.hud.pass(nome, ordine, fn)                  -- sullo schermo, una volta per frame
core.hud.text(x, y, testo, size?, align?, r, g, b, a)
core.hud.rect(x, y, w, h, r, g, b, a)            -- solo dentro un hud pass
core.hud.image(nome, x, y, w, h, a)              -- un PNG dei media del mondo
core.hud.camera(id, x, y, w, h)                  -- cosa vede una telecamera di core.render.camera, sullo schermo
core.hud.item(nome, x, y, lato)                  -- il quadrato di un oggetto, come nella borsa
core.hud.mouse() -> x, y                         -- il cursore, in frazioni dello schermo

core.event.define(nome, { fields = {...}, cancellable = bool })
core.event.on(nome, priorità?, funzione) -> ref
core.event.emit(nome, { campi }) -> annullato
```

`register_node` restituisce l'id assegnato: **un mod non vede mai un numero che
non ha chiesto**, e nessuna parte del motore sa più qual è l'id della pietra.
Registrare due volte lo stesso nome restituisce lo stesso id — è l'aggancio su
cui poggia l'hot reload.

**L'immagine di un blocco o di un oggetto** è `<mod>_<nome>.png` (i due punti un trattino basso,
32 x 32), con `_top`, `_bottom` e `_side` per facce sue. Il server la cerca nel texture pack del
mondo, poi in quello di riserva, e per ultimo **accanto all'`init.luau` della mod**: una mod da fuori
del gioco si porta dietro le sue immagini (`decor` in CubesAndPortals-addons). Un blocco che nessuno
ha disegnato è cotto dal suo colore.

`on_step(dt)`, se definita come globale, viene chiamata una volta per frame;
`on_save`/`on_load` servono al reload. Un mod senza `on_step` non paga niente
per frame se non la ricerca della globale.

`meta_set`/`meta_get` sono **quello che una cella ricorda**: sopravvive alla
chiusura del mondo, e sparisce quando la cella diventa aria — rompere un blocco
si porta via il suo stato, così il blocco piazzato dopo non eredita quello di
prima. Cambiare *id* invece non lo cancella: un pulsante che passa da su a giù è
la stessa cella con lo stesso stato.

**Stringhe, e solo stringhe**, di proposito. Un pedestal che salva l'id 41 sta
salvando qualunque cosa voglia dire 41 la prossima volta che il mondo si apre,
perché gli id sono assegnati in ordine di registrazione; un **nome** sopravvive
all'aggiunta di un mod. Chi vuole un numero scrive `tostring` e legge `tonumber`,
che è una conversione che si vede. Limiti: nome del campo 1–64 byte, valore ≤ 256
byte, 16 campi per cella, 65536 celle per mondo — rifiutati, non troncati, con il
motivo nel log.

`storage_set`/`storage_get` sono **quello che un mod ricorda**, non legato a una
cella: stringhe sotto un nome, solo del mod che le scrive, salvate nel world file
con i chunk (solo le chiavi cambiate). Il file si legge dopo che i mod hanno
caricato, quindi si rilegge da `core:world_ready` in poi. Senza world file, e nel
client che gioca da solo, durano finché il processo gira; il codice che un mondo
manda al client non ne ha (0 e ""). Limiti: chiave 1–64 byte, valore ≤ 4096 byte,
4 MiB di chiavi e valori per mod (fino al 2026-09-28 erano 1024 chiavi). `games/track` ci tiene il giro migliore di ogni giocatore
(`best:<nome>`) e la classifica (`board`).

`shared_storage_set`/`shared_storage_get` sono lo stesso, ma **uno per tutte le
stanze** del server: nel world file della prima (`--room`, il sandbox), che ogni
stanza legge e scrive. Ci va quello che è del giocatore ovunque sia -- la fame
(`hunger`), l'esperienza (`enchant`), le chiavi viste (`keys`), il contatore che
numera gli zaini (`backpack`) -- e non quello che è di un posto (un letto, un
tavolo), che resta in `storage_set`. Un valore tenuto in memoria va riletto
quando il giocatore torna: nel frattempo può essere cambiato in un'altra stanza.
Su un server di un mondo solo è lo stesso archivio di `storage_set`. Il contenuto
di uno zaino (un container portato, sotto `kCarriedBelow`, al numero dello
zaino) lo sposta il server stesso nella stanza dove entra chi lo porta.

`notice` mette una frase sullo schermo di un giocatore per qualche secondo, dove
va il motivo di una modifica rifiutata. Serve a chi **cambia** quello che il
giocatore ha fatto invece di rifiutarlo: un mod che sostituisce il blocco piazzato
(`ev.id = ...`) deve dirlo, o il giocatore vede un blocco che non aveva in mano.

Un handler che scrive nel payload una chiave che l'evento non ha — `ev.cancelled`
invece di `ev.cancel` — viene segnalato nel log, una volta per mod, evento e chiave.

`players`/`player_pos` sono **chi c'è e dov'è**. Due chiamate e non una: «chi c'è»
e «dov'è quello» sono domande diverse, e una sola che restituisse una lista di
posizioni risponderebbe al pulsante e lascerebbe a bocca asciutta il pedestal,
che deve dare qualcosa a un giocatore **con un nome**. Gli osservatori — un
portale che guarda dentro — **non ci sono**: non hanno avatar né inventario
(DESIGN §4.4), quindi non c'è nessuno da mettere su un pulsante.

`player_pos` restituisce **i piedi**, ed è la posizione che l'autorità del
movimento ha *accettato*, non l'ultima rivendicata da un client. Per chi non è
in questo mondo non restituisce niente:

```lua
local x, y, z = core.player_pos(id)
if x == nil then continue end   -- se n'è andato fra le due chiamate
```

Non `0, 0, 0`: l'origine è un posto vero, e un mod che ci misurasse una distanza
troverebbe tutti in piedi sul pulsante nell'angolo del mondo.

Queste due sono anche le prime a usare **due forme di ritorno nuove** del
generatore — una lista e più valori. Prima di M8 `core.*` era «scalari dentro,
uno scalare fuori», e l'alternativa era scriverle come cinque chiamate
(`player_count`, `player_at`, `player_x/y/z`) dove ne bastano due.

`take_item`/`give_item` sono **la borsa di un giocatore**, per nome e non per id
per la stessa ragione di `meta_*`. Tutt'e due restituiscono **quanti se ne sono
mossi davvero**, che è l'unica risposta onesta: una borsa può non avere quello
che si chiede, e può essere piena. Quello che non entra con `give_item` **non
viene lasciato cadere e non si perde**: non gli succede niente, e decide il mod —
`core.drop_item` lo mette per terra dove finisce la pila di un blocco rotto, e
non fare niente lascia al giocatore il compito di fare spazio. Un motore che lo
buttasse deciderebbe per tutti i mod insieme. Chi le usa viene avvisato: la borsa
gli viene rimandata al tick dopo, così non continua a essere disegnato con in
mano quello che un mod gli ha tolto.

`find_nodes` sono **le celle che un mod non ha piazzato**: l'equivalente di un LBM
dell'engine di partenza. Un mod che ha messo giù i propri blocchi poteva anche solo ricordarsi
dove; questo serve per quelli che ha messo giù un *giocatore*, o il mapgen. Triple
piatte e non una tabella per cella, che sarebbe un'allocazione per cella
sull'unica chiamata che si fa su tutta una regione: `#trovati // 3` è quante sono.
Un nome che finisce con `*` è ogni blocco il cui nome comincia così, in una sola passata sulla
scatola: `"cinnabar:dust*"` trova la polvere in tutte le forme in cui è disegnata.

Due limiti, dichiarati e non nascosti. Tornano al massimo **512 posizioni**,
quindi una ricerca che ne restituisce esattamente 512 probabilmente ne ha trovate
di più e va rifatta su una scatola più piccola. E una scatola di più di **un
milione di celle** viene **rifiutata**: la ricerca gira dentro il tick, e il
budget di interrupt che ferma un mod impazzito conta i safepoint nella VM, non il
tempo che il motore spende per conto del mod. Anche un **nome che nessuno ha
registrato** viene rifiutato invece di rispondere «non ce ne sono»: un refuso che
risponde zero è un mod che non fa niente e una segnalazione che dice che la
ricerca è rotta. Tutt'e due i rifiuti tornano una **lista vuota** — in una lista
non c'è posto per una frase — e la ragione va nel log.

### Entità che il mod possiede: `core.ecs`

```lua
core.ecs.component("torretta:pallino", { "vx", "vy", "vz", "eta" })
core.ecs.phase("torretta:moto", 100)
core.ecs.phase("torretta:colpo", 200)

core.ecs.system("torretta:vola", "torretta:moto", "torretta:pallino", function(b)
    for i = 1, b.n do
        b.x[i] += b.vx[i] * b.dt
        b.eta[i] += b.dt
    end
end)

local e = core.ecs.spawn("torretta:pallino", 32.5, 22.0, 32.5)
core.ecs.set(e, "vx", 0.4)
```

Il batch `b` che arriva a un sistema ha `b.n` (quante entità), `b.dt`, `b.tick`,
`b.id` e una **colonna per campo**: `b.x`, `b.y`, `b.z` e i campi del componente.
Sono array, si indicizzano da 1, e **quello che ci si scrive dentro viene
riletto**: un sistema che ha mosso qualcosa l'ha mossa.

Tre cose che questo fa e una tabella Lua scorsa in `on_step` no:

- **sono le entità del motore.** Un pallino è un'entità nel mondo dove stanno i
  mob e le pile per terra. Un secondo magazzino sarebbe due spazi di id per una
  cosa sola.
- **una chiamata per molte entità.** 512 entità, una chiamata. Una chiamata per
  entità spende più tempo ad attraversare il confine che dentro.
- **fasi ordinate da un numero.** Due mod che non si sono mai visti girano in un
  ordine dichiarato invece che nell'ordine in cui si sono caricati. I numeri si
  lasciano larghi apposta: chi vuole girare in mezzo a due non deve chiedere a
  nessuno di rinumerare.

Limiti, dichiarati: un sistema nomina **un** componente e riceve chi ce l'ha —
non c'è join fra due, e chi ne vuole un secondo lo legge per id, che è una
chiamata per entità e restituisce esattamente quello che il batch serviva a
evitare. I campi sono **numeri**; le stringhe stanno su una cella (`meta_set`) o
dentro il mod. Un batch è al massimo **4096** entità, quindi un mod che ne ha di
più riceve più chiamate. E le entità vivono nel mondo che possiede la tabella
delle sessioni: un server offline (`--ticks` senza `--listen`) non ne ha.

Una fase dichiarata due volte con **due numeri diversi** è un errore che nomina
tutt'e due i mod: tenere il primo in silenzio metterebbe uno dei due in un ordine
che non ha chiesto senza dirglielo mai.

### Un canale per mod: `core.net`

```lua
local canale = core.net.open()          -- mentre il mod si carica, non dopo
core.event.on("core:net_message", function(ev)
    core.net.send(ev.player, `ricevuto: {ev.text}`)
end)
```

Il messaggio **non porta il nome del mod**: il nome è il **canale**, che è quello
che l'handshake ha distribuito. Un nome nel payload sarebbe una seconda risposta
a «di chi è questo».

Chiesto al **caricamento**, perché i numeri escono nel welcome: un mod che
chiedesse dopo il primo client collegato avrebbe un numero che a quel client non è
mai stato detto, e `core.net.open` in quel caso non risponde niente e lo scrive nel
log. Un messaggio è una stringa di al massimo **512 byte**.

Dal lato client il numero è **del server**: `core.net.open` non risponde niente
finché non c'è una connessione, e un mod client non ne ha bisogno — manda con
`core.net.send` e sente con `core:net_message`. Il `player` è ignorato da quella
parte, perché un client parla al server e basta.

### Un portale in un muro: `core.portal_flat`

Per default un'apertura è un **vano** profondo un nodo (`config/portal.cfg`): l'immagine in fondo,
il passaggio un decimo dentro, e l'estremità lontana guardata da un nodo davanti alla sua faccia.
Va bene per camminarci attraverso e male per spingerci dentro una scatola: il nodo davanti
all'estremità lontana non è mai nell'immagine, quindi ciò che è a metà non si può mostrare mentre
esce. `core.portal_flat(id)` rende un'apertura **piatta**: la faccia del nodo in cui sta il suo
centro, dal lato verso cui guarda -- quella di una pistola dei portali, con il nodo dietro la
faccia vuoto (node box, come i gusci di `games/chambers`). Su quell'unica faccia, a entrambe le
estremità:

- l'**immagine**, e l'altro luogo disegnato dalla faccia lontana: una camera sulla faccia ci vede
  attraverso senza lampi (l'immagine è una scatola sottile dietro la faccia);
- il **taglio**: un corpo, un modello disegnato da un pass (`core.render.model`) o una creatura a
  metà è disegnato fino alla faccia qui e il resto esce dall'altra faccia, al suo posto; un
  `"field"` o un'`"aura"` attorno è tagliato anch'esso alla faccia, pixel per pixel sulla sua
  sfera: la parte non passata qui e il resto fuori dall'altra estremità, le due che combaciano;
- il **passaggio**: un giocatore quando l'occhio passa la faccia, fuori di quanto era entrato
  (nessuno scatto); una scatola che rotola (`core.mob_tumble`) quando ci passa il suo centro,
  girata e in moto come era;
- la **fisica** di una scatola che rotola: vicino all'apertura il foro non è nel suo terreno e il
  pavimento davanti alla faccia lontana sì, dietro questa -- ci scivola dentro, sta a metà su
  entrambi i pavimenti, e il muro attorno al foro ferma ancora una girata più larga del foro.

Dai lo stesso alle due estremità di una coppia; mai a una girata liberamente o che scala.
`core.portal_open` di nuovo allo stesso centro la rende un vano. Ciò che esce dall'altra estremità
non spinge (ancora) un'altra scatola lì.

Un portale fra stanze è piatto con l'ultimo argomento di `core.room_portal_set`, detto a entrambe le
estremità. Il gioco taglia un modello che è a metà: un telaio attorno a un'apertura piatta si disegna
in due modelli, uno davanti alla faccia e uno dietro (`mods/miccia/bracciale.luau`).
`core.portal_ready(x, y, z)`, sulla macchina di un giocatore, è vero quando il mondo oltre quell'apertura
è arrivato tutto -- blocchi, modelli, codice -- e il verde che la copre non c'è più: una porta che si
apre allora non mostra mai un posto fatto a metà.

`core.portal_ray(x, y, z, dx, dy, dz, len)` segue una linea di vista attraverso le aperture che
incontra (su un server i suoi portali, sulla macchina di un giocatore quelle attraverso cui vede):
dove finisce e come corre lì, quante ne ha attraversate e a che distanza ha incontrato la prima. I
blocchi sono del mod (`core.raycast` lungo ogni tratto). `games/chambers` ci tiene un cubo: la linea
dall'occhio attraverso un portale mette il cubo fuori dall'altra estremità, altrettanto lontano, e
non più vicino a un muro di là.

### Disegnare: `core.render`

```lua
core.render.pass("ologramma:luce", 100, function()
    core.render.box(34.5, 22.0, 32.5, 1.5, 1.5, 1.5, 255, 0, 255, 255)
end)
```

Un **pass** non è l'evento `core:tick`: un handler di tick gira *fra* i frame,
senza camera montata e senza niente in cui disegnare, e gira una volta per frame —
mentre un portale disegna questo mondo di nuovo da un'altra camera. Un ologramma
disegnato da un tick sarebbe assente attraverso ogni apertura. Un pass gira dentro
il render, **una volta per camera**, e disegnare è l'unica cosa che può fare:
`core.render.box` fuori da un pass è rifiutata e lo dice.

`core.render.model(id, x, y, z, yaw, scala)` disegna nello stesso punto del
frame un modello del mondo (un id di `core.model_id`), fermo nella sua posa di
riposo, con i piedi in `x, y, z` e girato di `yaw` attorno alla verticale (e prima,
se dati, inclinato di `pitch` attorno alla sua x e di `roll` attorno alla sua z:
una carta tenuta in mano, `mods/cards`): una
cosa che solo questa macchina sa dove sta, come il cubo in mano a un giocatore
di `games/chambers` (che il server non gli manda, `core.mob_unseen`). `dissolve`,
da 0 a 1, è quanto ne è sparito: lo shader del modello lo consuma a chiazze di un
rumore fisso sul modello, con i bordi che bruciano di azzurro elettrico e quello che
resta che vira al blu, l'interno visibile dai buchi -- il tempo lo conta il mod, come
per `t` sotto (un cubo che un campo disintegra in `games/chambers`). `alpha` sotto 1
lo disegna trasparente (mai sotto 0.05), e `tint` sono i suoi tre colori di tinta come
quelli di un pezzo indossato (`core.player_wear`): il kart fantasma di `games/track`.
Restituisce false per un modello che questo client non ha. A metà in un'apertura è tagliato e
portato come un corpo: la parte non passata dov'è, il resto fuori dall'altra estremità (un cubo
tenuto davanti a un portale, `core.portal_flat`).

**Un modello che porta la sua luce.** Una stanza fotografica (`games/casa`) non si illumina con le torce del mondo: la sua luce è
calcolata prima, da un path tracer, e scritta in immagini. Il motore la riconosce dal `.gltf`, senza niente da dire nel mod: ogni
materiale ha una `emissiveTexture` sulle **seconde** coordinate (`texCoord: 1`, l'attributo `TEXCOORD_1`), che è la luce che arriva
su quella superficie; una `occlusionTexture`, anch'essa su `texCoord: 1`, è la luce di un secondo stato (la sera). Il colore resta in
`baseColorTexture`. La `normalTexture` qui è un'immagine della grana: rosso e verde sono la normale, il blu dice quanto è ruvido
(0..0.5) o, nella metà alta, quanto è ruvido un metallo (0.5..1). Un materiale `BLEND` con alfa sotto 1 è un vetro: si vede solo ciò
che riflette. I riflessi vengono da un panorama della stanza, una voce di `images` che nessun materiale usa e che si chiama
`"room x0 y0 z0 x1 y1 z1 ex ey ez"`: la scatola della stanza e il punto da cui è stata presa, nello spazio del modello; una seconda è
quella dell'altro stato. Luce e panorama sono scritti in logaritmo, `valore = 2^(x * 10.5 - 7)`, e il motore li porta allo schermo con
una curva da pellicola (AgX). Si disegna con `core.render.model`, dove `misura` da 0 a 1 passa dal primo stato al secondo. Ombre,
torce e ora del mondo non lo toccano, un portale non lo taglia, e non ha ossa. Immagini PNG o JPEG, ognuna sotto 1 MiB come ogni
altro media: una stessa immagine usata da più modelli si carica una volta. `tools/casa` fa tutto da Blender.

`core.render.fx(tipo, x, y, z, misura, r, g, b, a, t)` disegna un **effetto di
luce** con gli shader del motore (`src/client/render/fx_render.cpp`): si somma a
quello che c'è dietro, i muri lo coprono e non copre gli altri effetti. `tipo` è
`"glow"` (un bagliore), `"flame"` (una fiamma che sale), `"ring"` (un'onda d'urto
stesa a terra), `"frost"` (schegge di ghiaccio a terra), `"bolt"` (un fulmine da
`x, y, z` a `x2, y2, z2`), `"slash"` (l'arco di un fendente), `"sparks"`
(scintille che volano via), `"vortex"` (un vortice), `"jet"` (una fiamma che
esce da `x, y, z` verso `x2, y2, z2`, il nitro dei kart), `"streak"` (una stella
cadente, la coda in `x, y, z` e la testa in `x2, y2, z2`) o `"aurora"` (una cortina di
luce alta `misura` sulla linea da `x, y, z` a `x2, y2, z2`, con raggi che scorrono,
viola in cima) -- oppure `"aura"` (fiamme che salgono intorno a un corpo in piedi, `misura` metà
della sua altezza, vuote dove sta il corpo, mescolate sopra ciò che sta dietro perché il rosso
resti rosso contro un cielo chiaro: il fuoco di `games/platformer`) -- oppure `"rift"` (uno
squarcio nell'aria, in piedi come una porta e girato verso l'occhio solo attorno alla verticale,
`misura` metà della sua altezza e il centro in `x, y, z`: una crepa di luce si strappa dall'alto in
basso e si apre in un ovale, dietro il bordo un tunnel avvolto intorno al centro da cui escono
stelle, il bordo trema e lancia archi; mescolato sopra ciò che sta dietro, quindi copre quello che
ha davanti; il suo `t` va da 0 a 0.5 mentre si apre, resta a 0.5 finché sta aperto, da 0.5 a 1
mentre si chiude, con un lampo quando è spalancato e uno quando si chiude: quello di
`mods/incontro`, Pepe e Bruno che arrivano e se ne vanno, e i portali cittadini di `games/arpg`) o `"breach"` (un disco
nel piano rivolto a `x2, y2, z2`, `size` il raggio del buco: il bordo si accende facendo il giro, crepe di luce lo
attraversano, si squarcia su un vortice di vuoto con un cuore che pulsa e scintille che ne escono, archi che saltano
dentro dal bordo, un lampo a `t` 0.48, e si chiude in un punto con un ultimo lampo a 0.95; mescolato su ciò che c'è
dietro: l'Ospite che esce dall'anello di `games/lab`, con `t` che scorre in sei secondi) o `"beam"` (il colpo di una pistola a portali da `x, y, z` a `x2, y2, z2`, `size` metà
della sua larghezza: due filamenti avvolti attorno a un nucleo bianco dietro una testa che arriva in fondo a `t` 0.3,
poi consumato a partire dall'inizio; le pistole di `games/chambers`, con uno `"sparks"` e un `"glow"` dove colpisce) o `"cone"` (il fascio di una torcia nell'aria, stretto in `x, y, z` e largo `size` per lato in `x2, y2, z2`, con il pulviscolo dentro: insieme a `core.light_beam`) o `"field"` (una bolla di forza di raggio `size` attorno
a qualcosa tenuto sollevato, rivolta all'occhio da davanti: un reticolo di esagoni che le gira sopra, celle che si
accendono, una fascia che la percorre, luminosa sul bordo; con `t` da 0 a 0.5 si forma con un lampo, a 0.5 resta, da
0.5 a 1 si gonfia e lascia andare: il cubo in mano a un giocatore in `games/chambers`; a metà in un'apertura esso, e un'`"aura"`, è tagliato alla faccia e il resto disegnato fuori dall'altra estremità, le metà che combaciano) o `"smoke"`, l'unico che non è luce: uno sbuffo che si gonfia e si dirada
col passare di `t`, mescolato sopra ciò che sta dietro nel suo colore (il fumo grigio scurisce e
copre; l'affumicatore di `mods/bees`). `misura` è il raggio in
nodi (per il fulmine la sua larghezza), `t` quanto della sua vita è passato, da 0
a 1: lo shader cresce, spazza e sfuma con quello, e il mod conta solo il tempo.
Restituisce false per un tipo che non c'è.

**Corpi di blocchi.** `core.render.blocks(id, x, y, z, yaw, scale, w, h, l, blocks)` -- in ogni momento, non solo
in una passata -- disegna `w * h * l` blocchi come un corpo solo, con le texture, la luce e le ombre del mondo:
`blocks` è una lista di id di blocchi, prima x, poi z, poi y (nil o 0 è aria), al massimo 28 per lato e solo cubi
interi, `x, y, z` il centro della base e `scale` quanto è largo ogni blocco. Resta finché `core.render.blocks(id)`
non lo toglie. Senza `w, h, l, blocks` si sposta soltanto; con gli stessi blocchi non viene ricostruito. Un blocco
che fa luce illumina il corpo in cui sta, non il mondo attorno. È solo disegnato: non ci si cammina e non ci si
sbatte contro.

**Squarci.** `core.render.slice(id, x, y, z, nx, ny, nz, radius, r, g, b, depth)` -- in ogni momento, non solo
in una passata -- è uno squarcio nel cielo in `x, y, z` attraverso cui passano le cose, una nave o un
corpo: un modello che sta entro `radius` dalla retta che lo attraversa lungo `nx, ny, nz`, ed entro il
doppio prima e `depth` dopo (il doppio di `radius` se non detto: una nave entrata resta sparita con di più), non è disegnato dalla parte verso cui punta `n` -- l'altro mondo, da cui non è
ancora uscito o in cui è già entrato -- e lungo il taglio brilla di `r, g, b`. Richiamato con lo stesso
`id` lo sposta; `core.render.slice(id)` lo toglie. Mentre è tagliato non fa ombra. Taglia solo nel mondo
il cui codice l'ha creato.

**Telecamere e schermi.** `core.render.camera(id, x, y, z, yaw, pitch, fov)` -- in qualsiasi momento,
non solo in una passata -- mette una telecamera in `x, y, z` che guarda lungo `yaw` (0 verso -z, come un
corpo) e `pitch` (in su positivo), larga `fov` gradi (70 se non detto); richiamata la sposta, e
`core.render.camera_drop(id)` la dimentica; un ottavo argomento `true` la rende **ferma**: disegnata una
volta e tenuta, una fotografia (spostata, viene ridisegnata una volta). Dentro una passata,
`core.render.screen(id, x, y, z, yaw, w, h, plain)` mostra l'immagine di quella telecamera su un
rettangolo verticale `w` per `h` attorno a `x, y, z`, rivolto lungo `yaw`, illuminato da sé come uno
schermo -- oppure, `plain`, come una stampa in cornice, senza righe; una telecamera ancora senza
immagine mostra la neve. Il motore disegna l'immagine di una telecamera (128 pixel di lato, 96 nodi di profondità, con i
corpi del suo mondo e le passate dei mod) solo se uno schermo l'ha mostrata nell'ultimo secondo, al più
due immagini per fotogramma e ognuna al più ogni quarto fotogramma: l'immagine di uno schermo è un poco
indietro, e sessantaquattro telecamere per mondo, ferme comprese, sono il massimo. Gli id di un mod sono suoi. Solo sul client,
come ogni `core.render`; cosa vede una telecamera il server non lo sa (`mods/cameras` calcola da sé cosa
vede, con dei raggi).

**Specchi.** Dentro un pass, `core.render.mirror(x, y, z, yaw, w, h)` appende uno specchio: un rettangolo
in piedi `w` per `h` attorno a `x, y, z`, rivolto lungo `yaw` come uno schermo, che mostra ciò che ha davanti
come lo vedrebbe l'occhio da lì -- la stanza, le creature, il giocatore davanti, anche in prima persona.
Il motore disegna i due più vicini fra quelli in vista a ogni fotogramma, profondi 64 nodi, anche se sono in
un mondo guardato attraverso un portale; uno specchio visto da dietro, oltre quei due, dentro l'immagine di
un altro specchio, sullo schermo di una telecamera, o attraverso un portale e poi un altro è argento liscio,
e così ognuno per il primo fotogramma in cui è disegnato. Nello specchio c'è anche il mondo oltre un
portale, per le due aperture che ne occupano di più; le altre sono disegnate chiuse, e uno specchio visto
attraverso un portale mostra solo quello, dall'altro lato. `mods/mirrors` è l'esempio.

**Scritte nel mondo.** Dentro una passata, `core.render.text(text, x, y, z, yaw, size, r, g, b, a, max_w,
max_h)` scrive `text` con il font del gioco su un piano verticale: le righe (separate da `\n`) ognuna
centrata e il blocco centrato su `x, y, z`, rivolto lungo `yaw` come uno schermo (0 verso +z), `size`
l'altezza di una riga in blocchi (0,1 se non detto), bianco se non si dice un colore. Con `max_w` e
`max_h` (> 0) viene rimpicciolito -- mai ingrandito -- per stare in quel riquadro. Ogni riga viene
prima tradotta nella lingua del giocatore (`assets/lang`), come il testo dell'hud. I muri davanti la
nascondono, lei non nasconde niente, e si vede solo dal davanti. `mods/building` ci scrive i suoi
cartelli.

Una telecamera ferma è disegnata nel fotogramma dopo che è stata creata, mostrata o no: il momento in
cui nasce è il momento della foto. **Una foto che viaggia:** `core.render.camera_read(id)` dà l'ultima
immagine disegnata dalla telecamera `id` come 64 per 64 pixel (rosso 5 bit, verde 6, blu 5, due byte
l'uno, le righe dall'alto) in base64, 10924 caratteri -- `""` finché non ne ha -- che un mod può
mandare a pezzi e conservare; `core.render.photo(id, dati)` fa della telecamera `id` quell'immagine, su
un'altra macchina o un altro giorno: i suoi schermi mostrano quei pixel e non viene mai disegnata.
`mods/album` manda al server ogni foto che la macchina di chi l'ha scattata ha disegnato, e la macchina
di ognun altro la mostra com'era.

Il numero ordina i pass **fra di loro**, non contro il disegno del motore: c'è un
punto solo nel frame dove i mod disegnano, dopo il mondo opaco e i corpi e prima
delle aperture.

Solo su un client. Su un server `core.render.pass` dice «questo processo non
disegna» invece di fallire genericamente.

Quello che **non c'è ancora**: un `core.ecs` che sappia unire due componenti.
Le entità di un mod visibili agli altri giocatori ci sono: `core.ecs.visible`,
sotto.

### Un blocco che vuole un attrezzo

`register_node(..., dig_level = 2)` dichiara un blocco che **non esce** se in
mano non c'è almeno un attrezzo di livello 2. Non «esce più lentamente»: non
esce, per quanto si tenga premuto. `register_item(..., dig_level = 3)` dichiara
l'attrezzo dall'altra parte.

```lua
local DURO   = core.register_node("mymod:duro", 90, 90, 110, true, 0, false, 2)
local PUNTA  = core.register_item("mymod:punta", 1, "", 3)
```

Zero è la **mano nuda**, ed è quello che vale per ogni blocco e ogni oggetto che
non dice niente — cioè tutto quello che esisteva prima che i livelli esistessero.

È un **livello e non un tipo**: un'ascia di livello 2 scava la pietra come un
piccone di livello 2. I gruppi sono un'altra cosa e più grande; il livello è la
metà che fa una progressione.

Ed è separato da `breakable`, che è un no diverso: il pavimento del mondo non è
un blocco molto duro, è il pavimento, e non esce per nessun attrezzo che possa
mai esistere. Per questo il rifiuto per l'attrezzo dice cosa serve — «that needs
a level 2 tool, and this one is level 0» — e quello del pavimento no: mandare
qualcuno a cercare un attrezzo migliore per la roccia di fondo è mandarlo a
cercare una cosa che non c'è.

### Un blocco che ci mette del tempo

`register_node(..., dig_level, hardness)` dice quanti **secondi** ci vuole a
mano nuda; `register_item(..., dig_level, dig_speed)` dice quante volte più
veloce scava un attrezzo. Zero secondi è istantaneo, ed è quello che vale per
ogni blocco che non dice niente.

```lua
core.register_node("mymod:granito", 120, 120, 130, true, 0, false, 2, 4.0)
core.register_item("mymod:punta", 1, "", 3, 4.0)   -- quattro volte più veloce
```

Chi scava tiene premuto. **L'orologio è del server**: il primo colpo su una
cella avvia lo scavo, quello dopo i secondi la rompe, e in mezzo non succede
niente — due messaggi per uno scavo, non sessanta, e un client che si affretta
manda il secondo colpo troppo presto e non ottiene nulla. Spostare la mira o
lasciare il pulsante ricomincia da capo, e così fa un blocco che cambia sotto.

Sotto il mirino compare una barra mentre lo scavo va. A zero non si disegna
niente, quindi un blocco istantaneo non la fa mai comparire.

**I blocchi del motore dichiarano i loro secondi**: la pietra 1,5, il legno del
telaio 0,9, il vetro 0,35, e la terra, la sabbia e la neve sotto il mezzo
secondo. Nessuno di loro chiede un attrezzo — `dig_level` resta 0 su tutti,
perché gli attrezzi sono contenuto e stanno in un mod, e un blocco del motore
che ne pretendesse uno sarebbe un blocco che nessuno può scavare con i mod
spenti. La roccia di fondo non ha durezza affatto: una durata non è un rifiuto,
e un pavimento reso impassabile dall'essere molto lento è un pavimento che
qualcuno buca in un pomeriggio.

### Un attrezzo è per un tipo di lavoro

`register_node(..., material)` dice di cosa il blocco è **fatto**;
`register_item(..., digs)` dice per cosa l'attrezzo **è**. Livello e velocità
valgono contro quel materiale e sono quelli di una mano nuda contro tutto il
resto — ed è tutto qui quello che rende un'ascia diversa da un piccone.

```lua
core.register_node("mymod:granito", 120, 120, 130, true, 0, false, 1, 4.0, "stone")
core.register_item("mymod:piccone", 1, "", 1, 5.0, "stone")
core.register_item("mymod:pala",    1, "", 1, 4.0, "soil")
```

La pala qui sopra è **migliore del piccone in ogni numero che ha** — stesso
livello, e attraverso la terra va quattro volte più veloce di una mano — e
davanti al granito non vale niente: contro `stone` è livello 0 e velocità 1. Un
livello dice quanto è buono un attrezzo, un materiale dice **in cosa**, e senza
il secondo ogni attrezzo è lo stesso attrezzo con un numero diverso sopra.

`register_item(..., damage)`, dopo `digs`, dice quanti punti toglie un colpo
dato con quell'oggetto in mano: 0 è quello di un pugno (1). Il colpo porta lo
slot della hotbar e il numero lo legge il server dalla **sua** tabella, quindi
un client non può dire di colpire più forte.

```lua
core.register_item("tools:sword", 1, "", 0, 1.0, "", 4)   -- 4 dei 20 di un corpo
```

**Arma, attrezzo o altro.** `core.item_kind(id)` risponde `"tool"` (scava, o si consuma con l'uso), `"weapon"` (fa danno e non
scava), `"block"`, `"wear"` o `"item"`, leggendo i numeri di `register_item`. Un arco, una pistola o un guanto che fanno tutto
con il codice del loro mod non hanno numeri che lo dicano: lo dice il mod, subito dopo averli registrati.

```lua
core.register_item("mymod:balestra", 1)
core.item_counts_as("mymod:balestra", "weapon")           -- oppure "tool"
```

Chi chiede un'arma o un attrezzo si fida di questo, senza un elenco di nomi: le schede del creativo, e il cimitero della
battaglia di Tetrakar, dove solo quelli fanno combo e danno. Un mod non deve sapere niente di `soglia` per esserci ammesso.

Vuoto da una parte o dall'altra vuol dire «nessuno l'ha detto», e allora la
regola non si applica: un attrezzo che non nomina un materiale è generale (vale
il suo livello ovunque) e un blocco che non dice di cosa è fatto si scava con
qualsiasi attrezzo per quello che vale. Sono i due modi di tacere, ed è quello
che è ogni blocco e ogni item registrato prima che i materiali esistessero.

Il rifiuto lo dice: «that needs a level 1 tool for stone, and this one is level 0
against stone». Il numero da solo suonerebbe come una bugia a chi ha in mano
un'ascia di livello 3: l'ascia **è** livello 3, quello che non è è un attrezzo
per questo.

I blocchi del motore usano quattro nomi — `stone`, `soil`, `wood`, `glass` — e
non uno per blocco: un materiale per ogni blocco è una tabella dove ogni
attrezzo è il suo attrezzo, cioè un elenco e non una regola.

### Un blocco che non è un cubo

`core.node_box(id, x0, y0, z0, x1, y1, z1, pezzo)` aggiunge una scatola alla
forma di un blocco. Chi ne dichiara almeno una **smette di essere un cubo**: il
mesher lascia stare la sua cella e le scatole le disegna un passo a parte.

```lua
local CHEST = core.register_node("chest:box", 150, 110, 60, true, 4, true)
core.node_box(CHEST, 0.00, 0.00, 0.00, 1.00, 0.62, 1.00)
core.node_box(CHEST, 0.03, 0.62, 0.03, 0.97, 0.88, 0.97, "lid")
```

Le coordinate sono nello **spazio del nodo**: 0 è una parete della cella, 1
quella opposta.

Le scatole **sono** il blocco, non un suo disegno: un corpo è fermato da quelle e
non dalla cella, un raggio trova quelle e attraversa il resto della cella, e il
contorno che il giocatore vede è disegnato attorno a quelle. Un blocco alto mezza
cella si calpesta a mezzo nodo da terra e nell'altra metà della sua cella ci si
cammina. `mods/steps` è il pezzo di gioco che lo mette in mano: una lastra e una
scala.

Ci si sale sopra **camminando**, fino a 0.55 di nodo: è quello che rende una
scala una scala. Più in alto si salta, e un nodo intero si salta sempre -- un
cubo resta un muro.

La forma **viaggia**: dal protocollo 27 il welcome la porta accanto al nome del
blocco, quindi anche un client che il tuo mod non ce l'ha vede le scatole giuste
e ci cammina sopra come chi ce l'ha. Quella del server vince sempre, anche su un
nome che il client conosce già.

### Un pezzo di pista: `core.node_piece`

Pezzi di strada come nei giochi di corse acrobatiche: una strada liscia su una griglia di 8 nodi,
che si aggancia alla griglia quando la si piazza e si unisce al pezzo accanto
dove i bordi coincidono. Il blocco è l'angolo del pezzo; le altre celle sono un
blocco "fill" (scatole sotto la strada, su cui si cammina, mai disegnate).

```lua
local FILL = core.register_node("pista:fill", 60, 62, 70)
local CURVA = core.register_node("pista:curva_sopraelevata", 64, 66, 76, true, 0, "upright")
-- plan 2 = curva a destra, raggio 2 quadrati, sponda sinistra 4 nodi più alta
core.node_piece(CURVA, FILL, 2, 2, 0, 0, 0, 4, 4, true)
core.place_piece(96, 20, 88, CURVA, 2)   -- entrata nel quadrato di (96, 88), verso +z
```

Il kart corre sulla strada vera (una mesh uguale su client e server); un piede,
un raggio e i controlli del server vedono le celle fill, sempre sotto la strada.
Scavare una cella qualunque toglie il pezzo intero; mirandolo si vede il contorno di tutto il pezzo, e con un pezzo in mano il pezzo stesso, trasparente, dove andrà (rosso se andrebbe sopra un altro pezzo o se coprirebbe il giocatore). Un pezzo prende il posto di terreno e blocchi che trova nelle sue celle e svuota le 3 celle sopra la strada; lo ferma solo un altro pezzo di pista; Z e X lo ruotano di un quarto prima di piazzarlo. Nella borsa l'icona di un pezzo è la sua pianta vista dall'alto. `plan` 3 e 4 sono una chicane, a destra e a sinistra. Con `wall = true` (ultimo argomento, solo dritti) bank0 e bank1 sono gradi di rotazione della strada attorno al suo centro: a 90 diventa un muro, e un kart ci resta sopra finché va veloce (da 10 m/s, del tutto da 16). `plan` 5 è una curva a sinistra; `width = 2` (ultimo argomento) fa la strada larga due quadrati, e un pezzo largo si piazza dal quadrato della sua corsia destra. `plan` 6 e 7 sono un giro della morte (stretto o largo, 2 o 3 quadrati, senza cordoli): la strada sale, passa sopra capovolta e riscende sulla corsia accanto, a sinistra (6) o a destra (7); il kart ci resta attaccato come su un muro, e lento cade dalla cima. Srotolato, un giro è una chicane: lo spostamento di una corsia si sterza. `plan` 8 e 9 (solo `width = 2`) restringono la strada larga alla sua corsia destra o sinistra in due quadrati; piazzati al contrario la allargano. Una discesa è una salita
piazzata al contrario. Esempio completo: `games/track/mods/track_core` (tutti i pezzi
e i circuiti che ci costruisce, `/pieces` per averli nella borsa, con gli strumenti linea di partenza e checkpoint che `track_game` legge).

Sulla pista (`games/track`) `/pieces` dà per primi tre strumenti, letti da
`track_game`:

- **start line**: tasto destro su una strada o un pezzo mette una linea di
  partenza di traverso, larga quanto la strada (12 per lato al massimo),
  attraversata allontanandosi da chi ha cliccato; trave bianca sopra. Una nuova
  linea è una pista nuova con la sua classifica (`customN`), i suoi fantasmi e un
  proprietario, chi l'ha messa; un mondo ne tiene quante se ne mettono, otto per
  giocatore. Cliccata di nuovo dal proprietario, la toglie con tutta la pista; a
  un altro dice di chi è.
- **checkpoint**: il checkpoint successivo della tua ultima pista, trave gialla;
  cliccato di nuovo dal proprietario, lo toglie.
- **offroad**: due click sono due angoli opposti di un'area (256 per lato al
  massimo) dove durante un giro il kart può stare su qualunque cosa; un paletto
  luminoso a ogni angolo, un click dentro la toglie.
- **portal** (`track_core:portal_tool`): un click su una strada mette il
  portale d'entrata di traverso, largo quanto la strada e alto quattro, il click
  dopo quello d'uscita, rivolto dove guarda chi clicca: un kart che entra nel
  primo esce dal secondo lanciato. Il salto non attraversa le linee, quindi una
  scorciatoia che salta un checkpoint non chiude il giro. Un click su uno dei due
  toglie la coppia.

E l'**editor** (`track_core:editor`, di `track_core`): tasto destro su un pezzo
segue la sua pista all'indietro fino all'inizio e in avanti fino al capo aperto,
e apre un pannello con i pezzi che ci si attaccano -- stessa larghezza, stessa
pendenza e stessa sopraelevazione all'ingresso di quelle che il capo lascia (la
metà che manca a una salita, l'uscita da una curva sopraelevata...), anche
piazzati al contrario ("rev"). Un click lo mette giù lì (`core.place_piece`) e
il pannello si rifà dal nuovo capo; **undo** toglie l'ultimo messo dal pannello
(`core.take_piece`); **close circuit** cerca (A* sulle caselle della griglia,
direzione e quota) i pezzi che dal capo aperto tornano all'inizio -- dritti,
curve, chicane e `rise` nei due versi, mai
dove c'è qualcosa, prima in piano e solo se non basta con le salite, e con gli
adattatori se le due estremità hanno larghezze diverse -- e li mette giù. Tenuto nella borsa, ogni pezzo messo a mano
apre il pannello da sé. **B** con l'editor in mano (o il pulsante **pick from afar** del pannello, che col cursore libero non sente i tasti) sceglie **da lontano**,
senza limiti di distanza: il corpo resta dov'è (`core.fixed_view`), la
telecamera guarda dal punto in cui si sta l'inizio del pezzo in prova, che è già
messo giù; A e D lo tolgono e provano il prossimo che si attacca (saltando quelli
che non entrano), **W** lo tiene e prova il primo dal nuovo capo, S
toglie l'ultimo tenuto, F chiude il circuito, B esce togliendo quello in prova.
Al posto della hotbar c'è una griglia con tutti i pezzi (`core.hud.item`): accesi
quelli che si attaccano al capo, scuri gli altri, in giallo quello in prova; un
click sinistro su un pezzo lo mette in prova (cliccato di nuovo, nell'altro verso
se entra in tutti e due), fuori dalla griglia non fa niente.
I tasti li sente la metà client di `track_game` e li passa a `track_core` con
l'evento `track_core:pick`; la vista torna con `track_core:pick_view`. A ogni pezzo la pista si ritrova con `core.piece_entry`,
che dice da dove si entra nel pezzo di una cella qualunque.

Un corpo che guida (`core.body_drive`) ha il nitro: Shift con l'acceleratore lo spinge fino a 1.35 volte la sua `sprint`, consumando in 3 s una riserva che si ricarica in 20; il motore lo calcola uguale su client e server.

Fuori da un giro il kart va dove vuole; durante un giro, fuori da strada, pezzi,
paddock e aree per mezzo secondo, è rimesso sulla strada o sul pezzo piano più
vicino. Il paddock e gli accessi alle piste sono terra battuta
(`track_core:paddock`), consentita in giro come la strada. Linee e aree stanno
nel salvataggio del mod (`core.storage_set`).

Nel paddock c'è un fast food (`track_core`): a piedi il bancone apre un menù (`core.ui_item` per ogni
cibo), in kart c'è il drive-through. Chi guida e quanto veloce lo sa solo `track_game`, che emette
`track_core:drive` (`player`, `at` -- `board`, `window` o `away`) quando un kart fuori gara si ferma
al cartellone del menù o allo sportello, e quando si è allontanato bene dalla corsia; `track_core`
apre il menù dell'ordine al cartellone e lo consegna allo sportello. Due lezioni:

- **Un clic destro con del cibo in mano è mangiare**: `mods/hunger` lo prende a priorità -5 e lo
  annulla. Un blocco che risponde al clic qualunque cosa si abbia in mano (il kart, il bancone)
  ascolta a priorità più bassa, -10, e annulla prima; altrimenti con un hamburger in mano sul kart
  non si sale.
- **Costruire a `core:world_ready`: una volta, col salvataggio**, non leggendo una cella. La cella
  può non essere ancora caricata e leggersi aria, e la costruzione rifarsi a ogni avvio sopra quello
  che c'è (il ring veniva ripulito a ogni avvio, con il suo podio). `core.storage_get("ring") == "1"`
  dice che è fatto; le scritture in colonne non ancora caricate le aspettano. Un blocco rinominato
  dopo tiene le celle costruite con `core.node_alias` (i `ff_*` del fast food).

### Un blocco disegnato come modello

`core.node_model(id, modello)` fa disegnare il blocco come un **glTF** invece che
come un cubo o come scatole: è lo stesso modello che indossa un corpo, dichiarato
con `core.register_model`.

```lua
local M = core.register_model("steps:marker", "marker.gltf")
local B = core.register_node("steps:marker", 200, 170, 90, true, 0, "upright")
core.node_model(B, M)
core.node_box(B, 0.15, 0.0, 0.15, 0.85, 0.6, 0.85)   -- dove sta il corpo
```

**Il modello è la figura, le scatole sono il blocco.** Nessuno chiede a una mesh
dove può stare un corpo o cosa ha trovato un raggio: una mesh sono mille
triangoli, una collisione sono quattro scatole. Un blocco che vuole una forma
sotto il modello dichiara tutte e due, come `collision_box` accanto a
`drawtype = mesh` nell'engine di partenza.

Il modello viene ruotato attorno al **centro della cella** dal byte di facing,
come una scatola, quindi un modello disegnato dentro il cubo unitario con i piedi
a 0 sta dove sta il blocco e guarda dalla parte in cui è stato messo. Un client
che il file non ce l'ha disegna le scatole, e se non ce ne sono non disegna
niente: mai un cubo, perché un cubo è l'unica cosa che quel blocco non è.

Limiti dichiarati: un blocco-modello prende la luce direzionale dei corpi e non
quella della sua cella, non si anima e non viene tagliato da un portale.

**Tanti costano poco se il modello è fermo.** Un modello senza scheletro e senza
clip `open` o `loop` si disegna 60 celle a chiamata, così una foresta d'erba e
fiori è qualche decina di chiamate; uno con una clip, o vestito da
`core.cell_look`, è una chiamata per cella. Un blocco non solido (una pianta) non
fa ombra.

Quello che una forma **non** cambia: un oggetto caduto si posa sulla cella e non
sulla scatola. E quello che **non** viaggia con lei: se il blocco è solido, la
sua durezza, il suo livello e il suo materiale restano del server -- chi non ha
il mod li scopre quando il server rifiuta. TODO.md OPEN-43.

Il nome del pezzo non è decorativo: **una scatola con un nome si muove**. Ruota
verso l'alto attorno al proprio spigolo posteriore inferiore finché qualcuno ha
quella cella aperta, e torna giù quando l'ultimo che ci guardava dentro chiude.
Il motore non impara cos'è un coperchio: chiede soltanto se quella scatola un
nome ce l'ha.

Chi apre e chi chiude lo decidono i contenitori: `core.container_show` mette la
cella fra quelle aperte, e uscire dal pannello, allontanarsi troppo o
disconnettersi la rimette fra quelle chiuse. **È la CELLA a essere aperta, non
la sessione** — un coperchio che vedesse solo chi ha cliccato non è
un'animazione, è un effetto locale.

Sul filo viaggia **un bit**, quando cambia: il movimento fra chiuso e aperto lo
disegna ogni client per conto suo, a un quarto di secondo, al proprio frame
rate. Un client che entra mentre una cassa è già aperta non lo sa finché quella
non cambia — scritto in TODO OPEN-32 invece che nascosto.

Tre conseguenze, e nessuna è un dettaglio:

- **Smette di nascondere i vicini.** Una scatola che riempie sei decimi della
  cella non copre niente, quindi il blocco non è più opaco qualunque cosa avesse
  detto. Una verità sola: il mod che si dimenticasse di spegnere l'opacità si
  ritroverebbe un buco nel pavimento dietro la cassa.
- **Il giro gira la FORMA.** Un cubo è sei quadrati sulle pareti della cella, e
  girarlo può solo voler dire spostare le immagini fra quelle sei; una scatola
  ha una forma, e gira con lei. La faccia verso cui una scatola guarda dopo il
  giro è quella di cui porta l'immagine ed è quella che la ombreggia.
- **Le collisioni restano quelle del cubo.** La forma è come il blocco si vede;
  la fisica non l'ha saputo. Una cassa alta sei decimi si cammina sopra come un
  blocco intero.

Non entra nella mesh del chunk perché non ci starebbe: lì le posizioni sono
**byte, un'unità per nodo, 0..32 inclusi**, e gli ottavi vorrebbero 0..256, cioè
un valore più di quanti ne tenga un byte. Le scatole visibili si raccolgono
invece in un buffer solo, ricostruito ogni frame e disegnato in una chiamata
sola, con **lo stesso shader e lo stesso atlante** dei cubi — quindi luce,
ombreggiatura per faccia e ciclo del giorno sono quelli, e non una seconda
copia che diverge.

Su un server, un client che quel mod non ce l'ha vede un **cubo**: la tabella
dei blocchi sul filo sono nomi, e la forma non viaggia ancora.

### Un liquido: `core.node_liquid`

```luau
local ACQUA = core.register_node("laghi:acqua", 52, 104, 178, false)
core.node_liquid(ACQUA, 150)      -- 0..254: quanto nasconde di quello che c'è dietro
core.node_liquid(RIVOLO, 150, 3)  -- e quanto è piena la cella, in ottavi (8 = tutta)
```

Il terzo argomento, `fill`, è **quanto è piena una cella** di quel liquido, da 1 a 8
ottavi. Viaggia nella tabella dei blocchi (protocollo 40), quindi un client senza il
mod disegna ogni livello alla sua altezza: la superficie di una cella prende, a ogni
angolo, l'altezza della più piena fra le celle di liquido che si toccano lì (una
cella con altro liquido sopra conta piena), e così **si inclina** dal lato alto a
quello basso e due vicine mettono la stessa altezza sullo spigolo che condividono.
Le facce fra due celle di liquido non si disegnano: un lago è una superficie, non
una pila di pareti trasparenti. Un liquido non passa più dal mesher dei cubi — i cui
vertici sono byte, un'unità per nodo — ma da celle con quattro altezze che il
renderer costruisce in float, come fa con i box.

Un blocco liquido **non ferma un corpo, non ferma la luce, si disegna trasparente
e non si scava**. Un corpo che ci sta dentro anche solo in parte **nuota**: i tasti
lo spingono a metà del suo passo, affonda piano (al massimo 2.5 m/s) e sale
tenendo premuto il salto (3.5 m/s). Sono numeri di `core/physics/movement.h`,
gli stessi con cui il server controlla i claim: un corpo in un liquido conta come
appoggiato, quindi risalire da un lago non è volare anche in un mondo dove non si
vola. Un blocco piazzato in una cella di liquido **prende il posto** del liquido.

Il server dice a ogni client che entra che cosa fa ogni blocco a un corpo e alla
luce (protocollo 38), quindi un client **senza il mod** nuota nel lago come quello
che ce l'ha — prima un blocco non solido di un mod era un muro per chi non aveva
il mod.

Quello che un liquido **non fa**: muoversi da solo. Il motore dice che una cella
è liquida, non che scorre — non c'è simulazione di fluidi da nessuna parte in
`src/`. Chi vuole l'acqua che scorre la scrive come un mod, e `mods/lakes` è
l'esempio: una **sorgente** (`lakes:water`, piena) e sei livelli di acqua che
scorre (`lakes:flow1`..`lakes:flow6`, da due a sette ottavi), un blocco per livello
perché il livello di una cella è il blocco che c'è dentro; un ABM due volte al secondo dà a ogni cella
che scorre un passo — giù se sotto c'è aria o acqua che scorre più debole, e
arriva a livello 6 (un ruscello scende un pendio fin dove il pendio va); di lato
un livello più debole **solo se sotto c'è qualcosa che la regge**, nell'aria e
**nell'acqua che scorre più debole**, che alza al proprio livello, e il nuovo
livello prosegue lungo quel ruscello; può finire anche sopra l'acqua, di un lago o
di un ruscello, ma lì si ferma, perché acqua che scorre sopra altra acqua ci si
unisce e basta — e **asciuga** quella che non ha più niente sopra né niente di più
bagnato accanto che si allarghi. Le sorgenti non vengono spazzate: un lago di mille celle ferme non
costa niente. Ad aprire la strada all'acqua ci sono due cose sole, una scavata
accanto (`core:broken`) e un secchio versato.

### Un blocco con un davanti

`register_node(..., rotatable = true)` dichiara un blocco che ha un **davanti**.
Piazzarlo gira **la cella**, non l'id: la cella porta un byte che dice di
quanti quarti di giro attorno alla verticale è girata, e il mesher legge quel
byte per decidere quale immagine va su quale faccia. L'id nel mondo è quello che
`register_node` ha restituito, sempre.

```lua
local FORNO = core.register_node("mymod:forno", 150, 110, 60, true, 0, true)

core.event.on("core:used", function(ev)
    if ev.id ~= FORNO then return end       -- l'id è quello, comunque sia girato
    core.log(`forno girato di {core.get_facing(ev.x, ev.y, ev.z)}`)
end)
```

Un mod può girare una cella da sé con `core.set_facing(x, y, z, giro)` e
leggerla con `core.get_facing(x, y, z)`. Il giro vale 0..3; qualunque altra cosa
viene ignorata. `core.set_block` dice **quale** blocco, non come è girato: la
cella che riscrive torna a 0, altrimenti una cassa costruita dove c'era un forno
guarderebbe dove guardava il forno.

Non è sempre stato così. Fino a poco fa registrare un blocco con un davanti
registrava **quattro id** — la base e tre quarti di giro — e quello nel mondo
era uno dei tre in più, per cui un handler che confrontava `ev.id` con l'id
restituito non riconosceva tre piazzamenti su quattro e la cassa si apriva solo
a mani vuote. Era un difetto vero, di questo mod. Il prezzo era su ogni
chiamante: chiedere `core.node_base` prima di sapere che blocco fosse. Quella
chiamata non c'è più, e nemmeno i tre id.

`core.find_nodes` cerca un nome e trova le celle qualunque verso guardino. Quello
che è sparito con gli id è cercare un **orientamento** — il vecchio
`mymod:forno^2` trovava solo quel giro: quando servirà, sarà un argomento in
più a `find_nodes`, non quattro nomi.

Il pacchetto di texture dipinge le facce per nome — `mymod:forno:front` — senza
sapere niente dei giri: vedi [TEXTURE_PACKS.md](TEXTURE_PACKS.it.md).

### Un corpo con una faccia

`core.register_model(nome, file)` dichiara un modello e restituisce un id. Il
**nome** è quello che viaggia — un corpo sul filo porta l'id, e il mondo manda la
tabella dei nomi una volta sola nel saluto — mentre il **file** è dove il
modello sta *su questa macchina*, accanto all'`init.luau` del mod:

```lua
local PERSONA = core.register_model("mymod:persona", "persona.gltf")
core.player_model(PERSONA)   -- il corpo di un giocatore
core.mob_model(PERSONA)      -- e le creature di --mobs
```

### Creature

`core.register_mob` dichiara un **tipo** di creatura; il comportamento è del
motore (`src/core/ecs/mob.h`). Due modi di combattere: `"melee"` si avvicina e
colpisce, `"archer"` resta a distanza e tira frecce finché vede il giocatore.

```lua
local ZOMBIE = core.register_model("mymod:zombie", "zombie.gltf")
--                nome            modello vita vel.  lotta    danno portata ogni
core.register_mob("mymod:zombie", ZOMBIE, 20,  2.2, "melee",  3,    1.6,    1.0)
core.spawn_mob("mymod:zombie", x, y, z)   -- una, adesso, lì
```

Le creature di ogni tipo registrato escono **al buio** (luce 7 o meno) tra 18
e 40 nodi da un giocatore, fino a sei vicino a ciascuno, puntano il più vicino
entro 16 nodi e spariscono quando nessuno è entro 72. Il modello suona le clip
per nome come un giocatore (`idle`, `walk`, `run`, `jump_loop`, `swim`) e, mentre
colpisce o tende l'arco, `attack` o `shoot`. Solo su un server: in un mondo
locale non ci sono creature. `mods/mobs` è l'esempio completo.

Una che spara può anche colpire chi le arriva a portata (`core.mob_close`: il calcio del fucile,
l'artiglio e il morso dei demoni di yafps), e i suoi colpi possono inseguire il giocatore a cui
sono tirati (`core.mob_homing`: i dardi dell'harrower). Una registrata con `hover` vola: trova la
strada per aria, attorno ai muri e attraverso le porte a qualunque altezza, e si tiene alla sua
quota sopra chi caccia. Una mossa tutta del mod: `core.mob_pose(id, clip, seconds)` ferma una
creatura a suonare una clip mentre il mod fa il resto (il Guardiano di yafps alza la rastrelliera
e il mod lancia i missili).

Una creatura che muore (o si allontana oltre la portata) non sparisce di colpo:
il client la lascia dov'era e la **dissolve** in 1.2 s, suonando una volta la clip
`death` del modello se ce l'ha, ferma nell'ultima posa se no. Solo lato client,
nessun messaggio in più: la lista dei corpi vicini arriva intera a ogni messaggio.

**Ogni nuova creatura deve avere la sua clip `death`**, nel modello che passa a
`core.register_mob` e in ogni variante che indossa (addomesticata, tosata,
cucciolo): una clip che suona una volta e resta ferma sull'ultima posa, circa un
secondo. Il server lo controlla quando la creatura viene registrata e scrive nel
log `register_mob('...'): its model has no "death" clip` se manca. Quelle del
progetto:

| creature | come muoiono | da dove |
|---|---|---|
| zombie, scheletro (`mods/mobs`), brute (`games/inferno`) | su un fianco | `tools/export_mob_models.py` (il brute copia lo zombie: poi `tools/make_inferno_models.py`) |
| cane, gatto (`mods/pets`), maiale, mucca, pecora, gallina (`mods/animals`), con cuccioli, tosata e addomesticati | su un fianco | `tools/make_pet_models.py`, `tools/make_animal_models.py` |
| wraith, cinder (`games/inferno`) | il wraith si inclina, scende e arriccia i tentacoli; al cinder cadono i bastoni e poi la testa | `tools/make_inferno_creatures.py` |
| ghoul, imp, pinky, gazer, harrower (`games/yafps`) | ognuno a modo suo | `tools/make_fps_models.py` |
| umano, rospo, talpa (`mods/villagers`), robot aiutante (`mods/helpers`) | su un fianco | `tools/make_villager_models.py` |
| bacteria, smiler, pagliaccio (`games/backrooms`) | il bacteria barcolla e cade rigido in avanti; lo smiler chiude il ghigno e scende a terra girandosi; al pagliaccio cedono le ginocchia e cade all'indietro | `tools/make_backrooms_creatures.py` |
| formica, coccinella, farfalla (`mods/garden`) | su un fianco; la farfalla prima chiude le ali | `tools/make_garden_insects.py` |
| fantasma maledetto (`mods/ghost`) | il suo corpo non si vede; la mod disegna il fantasma che sale mentre si dissolve (il dissolve di core.render.model) | `tools/make_ghost_body.py`, l'aspetto da Meshy con `tools/meshy_prop.py` |

In Blender la più semplice è `tip_over(rig, [mesh])` di `tools/make_pet_models.py`:
la creatura va su un fianco, sollevata di mezza larghezza perché non entri nel
pavimento, con qualunque rig; `drop=` la fa anche cadere, per una che vola.
Le clip che il motore suona per nome, tutte facoltative tranne `death`: `idle`,
`walk`, `run`, `jump_loop`, `swim`, `swim_idle`, `attack` (mischia) o `shoot`
(arciere), `sit` (animale seduto), `death`; un lavoratore quelle che il suo mod nomina.

Un tipo con lotta `"pet"` è un **animale domestico**: non attacca nessuno, esce
**di giorno** su terreno al sole (su `spawn_on`, se dato), al massimo sei
vicino a ogni giocatore (contati a parte dalle creature della notte), passeggia e si ferma a guardare chi gli sta entro 4
nodi. `core.mob_tame` dice cosa lo addomestica e cosa indossa dopo:

```lua
local DOG, DOG_TAME = core.register_model("mymod:dog", "dog.gltf"),
                      core.register_model("mymod:dog_tame", "dog_tame.gltf")
core.register_mob("mymod:dog", DOG, 16, 3.2, "pet", 0, 1.6, 1.0, "", 1, 0, false, 0, false, "core:grass")
core.mob_tame("mymod:dog", "mobs:bone", DOG_TAME)   -- l'oggetto, e il modello col collare
```

Tasto destro col suo oggetto in mano: ne consuma uno ed è tuo. Da allora ti
segue (corre se resti indietro di più di 5 nodi, ti ricompare accanto oltre
14), non sparisce mai, resta suo anche dopo un riavvio del server (il motore
lo salva nel file del mondo), e un altro tasto destro lo fa sedere (clip
`sit`) o rialzare. Vale anche nel mondo locale. Clip: `idle`, `walk`, `run`,
`sit`. `mods/pets` è l'esempio completo.

Un tipo con lotta `"worker"` è un **lavoratore**: non combatte, non esce da
solo e non sparisce mai; lo fa nascere il suo mod (`core.spawn_mob` restituisce
l'id) e lo guida lui. Il motore lo fa camminare e mostra cosa fa:

```lua
local id = core.spawn_mob("mymod:contadino", x + 0.5, y, z + 0.5)
core.mob_goto(id, cx, cy, cz)          -- a quella cella, per la strada di core.find_path
if not core.mob_going(id) then        -- arrivato (o fermo dove non c'è strada)
    core.mob_face(id, wx, wz)
    core.mob_act(id, "gather", "farm:hoe")  -- clip in loop e oggetto in mano, a tutti (protocollo 81)
end
core.mob_act(id, "", "")               -- di nuovo idle e walk
core.mob_place(id, x + 0.5, y + 1, z + 0.5)  -- messo lì, fermo: per salire dove non si cammina
core.mob_remove(id)                    -- via subito, senza morte: il mod lo riprende
```

Un tasto destro su un lavoratore arriva al mod come `core:used_mob`
(`player, target, held`); così anche su qualunque altra creatura con cui il
motore non ha fatto nulla (né tosata, né nutrita, né addomesticata): una mucca
munta, una pecora tinta. `core.mob_kind(target)` dice che creatura è. L'oggetto in mano si disegna come quello di un
giocatore: il modello `<item>_held` sull'osso `hand_R`, o l'osso `tool_<nome>`
del modello stesso. `core.node_yield(id)` dice cosa dà un blocco rotto, per chi
scava al posto di un giocatore. `mods/villagers` e `mods/helpers` sono gli esempi.

Da una clip all'altra un corpo passa in un quinto di secondo. Se le ossa hanno i
nomi di una persona (`hips`, `spine`, `chest`, `head`, `upper_arm_L`,
`forearm_L`, `hand_L` e gli stessi con `_R`, le tre di ogni braccio una
attaccata all'altra), nel passaggio le braccia girano attorno al busto invece di
attraversarlo: il mod non deve fare nulla. Quello che una clip fa di suo resta
com'è stato animato.

Un `"pet"` senza `core.mob_tame` è un **animale selvatico**: esce, pascola e
lascia il suo drop, ma nessuno lo addomestica. Colpito, va nel **panico**:
scappa correndo dal colpo per cinque secondi. `mods/animals` (maiale,
mucca, pecora, gallina) è l'esempio.

```lua
-- tasto destro con le forbici: 2 lana a terra, modello tosato per 300 s, e panico
core.mob_shear("mymod:sheep", "mymod:shears", "mymod:wool", 2, SHEEP_SHORN, 300)
-- un uovo a terra ogni 120-300 s, e uno in più fra i drop quando muore
core.mob_lays("mymod:chicken", "mymod:egg", 120, 300)
-- nutrito d'erba è innamorato 30 s (HEARTS gli gira sopra la testa): due vicini
-- fanno un cucciolo (metà taglia, il suo modello, resta vicino a un genitore,
-- adulto dopo 1200 s); non di nuovo prima di 300 s
core.mob_breed("mymod:cow", "core:grass", COW_BABY, 1200, HEARTS)
```

Le forbici si consumano se hanno `durability` (register_item): una tosatura
ne usa un punto.

Il corpo di ogni creatura (con cui cammina, passa nei varchi e viene colpita)
è preso dal suo modello: alto quanto il modello, largo quanto è da fianco a
fianco, mai più di 1.8 × 0.6 e mai meno di 0.01 × 0.01 (una formica di `mods/garden` è alta
2 cm). Due creature non stanno una dentro l'altra: si
spingono via finché fra i loro centri c'è la somma delle loro mezze larghezze
di modello (queste non limitate a 0.3: una mucca ne tiene 0.375).

Le creature trovano la strada con `core.find_path`, che un mod può usare per
qualsiasi corpo che cammina (un animale che segue il padrone, un abitante che
torna a casa):

```lua
-- da, a, e il corpo: alto 2 celle, sale 1, scende 3, nuota; 2000 celle al massimo
local via = core.find_path(x1, y1, z1, x2, y2, z2, 2, 1, 3, true, 2000)
for i = 1, #via, 3 do
    local x, y, z = via[i], via[i + 1], via[i + 2]   -- la cella dei piedi, passo dopo passo
end
```

Senza strada, o finito il budget, la lista porta alla cella **più vicina**
raggiunta: controlla se l'ultima è quella che hai chiesto.

La strada legge i blocchi dalla **forma**: un mezzo blocco è un gradino che
si sale senza saltare, un pannello sottile (una scala, una porta aperta) lascia
passare accanto. `core.node_climbable(id)` fa di un blocco una **scala**: chi ci
sta dentro sale con salto e si tiene con accovacciarsi, e la strada ci sale e
scende. `core.node_door(chiusa, aperta)` dice che due blocchi sono **una porta**:
la strada passa da una aperta e si ferma davanti a una chiusa, tranne per un
corpo che apre le porte (`opens_doors` in `register_mob`). `mods/doors` e le
scale di `mods/timber` sono gli esempi.

Un modello di un altro mod si cerca per nome con `core.model_id("suomod:kart")`,
come `core.node_id` cerca un blocco: 0 se non c'è.

Un nome di file che prova a uscire dalla cartella del mod — con una barra, una
barra rovescia o un punto iniziale — **viene rifiutato** e la chiamata
restituisce 0. Un mod è contenuto e il contenuto arriva da dove capita.

Dichiarare lo stesso nome due volte **tiene l'id**: un reload non spoglia i corpi
che lo indossano.

Dall'altra parte il client non vede mai quel percorso. Il mondo **serve** il
modello — il `.gltf` e tutto quello che nomina accanto a sé — per la stessa
strada delle texture, e il client lo ricostruisce in una cartella sua. Quello che
il mondo non serve viene cercato nella cartella dei modelli del giocatore
(`--models`), dove `mymod:persona` diventa `mymod_persona.gltf`. Un client che
non ha né l'uno né l'altra disegna la scatola che disegnava prima — mai un buco
dove c'era un giocatore.

Un modello viaggia **intero o niente**: un `.gltf` senza il buffer che nomina
non è mezzo personaggio, è un personaggio con un buco, e chi lo guarda non può
sapere quale file manca.

Un modello fatto di **parti rigide** — un veicolo con le ruote, come esporta
Sketchfab — è montato dai suoi nodi: ogni mesh senza scheletro prende la
trasformazione del nodo che la porta, rotazioni, scale e specchi compresi. Una
mesh con uno scheletro la mettono i giunti. Il davanti di un corpo è −Z: un
modello esportato con il muso verso +Z va girato nel file. Il kart di
`games/track`, com'è uscito da Sketchfab, ha già il muso verso −Z.

Il mod `mods/chest` è questo, scritto per intero: `chest:box` è `rotatable`, e i
suoi due handler — quello che apre la cassa e quello che la svuota quando viene
rotta — confrontano `ev.id` con l'id che `core.register_node` ha restituito, e
basta. **Un mod che aggiunge un blocco sposta gli id di quelli registrati dopo
di lui**: gli id sono posizionali. Un file di mondo scritto prima tiene i nomi
della sua tabella, e all'apertura i suoi chunk vengono riscritti per nome in
quella nuova. I blocchi che nessun mod caricato registra più diventano
segnaposto magenta con il loro nome (non si possono tenere in mano), e tornano
loro stessi quando il mod torna; il server li elenca all'avvio. Un id tenuto in una variabile va quindi
chiesto a `core.register_node` a ogni avvio, mai scritto a mano.

### Scrivere tante celle in una volta

`core.set_block` scrive il mondo e lo dice a chi è connesso. Come lo dice
dipende da quante celle di UNO stesso chunk hai cambiato in quel tick:

* poche — una per una, nove byte più il motivo, per sessione;
* più di 150 — il chunk viene tolto da quello che quella sessione ha e lo
  streamer glielo rimanda intero, calcolato dal mondo com'è adesso.

Una cella scritta una per una si sente dov'è: il suono di un blocco messo giù,
o di uno rotto quando diventa aria. Non quando un blocco con un modello
(`core.node_model`) diventa un altro blocco con un modello: è una mod che fa
passare qualcosa per i suoi fotogrammi — le porte di chambers sono dodici — e
suona con `core.play_sound` l'unico suono che vuole.

Non c'è niente da scegliere: il risultato è lo stesso mondo in tutti e due i
casi. Misurato: 640 celle di un chunk sono 640 messaggi contro 1 chunk, e
quattrocento celle costano 6834 byte come celle e 233 come chunk. Una sessione a
cui il mondo sta ancora arrivando non riceve niente finché non è arrivato — le
celle aspettano, non si perdono.

L'illuminazione non si paga a cella: ogni posto da cui un mod scrive (un tick,
un evento, il caricamento) è dentro un `LightRun` del server, che rifà la luce
una volta sola alla fine, per tutte le celle cambiate. Un'esplosione che scava
trecento celle in un tick (`games/front`) è un ricalcolo, non trecento. Quello
che resta da pagare è la chiamata e il chunk rimandato.

### Generare una parte del mondo: `core.register_mapgen`

Uno **stage** è un pezzo della generazione del mondo scritto in Lua. Il motore
ne registra uno suo — `core:terrain` — e un mod ne aggiunge altri:

```luau
local ORE = core.register_node("miniera:ferro", 180, 120, 90)

core.register_mapgen("miniera:vene", function(ctx)
    -- ctx.seed, ctx.height, ctx.depth (la roccia sotto y 0, 0 se non c'è), e la colonna da generare: ctx.min_x..ctx.max_x e
    -- ctx.min_z..ctx.max_z, estremi compresi, 32 per 32. Non c'è altro dentro,
    -- e non si scrive niente dentro: uno stage scrive con core.set_block e
    -- legge il terreno con core.terrain_height.
    for z = ctx.min_z, ctx.max_z, 8 do
        for x = ctx.min_x, ctx.max_x, 8 do
            local suolo = core.terrain_height(x, z)
            if suolo > 12 then
                core.set_block(x, suolo - 6, z, ORE)
            end
        end
    end
end)
```

**Sotto la roccia madre (y 0) c'è spazio fino a y -64** (`kWorldBottom`): il motore non
ci genera niente, ma uno stage può costruirci, e quei blocchi si illuminano, si salvano e si
inviano come gli altri; un corpo muore solo sotto y -80. `mods/deep` ci mette le sue cavità.

**Il mondo non ha bordo, e uno stage gira una volta per colonna** di chunk
(32×32 blocchi, tutta l'altezza), quando qualcuno ci si avvicina per la prima
volta. Quello che scrive fuori dalla sua colonna viene **scartato** senza
errore: una struttura a cavallo di due colonne la scrivono tutte e due, ognuna
la sua metà, ed è l'unico modo perché venga intera in qualunque ordine le due
colonne vengano generate. Quindi una struttura che parte da una colonna vicina
(una vena, una galleria, la chioma di un albero) va *seguita* anche da qui:
`mods/ore` guarda gli inizi di vena fino a quattro colonne prima, `mods/cave`
le gallerie dei quadrati fino a quattro più in là. E `core.get_block` fuori
dalla colonna legge quello che c'è adesso, che può essere niente: uno stage
decide da quello che c'è **dentro** la colonna, o da funzioni del seme.

Quattro regole, e sono quello che rende uno stage diverso da un mod che scrive
blocchi al caricamento:

* **L'ordine di registrazione è il contratto.** Gli stage girano nell'ordine in
  cui sono stati chiesti — quindi nell'ordine di caricamento dei mod, che
  `depends` decide — e uno stage vede quello che hanno scritto quelli prima di
  lui.
* **Si registra mentre il mod si carica, non dopo.** Gli stage girano su ogni
  colonna nuova, per tutta la vita del server — sulla regione attorno allo spawn
  subito dopo il caricamento dei mod, sul resto quando serve — ma la lista si
  chiude quando i mod hanno finito di caricarsi: chiederne uno da `on_step` viene
  **rifiutato** con un errore, invece di essere accettato e girare solo sulle
  colonne generate da lì in poi.
* **Deve essere deterministico.** Stesso seme, stesso mondo, su qualunque
  macchina. Niente orologi, niente `math.random` senza seme, niente che dipenda
  da chi è connesso: un server e un client che non sono d'accordo su com'è il
  terreno sono un desync prima del primo pacchetto.
* **`core.set_block` dentro uno stage non costa l'illuminazione.** Il mondo
  viene illuminato una volta sola alla fine della passata, e nessun chunk va
  rimandato a nessuno: è il posto dove scrivere decine di migliaia di celle.

Uno stage che va in errore ferma **il suo** mod e nessun altro: quello che aveva
già scritto resta nel mondo, gli stage registrati dopo girano lo stesso, e il
log dice che è stato lo stage.

`mods/ore` è questo meccanismo in produzione e non un esempio: registra uno
stage che sotterra carbone e ferro nella pietra, il ferro a livello 1 — cioè
dietro il piccone di `mods/tools`. Vale la pena leggerlo per due cose che
l'esempio qui sopra non mostra: l'hash deterministico scritto a mano (un double
tiene 53 bit esatti e il prodotto di due numeri a 32 bit ne fa 64, quindi
`a * b` butta via proprio i bit bassi che servono a un hash) e la regola che
sostituisce **solo** le celle che sono `core:stone`, che è quello che tiene lo
stage fuori dalla superficie, dal filler del bioma, dalla bedrock e da quello
che ha costruito uno stage registrato prima.

`mods/cave` è il secondo, e mostra la cosa che l'ordine dei mod decide davvero:
la cartella dei mod si carica in ordine di nome, gli stage girano nell'ordine in
cui sono stati chiesti, e `cave` viene prima di `ore`. Quindi le gallerie si
scavano e *poi* il minerale riempie la pietra rimasta — ed è così che una vena
finisce nella **parete** di una caverna invece che dentro un blocco che nessuno
guarderà mai. Invertire i due nomi cambia il gioco senza cambiare una riga di
codice: è il contratto di cui parla questa sezione, visto da fuori.

Le altre due regole che vale la pena copiare da lì: una caverna per quadrato di
32×32 colonne, scelta *dentro* il quadrato invece che «una colonna su N», perché
un mondo piccolo con un hash sfortunato sarebbe un mondo senza caverne e un
gate che passa solo su certi semi; e il tetto tenuto sei blocchi sotto la
superficie, controllato a ogni passo contro `core.terrain_height` della colonna
in cui la galleria si trova adesso e non di quella da cui è partita.

`games/backrooms` è il terzo, e un mondo intero fatto solo di stage
(`core.mapgen_core(false)`): una griglia di stanze di 8 che sta tutta dentro una
colonna di 32, così ogni stanza si scrive per intero e nessuna struttura va
seguita da una colonna vicina. Due cose da copiare. La pianta è funzione di x e
z e **non del seme**, e per questo anche il tick la può leggere: trova dove sono
i portali senza aver visto girare lo stage, che in un mondo caricato dal file
non gira. E quello che attraversa più livelli (le scale, i buchi nel pavimento)
si scrive **dopo** tutti i livelli della colonna: `core.replace_nodes(…, AIR,
pavimento)` di un livello fatto dopo richiuderebbe il buco aperto prima.

Una colonna già generata e poi lasciata (nessuno ci passa da un po') non viene
rigenerata: torna dal file del mondo, o dalla memoria se il server non ne ha
uno. Uno stage cambiato fra due avvii cambia solo le colonne che nessuno ha
ancora visitato, e il confine con quelle vecchie si vede. Un mod che scrive con
`core.set_block` in una colonna non ancora pronta non perde la scrittura: aspetta
che la colonna sia generata e illuminata, e poi va. `core.get_block` in una
colonna che non c'è risponde nil (non aria: non si sa), e `core.node_solid(nil)` è vero,
`core.node_name(nil)` "". TODO.md OPEN-35 e OPEN-38 hanno i numeri.

### Come si muove un corpo: `core.movement`

```luau
-- camminata, sprint, volo, salto, gravità
core.movement(12, 60, 20, 10, -40)
```

Un mondo dice quanto veloce cammina, corre, vola e salta un corpo, e quanto forte
cade. È **del mondo** e non del giocatore: ogni client che entra riceve questi
numeri nel welcome e si muove con quelli, e il server giudica le posizioni con
limiti ricavati dagli stessi numeri. Quindi un corpo a 60 m/s non è un cheat in un
mondo che l'ha dichiarato, e uno a 150 sì.

* **Mentre il mod si carica.** Da un tick è troppo tardi e viene rifiutato: i
  numeri escono nell'handshake, e un mondo che ne cambiasse a metà avrebbe
  giocatori a cui ne sono stati detti altri.
* **Rifiutato, con il motivo nel log:** una velocità negativa, non numerica o
  sopra i **256 m/s**; una gravità non numerica o **verso l'alto**. Restituisce 1
  se i numeri sono stati presi, 0 se no.
* **Il volo raddoppia con lo sprint**, come con i numeri del motore.
* **La velocità terminale, 60 m/s, non si dichiara**: è quello che ferma una
  caduta qualunque sia la gravità, anche sul client.
* **Se due mod lo chiamano vince l'ultimo caricato**, e il log dice di chi ha
  sostituito i numeri.
* **Un client connesso usa i numeri del server**, anche se un suo mod ne dichiara
  altri: il server è il lato che controlla.

Quello che **non** c'è ancora: velocità per corpo — un veicolo è un corpo che non
è un giocatore a piedi — e un server che simula il movimento invece di
verificarne la fine. TODO.md OPEN-44.

### Quanto è grande un corpo: `core.body_width`

```luau
core.body_width(1.4, 2.6)   -- un kart: largo 1.4, lungo 2.6
```

A piedi, il lato del box quadrato con cui un corpo urta, in nodi: 0.6 se il mondo
non dice niente. L'altezza resta quella del motore, 1.8. Il secondo numero conta
solo in un mondo che guida (`core.drive`): lì il corpo è un **telaio su quattro
ruote con le sospensioni**, largo `width` e lungo `length` (0: lungo quanto è
largo), simulato come corpo rigido (Jolt, `core/physics/vehicle.h`). Gira col
kart, beccheggia in frenata, si inclina in curva, e se entra troppo veloce in una
curva le gomme non tengono e scivola largo. Il telaio resta entro 26 gradi dalla
verticale e le sue ruote non prendono come terreno niente di più ripido di 50
gradi: un kart che striscia un muro non ci si corica sopra e non lo scala.

* **Mentre il mod si carica**, come `core.movement`: esce nello stesso welcome, e
  `core.movement` e `core.body_movement` la tengono.
* **Il server controlla con un box quadrato**: largo `width` a piedi; per un corpo
  che guida, il quadrato che sta dentro al telaio comunque sia girato,
  `width / 1.41`. Chi esce da un portale viene spinto fuori dal muro accanto di
  mezza larghezza, o di mezza lunghezza se guida.
* **Stare DENTRO un blocco** è l'unica domanda che fa in modo diverso: a piedi la
  fa con quel box, guidando **col solo centro**. Un telaio gira, si inclina e ha
  le ruote fuori dal suo box, quindi i due capi non concordano su cosa tocca, e
  un rifiuto che rimette il kart dove il box del server è libero lascia il telaio
  dentro il muro che stava strisciando — e il server lo rifiuta di nuovo, a ogni
  claim (TODO.md). Un kart può appoggiarsi a un muro; uno col centro dentro viene
  ancora rimesso a posto.
* **Rifiutato:** una larghezza sotto 0.2 o sopra 4, una lunghezza diversa da 0
  sotto 0.2 o sopra 8, o un numero che non è un numero.
* **Un corpo più largo di un portale nel pavimento non ci passa**: il server esenta
  solo il nodo dell'apertura, e il box largo affonda anche nei nodi accanto.

**Chi non vola non sale.** In un mondo che guida (`core.drive`), o che dichiara
volo 0, il server rifiuta un corpo che non poggia su niente ed è più in alto di
dove ha poggiato l'ultima volta di più di un salto (v² / 2g, più 0.3). Un salto,
un gradino e un atterraggio su un blocco più alto passano; una salita a velocità
di salto sopra i due nodi dei muri della pista no.

### Un corpo diverso dagli altri: `core.body_movement`

```luau
core.event.on("core:net_message", function(ev)
    if ev.text == "sali in macchina" then
        -- giocatore, camminata, sprint, volo, salto, gravità
        core.body_movement(ev.player, 12, 150, 20, 10, -40)
    end
end)
```

`core.movement` dice come si muovono i corpi del mondo; questa dice come si muove
**un** corpo, e si può chiamare quando si vuole: un veicolo, un potenziamento, un
prigioniero rallentato. Il giocatore riceve i numeri in un messaggio suo, e da quel
momento il server controlla quel corpo con quelli.

* **Un secondo di margine.** Il client continua a muoversi con i numeri vecchi
  finché il messaggio non arriva, quindi per un secondo il server accetta il più
  veloce fra i vecchi e i nuovi: rallentare qualcuno non corregge i passi che
  aveva già fatto. Il prezzo, detto: un corpo rallentato ha un secondo in cui può
  ancora andare alla velocità di prima.
* **I default sono i numeri del motore, non quelli del mondo.** Per rimettere un
  corpo come il mondo l'ha dichiarato, si passano quelli.
* **Rifiutato, con il motivo nel log:** i numeri che `core.movement` rifiuta, un
  giocatore che non è nel mondo, e chi sta solo guardando.
* **Quanto in alto, il settimo numero (`rise`).** Senza, un corpo che non vola
  può stare al massimo la cima del suo salto sopra dove poggiava (per un kart,
  più lo stacco del telaio dalle ruote). Con, quello che dice il mondo, fino a
  64: la pista passa 10, e un kart che ci arriva rimbalza come contro un
  soffitto. Chi deve restare dentro un percorso lo decide il mod, non l'altezza:
  `games/track` riporta sulla strada più vicina un kart che ne è fuori da mezzo
  secondo (`core.player_place`).

Quello che **non** c'è ancora: il server non controlla sterzo e inerzia. E i numeri
di un corpo non attraversano un portale verso un altro mondo, dove vale il welcome
di quel mondo, e non si salvano. TODO.md OPEN-47.

### In volo: `core.body_glide` e `core.body_balloon`

```luau
core.body_glide(player, core.held_item(player) == "glider:glider")   -- mods/glider
core.body_balloon(player, true)                                       -- mods/balloon
```

Altri due modi in cui si muove **un** corpo, in qualsiasi momento come `core.body_movement`, mandati al
suo client e controllati dal server con quelli.

* **Sotto un deltaplano**, un corpo che cade più veloce di 2 m/s viene preso dall'ala: portato dove
  guarda a 9 m/s scendendo di 1,6, in picchiata fino a 18 m/s e 6,6 giù guardando dritto in basso,
  rallentato verso 4 guardando in alto. Accovacciarsi chiude l'ala e il corpo cade; il suolo finisce
  il volo.
* **In mongolfiera**, il salto tenuto la solleva a 2,5 m/s, accovacciarsi la fa scendere a 3, e senza
  niente premuto scende di 0,25; i tasti la spingono a 2,5 e il vento la porta a 0,8 m/s verso +x. A
  terra si cammina.
* **Il server li ammette**: a un deltaplano la picchiata più veloce, a una mongolfiera qualunque
  altezza. E una discesa con l'uno o con l'altra non più veloce di quanto un'ala lascia scendere **non è
  una caduta** (sul server e in un mondo giocato da soli); un'ala chiusa in alto cade da dove si è
  chiusa.
* Che aspetto hanno (`core.player_wear`), quando un deltaplano è pronto, e salire e scendere dalla
  mongolfiera sono del mod.
* **Parkour per uno solo: `core.body_parkour(player, on)`.** Quello che `core.parkour` dà a un mondo
  intero, per un giocatore e in qualsiasi momento: muri su cui correre e da cui darsi la spinta, scivolate,
  `core.rope`. Per un tratto di un mondo che non è tutto parkour: le schegge di `games/soglia`.
* **Una fune senza parkour: `core.body_rope(player, on)`.** In un mondo senza parkour, permette a un
  giocatore di appendersi con `core.rope` -- solo la fune: il salto la lascia, accovacciarsi la allunga,
  lo scatto la accorcia, e il server ammette l'oscillazione. La pistola a fune di `mods/rewards`.

### Camminare sui muri: `core.body_gravity`

```luau
core.body_gravity(player, 1, 0, 0)          -- il muro verso +X è il suo pavimento
core.body_gravity(player, 0, -1, 0)         -- e di nuovo il pavimento del mondo
local dx, dy, dz = core.body_down(player)   -- da che parte cade
local ex, ey, ez = core.player_eye(player)  -- da dove vede, lungo il suo alto
```

* Una di sei direzioni, la più vicina a quella chiesta. Il corpo fa tutto girato così: camminare, saltare,
  scale, bordi, cadute, scavare e costruire; la telecamera ruota in circa mezzo secondo, e gli altri vedono
  ruotare il corpo.
* Gira intorno alla metà del corpo. Falso se entro un blocco non c'è posto per starci in piedi, per chi è a
  bordo, seduto, sdraiato o alla guida, e per un client più vecchio del protocollo 142.
* Una morte, un letto, un sedile e `core.player_place` lo rimettono dritto. Attraverso un portale il suo basso
  resta quello che era; in un altro mondo si arriva dritti.
* Ai piedi del muro che diventa pavimento lo sguardo gira con il corpo, per chi ha quel muro davanti o alle
  spalle: chi ci cammina contro continua a camminare in su. Se guardava lungo il muro, o da più lontano di
  mezzo blocco, lo sguardo resta su ciò che guardava.
* **Non scrivere `core.player_pos` più 1.62**: quello è l'occhio di chi sta dritto. `core.player_eye` va bene per
  tutti, anche per chi è accovacciato o piccolo.
* L'esempio è `mods/gravity`: pannelli che tengono chi ci cammina, e stivali che scelgono un muro con un clic.
  Un mondo a sé li ha con un collegamento nella sua `mods/` (`games/chambers/mods/gravity`); senza fornace e
  armature non ci sono ricette, e le immagini stanno accanto al mod, perché quel mondo ha texture sue.
* Un mod che guarda dov'era un giocatore un tick fa scambia un portale per un passo lungo: dopo uno spostamento
  di più di qualche blocco va riletto tutto da capo (`arrives` in `mods/gravity`).

### Uno solo sale in kart: `core.body_drive` e `core.body_model`

```luau
core.event.on("core:used", function(ev)
    if ev.id ~= KART then return end
    ev.cancel = true
    core.set_block(ev.x, ev.y, ev.z, 0)                       -- il kart ora è lui
    core.body_drive(ev.player, 12, 30, 2.6, 0.6, 1.4, 2.6)    -- accel, freno, sterzo, attrito, largo, lungo
    core.body_model(ev.player, KART_MODEL)                    -- e lo vedono così
end)
```

Un carrello è `core.body_cart(player, true)`: un blocco dichiarato binario
(`core.node_conveyor(id, velocità, altezza, salita, true)`) non trascina chi ci
cammina sopra, ma chi è in carrello lo percorre come uno scivolo, in piano, in
salita o in discesa, curvando dove un binario allo stesso livello entra di lato;
`velocità` è quella a cui porta il carrello, 0 un freno (avanti tenuto riparte).
`mods/carts` e i binari di `mods/building`.

Una barca è `core.body_boat(player, true)`: su un liquido il corpo galleggia coi
piedi 0.35 sotto il pelo, W/S remano lungo la prua (avanti fino alla `sprint`), A/D
sterzano e la chiglia toglie la deriva laterale; fuori dall'acqua cammina. Lo scafo e la posa sono del mod (`core.player_wear`,
`core.player_clip(p, "drive_idle")`): `mods/boats`.

`core.drive` e `core.body_width` dicono come guida **il mondo**, e vanno chiamate
mentre i mod caricano; `core.body_drive` dice come guida **un corpo**, quando si
vuole, e `accel` a 0 lo rimette a piedi (passando anche la larghezza di prima).
`core.eye_height(h)` dice a che altezza sta l'occhio sopra i piedi (1.62 se il
mondo non dice niente): la telecamera in prima persona e il punto da cui si
misura la portata della mano, sul client e sul server. Si chiama mentre i mod
caricano, come `core.movement`, e va nel welcome (protocollo 50). Da 0.2 a 1.8:
il box del corpo resta alto 1.8. `mods/robot` dice 1.5, la visiera del robot.

`core.parkour(true)` dice che in questo mondo i corpi a piedi fanno parkour
(`core/physics/player.cpp`), e va nel welcome come il resto (protocollo 87):

* **corsa sul muro**: in aria vicino al culmine del salto, avanti tenuto a 4 m/s
  o più, con un muro accanto (a destra o a sinistra della direzione in cui si
  va), ci si corre sopra in piano, senza gravità, per al più 5 nodi;
* **salto dal muro**: salto premuto in aria con un muro entro 0.45 si spinge via
  dal muro, a 5.5 m/s e in su col salto del mondo; mai due volte di fila dallo
  stesso lato, così fra due muri a 2 si sale rimbalzando e su uno solo no;
* **scivolata**: crouch premuto correndo (oltre il passo) mette il corpo sulla
  schiena, alto 0.8, a 1.15 volte lo sprint che rallenta, per 0.9 s: passa sotto
  un blocco alto 1; sotto un soffitto basso resta giù e va al passo accovacciato;
* **capriola all'indietro**: salto con indietro tenuto, da terra, sale di 2.2
  nodi andando indietro a 3 m/s: su un gradino alto 2 alle spalle;
* **corda**: `core.rope(true)`, dal codice del mondo sul client, spara la corda
  dall'occhio fino a 40 nodi; il corpo oscilla attorno al punto dove si aggancia
  (le mani restano a distanza di corda), i tasti spingono l'oscillazione,
  crouch allunga, sprint accorcia, salto o `core.rope(false)` stacca. Il client
  dice al server dove la corda si aggancia e quando la lascia; il server tiene
  l'aggancio solo su un blocco solido alla portata delle mani, e finché il corpo
  resta entro quella portata la discesa dell'oscillazione non è una caduta. Una
  rinascita o `core.player_place` staccano la corda, da tutte e due le parti.

In un mondo così le mani **non** si aggrappano alle sporgenze (lì un muro alto 2
è una capriola e uno alto è un camino), e il server permette quello che queste
mosse fanno: 20 m/s di oscillazione, qualunque altezza, un corpo scivolato
sotto un blocco (`limits_for`). Il robot ha le clip per ognuna: `wall_run_left`,
`wall_run_right`, `wall_jump`, `power_slide`, `backflip`, `rope_swing`.
`games/parkour` è il mondo fatto per questo.

`core.body_model` è `core.player_model` per un corpo solo. È così che si fa un
mondo in cui si arriva a piedi e si sale su un kart parcheggiato: `games/track`.

* **I numeri di velocità restano suoi.** `core.body_drive` cambia cosa *è* il
  corpo, non quanto va: `sprint` è la velocità massima e `walk` quella in
  retromarcia, e si cambiano con `core.body_movement`, che a sua volta lascia
  stare il kart (un conto alla rovescia a zero non fa scendere nessuno).
* **Salire alza il corpo di 1.07** — un telaio sta sulle sue molle — quindi un
  fermo che azzera anche il salto si fa correggere dal server: lascia il salto
  del mondo.
* **Quello che vede il giocatore del proprio corpo** con la telecamera dietro
  (`core.view`) è il modello di `core.player_model`: il welcome ne porta uno
  solo. Gli altri vedono quello di `core.body_model`. Il codice del mondo che
  gira sul client può chiamare `core.body_model(0, id)` per cambiare come
  **quella macchina** disegna il proprio corpo (0 lo rimette com'era):
  `games/track` ci mette il kart mentre si guida.
* **Un corpo disegnato come un blocco: `core.body_block(player, id)`.** Al
  posto del modello, un cubo con le facce di quel blocco, o le sue scatole per
  un blocco fatto di scatole (una lastra è mezzo cubo), con il fondo ai suoi
  piedi -- o il modello del blocco stesso, una cassa -- sempre in squadra con la
  griglia. È mirato e colpito (un colpo, una freccia) in quel blocco e in nessun
  altro posto, non nell'aria sopra; 0 rimette il modello. La scatola con cui
  cammina resta quella del motore, e quello che tiene in mano e indossa non si
  disegna. Come per
  `core.body_model`, il codice del client chiama `core.body_block(0, id)` per il
  proprio disegno.
* **Ruote che girano e sterzano.** Un modello con uno scheletro le anima da
  solo, per nome degli ossi: `steer_*` sterza attorno al proprio asse,
  `wheel_*` rotola attorno al proprio (figlio di uno `steer_*`, sterza anche),
  `steering_wheel` gira di un quarto di giro a fondo corsa. "Il proprio asse" è
  la Y dell'osso, cioè dove punta un osso di Blender. Il raggio di una ruota è
  quanto sta alto il suo centro sul fondo del modello. Sterzo e metri percorsi
  il client li legge da come il corpo si muove: niente da dichiarare, e vale
  anche per gli altri giocatori. Un blocco che indossa il modello resta fermo.
* **Clip per nome.** Un modello con delle animazioni ne suona una scelta dal
  movimento del corpo, con un quinto di secondo di dissolvenza tra una e
  l'altra: `idle`, `walk` (fino a 5.5 m/s), `run`,
  `jump_loop` (in aria), `swim`/`swim_idle` (in un liquido), `slide` (su un
  nastro in discesa da 3 m/s in su: uno scivolo) e, per il proprio
  corpo, `fly`/`fly_hover` e mentre si scava `mine`, `dig` o `chop` secondo il
  materiale del blocco (`stone`, `soil`, `wood`). Una clip che il modello non
  ha lascia quella di prima.
* **Chi guida.** In un corpo che indossa un modello con ruote (`wheel_*`) il
  client siede il modello di `core.player_model`, alla stessa origine: suona
  `kart_enter` una volta, poi `drive_idle` piegato verso `drive_left` o
  `drive_right` quanto è girato lo sterzo. Le clip di chi guida vanno quindi
  fatte attorno all'origine del veicolo. `mods/robot` e il kart di
  `games/track` sono fatti così.
* **Pezzi del veicolo.** Un pezzo che una mod fa indossare a chi guida
  (`core.player_wear`) e che si chiama come il veicolo più `_<parte>_<variante>`
  (`track_core:kart_wheel_slick` su `track_core:kart`) va sulle ossa del
  veicolo, non di chi ci siede, e le ossa del veicolo che si chiamano `<parte>`
  o `<parte>_*` non si disegnano: il pezzo le sostituisce (le quattro
  `wheel_*`). Il veicolo stesso indossato come pezzo lo vernicia: il suo tint
  colora i `tint_1..3` del veicolo. Le fiamme del nitro escono dai giunti
  `flame_*` (lungo l'osso) dei pezzi che ne hanno, se no da quelli del
  veicolo; le sgommate dalle ossa `wheel_R*`, sulla strada sotto di loro (su
  un pezzo di pista, la sua superficie).
* **Altri pezzi da una mod.** Le varianti del garage sono di `games/track`, e una mod ne aggiunge
  una emettendo `track_game:kart_part` (`part` -- `wheel`, `nose`, `pods`, `pipes` o `wing` --
  `variant`, `model`) da `core:world_ready`, col modello fatto sullo scheletro del kart. Va in fondo
  alla lista del suo pezzo, così le varianti prima tengono i loro numeri in ogni garage; un garage che
  ne aveva scelta una la cui mod poi non c'è più mostra quella del kart. `kartflag` in
  CubesAndPortals-addons è una di queste.
* **Anteprima in un pannello.** `core.ui_model(pannello, x, y, w, h, modello,
  tint, pezzi)` mette in un riquadro del pannello un modello che gira piano,
  inquadrato dalla sua misura, con i suoi colori e i pezzi (id separati da
  spazi) addosso come sopra: il garage di `games/track` mostra così il kart
  scelto. Non risponde ai click (protocollo 104). `tools/make_kart_parts.py` fa il
  kart diviso in parti (`nose`, `pods`, `pipes`) e i suoi 14 pezzi. `tools/make_kart_meshy.py` aggiunge a ogni
  slot una quinta variante, `dragon`, fatta con Meshy (concept con image-to-image
  da un render del kart, poi image-to-3D): ogni modello è sistemato nel riquadro
  del suo slot sullo stesso rig, e le sue facce prendono colori piatti secondo la
  tinta della texture di Meshy, che diventano `tint_1`/`tint_2`/`tint_3` e i
  materiali fissi del kart, così la vernice lo ricolora. La ruota è una ruota
  messa quattro volte, la pancia una pancia specchiata, e gli scarichi mettono i
  loro giunti `flame_*` alle bocche delle corna.
* **Braccia in prima persona.** Un modello registrato col nome del modello
  del giocatore più `_arms` (`robot:robot` → `robot:robot_arms`) viene
  disegnato davanti all'occhio quando la vista è in prima persona. È fatto
  nello spazio dell'occhio: origine all'occhio, avanti −Z, su +Y. Finché il
  tasto sinistro è giù suona `sword_slash` con un'arma (`tools/make_sword_arms.py`),
  `swing` con un attrezzo che scava, `swing_R` con ogni altra cosa e a mani nude;
  altrimenti `idle`. `swing_R`, se il modello non l'ha, è `swing` con il braccio
  sinistro fermo dove lo tiene `idle`, e sta anche al posto di `sword_slash` che
  manca. Ondeggia mentre si cammina. Un blocco in mano è un cubo delle sue facce nel palmo
  dell'osso `hand_R`; un pezzo di pista (`core.node_piece`) è il pezzo in
  miniatura, la sua strada col lato più lungo di 0.24 avambracci; per terra, lo
  stesso pezzo in miniatura. Vale anche nel mondo locale.
* **Vetri.** Un materiale con l'alpha del colore base sotto 1
  (`baseColorFactor`, in Blender l'Alpha del Principled BSDF) si vede
  attraverso: è disegnato dopo il resto del modello, mescolato e senza
  scrivere la profondità (i vetri dei mezzi del fronte, 0.3). L'alpha della
  texture invece ritaglia, sotto 0.5 il pixel non c'è.
* **Metallo lucido.** Un materiale il cui nome comincia con `metal_` è disegnato coi riflessi, nel suo
  colore base (il set in metallo di `mods/chess`). Nei modelli disegnati uno a uno (`core.render.model`,
  i corpi, la mano) e non nel modello fermo di un blocco.
* **Colori e accessori del giocatore.** I materiali `tint_1`, `tint_2`,
  `tint_3` del modello del giocatore (e delle sue `_arms`) prendono il
  primario, secondario e accento scelti nel menù Personaggio (protocollo 93,
  `Hello::livery`); senza scelta restano del colore del file. Gli accessori
  sono modelli col nome del giocatore più `_cap`, `_tophat`, `_headphones`,
  `_scarf`, `_bowtie`, `_medal` (`robot:robot_cap`), fatti sullo scheletro
  del giocatore e disegnati come un pezzo indossato; un mondo che non li
  registra semplicemente non li mostra. `tools/make_wear_cubes.py` li fa.
  La specie (protocollo 94, due bit sopra gli accessori: umano, uomo talpa,
  uomo rana; protocollo 119, un terzo bit sopra lo stile: donna; protocollo 137, altri cinque) sostituisce il modello del giocatore con quello col suo nome più
  `_human`, `_mole`, `_frog`, `_woman` (`robot:robot_mole`, con le sue `_arms`), sullo
  stesso scheletro; se il suo file non ha clip suona quelle del modello del giocatore. Lo stile scelto è un pezzo indossato
  di nome `<specie>_<stile>` (`robot:robot_mole_lamp`). Gli accessori sono
  quelli rifatti per la specie (`robot:robot_mole_cap`) se il mondo li
  registra, se no quelli del giocatore; un accessorio in testa sostituisce gli
  stili che sono cappelli (lampada, corona, ninfea). Un mondo che non registra
  la specie mostra il robot. Le specie da 5 a 255 sono di add-on, mod fuori dal gioco: ogni coppia
  `<modello del giocatore>_<nome>` e `<modello del giocatore>_<nome>_arms` che un mondo registra,
  `<nome>` di a-z e 0-9 e diverso da quelli del gioco, è offerta dopo quelle del gioco, in ordine di
  nome (al massimo 251). Il numero che una livrea le dà è quello del mondo -- lo stesso add-on è 5
  su un server che ha solo lui e 6 su uno che ne ha un altro prima -- quindi il client tiene la specie
  scelta per nome (`addon_species` nelle opzioni, `--addon-species NOME` per un join da script) e dice
  a ogni mondo il suo numero non appena ne conosce i modelli; fino ad allora l'hello dice il robot, e
  un mondo senza quella specie resta col robot. I suoi stili sono i pezzi
  `<quello>_style_<stile>` e `<quello>_hat_<stile>` che registra, per nome dello stile, al massimo tre
  (uno `_hat_` non si porta sotto un accessorio in testa); porta sempre `<quello>_worn` se c'è; porta
  gli accessori del robot, a meno che non registri i suoi (`<quello>_cap`). **La sua faccia cambia** con i pezzi
  `<quello>_eyes_<espressione>` e `<quello>_mouth_<espressione>`, quella del robot e delle specie del gioco come
  quella di un add-on: `shut`, `left`, `right`, `hurt`, `scared`, `sad`, `angry`, `happy` per gli occhi, `open` e le
  ultime cinque per la bocca. Il client li mette sulla testa finché dura l'espressione -- battere le palpebre, guardare
  di lato, dormire, un colpo preso, una lunga caduta, un fendente di spada, parlare in chat, un sorriso per `:)` -- e
  uno non registrato non si disegna. Li fa `tools/make_faces.py`. Una mod fa fare una faccia per tre secondi al corpo
  più vicino a un punto con `core.play_sound("core:face_<espressione>", x, y, z)`, `talk` per muovere la bocca. **I suoi suoni**
  sono file accanto all'`init.luau` della mod che porta il suo nome, `<nome>_<cosa>.ogg` (`fox/fox_hurt.ogg`; quelli del
  robot e delle specie del gioco sono in `mods/robot`): `step_dirt`, `step_stone` e `step_wood` secondo il materiale del
  terreno (`dirt` per tutto tranne gli altri due, `wood` sul ponte di un mezzo), `hurt`, `death`, e `say` per una riga in
  chat o `/call`. Li sente chiunque sia vicino, tranne i passi di chi sta accovacciato o vola. Al posto di uno che manca
  si sente il passo o il colpo comune del gioco, e per `say` niente. Quelli del gioco li sintetizza
  `tools/make_body_sounds.py`. Un mondo il cui modello del
  giocatore è un robot del gioco sotto il nome di un'altra mod (`track_core:robot`) trova una specie
  anche come `robot:robot_<nome>`, così un add-on registra i suoi modelli una volta sola e non gli
  serve nessun'altra mod; con `rooms = all` nel suo `mod.conf` ce l'ha ogni stanza del server
  ([`lizard`](https://github.com/giacomo986/CubesAndPortals-addons/tree/main/lizard) lo dice). Corpo e braccia di una
  specie non devono portarsi le clip: una che non ne ha suona quelle del modello del giocatore (e di
  `<modello del giocatore>_arms`), con le ossa trovate per nome, così il file è la sua mesh e non un
  megabyte di clip del robot. **Un mondo le cui braccia portano
  ciò che tengono** (le `robot_arms` del fronte e dell'assalto, `tools/make_front_models.py`, e quelle di yafps e del
  laboratorio, `tools/make_fps_models.py`: le armi
  sono mesh su ossa `tool_<arma>` sotto un osso `gun`, l'osso della mano destra è `wrist_R` e non c'è
  `hand_R`) lo fa tenere a ogni specie dove lo tiene il robot: le braccia di una specie -- del gioco
  o di un add-on, con clip proprie o senza -- sono mosse da tutte le clip delle braccia di quel
  mondo, e le armi, le fiammate e i bossoli sono disegnati dalle braccia del mondo lasciandone fuori
  le braccia stesse (ogni osso di nome `fp_root`, `upper_arm_*`, `forearm_*`, `hand_*` o `wrist_*`).
  Il pugno del robot è una sfera, quindi le sue clip girano il polso in qualunque modo (100 gradi e
  più rispetto all'avambraccio, che arriva di lato): su una mano che prosegue dall'avambraccio è una
  mano ripiegata all'indietro, e qualunque rotazione al polso strappa una pelle che non ha vertici
  condivisi fra mano e avambraccio (l'umano, la lucertola). Perciò un mondo registra accanto alle
  sue braccia **`<modello del giocatore>_arms_hands`**, lo stesso file con le chiavi delle ossa delle
  braccia rifatte per mani vere da `tools/make_front_hands.py`: ogni mano orientata dall'arma -- la
  destra lungo la canna con il suo punto di presa (4,6 cm lungo la mano, dove lo scheletro del
  sandbox tiene un attrezzo) sull'impugnatura, la sinistra sotto l'arma a palmo in su finché il
  pugno sinistro del robot è sull'arma -- l'avambraccio che prosegue dritto dalla mano **senza
  nessuna rotazione al polso**, il gomito una cerniera piegata di 40 e 25 gradi fissi, la spalla
  dove capita (fuori dalla vista); l'osso della mano destra si chiama di nuovo `hand_R` e la mesh
  delle braccia del robot è tolta. Un file servito da un server è al massimo 1 MiB
  (`kMaxMediaBytes`): lo strumento compatta il buffer e ne rifiuta uno più grande -- un modello
  oltre il limite non viene servito, e il client ripiega senza dire niente a schermo (lo dice il
  log del server). Con quel file, le clip delle specie e le armi vengono da lì; senza, dalle
  braccia del
  mondo con `hand_R` al posto di `wrist_R`. Il robot tiene sempre le sue. In `hand_R` allora non si
  disegna niente (`<oggetto>_held` è per
  i corpi visti da fuori), quindi braccia così devono portare tutto ciò che il loro mondo mette in
  mano. A una specie non serve niente per questo: lo stesso file `_arms` sullo scheletro del sandbox. **Un oggetto indossato nella borsa** è disegnato come `<oggetto>_<specie>` se il mondo lo registra
  (`armor:iron_chestplate_mole`, anche per la specie di un add-on), se no col pezzo fatto sul robot;
  `tools/make_armor_cubes.py` ricava un pezzo così dalla forma di qualunque corpo. Un pezzo messo da una mod
  (`core.player_wear`) con un osso di nome `helmet` copre la testa: sotto non si disegnano né capelli né cappello,
  come sotto l'elmo della borsa (`tools/make_arpg_gear_cubes.py`). Anche questo è disegnato come `<pezzo>_<specie>`
  se c'è. Quelli di un add-on si registrano a `core:world_ready`, quando `core.model_id` sa dire che cosa ha il
  mondo: `fox/init.luau`, il cui `make_wear.py` li fa con gli strumenti del gioco. Un pezzo indossato è disegnato con la stessa luce e la stessa dissolvenza del corpo che lo porta. In un pezzo indossato un osso `wag_<n>` oscilla di lato attorno alla
  verticale, ogni anello dietro al precedente secondo il suo numero, così una catena è una coda che
  scodinzola: resta indietro in curva, e di corsa scodinzola più svelta e più stretta e si alza. La schermata del titolo trova
  gli stessi file nelle cartelle delle mod, compresa quella del giocatore `~/.cubes-and-portals/mods`.
  [`lizard`](https://github.com/giacomo986/CubesAndPortals-addons/tree/main/lizard) è una di queste.
  `tools/make_species.py` li fa tutti: ogni pezzo del corpo (testa, busto,
  braccio, gamba) è un'unica superficie, primitive fuse con un remesh a voxel,
  levigate e sfoltite, con pesi sfumati alle giunture; occhi e piccoli dettagli
  restano netti. Gli accessori e gli zaini di una specie sono appoggiati al suo
  collo, al suo petto e alla sua schiena (`tools/make_wear_cubes.py`), non
  scalati da quelli del robot. Un osso `sway_*` oscilla solo in avanti, via dal petto.
  In un pezzo indossato, un osso che il giocatore non ha segue il suo
  genitore, e se si chiama `sway_*` dondola anche attorno a dove è legato, ogni corpo fuori passo
  dall'altro secondo i suoi colori. La sua testa è il punto da cui pende: data in spazio mondo a
  riposo, va messa nello spazio del rig, che è scalato (`to_rig` nei due strumenti) -- lasciata in
  mondo stava un terzo troppo in fuori e ciò che ne pendeva si staccava dal corpo.
* **Attrezzi in mano.** Un osso `tool_<nome>` si vede solo quando in mano c'è
  un oggetto che si chiama `<mod>:<nome>` (`tool_pick` per `tools:pick`), e gli
  altri `tool_*` spariscono: sulle braccia e sul proprio corpo in terza
  persona, e sugli altri giocatori (dal protocollo 48 il server manda a tutti
  cosa ha in mano ognuno).
* **Oggetti in mano.** Se il mondo ha un modello che si chiama come l'oggetto
  più `_held` (`core.register_model("ore:diamond_held", "diamond_held.gltf")`),
  chi tiene quell'oggetto lo ha nel palmo di `hand_R` al posto del cubo: un
  glTF rigido, senza scheletro, fatto attorno alla presa (origine al centro
  del pugno, +Y dove punta un attrezzo, cioè in su in prima persona, +Z verso
  l'occhio in prima persona: una cosa piatta sta nel piano XY), in metri del
  robot da 1.357 e scalato con l'avambraccio come il blocco. Vale sulle
  braccia, sul proprio corpo e sugli altri giocatori.
  `tools/make_held_models.py` fa i 41 dei mod del progetto e le icone di
  quelli che non ne avevano (le armature e il kart dei premi come miniature dei modelli indossati);
  `tools/make_gun_icons.py` rende l'icona di un'arma dal suo modello in mano.
* **Statuine.** Un oggetto chiamato `<mod>:statuette_<kind>` mette la creatura `<mod>:<kind>` sul blocco su cui si fa
  clic destro e si consuma (`mods/statuettes`). Basta registrarlo accanto alla creatura, con il suo modello `_held`.
  `tools/make_statuettes.py` fa il modello in mano e l'icona dal modello della creatura.
* **I passi di una creatura.** I file col nome del suo **modello**, `<modello>_step_dirt.ogg`, `_step_stone` e
  `_step_wood` (`villagers:mole` cammina con `mods/villagers/mole_step_*.ogg`), si sentono mentre cammina, quello del
  terreno che ha sotto. Chi non ne ha cammina in silenzio. Gli altri suoi suoni prendono il nome dal tipo (`core.register_mob`).
* **Personaggi di una storia: una faccia, un dialogo, un posto a bordo.** I personaggi degli add-on hanno tutte e tre le
  cose in file Luau fatti per essere copiati, senza codice del motore fatto apposta ([come, nella guida degli add-on](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/GUIDE.it.md#414-un-personaggio-della-storia--da-pepe-e-incontro)).
  Una faccia sono due modelli indossati dalla creatura (`core.mob_wear`), cambiati da `faces.luau`: sbatte le palpebre,
  guarda di lato, parla e sente i colpi. Un dialogo è un elenco di battute, ognuna con una faccia, e di risposte da
  scegliere (`incontro/talk.luau` e `screen.luau`); lo sente anche chi è vicino, e quello che ne viene va a tutti loro (`T.with(scena)`). A bordo di un mezzo `core.mob_ride(id, cosa, destra, su, avanti)`, richiamata a ogni
  tick con un posto nuovo, porta un lavoratore che gira per il ponte (`morsalto/crew.luau`); l'animazione del passo parte da sola,
  secondo quanto va veloce sul ponte, e `core.mob_act` gliene dà un'altra (Vela al timone). Una mod che lo gira anche
  (`core.mob_face`) lo fa dopo le altre, in un gestore di `core:tick` con priorità 100: vince l'ultima chiamata.
* **Creature a cubi: come si fanno le persone e i mostri del gioco.** Questo è lo standard per ogni abitante, nemico e
  personaggio della storia, nel gioco e negli add-on. Il corpo è costruito nel codice, cubo per cubo e in tre
  dimensioni, con un concept disegnato accanto. Non è mai ritagliato dal disegno: una figura ricavata da una vista
  frontale non ha né fianchi né retro. `tools/creature_cubes.py NOME` ne fa una (`--out CARTELLA` per provarla senza
  toccare il gioco), i `tools/creatures_*.py` hanno una funzione per ogni creatura, `tools/creatures.py` le elenca.
  1. *Il concept.* Un foglio di Gemini con al più quattro personaggi, conservato in
     `../CubesAndPortals-extra/concepts` con il suo prompt: "horizontal 16:9, FOUR separate full-body characters in one
     row, same scale and height, strict front view, symmetrical A-pose, hands empty, pixel-like voxel art of very
     small cubes about 85 cubes tall, rich detail, pure white background, no floor, no shadow, no text. From left to
     right: 1) ...". Dà i colori, i vestiti e il carattere. Niente nomi commerciali né personaggi noti.
  2. *Il corpo.* Cubi di 2 cm, una novantina per l'altezza di una persona, i alla sua destra, j in avanti, k in alto,
     l'origine tra i piedi. Articolazioni: caviglia 5, ginocchio 20, anca 37 (gambe a x 5,75), vita 44, petto 55, collo
     66, spalla 62 (braccia a x 13,25), gomito 47, polso 33. `legs`, `trunk`, `arms` e `skull` di `Body` fanno una
     persona semplice, `mirror` l'altro lato. Ogni cubo appartiene intero a un osso, e in ogni articolazione una palla
     dell'osso inferiore sta dentro quello superiore, così un ginocchio piegato non si apre.
  3. *I vestiti, tutto intorno.* `over` stende uno strato spesso un cubo su quello che c'è (un gilet, le bretelle, una
     cintura), `dye` lo colora, `skirt` appende stoffa alle due gambe (un cappotto, un grembiule), `hair`, `tuft`,
     `strands`, `ragged`, `holes` e `stains` fanno il resto. Quello che il concept non mostra si inventa e si disegna:
     bretelle incrociate sulla schiena, code della giacca, tasche dietro, orecchie, capelli sulla nuca, talloni. Ogni
     colore ha tre sfumature, scelte cubo per cubo.
  4. *Il modello.* Si sostituisce solo la mesh del `.gltf` della creatura. Ossa, clip e quello che tiene in mano (`keep`)
     restano, così ogni creatura conserva la sua clip `death`. `rig` mette lo stesso corpo sulle ossa di un soldato
     (`gunner`) o su uno scheletro generato (`posed`, dove `held` dà l'angolo di ciò che tiene la mano destra). I colori vanno in una sola immagine, `NOME_cubes.png`: una draw
     call per il corpo e una per ciò che brilla.
     Una creatura che un mod muove intera (quelle del gioco a piattaforme) non ha un modello da cui partire: `rigid`
     ne fa uno senza ossa, `loop` uno con ossa sue (perni in cubi) e una clip in loop, suonata con ogni nome che il
     gioco sceglie dal movimento (tools/creatures_platformer.py). `anim` ne fa uno con ossa sue e tutte le clip che
     servono, ognuna una funzione dei secondi che dà la posa intera, e ossa che crescono e si schiacciano (un occhio
     che si chiude, un corpo che respira): così è fatto l'Ospite (tools/ospite_clips.py), senza Blender. Un osso che
     si chiama `gaze` o `gaze_<qualcosa>`, senza ossa sotto, è un occhio che segue: ogni client lo gira, dopo la sua
     clip, verso la propria telecamera, fino a 60 gradi da dove lo punta il genitore (la linea dal perno del genitore
     al suo), così i quattordici occhi dell'Ospite guardano tutti chi li sta guardando.
  5. *I controlli.* Si fa il render da davanti, tre quarti, lato, tre quarti dietro e dietro, e si guardano tutti:
     nessun lato può essere vuoto. Poi nel gioco: camminata, colpo e morte. Un file oltre 1 MiB non viene servito
     (l'attrezzo prosegue in `NOME_2.bin`), una mesh ha al più 65535 vertici, e `tests/mods_smoke.sh` deve passare.
  I vecchi `tools/make_*.py` fanno ancora ossa e clip di queste creature, con il corpo di prima: dopo averne lanciato uno
  si rilancia `tools/creature_cubes.py NOME`, poi `tools/make_statuettes.py` per i busti.
* **Trame a pixel.** Una texture da pochi pixel per cubo da vicino si sfoca. Se il suo `sampler` nel glTF dice `magFilter` 9728
  (NEAREST) e `minFilter` 9987 (LINEAR_MIPMAP_LINEAR), il gioco la tiene nitida da vicino e la sfuma da lontano: così la nave e la
  Lanterna della Secca. Senza, resta tutto com'era. I lati dell'atlante vanno a multipli di 4. `tools/cubes.py` scrive modelli così.
* **Modelli da Meshy.** Un glTF con texture è disegnato con la sua texture
  (solo colore base, nessuna luce cotta dentro). `tools/meshy_prop.py` ne fa
  uno da un `.glb` di Meshy: misurato in metri, origine alla base o al centro,
  saldato e decimato (3000 triangoli di default), il colore cotto su un
  nuovo unwrap a 128 px (l'atlante di Meshy è troppo frammentato per
  rimpicciolirlo) e ridotto a 24 colori perché stia accanto ai blocchi da 32 px, e un foglio di quattro viste
  accanto al robot in `~/.cache/cnp_look/<nome>_sheet.png`. Il metodo che
  funziona: prima un'immagine di concetto (text-to-image di Meshy, un solo
  oggetto, sfondo neutro, vista di tre quarti, lo stile low-poly massiccio del
  gioco), approvata; poi image-to-3D da quella; poi il foglio, approvato; solo
  allora i file vanno in un mod. È per cose rigide: oggetti, arredi, statue,
  oggetti in mano. Un personaggio va al contrario: piegare un corpo generato
  sulle proporzioni del robot è stato provato con l'uomo talpa e annullato;
  `tools/make_knight_meshy.py` tiene invece lo scheletro del robot com'è e ci
  porta sopra i pezzi del cavaliere del drago: la parte alta ingrandita
  attorno all'anca finché le spalle sono quelle del robot, l'elmo un po' più
  piccolo, le braccia abbassate dalla posa ad A sulle lunghezze del robot e
  le gambe sulle sue gambe, con maniche scure dove le piastre non si toccano
  più; così ogni clip mette mani e piedi dove mette quelli del robot (il
  volante del kart, un attrezzo). Le clip del robot sono scritte nel file, un
  canale costante tenuto come una sola chiave perché resti sotto 1 MB. Il cavaliere
  è generato nella smart topology di Meshy, un centinaio di pezzi separati, ed
  è fatto come il robot: ogni pezzo segue un solo osso intero e prende un
  colore piatto letto dalla texture, rosso tint_1 e oro tint_2 che il
  giocatore tinge; la texture non viene tenuta. Non ha stili.
  [`lizard/make_lizard.py`](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/lizard/make_lizard.py) fa l'uomo lucertola, un add-on, in un terzo modo, per un modello che Meshy ha
  disegnato come fatto di cubi ma la cui mesh non ha una faccia piana (alto dettaglio, una mesh sola
  di 336792 triangoli, le scaglie solo nella texture): le sue parti vengono separate e portate sulle
  giunture del robot -- le braccia girate in giù dalla posa ad A, braccia e gambe allungate su quelle
  del robot -- e poi, a riposo, riempite di cubi di 4 cm, ognuno sull'osso che gli dà la sua altezza
  e ogni lato visibile del colore che la texture ha lì vicino (pelle tint_1, pancia tint_2,
  bardatura tint_3). Un punto è dentro una parte quando la maggior parte di cinque raggi che ne
  escono attraversa la superficie un numero dispari di volte: le parti sono aperte dove sono state
  tagliate, e alle normali della superficie non si può chiedere. La coda è il suo pezzo indossato,
  su quattro anelli `wag_*`; gli stili (cresta, collare, spine) sono cubi posati su quelli del corpo.
  [`fox/make_fox.py`](https://github.com/giacomo986/CubesAndPortals-addons/blob/main/fox/make_fox.py) fa l'uomo volpe, un altro add-on, come il
  gioco fa le sue specie: cubi di 2 cm messi insieme nel codice (tools/species_cubes.py), ognuno
  intero su un osso, con il pelo tint_1, le parti chiare tint_2 e la tunica tint_3. La coda è il suo
  pezzo indossato su quattro anelli `wag_*`. Quello che i due indossano lo fa il loro `make_wear.py`:
  gli strumenti stessi del gioco ricavano ogni pezzo dai cubi dei loro corpi.
* **Armature indossate.** Un oggetto con `wear` (`core.register_item`) va in
  uno dei quattro slot indossati della borsa (testa, petto, gambe, piedi; lo
  shift-click a borsa aperta lo mette e lo toglie). Se il mondo ha un modello
  con lo stesso nome dell'oggetto (`core.register_model("armor:iron_helmet",
  ...)`), il corpo lo porta: un glTF skinnato su ossa con gli stessi nomi di
  quelle del giocatore, disegnato con la sua posa. Dal protocollo 58 il server
  manda a tutti cosa indossa ognuno. `tools/make_armor_cubes.py` fa i venti
  di `mods/armor`, per il robot e su misura per ogni specie. Con qualcosa nello slot della testa non si
  disegnano cappelli né stile, tranne il modello `<stile>_bare` dello stile, se c'è
  (`robot_human_beard_bare`: la barba senza i capelli).
* **Accovacciato.** Ctrl tenuto a piedi (in volo resta "scendi"): il passo
  a 0.35 del `walk`, niente scatto, l'occhio a 0.8 della sua altezza. Il
  corpo suona `crouch_idle` o `crouch_walk`, e dal protocollo 51 lo vedono
  anche gli altri.
* **Chi lavora.** Col tasto sinistro giù il corpo suona la clip del suo
  attrezzo: `mine` col piccone, `dig` con la pala, `chop` con l'ascia,
  `sword_slash` con la spada e con ogni arma (un oggetto con
  il danno in `register_item` e nessun materiale in `digs`; il nome non conta), a mani nude
  quella del materiale del blocco. Dal protocollo 49 lo vedono anche gli altri.
  Il colpo di un'arma si vede intero, mezzo secondo, anche con un clic breve. In
  movimento, a mezz'aria o accovacciati, di queste clip si vede solo quello che
  fanno busto e braccia, e le gambe continuano con la loro: una mod non deve fare
  niente.

### Un'entità che vedono tutti: `core.ecs.visible`

```luau
local cartello = core.ecs.spawn("mymod:cartello", 32.5, 22.5, 30.5)
core.ecs.visible(cartello, true)    -- da qui ogni giocatore vicino la riceve
core.ecs.visible(cartello, false)   -- e da qui non più
```

Un'entità di un mod è nel mondo del server e basta, finché il mod non chiede che
la vedano gli altri. Da lì viene mandata a ogni giocatore vicino dalla stessa
strada che manda persone, creature e oggetti a terra, **come cosa**: il client la
disegna come una scatola sua, non come una persona né come una creatura, perché
il motore non sa cosa sia.

* **Solo le entità di un mod.** Un giocatore, una creatura o un oggetto a terra
  hanno già un corpo che gli ha dato il motore, e `visible` li rifiuta in
  entrambe le direzioni: un mod non può nascondere un giocatore.
* **Nasconderla non è istantaneo per chi la stava guardando**: un client dimentica
  un corpo che non riceve più dopo cinque secondi di silenzio.
* **Un modello**: `core.ecs.model(id, core.register_model(...))` la disegna col
  modello invece che con la scatola (0 torna alla scatola), i piedi alla sua y.
  Solo su un'entità resa visibile da `visible`.
* **Salute**: `core.ecs.health(id, 3)` gliene dà 3, e da lì un colpo di un
  giocatore gliene toglie quanto toglie a una creatura; `core.ecs.health(id)` la
  legge. A 0 resta dov'è: cosa voglia dire morire lo decide il mod.
* **Una clip**: `core.ecs.clip(id, "shoot")` fa suonare quella clip del suo
  modello al posto di quella che il motore sceglie dal movimento (idle, walk,
  run secondo la velocità); `core.ecs.clip(id, "")` la ridà al movimento.
  `"death"` va una volta e resta ferma sull'ultima posa: si chiama, si aspetta
  la sua durata, poi `core.ecs.kill`. Viaggia ai client (protocollo 88).
* **Quanto è grande per un colpo**: `core.ecs.box(id, 1.1, 3.2)` -- mezza
  larghezza attorno al centro, altezza dai piedi in su. Senza, un colpo la
  trova solo in un cubetto di 0.6 ai suoi piedi.
* **Dove guarda**: `core.ecs.set(id, "yaw", a)` la gira come lo sguardo di un
  giocatore (0 guarda verso -z); `core.ecs.get(id, "yaw")` lo legge. "yaw" non
  può più essere il nome di un campo di un componente.
* **Non si scontra** con niente. TODO.md OPEN-20.

### Mezzi: `core.craft`

Un'entità di un mod resa visibile può diventare un **mezzo**: una jeep, un carro
armato, un elicottero, un aereo. Il motore la muove con Jolt (lo stesso del
kart, `core/physics/craft.h`), solo sul server, un passo fisso a 60 Hz; i
giocatori ci salgono come passeggeri di un corpo (`core.ride`) e chi guida è
chi il mod ascolta.

```luau
local id = core.ecs.spawn("fronte:mezzo", x, y, z)   -- i piedi: il fondo del modello
core.ecs.visible(id, true)
core.ecs.model(id, CARRO)
core.ecs.set(id, "yaw", 0)                            -- prima di make: dove guarda
core.craft.make(id, "tracked", 3000, 1.6, 0.6, 3.2, 4, 9, 0.9)
--               tipo, kg, mezza larghezza, mezza altezza, mezza lunghezza, m/s², m/s, rad/s
```

* **`core.craft.make(id, kind, mass, half_w, half_h, half_l, accel, top, turn)`**:
  `kind` è `"wheeled"` (quattro ruote motrici, le due davanti sterzano),
  `"tracked"` (due cingoli, si gira rallentando uno, da fermo sul posto),
  `"rotor"` (spinto lungo il suo su, inclinato verso dove deve andare) o `"wing"`
  (spinto lungo il muso, sostenuto da quanto va veloce: sotto il 45% di `top`
  stalla). Le misure sono lo scafo in nodi. Rifatto, ricomincia da fermo.
  `"kart"` è il kart di un giocatore senza nessuno dentro (core/physics/vehicle.cpp, lo stesso
  telaio, loop e pareti): un bot pilota corre su quello su cui corrono i giocatori; `mass` non
  conta, `half_w` e `half_l` sono metà della larghezza e della lunghezza, `forward` e `right` gas
  e volante e `up` sopra 0,5 il nitro (le gare di games/track).
* **`core.craft.keys(id, forward, right, up, yaw)`**: quello che chiede chi
  guida, da -1 a 1, tenuto finché non si dice altro. Ruote e cingoli: gas e
  sterzo. Rotore: `forward` e `right` lo inclinano, `up` è il collettivo (0 sta
  sospeso), `yaw` lo gira. Ala: `up` muove la manetta (e lei resta dove l'ha
  lasciata), `forward` è la cloche in avanti (muso giù), `right` il rollio,
  `yaw` il timone. Chi gioca preme tasti sul suo client: il mod li manda con
  `core.net` e li passa qui.
* **`core.craft.pose(id)`**: una tabella `x y z yaw pitch roll vx vy vz speed
  grounded impact throttle`. `speed` è lungo il muso, `impact` il colpo più
  forte preso da quando lo si è chiesto l'ultima volta, in m/s (uno schianto),
  e chiederlo lo azzera.
* **`core.craft.push(id, vx, vy, vz)`**: aggiunto alla sua velocità: un'esplosione.
* **`core.craft.place(id, x, y, z, yaw, speed)`**: rimesso giù con la base in x, y, z, dritto, rivolto
  a `yaw` e lanciato a `speed` m/s lungo il muso (0 se non detto): di nuovo in strada, fuori da un portale.
* **`core.craft.mount(id, on, x, y, z)`**: un'altra entità visibile portata su
  `on` a x, y, z nel suo riferimento (x a destra, y su, z avanti): una torretta
  su uno scafo, una canna sulla torretta. `on` 0 la lascia. Rimessa a posto
  ogni tick dopo i mezzi, chi porta prima di chi è portato. Si può montare
  anche un veicolo: resta solido, non si guida e non cade da solo, e chi lo
  porta non lo spinge via. Così una nave ha scale e murate (`SOLID` nell'add-on
  `morsalto`). Al massimo 16 metri su ogni asse.
* **`core.craft.aim(id, yaw, pitch)`**: quanto una cosa montata è girata su chi
  la porta e alzata; su una non montata, come guarda nel mondo (un mortaio).
* **`core.craft.blocks(id, w, h, l, blocks, facings)`**: il veicolo è fatto di blocchi veri invece che
  di un modello (protocollo 137). `blocks` è una lista di `w * h * l` id di blocchi, prima x (verso la
  sua destra), poi z (verso la poppa), poi y; nil o 0 è aria, e `facings`, se c'è, dice come è girato
  ciascuno. Lo scafo dato a `make` deve essere grande uguale (`half_w = w / 2` e così via, quindi al
  massimo 12 x 8 x 20), e ci vanno solo cubi interi: niente lastre, modelli o liquidi. I giocatori ci
  camminano sopra, sotto e contro le pareti mentre si muove; il mondo urta lo scafo. Con solo
  `core.craft.blocks(id)` torna un modello. Il motore non lo salva: tieni i nomi dei blocchi con
  `core.storage_set`.
* **`core.craft.seat(player, id, x, y, z)`**: il giocatore portato su
  quell'entità, al posto x, y, z nel suo riferimento, finché `core.ride(player,
  0)` non lo fa scendere o l'entità non sparisce. Da seduto guarda dove vuole
  (`core.player_look`) e il suo WASD non lo muove.

Ogni mezzo è un mondo Jolt suo con i blocchi attorno; il motore poi separa due
mezzi che si sovrappongono (in proporzione alla massa) e spinge fuori dallo
scafo chi è a piedi. Dal protocollo 100 lo scafo va ai client: il corpo di un
giocatore non ci entra, ci sta sopra e viene portato con lui. Il rollio di
un'entità va ai client dal protocollo 98.

**Sul client di chi guida**, `make`, `keys` e `pose` fanno girare il mezzo anche
lì, perché parta nel frame in cui si preme il tasto e non un andata e ritorno
dopo. `core.craft.make(id, ...)` vale solo per il mezzo su cui il giocatore è
seduto (con `core.craft.seat`) e torna `false` finché il seggiolino non è
arrivato: va richiamato finché non dice `true`. Da lì `keys` sono quelle che il
mod dà sul server (le stesse, calcolate allo stesso modo) e `pose` è dove il
mezzo sarà. Il motore lo disegna lì, ci mette sopra il giocatore e porta con lui
quello che ci sta sopra o dentro. Lo confronta con le pose del server: corregge
piano gli scarti piccoli e lo rimette dove dice il server se si allontana più di
3 nodi. Scendere dal mezzo ferma la previsione. Gli altri `core.craft` sul client
non fanno niente. Esempio: `drive_here` in `games/front/mods/front_game`.

### Codice che un mondo manda al client: `side`

```
# mod.conf
name = hud
side = both        # server | client | both; server se non c'è
```

```luau
if core.side() == "server" then
    core.event.on("core:net_message", function(ev) core.net.send(ev.player, "ciao") end)
else
    core.render.pass("hud:mirino", 100, function() core.render.box(0, 60, 0) end)
end
```

Un mod dice **dove gira**. `server` è ogni mod di prima: gira dove sta il mondo.
`client` il server non lo fa girare: lo impacchetta e lo manda ai giocatori come
media. `both` gira in tutti e due i posti, ed è quello che serve a un mod per
parlare con la sua altra metà sul proprio canale — il canale di un mod è il suo
nome, e il server lo dà ai mod che fa girare. `core.side()` dice a una metà quale
è: `"server"`, `"client"`, o `"both"` in un processo che è il server di se stesso.

Sulla macchina di un giocatore il codice di un mondo:

* **non scrive il mondo e non registra niente**: blocchi, forme, modelli, oggetti,
  ricette, stage, modificatori, borse, casse, pannelli, salute e movimento sono
  del server. La funzione c'è e non fa niente, o dà un errore che dice perché;
* **non ha nessuna capability**, nemmeno `os`: un mod che ne dichiara una non
  viene caricato, e il log la nomina;
* **non alza la propria quota** di memoria o il budget di interruzione sopra i
  default;
* **muore con la sessione**: attraversare un portale è entrare in un altro mondo,
  con il codice suo;
* **conosce il suo giocatore come 1** (`core.players()[1]`): `core.player_pos(1)` è dove sta, e il
  `player` di `core:input` è 1. 0 non è nessun giocatore (`core.player_pos(0)` non dà niente),
  tranne in `core.body_model(0, ...)`, dove indica il corpo di questa macchina.

**Il giocatore può rifiutarlo**: `--world-code refuse` per tutti i mondi, o la
chiave di firma di un mondo, in esadecimale, una per riga in
`world_code_refused.txt` nella cache dei media. Un mondo rifiutato si gioca lo
stesso: il server resta l'autorità, quindi rifiutare non dà nessun vantaggio e
toglie solo quello che il mondo voleva mostrare.

Il codice di un mondo **disegna sullo schermo e sente i tasti**: `core.hud` e
`core:input`, sotto. Quello che **non** c'è ancora: un mod solo client che parli al
server senza una metà `both`. TODO.md OPEN-49.

### Sullo schermo e dai tasti: `core.hud` e `core:input`

```luau
core.hud.pass("gara:tempo", 100, function()
    core.hud.rect(0.5, 0.5, 0.026, 0.003, 223, 244, 255, 230)   -- mirino
    core.hud.text(0.5, 0.9, `{giri} / 3`, 0.045)
end)

core.event.on("core:input", function(ev)
    if ev.action == "mouse_left" then
        ev.cancel = true            -- il click è del mod: niente scavo, niente colpo
        core.net.send(0, "spara")
    end
end)
```

Un **hud pass** non è un render pass: quello gira una volta per camera, e un
portale sullo schermo disegnerebbe il tempo una volta per ogni mondo che mostra.
Questo gira **una volta per frame**, sopra la barra e sotto un pannello.
`x, y` sono frazioni dello schermo e sono **il centro** di quello che si disegna
(`align` 0 mette lì l'estremo sinistro del testo, 2 il destro); `w`, `h` e
`size` sono frazioni dell'**altezza**, così un quadrato resta quadrato a ogni
proporzione. Fuori da un pass `text`, `rect` e `image` sono rifiutate e lo dicono.

`core.hud.image(nome, x, y, w, h, a)` disegna un'immagine dei media di questo
mondo — un PNG fra le texture di un suo mod, per nome di file — con il centro in
`x, y` e le misure come `rect`; `a` è l'opacità, 0-255. Decodificata una volta
sola; un nome che il mondo non ha è detto nel log una volta e disegna niente.
Il server manda come media solo le texture dei **blocchi e degli oggetti
registrati**: un PNG che è solo un disegno per l'HUD va registrato come
oggetto che nessuno riceve (`core.register_item`), e si chiama col nome del
suo file. `games/track` fa così con le icone dei power-up e la macchia
dell'inchiostro (`track_core:item_*`, `track_core_item_boost.png`). Della
misura delle altre texture del mondo (32 px): l'atlante ne prende una sola, e
un'immagine di un'altra misura è un quadrato rosso nella borsa.

`core.hud.camera(id, x, y, w, h)` mette sullo schermo cosa vede una telecamera
del mod (`core.render.camera`), col centro in `x, y` e misure come `rect`,
nitida quanto lo schermo e ridisegnata a ogni fotogramma: uno schermo diviso
sono due di queste affiancate (la sfida di ballo di `mods/ogre`). False per una
telecamera che il mod non ha fatto, o nel primo fotogramma, quando l'immagine
non c'è ancora. Ognuna è il mondo disegnato un'altra volta: due vanno bene,
dieci no. C'è anche il corpo del giocatore, pure in prima persona.

`core.hud.item(nome, x, y, lato)` disegna il quadrato di un oggetto come lo
disegna la borsa (un pezzo di pista come la sua pianta), centro in `x, y` e
lato in frazioni dell'altezza; false per un oggetto che il mondo non ha.
`core.hud.mouse()` dice dov'è il cursore, in frazioni dello schermo come le
`x, y` di `text` (niente dove non c'è schermo): con la camera di
`core.fixed_view` il cursore è libero e i click arrivano comunque a
`core:input`, così un mod ci fa una griglia da cliccare (l'editor della pista).

`core.hud.aspect()` è larghezza diviso altezza dello schermo (0 dove non c'è
schermo). Serve a mettere qualcosa **allineato alle barre del motore**, le cui
misure sono frazioni dell'altezza: la barra della fame di `mods/hunger` è larga
quanto la hotbar, e il centro di ogni tacca va in `0.5 + dx / aspect`. Le misure
del motore sono in `src/client/ui/hud.cpp` (uno slot è 0.075 dell'altezza, lo
spazio fra due 0.0075, una barra alta 0.0165).

`core.hud.tr(testo)` è il testo nella lingua del giocatore, da `assets/lang`, o
lui stesso dove non c'è una riga per lui. `core.hud.text` cerca da sé quello che
disegna, intero: un mod che manda a capo una frase o la scrive una lettera alla
volta la chiede prima, e taglia quello che riceve, come fa `screen.luau` di
`games/cimitero`.

`core.hud.scale()` è la dimensione dell'interfaccia scelta dal giocatore in
Opzioni > Video, come il fattore per cui crescono gli slot e le barre del motore:
1 normale, 0.8 piccola, 1.25 grande, una via di mezzo su auto (1 dove non c'è
schermo). Le misure qui sopra sono a 1: un mod allineato alle barre le
moltiplica per questo, come fa `mods/hunger`. Il margine sotto la hotbar (0.02)
non cresce.

`core.hud.above(y)` tiene una battuta lontana dalle barre. Quante ce ne siano sopra la barra degli oggetti
cambia da un momento all'altro (la salute, l'armatura, il nitro di un kart, la fame, il fiato o l'esperienza
di un mod) e il motore ne tiene il conto: gli si dà dove starebbe il piede della riga più bassa, e risponde
la stessa `y`, o quella appena sopra la barra più alta quando questa arriva più su. Si sposta di
altrettanto tutto il blocco: `local up = foot - core.hud.above(foot)`. Un mod che disegna lassù una barra
sua dice dove finisce, a ogni fotogramma, con `core.hud.bar(cima)`, come fa `mods/hunger`. Tutte e due
parlano nelle misure del pass, `core.hud.zoom` compreso, e l'avviso del motore (`core.notice`) lo fa già.

`core.hud.zoom(x, y, k)` ingrandisce di `k` ciò che il pass disegna dopo,
attorno al punto `x, y` (frazioni dello schermo, come quelle di `text`): le
posizioni si allontanano da quel punto e testo, rettangoli, immagini e oggetti
crescono, così le righe spaziate a mano restano spaziate. Un blocco di testo in
un angolo si ingrandisce attorno a quell'angolo, un pannello al centro attorno al
centro: `core.hud.zoom(0.97, 0.05, core.hud.scale())` prima dei contatori in
alto a destra. `core.hud.zoom()` (o k 1) lo annulla, e ogni pass parte
annullato. `core.hud.mouse()` non si sposta: un mod che ingrandisce qualcosa da
cliccare riporta indietro il cursore da sé. Su un telefono la dimensione
dell'interfaccia in auto è 1.5, e lì il testo che non si ingrandisce è piccolo.
Una versione senza questa funzione ha `core.hud.zoom` nil: i mod inclusi lo
controllano prima. Lì, inoltre, con i comandi touch attivi il quarto in alto a
destra (x oltre 0.5, y sotto 0.5) è stretto verso il centro per lasciare liberi
i pulsanti, e `core.hud.mouse()` è riportato di conseguenza.

`core.view(distanza)` mette la camera di questo mondo **dietro** il giocatore, a
quella distanza in nodi (0 è l'occhio, al massimo 16), con il suo corpo disegnato
nel modello di `core.player_model`. Vale per il mondo che la chiede: tornare in
un mondo che non ha detto niente riporta all'occhio. Il tasto V fa lo stesso a
mano. `games/track` la chiama con 5.

`core.engine_hud_on()` dice se la barra e le barre del motore sono disegnate in
questo mondo: un mod che disegna una barra accanto a loro (`mods/hunger`,
`mods/enchant`) la nasconde con loro quando il codice di un mondo ha detto
`core.engine_hud(false)`. Finché non ci sono, il motore non scrive neanche «In
viaggio fra 3 ...»: un mod può mostrare il viaggio da sé, da `core.room_send`
all'arrivo (lo fa la nave che va nella Secca).

`core.fixed_view(x, y, z, distanza, yaw, pitch, fov, secondi)` è la camera di
`core.iso_view` tenuta su **un punto** invece che sulla testa: vola dall'occhio fin
lì in `secondi`, il cursore è libero (`core.cursor_ray`), il corpo sta fermo (i
tasti non camminano) e non si vede; `distanza` 0 la riporta all'occhio. È la
vista di `mods/chess` sopra la scacchiera.
Chiesta di nuovo con la camera già lì, va subito ai nuovi numeri: chiesta a ogni
fotogramma è una camera che il mod muove da sé, ed è così che `games/shmup` segue
un caccia lungo il piazzale e gli gira sopra mentre sale. Per tutte queste camere
`distanza` è al massimo 64 (40 fino al 2026-11-14).

`core.view_roll(gradi)` gira quelle due camere attorno a dove guardano, 180 è
sottosopra, e `core.body_turn(pitch, roll)` disegna il corpo del giocatore a
testa in giù: tutt'e due solo nell'immagine. Sul server
`core.no_fall(giocatore, secondi)` lascia cadere qualcuno da qualsiasi altezza
senza farsi male, e `core.stream_ahead(giocatore, posto, x, y, z, chunk)` fa
costruire e mandare un luogo lontano prima che ci arrivi, così nessuno lo vede
comporsi. `games/cimitero` le usa tutte e quattro per rovesciare una cattedrale
(`rovescio.luau`, `lontano.luau`).

**Le cadute** costano un punto per blocco oltre il terzo, secondo la velocità con cui si atterra: meno con una
`core.body_movement` dal peso più leggero, niente per il salto del corpo, per quanto alto lo faccia un mod. Si contano
quando il corpo tocca terra. Chi è lanciato da `core.player_launch` scende gratis per quanto era salito, e
`core.player_place` e un portale fanno ricominciare la caduta da dove portano: `core.no_fall` serve per il resto.
Un mondo fatto di salti collega `mods/falls` ed emette `falls:shod` in `core:world_ready`: chi arriva ha gli stivali
anticaduta ai piedi. Lo fa `core.wear_item(giocatore, oggetto)`, che mette addosso un oggetto al suo posto, se è libero.

`core.side_view(distanza, yaw, fov, secondi)` è la stessa camera senza
inclinazione, **di lato**, per un gioco a piattaforme: A e D camminano lungo
l'immagine, W salta, S si accuccia, e il corpo resta sul piano su cui stava
quando la camera è stata chiesta -- niente cammina dentro l'immagine. L'immagine
segue come lo schermo di un gioco a piattaforme: il corpo si sposta un poco di qua
e di là prima che scorra, poi scorre morbida, e un salto la muove meno di una caduta. `yaw` è
dove guarda la camera (0 mette +x a destra). `games/platformer` costruisce il
suo livello lungo quel piano. `core.top_view(distanza, yaw, fov, secondi)` è la
camera **dall'alto**, per uno sparatutto da sala giochi: il corpo continua a
guardare verso l'alto dello schermo (`yaw`), W A S D lo fanno scorrere senza
girarlo, e dove il mondo vola lui vola in piano -- i tasti di salto e di
accucciata restano al mod (`games/shmup` spara con la barra). `distanza` 0
riporta l'una e l'altra all'occhio. `core.top_view_at(x, y, z, distanza, yaw, fov,
secondi)` tiene quella camera sopra **un punto** mentre il corpo si muove sotto:
uno schermo che non scorre, da cabinato (`games/shmup`, dove a scorrere è il
paesaggio che il mod disegna sotto).

`core:input` arriva quando il giocatore **preme** e quando **lascia**, mentre
gioca: `mouse_left`, `mouse_right`, e i tasti `key_w`, `key_a`, `key_s`, `key_d`,
`key_space`, `key_shift`, `key_ctrl`, `key_f`, `key_r`, `key_e`, `key_q`, `key_v`,
`key_c`, `key_b`, `key_f4`, `key_f8`, `key_i`, `key_k`, `key_h`, `key_1` … `key_9`; il rilascio è lo stesso nome con `_up` (`key_w_up`,
`mouse_left_up`). Ognuno è il tasto del gioco per quello che fa, non per la lettera stampata: chi ha
spostato Avanti sulla freccia in su in Opzioni > Comandi manda ancora `key_w`. Un testo che nomina
un tasto lo scrive `{key:NOME}`, con lo stesso NOME (`"press {key:f} to take off"`,
`"{key:goals:page}: all the goals"`): il client di ogni giocatore mostra il tasto che ha lì, "F", o
"G" se l'ha spostato, in un avviso, in chat, nel testo dell'hud o in una pagina, che venga dal
server o dal lato del giocatore. Un mod con un tasto
suo lo registra: `core.register_key("miomod:scatto", "G", "Scatto")` mette "Scatto" nella pagina
Comandi, su G all'inizio e spostabile lì come quelli del gioco, e le sue pressioni arrivano come
`key_miomod:scatto` e `key_miomod:scatto_up` (`mods/torches` mostra i punti bui con un tasto suo,
`games/platformer` ci lancia le palle di fuoco). Il tasto può essere anche un pulsante del mouse:
`"MOUSE3"` quello centrale, `"MOUSE4"` e `"MOUSE5"` quelli laterali. Si chiama dalla metà del
giocatore di un mod `both`; sul server non fa niente. Con una chest aperta sopra la borsa arrivano anche `wheel_up` e
`wheel_down`, la rotella (`mods/creative` scorre le righe), e arrivano invece di girare la barra mentre la telecamera
è su un punto (core.fixed_view: `mods/french` fa lo zoom sul tavolo). Un tasto tenuto è quello premuto e non ancora lasciato. Un
handler che mette `ev.cancel = true` su una **pressione** del mouse l'ha
**reclamata**: il motore non scava, non colpisce, non piazza e non usa con quella
pressione, finché il tasto non torna su. I tasti si sentono e basta: il motore
cammina, vola e apre la borsa con i suoi comunque (`mods/creative` apre la sua
lista con C). Fanno eccezione `key_1` … `key_9`: reclamati, non cambiano
l'oggetto in mano (il fronte li usa per i posti dei mezzi). Solo sul client: il server non vede tasti,
vede quello che la metà client di un mod ha deciso di mandare — quindi un mod
`both` ascolta `core:input` solo dal lato che non è `"server"`.

### Un colpo deciso dal server: `core.player_look` e `core.raycast`

```luau
local x, y, z = core.player_pos(player)
local dx, dy, dz = core.player_look(player)
local _, _, _, muro = core.raycast(x, y + 1.62, z, dx, dy, dz, 60)
```

`player_look` è dove guarda un giocatore **secondo il server**: lo sguardo
arrivato con l'ultima posizione accettata. Con `player_pos` è un colpo che il
server lancia senza prendere la mira dal client — un client può mentire solo su
*quando* ha premuto. `raycast` restituisce il primo blocco solido lungo il raggio
e a che distanza, entro `max` (al massimo 256), o niente. **Solo blocchi**.

Un proiettile che colpisce **i corpi** è `core.shoot`: il primo corpo che si può
ferire (una creatura, o un'entità di un mod con `core.ecs.health`) prima del primo
blocco solido perde `damage` e viene respinto; torna a che distanza e se è morto.
`core.blast` è un'esplosione: tutti i corpi entro `r`, metà danno al bordo, e
torna quanti ne ha uccisi. Nessuno dei due tocca mai un giocatore.

```luau
local dist, morto = core.shoot(x, y + 1.5, z, dx, dy, dz, 80, 6)   -- niente se ha mancato
local uccisi = core.blast(x, y, z, 7, 140)
core.mob_sight("mymod:imp", 64)   -- da quanto lontano un tipo vede chi inseguire (16)
```

Sul client, `core.arms_clip("fire_shotgun")` suona una volta, dall'inizio, una clip
delle braccia in prima persona (il modello `<giocatore>_arms`), anche se sta già
suonando, e poi le lascia al motore: lo sparo di un'arma, un'arma che si alza.
`core.held_item` sul client risponde per il giocatore di questa macchina (id 1).

Le braccia a riposo suonano `idle_<oggetto>` quando ce l'hanno (`idle_shotgun`
con `yafps_game:shotgun` in mano), altrimenti `idle`: ogni arma si tiene a modo suo.

`games/yafps` è l'esempio intero: una base a più stanze in stile arena shooter moderno con
pistola, fucile a pompa, doppietta, mitragliatrice, plasma cannon e motosega (ogni arma un osso
`tool_<arma>` sotto la mano destra delle braccia del robot, le mani messe sulle
impugnature con l'IK in `tools/make_fps_models.py`), ondate di demoni fatti con
`core.register_mob`, munizioni e HUD.

### Che cosa esiste: `core.item_count`, `core.item_name`, `core.item_stack`

```luau
for id = 1, core.item_count() - 1 do
    local name = core.item_name(id)
    if name ~= "" then
        print(name, core.item_stack(id))   -- quanti ne stanno in uno slot
    end
end
```

`core.item_id` risponde su un nome che il mod **ha già**; queste tre rispondono
nell'altro senso, cioè "che cosa c'è in questo mondo". Servono a un inventario
creativo, a una casella di ricerca, a un mod che elenca quello che un mondo
tiene — cose che da Lua non si potevano nemmeno chiedere.

`item_name` risponde **vuoto** per un id che nessuno ha registrato e per un
**orfano**, cioè un item il cui mod è andato via: l'id resta (una pila in un
baule continua a valere quello che valeva) ma a nessuno si può più dare, quindi
camminare da 1 a `item_count` saltando i vuoti dà esattamente gli item che un
giocatore può ricevere. `mods/creative` è l'esempio: un pannello con un pulsante
per item, e un click dà una pila piena — `item_stack` e non 64, altrimenti ogni
attrezzo sarebbe sbagliato.

`core.item_kind(id)` dice che tipo di cosa è un item, da quello che fa: `"block"`, `"wear"`,
`"tool"` (scava), `"weapon"` (colpisce e non scava) o `"item"`. Il catalogo ci ordina le sue
schede: `core.container_tabs(x, y, z, "All|Blocks|Tools", active)` mette una colonna di schede
sotto la casella di ricerca, e un click torna come `core:ui_click` con pannello `"core:chest"`,
id `"tab"` e il numero della scheda come testo. Le etichette sono disegnate tradotte: scrivile
come chiavi di `assets/lang/*.txt`.

Un item si vede col nome fatto dal suo id (`tools:iron_pick` è "Iron pick", tradotto da
`assets/lang`), a meno che una riga di `assets/lang/<code>.txt` abbia per chiave l'id intero:
`cards:table = Card table` in en.txt, `cards:table = Tavolo da carte` in it.txt. Dagliene uno quando
un altro mod fa già lo stesso nome: cinque mod avevano un "table", tutti e cinque "Tavolo" nella
stessa borsa.

### Contenitori, cinnabar e altre cose aggiunte il 2026-09-25

Riassunto per chi scrive un mod; firme e default in [API.md](API.md).

**Contenitori fra loro.** `core.container_fill(x, y, z)` dice quanto è pieno un
contenitore, 0..1, come lo legge un comparatore (ogni slot vale la sua pila
diviso quanto ne sta in una pila), -1 se lì non c'è. `core.container_revision`
è un numero che cambia a ogni modifica del contenuto, a mano o da un mod: un
comparatore lo guarda ogni 0,25 s. `core.container_move(da, a, quanti)` sposta
la prima pila da un contenitore a un altro **così com'è** (usura e incantesimi
compresi), e `core.collect_drops(cella, contenitore)` mette dentro un
contenitore quello che giace in una cella: sono le due metà di un hopper
(`mods/cinnabar`).

**Osservare una cella.** `core.watch_cell(x, y, z, on)` chiede di sapere quando
**qualunque cosa** scrive quella cella: un mod (acqua che scorre, grano che
cresce), un giocatore che piazza o rompe, il motore (una porta aperta da una
creatura). Si sente come `core:watched`. Le osservazioni non si salvano: un
observer le richiede con un LBM quando il suo chunk si carica.

```luau
core.register_lbm("mymod:rewatch", { "mymod:sensor" }, function(cell)
    core.watch_cell(cell.x - 1, cell.y, cell.z, true)
end)
core.event.on("core:watched", function(ev) --[[ la cella è cambiata ]] end)
```

**Spostare corpi.** `core.push_mobs(x, y, z, dx, dy, dz)` sposta le creature coi
piedi in quella cella; un giocatore si sposta con `core.player_place` (il
pistone lo fa scivolare in quattro tick da 0,25).

**Blocchi.** `core.node_solid(id)` risponde true o false (1 o 0 con `api = 1`, dove va
confrontato con 1: in Luau anche 0 è vero). Un blocco `wallmounted` guarda fuori dalla faccia contro
cui è stato messo, in sei direzioni: è così che pistoni, observer e hopper
puntano anche in su e in giù (+X, -X, +Y, -Y, +Z, -Z per le facce 0..5, e i box
si scrivono col davanti verso +Z). **L'immagine di un box si legge con la prima
riga in basso**: una torcia disegnata con la testa nelle prime righe esce a testa
in giù.

**Rinominare.** `core.node_alias(vecchio, nuovo)` fa caricare come `nuovo` le celle
salvate col nome vecchio, invece del segnaposto magenta; `core.item_alias` fa lo
stesso per le pile in borse e bauli. Si leggono solo quando si apre un mondo.

**Tempo, rinascita, rigenerazione.** `core.time_of_day()` (0 mezzanotte, 0.25
alba, 0.5 mezzogiorno, 0.75 tramonto) e `core.set_time(t)`, che tutti i client
sentono subito: il letto. `core.player_spawn(player, x, y, z, on)` dove quel
giocatore rinasce, finché è connesso. `core.player_regen(player, on)` ferma o
riattiva la salute che torna da sola: la fame.

**Creature.** `core.mob_drop(nome, oggetto, max)` è un secondo drop, 0..max: la
pelle della mucca. `core.monsters_near(x, y, z, r)` conta le creature che
combattono (non `"pet"`) entro r: il letto non fa dormire se ce n'è una entro 8.

**Luce.** `core.light(x, y, z)` è quanto è illuminata una cella adesso, 0..15: la
luce dei blocchi o quella del cielo per l'ora (piena a mezzogiorno, un quinto a
mezzanotte, niente sotto `core.world_sky`). Il grano cresce da 9 in su.

**Seduti su un altro: `core.ride`.** `core.ride(player, host, x, y, z)` mette
`player` sul corpo di `host`, a x alla sua destra, y in su e z davanti (ognuno
entro 8), e ce lo tiene girando con lui: un giocatore sulle spalle di un altro. Il server lo
rimette al posto a ogni tick e non guarda le sue posizioni; lui guarda, scava,
costruisce e usa come sempre. `core.ride(player, 0)` lo fa scendere dov'è; scende
da solo se `host` se ne va. Solo sul server (protocollo 63).

**Girare, e sapere cosa c'è.** `core.node_turns(id)` dice quanti valori prende
`core.set_facing` per quel blocco: 1 senza fronte, 4 dritto, 6 a muro, 24 un
tronco; `mods/screwdriver` li scorre uno a clic. `core.loaded(x, y, z)` è 0 per una
cella la cui colonna non è in memoria, per cui `core.get_block` risponde nil.

**Incantesimi.** Una pila tiene fino a quattro incantesimi in un byte, due bit di
livello per tipo: 1 Efficienza (scava 1 + 0,5 per livello più in fretta), 2
Affilatezza (un punto in più per livello), 3 Indistruttibilità (si consuma un uso
su livello + 1), 4 Protezione (un punto di armatura per livello, indossata).
`core.enchant_held(player, livello, tipo)` mette un tipo sulla cosa in mano
(solo se è una cosa sola) lasciando gli altri; `core.held_enchant(player)`
risponde col byte: il livello del tipo k è `(v // 4^(k-1)) % 4`.

**Eventi fra mod.** Un mod dichiara un evento suo e un altro lo ascolta, senza
che nessuno dei due chiami l'altro: `mods/furnace` tiene l'esperienza della
fusione nei meta della fornace e la dà con `furnace:xp` a chi la apre;
`mods/enchant` (che dipende da `furnace`) la conta.

```luau
core.event.define("furnace:xp", { fields = { player = "number", points = "number" }, cancellable = false })
core.event.emit("furnace:xp", { player = ev.player, points = 3 })
```

`mods/building` ascolta `building:rail_laid {x, y, z}`: un binario posato da una mod con
`core.set_block` (che non fa scattare `core:placed`) prende la forma che gli darebbe una mano --
salita, curva -- con i binari intorno, appena la sua cella si può leggere (anche a `core:world_ready`).

**Tra server amici.** `core.fed_send(server, testo)` manda una riga, fino a 4000 byte, al mod con lo
stesso nome su un server amico (`--federation`, `/friend`, che condivide `mods`), che la riceve come
`core:fed_message` nella sua prima stanza; è sigillata e firmata come ogni riga tra amici, e non viene
conservata -- un amico spento non la riceve mai. `core:arrived` dice chi un portale ha portato dentro e da
quale amico. `mods/passport` usa entrambi: i timbri, e pacchi e lettere con una cassetta.

Alcuni che usano altri mod:

* **`cinnabar:source { name }`** (mods/cinnabar): un blocco di un altro mod dà energia come una leva
  accesa, una volta che quel mod ne ha detto il nome; la polvere accanto ci disegna un braccio.
  **`cinnabar:changed { x, y, z }`**: un mod ha cambiato lì un blocco che può far parte di un circuito --
  il circuito attorno viene ricalcolato. `mods/cameras` dichiara `cameras:camera_on` e avvisa a ogni
  cambio.
* **`cinnabar:family { name, find, way }`** (mods/cinnabar): molti blocchi di un mod in una volta. `find` è
  un `prefisso*` cercato una volta sola per tutti. `way` è `all` (dà energia da ogni lato, senza premere il
  blocco sotto), `out` (la dà come un ripetitore, dal lato opposto al fronte) o `join` (la polvere si limita
  a disegnare una linea verso il blocco; `find` vuoto). **`cinnabar:put { x, y, z }`**: cinnabar ha cambiato
  il blocco lì; può arrivare a metà del suo calcolo, quindi va annotato e gestito al tick dopo. Li usa
  `mods/circuits`.
* **`weather:darken { amount }`** (mods/weather): il giorno del server più scuro di tanto, 0..1, qualunque
  sia il meteo (vale il più scuro dei due): l'eclissi di `mods/sky`, che fa uscire le creature della notte.
* **`farm:season { name, left }`** (mods/farm, detto da mods/weather): la stagione, e i giorni che ne
  restano.
* **`keys:ended { player }`** (mods/keys): un giocatore che ha battuto l'Ospite è entrato nel sandbox
  (`mods/rewards`).
* **`museum:photo { player, tag, id }`** (mods/villagers): una foto offerta da un album (mods/album) di un
  luogo raro (`peak`, `hollows`, `relic`, `clouds`); il museo del villaggio in cui sta il giocatore
  prende la prima di ognuno.

### Pagine: `core.page_register` e `core.page_show`

Una pagina è una schermata stile pagina web, impaginata dal motore sul server
e disegnata con gli stessi elementi di un pannello: nessun messaggio nuovo sul
filo. Un mod la registra con un nome; quando un giocatore la apre (`/page
nome`, o un link `page:nome`) il mod riceve `core:page_open` e risponde con
`core.page_show`. Il markup, un costrutto per riga:

```
# Titolo                  una barra
## Sottotitolo            con una riga sotto
testo con [un link](page:altra) dentro, che va a capo da solo
| nome | ruolo | [kick](cmd:/kick bob) |      righe di tabella, colonne larghe quanto serve
?[scrivi qui](act:invia)                       un campo: Invio esegue la destinazione
> testo più quieto
---
```

Le destinazioni: `page:NOME` apre un'altra pagina, `cmd:/riga` esegue un
comando come il giocatore che ha cliccato (con i suoi permessi, come se
l'avesse scritto; dopo, la pagina si riapre aggiornata), `act:ID` arriva al mod
come `core:page_action`. In un campo `{text}` diventa quello che è stato
scritto. Oltre una schermata compaiono "back" e "next". Il testo è misurato con
le larghezze dei caratteri del font del client, quindi va a capo dove viene
disegnato. Nel client a processo singolo (`--quick`) le pagine dei mod ci sono
lo stesso, con `/page`. L'esempio completo è `mods/board`.

Un giocatore con `/mute` non parla agli altri neanche attraverso i mod: mentre
gira un suo comando, un'azione su una pagina o un click su un pannello, il
`core.chat` del mod verso chiunque altro è trattenuto, e lui legge una volta che è mutato. `core.is_muted` serve solo per
rispondere meglio (come fa `/msg`).

### Come si aggiunge una funzione all'API

Non a mano. Le firme stanno **una volta sola** in `src/script/api.luau`, e
`tools/api_gen` (un generatore scritto in Luau, nessuna toolchain nuova) produce
al momento della build tre file:

| file | a cosa serve |
|---|---|
| `src/script/api_generated.inc` | il glue C++: `luaL_check*`, default, valori di ritorno, registrazione |
| `docs/api.d.luau` | i tipi per il language server |
| `docs/API.md` | questa documentazione |

Aggiungere `core.node_name` è costato sei righe nella tabella descrittiva più la
funzione host: il glue, i tipi e la doc si sono aggiornati da soli. Il costo
vero dei binding senza FFI (DESIGN.md §5.4) si paga con del tooling, non a mano.

`core.event.*`, `core.register_mapgen`, `core.register_abm`/`register_lbm`, `core.ecs`,
`core.craft`, `core.net`, `core.render` e `core.hud` restano scritte a mano: prendono tabelle o
funzioni invece di scalari, e un generatore che le coprisse sarebbe più grande di quello che
sostituisce. Anche i loro tipi sono scritti a mano, nella parte `.d.luau` di
`tools/api_gen/gen.luau`: **una funzione aggiunta a una di queste va aggiunta anche lì**, o il type
checker non sa che esiste.

### Controllare i tipi: `tools/typecheck.sh`

```sh
tools/typecheck.sh                         # ogni .luau del repository
tools/typecheck.sh mods/pipes/init.luau    # solo questi
ALL=1 tools/typecheck.sh                   # con i residui attesi (sotto)
```

Due passate, stato d'uscita 1 se una delle due trova qualcosa:

1. **I tipi**, contro `docs/api.d.luau` -- quello che mostra il language server di un editor, per
   tutto il repository insieme. Il `luau-analyze` di Luau non sa ricevere un file di definizioni,
   quindi lo script ne compila una copia sua da `third_party/luau` in `build-typecheck/` con
   un'opzione `--definitions` in più (qualche minuto la prima volta, poi solo quello che è
   cambiato). Il nuovo risolutore di Luau, il suo predefinito: il vecchio trova circa 800 errori in
   codice scritto per il nuovo. Se è il checker stesso a lamentarsi -- un'opzione che non accetta
   più, il suo modo d'uso stampato -- lo script lo dice ed esce con 2: dal 2026-11-22 al 2026-11-30
   un aggiornamento di Luau gli faceva rifiutare `--definitions`, e lo script stampava "0 type
   errors" senza aver controllato niente (una globale non dichiarata è passata in track_game).
2. **La compilazione a `-O2`**, il livello del motore. Il checker non conta i registri: un chunk
   principale oltre i 200 local passa il controllo dei tipi e poi non si carica.

Cosa lascia fuori se non c'è `ALL=1`, perché non è colpa del mod:

- **`tests/mods/parts`**: un require ciclico, una globale non dichiarata e un vecchio
  `require("./x")` da un `init.luau`, messi apposta -- è il test che vengano rifiutati, o che si
  carichino ancora.
- **`tools/api_gen/gen.luau`**: le sue globali le mette `cnp_api_gen`.

**Cosa promettono i tipi**, dove è meno ovvio di una firma:

- **Una chiamata che risponde con più valori** risponde con **tutti o nessuno**: `core.player_pos`
  è `(number?, number, number)`. Il primo è opzionale e gli altri no, perché un type checker
  restringe il valore su cui si è chiesto e mai i suoi fratelli: `if not x then return end` è il
  controllo, e dopo `y` e `z` sono numeri.
- **Il payload di un evento** è `{ [string]: any }`: i suoi campi sono quelli che ha dichiarato
  `core.event.define`, e nessun tipo può saperli. Dite cosa sono dove conta: `ev.player :: number`.
- `core.register_abm`/`register_lbm` passano all'azione una `ModifierCell` (`x, y, z, id`),
  `core.ecs.system` un `EcsBatch` (`n, dt, tick, id` e una colonna per campo), uno stadio di mapgen
  un `MapgenStage` (`seed, height, depth, min_x, min_z, max_x, max_z`), `core.craft.pose` una
  `CraftPose` o nil. Un mod li può nominare: `local function stage(ctx: MapgenStage)`.

**Gli errori che un mod `--!strict` incontra più spesso**, e cosa li toglie senza cambiare quello
che il codice fa:

| il checker dice | perché | scrivete |
|---|---|---|
| `Operator '-' could not be applied to operands of types unknown and number` | una tabella letterale usata come mappa: `SIZE[name]` | `local SIZE: { [string]: number } = { ... }` |
| `Expected type table, got 'string \| {number} \| ...'` | una lista di tuple miste | `local LOOT: { { any } } = { ... }` |
| `Cannot call a value of the union type` | una funzione dichiarata prima (`local f: (number) -> () = function() end`) e assegnata dopo, chiamata con un `ev.*` | il cast sull'argomento, alla chiamata: `f(ev.player :: number)` |
| `Value of type 'X?' could be nil` dopo un `if v then` | `v` è un upvalue, e un controllo su un upvalue non lo restringe | copiatelo prima: `local b = boss; if b then ... b.id` |
| `Expected this to be 'number', but got 'number?'` | un valore che il codice sa che c'è (un campo di un'entità dato allo spawn, il fratello di un valore controllato) | `core.ecs.get(e, "vx") :: number` |
| `Unknown global 'x'` | un nome usato **sopra** il suo `local` è una globale, e un'altra | spostate il `local` in su: è un bug, non un tipo |
| `Unknown require: unsupported path` | `require("./x")` in un `init.luau` | `require("@self/x")` |
| `Module does not return exactly 1 value` | il file richiesto si esegue per quello che fa | `return nil` in fondo |

La riga `Unknown global` non è un tipo: il gestore di `keys:level` di `backrooms_exit` scriveva in `level_d`
sopra la riga che la dichiara, quindi indicizzava una globale che non esiste e si fermava lì, prima
di mettere il giocatore nel livello -- e le luci che dal livello 5 in poi si spengono non si sono
mai spente. È a questo che serve un controllo pulito: gli errori di tipo nascondono i pochi che non
lo sono.

**Cosa un controllo pulito non vede**, trovato lo stesso giorno in codice che lo passava:

- **0 è vero.** Con `api = 1` le chiamate che rispondono sì o no (`core.loaded`,
  `core.node_solid`...) rispondono 1 o 0, e in Luau sono falsi solo `nil` e `false`:
  `if core.loaded(x, y, z) then` si prende sempre. Le bandiere del fronte si alzavano su terreno che
  non c'era ancora, una volta, dalla 0.9 alla 0.18 -- ed è per questo che `api = 2` risponde true o
  false.
- **Il testo di un client non è un numero finché non lo si controlla.** `tonumber(w[i]) :: number`
  dice al checker che lo è; un client che manda altro fa fallire il gestore, e un gestore che
  fallisce spegne il mod -- per tutti in quel mondo. Controllateli uno per uno e scartate il
  messaggio.

### La modalità survival: livelli dietro i portali

Un mondo nuovo può essere **sandbox** (la piazza con i suoi portali) o **survival** (niente
piazza, `cnp_server --survival` sulla stanza sandbox, il file `mode` del mondo). **Un mod non
chiede mai la modalità**: guarda i dati. Così una correzione a un mod vale per tutte e due.

- `core.plaza()` dà `lo, hi` della piazza (20, 100) o `nil` dove non c'è: chi la teneva
  libera (alberi, villaggi, rovine, ...) o ci costruiva sopra (scalini, banco, scacchi, ...)
  segue questa risposta.
- `core.seed()` è il seme anche fuori da uno stadio di mapgen; `core.world_spawn()` risponde
  già mentre i mod caricano, in un mondo senza piazza.
- `core:died {player, x, y, z}`: un giocatore è morto (già rimesso al letto o allo spawn).
  `mods/grave` ci mette la borsa in una tomba (`core.bag_to_container`).
- `core.mob_health(id, hp)`: una creatura più robusta di come `core.register_mob` la fa.

**I siti** sono di `mods/gates`, funzione del seme e di celle di 256: dove stanno, di che
mondo, con che difficoltà `d` da 1 a 10 (cresce di uno ogni 300 nodi dallo spawn). Le bocche
di ogni mondo (due per i sette con chiave) vanno ai siti più vicini ai giocatori; chi entra
porta con sé la riga `core.player_carried`:

```
site=<id> d=<1..10> s=<seme del sito> t=<stanza>
```

Altri mod chiedono i siti con `gates:ask {x, z, r, tag, player}` e ricevono subito
`gates:sites {tag, list = "stanza d x z;..."}`, senza quelli che `player` ha già fatto
(`mods/villagers` ne fa dicerie e indicazioni). `maps:pin {player, label, x, z, colour}`
mette un punto sulla mappa (1 viola, 2 verde).

**Il protocollo dei livelli** sta in `mods/keys`, collegato in ogni mondo a tema. Chi arriva
da un sito riceve uno **slot** di quel mondo (0 è la prova scritta a mano, sempre dov'era). Lo
slot `n` è un quadrato di 2048 che parte da `x = 8192 + (n % 16) * 2048, z = (n // 16) * 2048`.
Un mondo che ha un livello suo risponde agli eventi così:

| evento | chi lo emette | campi | cosa vuol dire |
|---|---|---|---|
| `keys:level` | `mods/keys` | `player, slot, d, seed, ox, oz` | costruisci il livello dello slot e portaci il giocatore; annullabile: chi lo annulla l'ha preso, altrimenti il giocatore fa la prova del mondo |
| `keys:start` | il mondo | `player, slot, ex, ey, ez` | l'uscita: un buco largo 1 e alto 2 in `ex ey ez`, rivolto a +x, a 8-20 dall'inizio |
| `keys:cleared` | il mondo | `player, slot` | il livello è fatto |
| `keys:earned` | il mondo | `player, key` | la prova del mondo è superata (vale anche per un livello) |
| `keys:reward` | `mods/keys` (sandbox) | `player, list` | le ricompense vinte, a `mods/gates` che le mette in una cassa al sito |

**L'uscita nascosta.** Le due celle in `ex + 1` (davanti al buco) sono una parete del livello,
e la cella sopra di loro, in `ex + 1, ey + 2`, la riempie `mods/keys` con una lampada spenta
(`keys:hint`): l'unico segno. A `keys:cleared` le due celle diventano aria, la lampada si
accende e la prima bocca del mondo verso la sandbox va nel buco, aperta solo a chi ha finito.
Il livello porta il giocatore indietro con un pezzo di sola andata, di solito un portale del
mondo stesso (`core.portal_open`, aperto solo a livello fatto: due portali collegati vanno nei
due sensi). Un livello di `d >= 4` dà la chiave del mondo; ogni livello dà una ricompensa.

Lo stadio di mapgen del mondo riconosce le colonne di uno slot dalla x (`>= 8192`) e ne
costruisce il piano, una funzione dello slot, di `d` e del seme salvati nello storage del mod
all'arrivo. Così le colonne si fanno quando servono e restano nel file del mondo. Esempi:
`games/parkour/mods/parkour` (stazioni e salti), `games/backrooms/mods/backrooms_exit`,
`games/arpg/mods/arpg_game` (`L.add_level`), `games/track/mods/track_core` (un circuito,
`track_core:level` / `track_core:laid`), `games/chambers/mods/chambers_game` (una copia della
fila di camere da x 20000).

### Livelli fatti di pezzi salvati: `mods/zones`

Una **zona** è un volume del mondo salvato come pezzo di livello; un **livello** è fatto di zone
unite varco a varco. Il mod tiene le zone (nello storage condiviso del server, così ogni stanza ha
le stesse) e posa i livelli; il mod di un mondo ne chiede uno e mette le sue cose dove stanno i
marcatori.

**Farne una**, in gioco: si costruisce il pezzo, poi nel suo volume

- blocchi `zones:doorway`, un rettangolo pieno in uno dei quattro lati (non in un angolo, non
  dentro): salvato come il buco che segna, col suo lato, larghezza e altezza, e il blocco che ha
  sotto, che è quello che chiude il varco quando non ci si attacca niente;
- `zones:start`, `zones:exit`, `zones:mob`, `zones:loot`, `zones:key`, `zones:trigger`: salvati come
  aria, con quale marcatore era e da che parte guardava (girano `upright`);

e `/zone save MONDO NOME X1 Y1 Z1 X2 Y2 Z2 [start|room|end]`. La zona è `MONDO.NOME`, al massimo
64 x 64 e alta 48. `/zone set ID d MIN MAX | weight N | mirror on|off | role start|room|end` dice a
quali difficoltà va bene (da 1 a 10), quanto spesso esce, se può essere posata specchiata, e se
comincia un livello, lo finisce o è una stanza lungo la strada.

**Di chi è.** Una zona è della chiave che l'ha salvata (`core.player_key`) ed è `private`: la usano
solo i livelli chiesti con quella chiave come `owner`. Con `/zone propose ID` chi l'ha fatta la
rende `proposed`: gli admin nella stanza vengono avvisati, un admin che entra dopo sente quante ne
aspettano, e `/page zones` le elenca, ognuna con **show** (`/zone show ID`: quella zona da sola,
posata accanto all'admin com'è stata salvata), **approve** e **refuse**. `/zone approve ID` di un
admin la rende `approved`, in ogni livello del suo mondo; `/zone refuse ID` (o `private`) la
rimette privata, e così fa chi l'ha fatta quando la salva di nuovo o la cambia: quello che è stato
guardato era la zona com'era.

**L'officina** (`mods/workshop`) è dove un giocatore fa tutto questo senza coordinate: `/workshop`
lo porta in una stanza sua, `workshop-` e l'inizio della sua chiave, fatta dal modello
`[room workshop-*]` del file delle stanze (lo scrivono i mondi del menu del titolo e
`tools/track.sh`; un server che non ce l'ha lo dice). La stanza è piatta, pacifica, senza fame né
meteo; chi la possiede vola, non si fa male, scava in fretta, un blocco messo giù non si consuma e
uno scavato non dà niente. Lì non c'è il catalogo: lo zaino è lo stesso in tutte le stanze. Al suo
posto un pennello, dato all'ingresso, mette giù i blocchi di un mondo: `/workshop blocks`, il
pulsante **Blocks** del pannello o il pennello su un blocco senza averne scelto uno aprono la sua
tavolozza -- i blocchi del mondo che l'officina ha (`games/workshop/mods`, collegamenti alle mod dei
blocchi dei mondi, che in una stanza `workshop-*` lasciano fuori le regole del loro mondo; per ora
quelli delle chambers, dell'arpg, delle backrooms, del parkour, dell'Inferno, del fronte e dell'assalto) e i segnaposto. Un clic destro mette quello scelto sulla faccia cliccata;
una pedana, una presa, un bersaglio o il fondo di un pozzo prendono il posto del blocco cliccato;
una porta sono le sue quattro celle di traverso a dove guarda il giocatore, un pulsante o una
pedana il loro due per due. Una bacchetta, data all'ingresso, sceglie il volume con due angoli (disegnato sullo schermo) e apre un
pannello: nome, mondo, start/room/end, difficoltà, peso, specchio, poi **Save**, **Try** (un
livello con le zone di quel mondo, le approvate e le proprie, posato su un terreno di prova 400 a
sud dello spawn, togliendo prima il precedente, col giocatore messo al suo inizio), **Back** e
**Propose**. `/zone try` e `/zone show` sono di chiunque nella propria officina, altrove di un
admin. Un'altra mod esegue una riga di `/zone` come detta da un giocatore con
`core.event.emit("zones:do", { player = p, line = "propose chambers.hall" })`.

**Le zone che arrivano col gioco** stanno in `mods/zones/shipped.luau`, che uno strumento scrive
leggendo un world file (quello della prima stanza, dove sta lo storage condiviso del server), su
un mondo che nessun server ha aperto:

```
python3 tools/zones_ship.py WORLD_FILE --list        # cosa c'è
python3 tools/zones_ship.py WORLD_FILE               # ogni zona approvata, al posto di quelle del file
python3 tools/zones_ship.py WORLD_FILE --keep chambers.hall   # quella, aggiunta a quelle del file
```

`--all` prende anche le private, `--world NOME` quelle di un mondo, `-o FILE` scrive altrove. Una
zona distribuita è approvata e di nessuno, su ogni server. Salvandoci sopra con `/zone save`, su
quel server vale la propria; `/zone delete` di quella fa tornare quella del gioco, e quella del
gioco non si può cancellare.

**Chiedere un livello**, da un altro mod:

```luau
core.event.on("zones:mark", function(ev)
    -- ev.tag, ev.kind ("start", "exit", "mob", "loot", "key", "trigger"), ev.x, ev.y, ev.z,
    -- ev.facing (da 0 a 3, girato come la sua zona)
end)
core.event.on("zones:laid", function(ev)
    -- ev.tag, ev.pieces (0: il mondo non ha zone con cui cominciare), e il volume del livello,
    -- da ev.x1 ev.y1 ev.z1 a ev.x2 ev.y2 ev.z2
end)
core.event.emit("zones:lay", { tag = "mio 7", world = "chambers", owner = core.player_key(player),
                               x = 9000, y = 20, z = 100, seed = 42, d = 3, count = 6 })
```

`x y z` è dove va l'angolo più basso della prima zona, non girata; le altre crescono dai suoi
varchi, da qualunque parte guardino. Il livello viene scritto 4000 celle a tick, ogni `zones:mark`
arriva quando è in piedi, poi `zones:laid`. `tag` è una parola di chi chiede, per riconoscere le
risposte.

Un mondo i cui blocchi fanno qualcosa (una porta, un pulsante) li nomina una volta, mentre la sua
mod si carica, e prima di `zones:laid` sente dove è stato posato ognuno, col suo orientamento girato
come la sua zona:

```luau
core.event.emit("zones:watch", { names = "chambers_core:door chambers_core:button" })
core.event.on("zones:block", function(ev)
    -- ev.tag, ev.name, ev.x, ev.y, ev.z, ev.facing
end)
```

**Le chambers fatte di zone** (`games/chambers/mods/chambers_game`). Le quindici camere restano
come sono; il livello di un sito survival si posa con le zone chambers approvate quando ce ne sono
(altrimenti la copia della fila come prima), il pulsante a tempo dell'ultima stanza ne posa un
livello per chi l'ha premuto (in un posto suo, più difficile a ogni livello superato, di nuovo
nell'ultima stanza dopo l'uscita), e lì funziona anche `/zone try chambers`. Quello che c'è in un
livello funziona per regola:

| Costruito | Fa |
|---|---|
| `chambers_core:door` (quattro celle) | si apre quando qualcuno ci arriva vicino, a meno che una delle quattro cose sotto la comandi: ognuna comanda la porta più vicina |
| un pulsante a pavimento (due per due) | tutti i pulsanti di una porta premuti (da un corpo o un cubo): è aperta |
| un pulsante a tempo | la porta aperta per 12 s, l'orologio sopra |
| un bersaglio | un corpo sopra apre la porta per sempre; una pedana lancia sul più vicino |
| segnaposto `zones:mob` | una torretta, rivolta verso l'inizio; si sveglia quando qualcuno arriva entro 12; tutte quelle di una porta a terra: è aperta |
| una presa (nel soffitto) | fa cadere un cubo, e di nuovo quando cade fuori dal livello o sta sul fondo di un pozzo |
| una pedana (due per due, nel pavimento) | lancia un corpo sul bersaglio più vicino entro 24, dritto in su senza |
| un piedistallo | la pistola intera |
| `chambers_core:pit` (nel pavimento) | un secondo sopra, o sotto il livello, e un corpo torna all'inizio |
| segnaposto `zones:start`, `zones:exit` | dove viene messo un giocatore; il livello superato (di un sito: la sua uscita si apre, con un portale fino lì) |

I pannelli bianchi prendono i portali come ovunque nelle chambers. Il campo dissolvente e i portali
fissi non sono ancora nelle zone.

**L'arpg fatto di zone** (`games/arpg/mods/arpg_game`). Le terre di un sito survival si posano con
le zone arpg approvate quando ce ne sono (altrimenti con le aree dell'arpg, come prima), `count`
3 + d; lì funziona anche `/zone try arpg`. Nell'arpg tutto sta a una sola altezza, quindi il
pavimento di una zona arpg è il suo strato più basso: posato al pavimento delle terre, quello che
ci sta sopra sta dove stanno le creature e i forzieri dell'arpg. Tutto il livello è un'area delle
terre, al livello del sito (2 d - 3); per segnaposto:

| Segnaposto | È |
|---|---|
| `zones:start` | dove arriva il giocatore; l'uscita del sito è un blocco di roccia quattro a ovest |
| `zones:mob` | un branco delle creature della zona, più grande col livello; uno su cinque un campione e i suoi tre |
| `zones:exit` | il signore (il signore delle tombe, l'ala di brace dalla d 6) e quattro dei suoi: a terra, le terre sono superate e un portale riporta all'inizio |
| `zones:loot` | un forziere |
| `zones:trigger` | una cosa da rompere: un barile, una cassa o un'urna |

`/zone try` posa un livello col suo strato più basso al livello del pavimento sotto i piedi.

**Le backrooms fatte di zone** (`games/backrooms/mods/backrooms_exit`). Il livello di un sito
survival nuovo si posa con le zone backrooms approvate quando ce ne sono, 2 + d sul Livello 0 (il
pavimento, lo strato più basso di una zona, a y 20); un sito già giocato tiene il livello che
aveva, e senza zone è quello delle stanze come prima. Il giocatore arriva a `zones:start`,
l'uscita del sito è un blocco di carta da parati quattro a ovest, e la stanza d'uscita è dove sta
`zones:exit`: la radio porta lì e raggiungerla supera il livello. Tutto il resto di una zona sono
i suoi blocchi -- le sue luci -- e il buio porta le creature come ovunque lì.

**Il parkour fatto di zone** (`games/parkour/mods/parkour`). Il livello di un sito survival nuovo
si posa con le zone parkour approvate quando ce ne sono, 3 + d, col loro strato più basso al
pavimento del percorso (y 30); un sito già giocato tiene il suo. Il giocatore arriva a
`zones:start` (l'uscita in un blocco di cemento a est), ogni `parkour:pad` posato è un posto dove
una caduta riporta -- prima il più vicino all'inizio -- e `zones:exit` è la cima: raggiunta, il
livello è superato e una porta lì riporta giù all'inizio. I cuscini che lanciano e le lastre che
cedono funzionano come ovunque nel percorso; un cuscino in una zona lancia dove guarda il corpo.

**L'Inferno fatto di zone** (`games/inferno/mods/inferno_heart`). La fortezza di un sito survival
nuovo si posa con le zone inferno approvate quando ce ne sono, 2 + d, col loro strato più basso al
pavimento (y 29); un sito già giocato tiene la sua. Il giocatore arriva a `zones:start` (l'uscita
in un blocco di mattoni a ovest); ogni `inferno_heart:brazier` posato è uno da accendere e ogni
blocco `inferno_heart:gate` posato è il cancello che aprono; il guardiano si leva a `zones:exit`
quando ardono tutti, con d - 1 della fortezza, e ogni `zones:mob` è un bruto o uno spettro che esce
quando qualcuno arriva entro 16. Il guardiano a terra supera il livello, e una cella di fuoco vicino
all'uscita riporta all'inizio.

**Zone sparse su un campo.** Un mondo di terreno aperto chiede zone affiancate invece che
collegate: file lungo z, ognuna riempita lungo x con zone pescate per peso, girate e (se possono)
specchiate dal seme, due celle del terreno del campo tra l'una e l'altra, ogni varco chiuso. Il
campo viene prima spianato -- `ground` a y - 1, aria per `h` in su -- ma solo se ci sono zone da
posare; senza, `zones:laid` dice 0 pezzi e il campo resta com'è.

```luau
core.event.emit("zones:scatter", { tag = "field", world = "front", owner = "", x = 8, y = 20, z = 44,
                                   w = 240, len = 168, h = 16, ground = "front_core:grass", seed = 7, d = 5 })
```

**Il fronte** (`games/front/mods/front_game`) rifà la fascia tra i cortili delle due basi (z da 44
a 211, x da 8 a 247) con le zone fronte approvate all'avvio e a ogni nuovo round: si combatte su
terreno nuovo, e intero. I suoi segnaposto `zones:key` sono i punti da prendere -- il più a ovest,
il più vicino al centro, il più a est; se sono meno di tre, quelli del campo prendono il loro posto.
**L'assalto** (`games/assault/mods/assault_game`) tiene le roccaforti, la sala e la fuga come sono,
e sparge le zone assalto approvate nella valle davanti a ognuna delle prime tre roccaforti, ai lati
della strada, quando quella roccaforte viene presidiata (posate davanti agli alleati: la dimensione
non è tenuta su disco, e una scrittura su una colonna non ancora fatta la aspetta).

**Come si posa un livello** (`layout.luau`, che non legge né scrive il mondo: le stesse zone, seme,
numero e `d` danno lo stesso livello ovunque). Prima una zona "start"; poi una "room" attaccata al
varco aperto più recente a cui si adatta -- stessa larghezza, altezza e tipo, le due facce opposte --
provando ognuno dei suoi varchi e, se può essere specchiata, in tutti e due i modi, in un ordine
estratto dal seme, peso 3 tre volte più probabile per primo di peso 1; due zone non condividono mai
una cella; per ultima una zona "end". Un tentativo che si avvolge su se stesso e non ha posto per la
fine si butta per il successivo, sedici al massimo. Un lato è 0 +x, 1 -z, 2 -x, 3 +z, così un quarto
di giro porta ognuno al successivo.

**La rotazione di un blocco gira con la sua zona** (`turns.luau`): `upright` e `facedir` con due
tabelle ricavate dalle matrici dell'engine (`src/core/media/face_tiles.h`), `wallmounted` con la sua
faccia. Un blocco specchiato è giusto quando la sua forma è uguale ai due lati del suo mezzo -- una
scala, un tronco, una cassa; una zona con un blocco che non lo è non va messa `mirror on`.

**Non c'è ancora**: un livello posato da uno stage di mapgen, che serve a uno slot survival
(TODO.md); zone fornite col gioco come file; tipi di varco diversi da "door".

---

## Esempio minimo

```lua
--!strict
local BLU = core.register_node("mio:blu", 60, 90, 220)

for i = 0, 9 do
    core.set_block(50 + i, 20, 50, BLU)
end

local t = 0.0
function on_step(dt: number)
    t += dt
end
```

con

```
name = mio
version = 0.1.0
capabilities =
```

I mod in `mods/` sono esempi funzionanti:

- `spike` — nessuna capability, una torre e un portale che si muove ogni frame;
- `beacons` — `capabilities = os`, `depends = spike`, un faro che pulsa;
- `palette` — venti blocchi dichiarati in un ciclo, che è anche la prova che
  l'atlante cresce da solo (da 16 a 64 tile) senza toccare niente nel motore;
- `guard` — annulla `core:pre_place` dentro la piazza dei portali, sostituisce
  il blocco sopra y=30, e alza un evento suo che `beacons` ascolta dalla propria
  VM. Nessuna riga di motore è stata scritta per la regola "qui non si
  costruisce";
- `garden` — due coppie che scalano (`core.portal_scale`) nello stesso mondo: un'apertura grande
  come una porta su una alta un ottavo di blocco, così chi entra esce grande un sedicesimo, e una
  piccola sotto un vetro su una dodici volte più larga, appesa a faccia in giù sopra il giardino:
  una miniatura in cui guardare; quella piccola in uno stipite di pezzi `core.node_box` spessi un
  trentaduesimo di nodo;
  chi ci sta piccolo cammina veloce quanto dice la taglia (nessun aumento: la stessa sensazione che
  da grandi); e insetti a grandezza vera, worker che guida lei: formiche tra un nido e
  i fiori (ognuna nella sua corsia lungo una strada dritta, `core.mob_place` a ogni tick), coccinelle a zonzo, farfalle che volano di fiore in fiore (`core.mob_place` a ogni
  tick, `hover`), ognuno con i suoni `_say`, `_hurt` e `_death` (`tools/make_garden_sounds.py`);
- `portal` — una cornice di `portal:frame` attorno a un buco d'aria, in piedi o
  coricata, apre un portale (`core.portal_open`, quante cornici si vuole: il
  server dà le 40 aperture vere a quelle vicine ai giocatori) e la
  collega all'ultima rimasta sola (`core.portal_link`); il tasto destro sulla
  cornice apre il suo menù, con le altre cornici a cui collegarla. Finché non
  è collegata il client la chiude con una membrana verde animata, che si apre
  dal centro sull'immagine quando l'altro capo arriva (0.9 s);
- `chambers_game` e `lab` — la portal gun: ogni colpo è un `core.portal_open`
  col colore del tasto (1 blu, 2 arancione), così il primo portale sparato è
  chiuso nel suo colore finché non c'è il secondo;
- `games/track` (`track_core`) e `games/inferno` (`inferno_track`) — la pista
  dell'inferno, fra due stanze con tre bocche ciascuna (fino a 4 per mondo):
  la cornice A della pista (apertura 1, `--portal-to @inferno/2`) porta a B,
  l'apertura 2 dell'inferno, che riporta ad A (`@pista/1`); C (apertura 1 del
  inferno, `@pista/2`) porta a D, l'apertura 2 della pista, che riporta a C
  (`@inferno/1`). Le aperture 2 e 3 si mettono con `core.set_portal` e
  `core.portal_place` come le prime due. Un corpo che guida
  (`core.body_drive`) passa nell'altra stanza ancora in kart, se quella stanza
  conosce il modello che indossa, e con lui la riga di `core.player_carry`
  (qui: il giro in corso), che di là si legge con `core.player_carried`; la
  stanza lasciata lo sa da `core.body_taken` e non parcheggia un kart che è
  andato via. `track_game` gira in tutte e due le stanze e cronometra
  solo i gate della sua (`inferno = true`). Dietro a una cornice che un kart
  attraversa serve spazio: il kart supera il piano di qualche nodo prima che
  il passaggio sia risposto;
- `tools` — un blocco che chiede il livello 1, il piccone che lo apre e la pala
  che non lo apre, con le ricette per farsene altri. È il posto dove sta un
  attrezzo: il motore mette i secondi e i materiali sui propri blocchi e lascia
  livelli e attrezzi al contenuto.
