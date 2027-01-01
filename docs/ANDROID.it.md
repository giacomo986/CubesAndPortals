# Android

Un APK arm64 del client, con dentro `cnp_server` e i dati del gioco. Iniziato il 2026-12-07
(TODO.md OPEN-52): gira su un telefono (sotto). Rilasciato la prima volta con la 0.22.0-alpha.1:
l'APK è nella pagina della release accanto ai pacchetti desktop, caricato a mano (BUILDING.it.md, Versioni).

## Come si costruisce

```sh
tools/dist/package-android.sh            # build-android/dist/cubes-and-portals-<versione>-android-arm64.apk
adb install -r build-android/dist/*.apk
```

Il primo avvio configura `build-android/` con l'NDK. Di Android, in questo repository ci sono solo
`android/AndroidManifest.xml` e lo script; gli strumenti stanno fuori:

| Cosa | Dove | Per cambiarlo |
|---|---|---|
| SDK (build-tools 36, piattaforma android-36) | `~/Android/Sdk` | `ANDROID_HOME` |
| NDK 30 | `~/Android/Sdk/ndk/<versione>`, la più recente | `ANDROID_NDK` |
| JDK 17 (per `apksigner` e `keytool`) e la chiave di firma | `~/dev/CubesAndPortals-android/` | `CNP_ANDROID`, `JAVA_HOME` |

La chiave è una chiave di debug che lo script crea la prima volta. Per uno store serve una chiave
di release.

Niente Gradle, perché non c'è Java: `android.app.NativeActivity` carica `libcnp_client.so`,
l'`android_main` di raylib chiama il nostro `main()`, `aapt2` crea l'APK e `apksigner` lo firma.

## Cosa cambia rispetto alla build desktop

- **Android 8 (API 26) e successivi, solo arm64.** Dalla 26 c'è AAudio. Cosa costa: mancano
  `getentropy` (28) e `backtrace` (33). I byte casuali vengono quindi da `arc4random_buf`, e non ci
  sono stack dump né watchdog: un crash si legge nel tombstone di logcat.
- **GLES 3.0.** Gli shader restano GLSL 3.30. `gfx_shader_create` li riscrive in `300 es` quando
  li compila. I piani di taglio dei portali diventano un varying, e il fragment shader scarta dove
  il valore è sotto zero (DESIGN.md 2.4, strada B).
- **Dati.** `mods/`, `games/` e `assets/` (gli stessi file che `stage.sh` mette nel pacchetto
  desktop) entrano nell'APK sotto `data/`, elencati in `data/files.txt`. Ogni contenuto entra una volta sola: l'albero
  condivide file con i symlink (1480 MB seguendoli, 500 MB di file diversi), quindi `files.txt`
  elenca gli altri come `percorso<TAB>il percorso che lo contiene`, copiati da quello sul
  telefono. L'APK pesa circa 165 MB; la copia sul telefono circa 1,5 GB. Non symlink: il server di un mondo
  non offre ai client il codice di una mod che contiene un link verso fuori, e lo sparo dello
  sparatutto smetteva di funzionare. Gli hard link la memoria delle app Android li rifiuta. Al primo avvio di ogni
  nuovo APK, `client/android_boot.cpp` li copia nella memoria dell'app, e `CNP_DATA_ROOT` indica
  la copia a `core/paths`. `HOME` è la memoria dell'app, quindi mondi, opzioni e mod del giocatore
  stanno lì.
- **Il server del mondo** gira come programma, come sul desktop. Un APK installa solo file
  `lib*.so`, quindi il server viaggia come `lib/arm64-v8a/libcnp_server.so` con
  `extractNativeLibs`. Parte dalla cartella delle librerie, l'unico posto da cui Android permette
  ancora a un'app di eseguire un programma.
- **Tornare al titolo** riavvia l'activity in un processo nuovo e chiude questo: sul desktop è un
  exec di se stesso, che `app_process` non può fare. Anche Esci, e l'activity chiusa da Android
  (indietro sul titolo), chiudono il processo, così l'avvio dopo riparte pulito.
- **Quello che l'input Android di raylib non dà** è in `client/gfx/keyboard_android.cpp`: i
  caratteri della tastiera a schermo (con `KeyEvent.getUnicodeChar` di Java), i suoi tasti che
  scendono e salgono dentro un fotogramma, i tocchi più brevi di un fotogramma, e le cose che vanno
  fatte sul thread principale dell'app (la tastiera, la modalità immersiva, il riavvio), passate
  con una pipe sul suo looper.

## Su un telefono (Redmi, Mali-G615, Android 16, 2026-12-08)

Funziona: la schermata del titolo, un mondo nuovo con le sue 13 stanze, i controlli touch, la tastiera e la chat.

- **Il primo avvio misura la grafica.** Il primo mondo in cui si entra prova cinque livelli (da un
  terzo della risoluzione, visuale a 64 blocchi e niente nuvole, fino a risoluzione piena, ombre e
  nuvole), misura il fotogramma della GPU con `glFinish` e tiene il migliore sotto i 14 ms; poi
  scrive dove va il fotogramma (`graphics:` in logcat) e salva le opzioni. Sul Redmi: livello 1
  22,8 ms, livello 0 18,1 ms, scelto il livello 0. Le nuvole erano circa il 45% di un fotogramma
  (prima che il loro rumore fosse una texture, 2026-12-26: da allora non misurate su un telefono; i livelli di
  mezzo le hanno leggere. Sono un'opzione, nella pagina Video); i portali sono la parte più grande rimasta. Tutto si
  può cambiare dalla pagina Opzioni.
- **Testo e pannelli alla risoluzione dello schermo.** Il mondo è disegnato alla risoluzione del
  livello, poi HUD, menu e pulsanti touch sopra, a quella della finestra (`gfx_ui_native`); prima
  erano disegnati a un terzo dello schermo e ingranditi, sgranati. La dimensione dell'interfaccia
  parte in automatico, dall'altezza dello schermo in mm (la densità del display), fino a 1,5x su
  un telefono: di più, la barra rapida finirebbe sotto i pulsanti touch. Il menu del titolo
  scende, e le sue celle si rimpiccioliscono se serve, per lasciare al nome la sua fascia in alto.
  Anche le mod incluse ingrandiscono il loro testo con l'interfaccia (`core.hud.zoom`,
  docs/MODDING.it.md): ogni blocco dal suo angolo, i pannelli non più alti dello schermo, i clic
  dove sono disegnati i riquadri. Con i comandi touch attivi, il quarto in alto a destra dello
  schermo delle mod è stretto verso il centro, lontano dai pulsanti chat, menu e borsa (il centro
  resta, e i mirini con lui); quello in basso a destra no (lì c'è anche la barra rapida):
  sono invece i pulsanti in fondo alla colonna a stare più in alto, così una fascia in basso a
  destra resta alle mod (le righe di arma e munizioni dello sparatutto).
- **La luminosità parte dal 40%** sul telefono (il minimo della pagina Opzioni): i mondi illuminati
  solo dai loro blocchi, games/yafps soprattutto, sullo schermo di un telefono erano neri.
- **Log:** printf finisce in logcat, tag `cnp`. L'APK è debuggabile, quindi
  `adb shell run-as io.github.giacomo986.CubesAndPortals cat files/.local/share/cubes-and-portals/worlds/<mondo>/server.log`
  legge il server di un mondo.
- **Trovati sul telefono e corretti:** il client aspettava 12 stanze invece di 13, così sul
  telefono entrava prima che l'ultima fosse pronta. Ora legge il numero dal log del server. I file
  e le cartelle collegati con symlink mancavano dalla copia.

## Note

Il primo tocco dopo un'installazione nuova lo prende Android: è l'avviso, una volta sola, sullo
schermo intero.

## Controlli touch

Fatti il 2026-12-08 in `client/gfx/touch_android.cpp`. Trasformano le dita nei tasti e nel mouse che
il gioco legge già. Sono attivi solo dentro un mondo con il cursore catturato; altrove un dito fa da
mouse, che è quello che serve nei menu.

- **Sinistra dello schermo: un joystick** che si centra dove appoggi il pollice, con una zona morta
  del 35%. Dà W, A, S, D; spinto fino al bordo in avanti, fa correre (Shift),
  tranne che in kart, dove Shift è il turbo e ha il suo pulsante.
- **Il resto a destra: un dito che trascina gira la visuale.** Un tocco breve senza muoversi usa o
  piazza (il tasto destro). Un dito tenuto fermo per 0,35 s scava o colpisce (il tasto sinistro)
  finché non lo alzi.
- **Pulsanti sul bordo destro,** disegnati come simboli così non c'è niente da tradurre: salto e giù
  (tenuti premuti), volo (solo dove si può volare), borsa, menu e chat. In kart o su un carrello
  il pulsante del volo è la F di **scendi** (una porta con una freccia), e in kart c'è il pulsante
  del **turbo** (un fulmine) a sinistra di giù, tenuto premuto insieme all'acceleratore. In kart il
  fuoco usa il powerup (il "left click" della scritta in gara), disegnato come una scatola con una
  gemma; con il joystick tirato indietro va lanciato dietro. Sopra l'uscita, **torna all'ultimo
  checkpoint** (R), una freccia che gira. Il pulsante della borsa la chiude anche. Il tasto
  indietro del telefono fa da Esc.
- **Fuoco,** il pulsante col mirino sopra giù: il tasto sinistro finché è premuto (sparare,
  scavare, colpire). Trascinato, gira anche la visuale, così lo stesso pollice mira e spara.
- **A una scacchiera o a un tavolo** (scacchi, carte), dove il cursore è libero: un tocco è il
  tasto sinistro dove sta il dito, e al posto del pulsante del menù c'è il **tasto destro**,
  disegnato come un mouse con la metà destra piena: apre il menù del tavolo (patta, abbandono,
  l'orologio, il gioco, alzarsi). Il tasto indietro del telefono resta il menù di pausa.
- **La tastiera** compare quando si scrive in un campo (il nome di un mondo, la chat) e sparisce
  quando lo si lascia. La riga della chat sale sopra di lei (da Android 11).
- **La hotbar:** toccare uno slot lo seleziona.
- **La velocità della visuale** è la sensibilità del mouse nella pagina Opzioni.
- **Il catalogo e la camera** (aggiunti il 2026-12-20, chiesti sul forum): due pulsanti nella fila sotto quella
  in alto, una griglia di quattro quadrati per il catalogo (C, dove il mondo lo permette) e una fotocamera per la
  terza persona (V).
- **Opzioni > Pulsanti touch** (solo sul telefono): un pulsante alla volta, `<` e `>` per passare da uno
  all'altro, con cosa fa (gli stessi tasti della pagina Comandi: Butta, Scambia le mani, Zaino, Corsa, Usa /
  piazza, Nascondi l'HUD... oppure Nessuna, che lo toglie), la forma con cui è disegnato ("La sua" segue cosa
  fa), la dimensione (dal 50 al 200%) e l'opacità (dal 10 al 100%), più "Stessa dimensione e opacità per
  tutti". Mentre la pagina è aperta tutti i pulsanti sono disegnati, quello che si sta cambiando cerchiato di
  giallo, così ogni modifica si vede subito. Due posti restano vuoti per pulsanti propri. Il posto di un
  pulsante resta quello, e compare solo dove la sua azione fa qualcosa (un nitro aspetta un kart, ovunque sia).
  Salvati nel file delle opzioni come `touch.<n>.action`, `.icon`, `.size`, `.alpha`; "Pulsanti predefiniti" li
  rimette com'erano.
- **Più avanti:** spostare i pulsanti, come ha aggiunto Luanti nella 5.11.
