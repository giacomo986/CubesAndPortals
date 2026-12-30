#!/bin/bash
# Il mondo di partenza (i mod di mods/) con un portale per ogni mondo a tema --
# pista kart, inferno, arena, rovine, camere di prova, backrooms e parkour -- ognuno in una struttura
# (e il laboratorio, che si apre solo con le sette chiavi, mods/keys)
# a tema sulla piazza (mods/gates), e in ognuno un portale per tornare.
#
#   tools/track.sh                # un server con undici stanze e un client nel sandbox,
#                                 # tutti i mondi sbloccati (ALL_OPEN, solo qui), tu proprietario
#                                 # (--owner): il catalogo creativo (C) e i comandi admin
#   tools/track.sh --fresh        # butta via i mondi salvati; l'assalto con 100000 crediti
#   tools/track.sh --survival     # niente piazza, spawn sulla terra, portali sparsi (worlds/track-survival/)
#   tools/track.sh -- --shot 20   # quello dopo -- va al client
#   tools/track.sh --fresh --lap grand:2 -- --play-seconds 120
#                                 # il pilota scriptato: dal kart della piazzola alla linea
#                                 # della pista (loop ring grand inferno loops portal), Space,
#                                 # "solo", e N giri (3) della sua `line` in track_game;
#                                 # --lap grand::bots la gara di 3 giri contro i bot
#
# Il sandbox è alto 256 (--world-top), come un mondo nuovo del menù: le montagne
# ci salgono fino a circa 200. Vale per un mondo creato da qui in poi: uno già
# salvato tiene l'altezza del suo .shape (64 se fatto prima), quindi --fresh.
#
# Le mod in ~/.cubes-and-portals/mods vanno al sandbox e alle sale tascabili,
# come per un mondo avviato dal menù; quelle con `rooms = all` nel mod.conf (le
# specie degli add-on, CubesAndPortals-addons/lizard) il server le porta in tutte le stanze.
#
# Le aperture del sandbox: 0 (40.5 ... 44.5, guarda +Z) la pista, 1 (60.5 ...
# 60.5, guarda +X) l'inferno, 2 l'arena, 3 le rovine, 4 le camere di prova, 5 le backrooms, 6 il
# parkour (le ultime cinque messe sulla piazza da mods/gates), 7 il laboratorio; 8-14 gli archi
# delle uscite sul bordo nord della piazza (mods/keys), sigillati in rosso a chi non ha la
# chiave di quel mondo; 15 il fronte (90.5 ... 58.5, mods/gates), andata e ritorno; 16 l'assalto
# (90.5 ... 76.5), il cui mondo non si salva; 17-23 una seconda entrata per
# ognuno dei sette mondi con chiave (survival: due siti dello stesso mondo insieme); 24-27 le
# sale tascabili (mods/pocket: alla porta tascabile più vicina a un giocatore). Il client guarda dentro solo le
# due più vicine. Il gioco a piattaforme (40.5 ... 26.5) e lo sparatutto da sala
# giochi (56.5 ... 26.5) non hanno una bocca del mondo: sono stanze del file delle
# stanze, dietro un portale fra stanze che prende in prestito una bocca libera. La pista dell'inferno va
# dalla pista all'inferno e ritorno, tre bocche per stanza: la cornice A della
# pista (apertura 1) e B dell'inferno (apertura 2) si portano l'una all'altra, e
# così C dell'inferno (apertura 1) e D della pista (apertura 2). Mondi, chiavi e
# log stanno in worlds/track/ (ignorata da git).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="${BUILD:-$ROOT/build-release}"
SEED="${SEED:-1}"
PORT="${PORT:-25301}"
NAME="${NAME:-${USER:-giocatore}}"
HERE="${CNP_TRACK_DIR:-$ROOT/worlds/track}"

FRESH=0
SURVIVAL=()
CLIENT_ARGS=()
LAP=""
while [ $# -gt 0 ]; do
    case "$1" in
        --fresh) FRESH=1 ;;
        --lap) LAP="$2"; shift ;;
        --survival) SURVIVAL=(--survival); HERE="${CNP_TRACK_DIR:-$ROOT/worlds/track-survival}" ;;
        --)      shift; CLIENT_ARGS=("$@"); break ;;
        -h|--help) sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "track.sh: non conosco '$1' (--fresh, --survival, --lap PISTA[:GIRI[:bots]], -- ARGOMENTI DEL CLIENT)"; exit 2 ;;
    esac
    shift
done

# --lap: nel kart della piazzola (110 -14), la strada fino alla linea di
# partenza della pista, Space e "solo" nel menù che apre (o "bots": la gara a
# tre giri contro i bot), il via, poi la sua linea N volte. La linea è quella di
# track_game, la stessa che seguono i bot; qui solo come ci si arriva.
if [ -n "$LAP" ]; then
    IFS=: read -r TRACK LAPS MODE <<< "$LAP"
    LAPS="${LAPS:-3}"
    MODE="${MODE:-solo}"
    [ "$MODE" = bots ] && LAPS=3
    case "$TRACK" in
        loop)    KEY="";        WAY="106,-6;96,0;96,14;98,20;60,20;36,20" ;;
        ring)    KEY="ring";    WAY="118,-30;120,-44;120,-56;118,-60" ;;
        grand)   KEY="grand";   WAY="120,-4;148,4;148,22;155,31" ;;
        inferno) KEY="inferno"; WAY="106,-6;96,-4.5;80,-4.5;62,-4.5" ;;
        loops)   KEY="loops";   WAY="106,-6;96,-4.5;80,-4.5;14,-4.5;12,4;12,28;10,35.5;3,36;0,38" ;;
        portal)  KEY="portal";  WAY="100,-30;84,-40;36,-40;36,-52;28,-62;16,-64" ;;
        *) echo "track.sh: --lap $TRACK? (loop ring grand inferno loops portal)"; exit 2 ;;
    esac
    LINE="$(grep -A1 "key = \"$KEY\"," "$ROOT/games/track/mods/track_game/init.luau" \
            | sed -n 's/.*line = "\([^"]*\)".*/\1/p' | head -1)"
    [ -n "$LINE" ] || { echo "track.sh: nessuna line per $TRACK in track_game"; exit 1; }
    PATH_PTS="$WAY;#key_space;%$MODE;@"
    for _ in $(seq "$LAPS"); do PATH_PTS="$PATH_PTS;$LINE"; done
    PATH_PTS="$PATH_PTS;${LINE%%;*}"   # e oltre il traguardo, che chiude l'ultimo giro
    CLIENT_ARGS=(--use-at 110,20,-14 --walk-path "$PATH_PTS" ${CLIENT_ARGS[@]+"${CLIENT_ARGS[@]}"})
fi

# Release: in Debug una colonna ci mette ~30 ms a illuminarsi, e il kart corre di più.
if [ ! -f "$BUILD/build.ninja" ]; then
    echo "== configuro $BUILD (Release)"
    cmake -S "$ROOT" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release > /dev/null
fi
echo "== compilo cnp_server e cnp_client"
cmake --build "$BUILD" -j --target cnp_server cnp_client | tail -1

SRV="$BUILD/src/server/cnp_server"
CLI="$BUILD/src/client/cnp_client"

mkdir -p "$HERE"
if [ "$FRESH" = 1 ]; then
    rm -f "$HERE"/sandbox.world* "$HERE"/pista.world* "$HERE"/inferno.world* \
          "$HERE"/arena.world* "$HERE"/arpg.world* "$HERE"/chambers.world* "$HERE"/backrooms.world* "$HERE"/backrooms_deep.world* "$HERE"/parkour.world* "$HERE"/laboratorio.world* "$HERE"/front.world* "$HERE"/platformer.world* "$HERE"/shmup.world* "$HERE"/defense.world* "$HERE"/skies.world* "$HERE"/cimitero.world* "$HERE"/wasteland.world* "$HERE"/secca.world* "$HERE"/soglia.world* "$HERE"/casa.world* \
          "$HERE"/home-*.world* "$HERE"/workshop-*.world* "$HERE"/rooms.conf
    echo "== mondi salvati cancellati"
fi

# Proprietario del server, anche su un mondo già salvato: i comandi admin, e il
# permesso creative (moderatore in su) apre il catalogo con C. In survival il
# catalogo resta chiuso (creative a nobody).
OWNER=(--owner "$NAME")
echo "== $NAME proprietario: catalogo creativo con C"

# L'assalto: con --fresh anche tools/assault_test, 100000 crediti per provare
# il negozio; i suoi mod accanto, in collegamenti simbolici.
ASSAULT_MODS="$ROOT/games/assault/mods"
if [ "$FRESH" = 1 ]; then
    ASSAULT_MODS="$HERE/assault_mods"
    rm -rf "$ASSAULT_MODS"
    mkdir -p "$ASSAULT_MODS"
    for m in "$ROOT"/games/assault/mods/*/; do ln -s "${m%/}" "$ASSAULT_MODS/"; done
    ln -s "$ROOT/tools/assault_test" "$ASSAULT_MODS/assault_test"
    echo "== assalto con 100000 crediti di prova"
fi

# Tutti i mondi aperti: i mod in collegamenti simbolici, e una copia di keys con
# ALL_OPEN acceso. Il mods/keys del repo resta a false, com'è nel gioco che esce.
SANDBOX_MODS="$HERE/sandbox_mods"
rm -rf "$SANDBOX_MODS"
mkdir -p "$SANDBOX_MODS"
for m in "$ROOT"/mods/*/; do ln -s "${m%/}" "$SANDBOX_MODS/"; done
rm "$SANDBOX_MODS/keys"
cp -r "$ROOT/mods/keys" "$SANDBOX_MODS/keys"
sed -i 's/^local ALL_OPEN = false/local ALL_OPEN = true/' "$SANDBOX_MODS/keys/init.luau"
grep -q '^local ALL_OPEN = true' "$SANDBOX_MODS/keys/init.luau" \
    || { echo "track.sh: ALL_OPEN non trovato in mods/keys/init.luau"; exit 1; }
echo "== tutti i mondi sbloccati"

# Un rooms.conf di prima che la stanza personale fosse una piattaforma nel
# vuoto: il modello home-* prende no-plaza.
if [ -f "$HERE/rooms.conf" ] && ! awk '/^\[room home-\*\]$/{h=1;next} /^\[room /{h=0} h&&/^no-plaza$/{f=1} END{exit !f}' "$HERE/rooms.conf"; then
    sed -i '/^\[room home-\*\]$/a no-plaza' "$HERE/rooms.conf"
fi
# Le stanze avviate a server acceso (--rooms-file): il modello home-*, da cui
# nasce la stanza personale di ogni giocatore la prima volta che una sua
# cornice ci porta ("my room" nel menu della cornice, mods/portal e mods/home).
# Un mondo come il sandbox, con le stesse mod, in un file suo. Scritto solo se
# manca: /room add ci aggiunge le sue stanze.
if [ ! -f "$HERE/rooms.conf" ]; then
    {
        echo "# Stanze avviate quando qualcosa ci porta (--rooms-file)."
        echo "[room home-*]"
        echo "world-file $HERE/{name}.world"
        # Una piattaforma nel vuoto (mods/home): niente piazza, o le mod ci
        # appendono attorno i loro tavoli e bauli.
        echo "no-plaza"
        echo "mods $SANDBOX_MODS"
        [ ${#SURVIVAL[@]} -gt 0 ] && echo "survival"
        [ -d "$HOME/.cubes-and-portals/mods" ] && echo "user-mods $HOME/.cubes-and-portals/mods"
        # L'officina di ogni giocatore (/workshop, mods/workshop): mai survival.
        echo "[room workshop-*]"
        echo "world-file $HERE/{name}.world"
        echo "no-plaza"
        echo "mods $SANDBOX_MODS"
        echo "user-mods $ROOT/games/workshop/mods"
        echo "textures $ROOT/games/workshop/textures"
        echo "fallback-textures $ROOT/assets/textures"
        true
    } > "$HERE/rooms.conf"
fi

# Il gioco a piattaforme, lo sparatutto da sala giochi, il tower defense, le
# isole sospese, il cimitero della sposa e la wasteland dello sposo
# (games/platformer, shmup, defense, skies, cimitero, wasteland) non partono col
# server: stanno nel file delle stanze, e ognuno si avvia quando qualcuno si
# avvicina al suo cancello sulla piazza (mods/gates) e si ferma un minuto dopo
# che l'ultimo se n'è andato. La Secca (games/secca) non ha un cancello: ci porta la
# Morsalto (add-on morsalto); nemmeno la Soglia (games/soglia): ci porta la breccia
# del laboratorio, a storia quasi finita; né la casa (games/casa), dove porta il congegno
# di Bruno (mods/miccia). Gli ultimi sette caricano le mod del sandbox, e ne
# prendono anche le texture.
# Un mondo salvato tiene i blocchi com'erano: se il luogo di uno dei mondi degli
# sposi, o il laboratorio, è cambiato da allora (layout.luau) si rifà, come in tools/cimitero.sh:
# lì nessuno costruisce. Borsa, monete e missioni restano.
for g in cimitero wasteland laboratorio secca soglia casa; do
    PLACE="$(cat "$ROOT/games/$g/mods/$g"/{layout,*_pianta}.luau 2>/dev/null | sha1sum | cut -c1-40)"
    if [ -f "$HERE/$g.world" ] && [ "$(cat "$HERE/$g.place" 2>/dev/null)" != "$PLACE" ]; then
        echo "== $g: il luogo è cambiato, lo rifaccio tenendo borsa e missioni"
        python3 - "$HERE/$g.world" <<'PY' || { echo "track.sh: non riesco ad aggiornare $g.world; prova --fresh"; exit 1; }
import sqlite3, sys
db = sqlite3.connect(sys.argv[1])
with db:
    for table in ("chunks", "node_meta", "containers", "players"):
        db.execute(f"DELETE FROM {table}")
db.close()
PY
    fi
    echo "$PLACE" > "$HERE/$g.place"
done
for g in platformer shmup defense skies cimitero wasteland secca soglia casa; do
    grep -q "^\[room $g\]" "$HERE/rooms.conf" || {
        echo ""
        echo "[room $g]"
        echo "world-file $HERE/$g.world"
        echo "mods $ROOT/games/$g/mods"
        echo "textures $ROOT/games/$g/textures"
        case $g in defense|skies|cimitero|wasteland|secca|soglia|casa) echo "fallback-textures $ROOT/assets/textures" ;; esac
    } >> "$HERE/rooms.conf"
done

# Le mod del giocatore (~/.cubes-and-portals/mods), al sandbox e alle sale
# tascabili come le dà il menù del titolo: una con `rooms = all` (una specie,
# CubesAndPortals-addons/lizard) il server la porta da sé in tutte le altre stanze.
USER_MODS=()
if [ -d "$HOME/.cubes-and-portals/mods" ]; then
    USER_MODS=(--user-mods "$HOME/.cubes-and-portals/mods")
    echo "== mod del giocatore da $HOME/.cubes-and-portals/mods: $(ls "$HOME/.cubes-and-portals/mods" | tr '\n' ' ')"
fi
# Altre mod al sandbox, come quelle del giocatore: tools/film.sh ci mette
# tools/film_mods (la mod film, `rooms = all`, in ogni stanza).
if [ -n "${CNP_EXTRA_USER_MODS:-}" ]; then
    USER_MODS+=(--user-mods "$CNP_EXTRA_USER_MODS")
    echo "== mod in più da $CNP_EXTRA_USER_MODS: $(ls "$CNP_EXTRA_USER_MODS" | tr '\n' ' ')"
fi

if ss -uln 2>/dev/null | grep -q ":$PORT "; then
    echo "track.sh: la porta UDP $PORT è già in uso; PORT=25311 tools/track.sh"
    exit 1
fi

# Un server solo con due stanze (protocollo 56): il sandbox e la pista, sulla
# stessa porta. Ogni bocca dice in quale stanza porta e da quale apertura di là
# si esce: /0 sulla pista è la piazzola, /0 qui è l'apertura davanti a cui si
# nasce. Borsa e vita passano da una stanza all'altra; chiavi e ticket tra le
# stanze li fa il server da sé.
SERVER=""
# SIGTERM fa salvare e chiudere: aspetta, così i due file restano interi.
stop_server() {
    [ -n "$SERVER" ] || return 0
    kill -0 "$SERVER" 2>/dev/null || return 0
    kill -TERM "$SERVER" 2>/dev/null || true
    wait "$SERVER" 2>/dev/null || true
}
trap stop_server EXIT
trap 'exit 130' INT TERM

# The last run's logs kept beside the new ones: a crash is told about after
# the game was started again, and by then its log was written over.
for f in server.log client.log; do [ -f "$HERE/$f" ] && mv -f "$HERE/$f" "$HERE/$f.prev"; done
echo "== avvio il server (sandbox, pista, inferno, arena, arpg, camere di prova, backrooms, parkour, laboratorio, fronte, assalto e le sale tascabili) sulla porta $PORT"
# --ticks 0: senza, un server in ascolto si ferma dopo 50 s.
"$SRV" --listen "$PORT" --ticks 0 --seed "$SEED" --portals --rooms-file "$HERE/rooms.conf" "${OWNER[@]}" \
    --room sandbox ${SURVIVAL[@]+"${SURVIVAL[@]}"} ${USER_MODS[@]+"${USER_MODS[@]}"} --mods "$SANDBOX_MODS" --world-file "$HERE/sandbox.world" --world-top 256 \
        --portal-to @pista/0 --portal-to @inferno/0 --portal-to @arena/0 --portal-to @arpg/0 \
        --portal-to @chambers/0 --portal-to @backrooms/0 --portal-to @parkour/0 \
        --portal-to @laboratorio/0 \
        --portal-to @pista/3 --portal-to @inferno/3 --portal-to @arena/1 --portal-to @arpg/1 \
        --portal-to @chambers/1 --portal-to @backrooms/1 --portal-to @parkour/1 \
        --portal-to @front/0 --portal-to @assalto/0 \
        --portal-to @pista/0 --portal-to @inferno/0 --portal-to @arena/0 --portal-to @arpg/0 \
        --portal-to @chambers/0 --portal-to @backrooms/0 --portal-to @parkour/0 \
        --portal-to @pockets/0 --portal-to @pockets/1 --portal-to @pockets/2 --portal-to @pockets/3 \
    --room pista --mods "$ROOT/games/track/mods" --textures "$ROOT/games/track/textures" \
        --world-file "$HERE/pista.world" --portal-to @sandbox/0 --portal-to @inferno/2 --portal-to @inferno/1 \
        --portal-to @sandbox/8 \
    --room inferno --mods "$ROOT/games/inferno/mods" --textures "$ROOT/games/inferno/textures" --fallback-textures "$ROOT/assets/textures" \
        --world-file "$HERE/inferno.world" --portal-to @sandbox/1 --portal-to @pista/2 --portal-to @pista/1 \
        --portal-to @sandbox/9 \
    --room arena --mods "$ROOT/games/yafps/mods" --textures "$ROOT/games/yafps/textures" \
        --world-file "$HERE/arena.world" --portal-to @sandbox/2 --portal-to @sandbox/10 \
    --room arpg --mods "$ROOT/games/arpg/mods" \
        --world-file "$HERE/arpg.world" --portal-to @sandbox/3 --portal-to @sandbox/11 \
    --room chambers --mods "$ROOT/games/chambers/mods" --textures "$ROOT/games/chambers/textures" \
        --world-file "$HERE/chambers.world" --portal-to @sandbox/4 --portal-to @sandbox/12 \
    --room backrooms --mods "$ROOT/games/backrooms/mods" --textures "$ROOT/games/backrooms/textures" --world-top 96 \
        --world-file "$HERE/backrooms.world" --portal-to @sandbox/5 --portal-to @sandbox/13 \
        --portal-to @backrooms_deep/0 \
    --room backrooms_deep --mods "$ROOT/games/backrooms/mods" --textures "$ROOT/games/backrooms/textures" --world-top 96 \
        --no-mod keys --no-mod backrooms_exit \
        --world-file "$HERE/backrooms_deep.world" --portal-to @backrooms/2 --portal-to @backrooms/2 \
    --room parkour --mods "$ROOT/games/parkour/mods" --textures "$ROOT/games/parkour/textures" \
        --world-file "$HERE/parkour.world" --portal-to @sandbox/6 --portal-to @sandbox/14 \
    --room laboratorio --mods "$ROOT/games/laboratorio/mods" --textures "$ROOT/games/laboratorio/textures" --fallback-textures "$ROOT/assets/textures" \
        --world-file "$HERE/laboratorio.world" --portal-to @sandbox/7 --portal-to @sandbox/7 \
    --room front --mods "$ROOT/games/front/mods" \
        --world-file "$HERE/front.world" --portal-to @sandbox/15 \
    --room assalto --mods "$ASSAULT_MODS" \
        --portal-to @sandbox/16 --portal-to @sandbox/16 \
    --room pockets ${USER_MODS[@]+"${USER_MODS[@]}"} --mods "$SANDBOX_MODS" --world-file "$HERE/pockets.world" \
        --portal-to @sandbox/24 --portal-to @sandbox/25 --portal-to @sandbox/26 --portal-to @sandbox/27 \
    > "$HERE/server.log" 2>&1 &
SERVER=$!
for _ in $(seq 1 300); do
    [ "$(grep -c "listening on UDP" "$HERE/server.log" 2>/dev/null)" -ge 12 ] && break
    if ! kill -0 "$SERVER" 2>/dev/null; then
        echo "track.sh: il server si è fermato:"; tail -20 "$HERE/server.log"; exit 1
    fi
    sleep 0.1
done
if [ "$(grep -c "listening on UDP" "$HERE/server.log")" -lt 12 ]; then
    echo "track.sh: le undici stanze non ascoltano dopo 30 s:"; tail -20 "$HERE/server.log"; exit 1
fi

grep -h "leads to room" "$HERE/server.log" | sed 's/^ */   /'

cat <<INFO

== Come si arriva alla pista

  Si nasce davanti alla prima apertura del sandbox: camminaci dentro e sei
  a piedi sulla piazzola della pista. Tasto destro su un kart per salire (e
  un altro per scendere); WASD guida, la telecamera segue da dietro. Il
  portale della piazzola riporta qui.

== E all'inferno

  La seconda apertura, a 60.5 21 60.5 nella piazza: si esce in una camera di
  scoria con la cornice di ossidiana, fra caverne, mari di lava (bruciano),
  glowrock e ponti di mattoni. Borsa e vita vengono con te; lo stesso portale
  riporta nella piazza.

== E agli altri mondi a tema

  Sparsi sulla piazza, ognuno nella sua struttura (mods/gates): l'arena in
  in stile arena shooter dietro una porta di una base con le strisce gialle e nere
  (28.5 21 64.5), le rovine in stile action RPG isometrico sotto un arco di mattoni fra le
  tombe (78.5 21 34.5), le camere di prova in stile puzzle a portali in un muro di
  pannelli bianchi (84.5 21 84.5), le backrooms in un muro di carta da parati
  gialla (16.5 21 28.5), il percorso di parkour sotto un'impalcatura
  arancione e nera (16.5 21 52.5), il fronte in una porta di bunker fra sacchi
  di sabbia e due bandiere (90.5 21 58.5). Si vede dentro solo i due portali
  più vicini.

== E ai due giochi nuovi

  Sul lato sud della piazza: il gioco a piattaforme dietro un tubo verde in un
  muro di mattoni (40.5 21 26.5) e lo sparatutto da sala giochi dentro un
  cabinato nero (56.5 21 26.5). Le loro stanze si avviano quando ti avvicini
  al cancello (un secondo o due la prima volta) e si fermano da sole.
  Log: $HERE/server.log

INFO

# CNP_NO_CLIENT=1: il server solo, finché non lo fermi (Ctrl+C); i client a
# parte, uno dopo l'altro (tools/film.sh --server, per girare a riprese).
if [ -n "${CNP_NO_CLIENT:-}" ]; then
    echo "== solo il server, sulla porta $PORT; Ctrl+C lo ferma"
    wait "$SERVER"
    exit 0
fi

echo "== entro come $NAME"
# What the client says goes to the terminal and to client.log beside the
# server's, for when something only went wrong on this side.
stdbuf -oL "$CLI" --connect 127.0.0.1 --port "$PORT" --name "$NAME" \
    --player-key "$HERE/player.key" ${CLIENT_ARGS[@]+"${CLIENT_ARGS[@]}"} 2>&1 | tee "$HERE/client.log" || true
