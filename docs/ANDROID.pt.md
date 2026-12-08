# Android

Um APK arm64 do cliente, com o `cnp_server` e os dados do jogo dentro. Começado em 2026-12-07
(TODO.md OPEN-52): roda num telefone (abaixo).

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

## Num telefone (Redmi, Mali-G615, Android 16, 2026-12-08)

Funciona: a tela de título, um mundo novo com as suas 13 salas, os controles de toque.

- **Primeira execução:** metade da resolução da tela, sem sombras do sol, visão de 96 blocos,
  portais com metade do detalhe, no máximo 60 quadros por segundo (`load_options`, só no Android).
  Cada um desses valores pode ser aumentado na página Opções.
- **Logs:** o printf vai para o logcat, tag `cnp`. O APK é depurável, então
  `adb shell run-as io.github.giacomo986.CubesAndPortals cat files/.local/share/cubes-and-portals/worlds/<mundo>/server.log`
  lê o servidor de um mundo.
- **Encontrados no telefone e corrigidos:** o cliente esperava 12 salas quando são 13, e no
  telefone entrava antes de a última estar pronta. Agora ele lê o número no log do servidor.
  Arquivos e pastas ligados por symlink faltavam na cópia.

## O que falta

1. A barra de navegação do sistema fica sobre a borda esquerda: o modo imersivo exige uma
   chamada JNI.
2. Não há teclado na tela, então não há chat, e não se pode dar nome a um mundo pelo telefone.
3. Nos menus, um toque mais curto que um quadro se perde.
4. O tamanho: 165 MB hoje. A Play aceita 150 MB no APK, mais como asset pack.
5. Voltar ao título fecha o app.

## Controles de toque

Feitos em 2026-12-08 em `client/gfx/touch_android.cpp`. Transformam os dedos nas teclas e no mouse
que o jogo já lê. Só ficam ativos dentro de um mundo, com o cursor capturado; fora disso um dedo é
um mouse, que é o que os menus querem.

- **Esquerda da tela: um joystick** que se centra onde o polegar toca, com zona morta de 35%. Dá
  W, A, S, D; empurrado até a borda para a frente, corre (Shift).
- **O resto à direita: um dedo que arrasta gira a visão.** Um toque curto, sem mover, usa ou coloca
  (o botão direito). Um dedo parado por 0,35 s cava ou bate (o botão esquerdo) até ser levantado.
- **Botões na borda direita,** desenhados como formas para não haver nada a traduzir: pular e
  descer (segurados), voar, a bolsa e o menu. O botão da bolsa também a fecha. O botão voltar do
  telefone é o Esc.
- **A barra de atalhos:** tocar num espaço o seleciona.
- **A velocidade da visão** é a sensibilidade do mouse na página Opções.
- **Mais tarde:** um editor para mudar os botões de lugar, como o Luanti acrescentou na 5.11.
