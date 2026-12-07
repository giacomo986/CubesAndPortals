# Android

Um APK arm64 do cliente, com o `cnp_server` e os dados do jogo dentro. Começado em 2026-12-07
(TODO.md OPEN-52): compila e é assinado, mas ainda não foi executado num telefone.

## Como construir

```sh
tools/dist/package-android.sh            # build-android/dist/cubes-and-portals-<versão>-android-arm64.apk
adb install -r build-android/dist/*.apk
```

A primeira execução configura o `build-android/` com o NDK. Deste repositório, só
`android/AndroidManifest.xml` e o script são de Android; as ferramentas ficam fora dele:

| O quê | Onde | Para mudar |
|---|---|---|
| SDK (build-tools 36, plataforma android-36) | `~/Android/Sdk` | `ANDROID_HOME` |
| NDK 30 | `~/Android/Sdk/ndk/<versão>`, a mais nova | `ANDROID_NDK` |
| JDK 17 (para o `apksigner` e o `keytool`) e a chave de assinatura | `~/dev/CubesAndPortals-android/` | `CNP_ANDROID`, `JAVA_HOME` |

A chave é uma chave de debug que o script cria na primeira vez. Uma loja exige uma chave de
release.

Sem Gradle, porque não há Java: a `android.app.NativeActivity` carrega a `libcnp_client.so`, o
`android_main` da raylib chama o nosso `main()`, o `aapt2` monta o APK e o `apksigner` o assina.

## O que muda em relação à build de desktop

- **Android 8 (API 26) em diante, só arm64.** É na 26 que o AAudio começa. O custo: faltam
  `getentropy` (28) e `backtrace` (33). Os bytes aleatórios vêm então de `arc4random_buf`, e não
  há stack dumps nem watchdog: um crash fica no tombstone do logcat.
- **GLES 3.0.** Os shaders continuam em GLSL 3.30. O `gfx_shader_create` os reescreve em
  `300 es` ao compilá-los. Os planos de corte dos portais viram um varying, e o fragment shader
  descarta onde o valor fica abaixo de zero (DESIGN.md 2.4, caminho B).
- **Dados.** `mods/`, `games/` e `assets/` (os mesmos arquivos que o `stage.sh` põe no pacote de
  desktop) entram no APK em `data/`, listados em `data/files.txt`. Na primeira execução de cada
  APK novo, o `client/android_boot.cpp` os copia para o armazenamento do app, e o `CNP_DATA_ROOT`
  aponta o `core/paths` para a cópia. O `HOME` é o armazenamento do app, então mundos, opções e
  mods do jogador ficam lá.
- **O servidor do mundo** roda como programa, como no desktop. Um APK só instala arquivos
  `lib*.so`, então ele vai como `lib/arm64-v8a/libcnp_server.so`, com `extractNativeLibs`. Roda a
  partir da pasta de bibliotecas, o único lugar de onde o Android ainda deixa um app executar um
  programa.
- **Voltar ao título** fecha o app. No desktop é um exec de si mesmo, que o `app_process` não
  consegue fazer.

## O que falta

1. Rodar num telefone: primeiro a tela de título, depois um mundo. Os erros de shader aparecem
   no `adb logcat`.
2. Controles de toque (proposta abaixo, ainda não decidida).
3. O tamanho: 165 MB hoje. A Play aceita 150 MB no APK, mais como asset pack.
4. Perfis de renderização mais leves para as GPUs de telefone, depois de medi-las.

## Controles de toque: proposta

O projeto vem do que funciona em outros jogos. O esquema mais comum divide a tela em duas: um
joystick na metade esquerda, arrastar para olhar na metade direita.

- **Metade esquerda: joystick flutuante.** Centra-se onde o polegar toca, não num ponto fixo,
  com uma pequena zona morta. Empurrado até a borda, faz correr.
- **Metade direita: arrastar para olhar.** A visão segue o dedo a cada quadro, com sensibilidade
  própria nas Opções.
- **Toque e pressão, onde o dedo para:**
  - toque curto: usar ou colocar;
  - pressão longa: cavar ou bater.

  O Luanti faz assim, e tornou o esquema oposto configurável por jogo.
- **Poucos botões, na borda direita:** pular (segurado para voar ou subir na água), agachar,
  inventário, chat e menu. Menos botões é melhor: cada um cobre o mundo.
- **Mais tarde:** um editor para mudar os botões de lugar, como o Luanti acrescentou na 5.11.
- **Teclado, mouse ou gamepad** funcionam como no desktop: a raylib os repassa como estão.
