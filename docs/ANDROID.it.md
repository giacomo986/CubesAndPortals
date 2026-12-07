# Android

Un APK arm64 del client, con dentro `cnp_server` e i dati del gioco. Iniziato il 2026-12-07
(TODO.md OPEN-52): si compila e si firma, ma non è ancora stato avviato su un telefono.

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

## Cosa manca

1. Avviarlo su un telefono: prima la schermata del titolo, poi un mondo. Gli errori degli shader
   compaiono in `adb logcat`.
2. I controlli touch (proposta sotto, non ancora decisa).
3. Il peso: oggi 165 MB. Play accetta 150 MB nell'APK, di più come asset pack.
4. Profili di resa più leggeri per le GPU dei telefoni, dopo averle misurate.

## Controlli touch: proposta

Il progetto viene da ciò che funziona in altri giochi. Lo schema più diffuso divide lo schermo in
due: un joystick nella metà sinistra, il trascinamento per guardare nella metà destra.

- **Metà sinistra: joystick flottante.** Si centra dove appoggi il pollice, non in un punto
  fisso, con una piccola zona morta. Spinto fino al bordo, fa correre.
- **Metà destra: trascina per guardare.** La visuale segue il dito a ogni fotogramma, con una sua
  sensibilità nelle Opzioni.
- **Tocco e pressione, dove appoggi il dito:**
  - tocco breve: usa o piazza;
  - pressione lunga: scava o colpisci.

  Luanti fa così, e ha reso configurabile per gioco lo schema opposto.
- **Pochi pulsanti, sul bordo destro:** salta (tenuto premuto per volare o risalire in acqua),
  accovacciati, inventario, chat e menu. Meno pulsanti è meglio: ognuno copre il mondo.
- **Più avanti:** un editor per spostare i pulsanti, come quello aggiunto da Luanti nella 5.11.
- **Tastiera, mouse o gamepad** funzionano come sul desktop: raylib li passa così come sono.
