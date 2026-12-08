# Android

Un APK arm64 del client, con dentro `cnp_server` e i dati del gioco. Iniziato il 2026-12-07
(TODO.md OPEN-52): gira su un telefono (sotto).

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
  desktop) entrano nell'APK sotto `data/`, elencati in `data/files.txt`. Al primo avvio di ogni
  nuovo APK, `client/android_boot.cpp` li copia nella memoria dell'app, e `CNP_DATA_ROOT` indica
  la copia a `core/paths`. `HOME` è la memoria dell'app, quindi mondi, opzioni e mod del giocatore
  stanno lì.
- **Il server del mondo** gira come programma, come sul desktop. Un APK installa solo file
  `lib*.so`, quindi il server viaggia come `lib/arm64-v8a/libcnp_server.so` con
  `extractNativeLibs`. Parte dalla cartella delle librerie, l'unico posto da cui Android permette
  ancora a un'app di eseguire un programma.
- **Tornare al titolo** chiude l'app. Sul desktop è un exec di se stesso, che `app_process` non
  può fare.

## Su un telefono (Redmi, Mali-G615, Android 16, 2026-12-08)

Funziona: la schermata del titolo, un mondo nuovo con le sue 13 stanze, i controlli touch.

- **Primo avvio:** metà della risoluzione dello schermo, niente ombre del sole, visuale a 96
  blocchi, portali a metà dettaglio, al massimo 60 fotogrammi al secondo (`load_options`, solo su
  Android). Ognuna di queste si può alzare dalla pagina Opzioni.
- **Log:** printf finisce in logcat, tag `cnp`. L'APK è debuggabile, quindi
  `adb shell run-as io.github.giacomo986.CubesAndPortals cat files/.local/share/cubes-and-portals/worlds/<mondo>/server.log`
  legge il server di un mondo.
- **Trovati sul telefono e corretti:** il client aspettava 12 stanze invece di 13, così sul
  telefono entrava prima che l'ultima fosse pronta. Ora legge il numero dal log del server. I file
  e le cartelle collegati con symlink mancavano dalla copia.

## Cosa manca

1. La barra di navigazione del sistema resta sopra il bordo sinistro: la modalità immersiva
   richiede una chiamata JNI.
2. Non c'è una tastiera a schermo, quindi niente chat, e dal telefono non si può dare un nome a un
   mondo.
3. Nei menu un tocco più breve di un fotogramma va perso.
4. Il peso: oggi 165 MB. Play accetta 150 MB nell'APK, di più come asset pack.
5. Tornare al titolo chiude l'app.

## Controlli touch

Fatti il 2026-12-08 in `client/gfx/touch_android.cpp`. Trasformano le dita nei tasti e nel mouse che
il gioco legge già. Sono attivi solo dentro un mondo con il cursore catturato; altrove un dito fa da
mouse, che è quello che serve nei menu.

- **Sinistra dello schermo: un joystick** che si centra dove appoggi il pollice, con una zona morta
  del 35%. Dà W, A, S, D; spinto fino al bordo in avanti, fa correre (Shift).
- **Il resto a destra: un dito che trascina gira la visuale.** Un tocco breve senza muoversi usa o
  piazza (il tasto destro). Un dito tenuto fermo per 0,35 s scava o colpisce (il tasto sinistro)
  finché non lo alzi.
- **Pulsanti sul bordo destro,** disegnati come simboli così non c'è niente da tradurre: salto e giù
  (tenuti premuti), volo, borsa e menu. Il pulsante della borsa la chiude anche. Il tasto indietro
  del telefono fa da Esc.
- **La hotbar:** toccare uno slot lo seleziona.
- **La velocità della visuale** è la sensibilità del mouse nella pagina Opzioni.
- **Più avanti:** un editor per spostare i pulsanti, come quello aggiunto da Luanti nella 5.11.
