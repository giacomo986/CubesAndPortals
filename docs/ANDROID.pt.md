# Android

Um APK arm64 do cliente, com o `cnp_server` e os dados do jogo dentro. Começado em 2026-12-07
(TODO.md OPEN-52): roda num telefone (abaixo). Lançado pela primeira vez com a 0.22.0-alpha.1: o
APK está na página da versão ao lado dos pacotes de desktop, enviado à mão (BUILDING.pt.md, Versões).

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
  desktop) entram no APK em `data/`, listados em `data/files.txt`. Cada conteúdo entra uma vez só: a árvore
  compartilha arquivos por symlink (1480 MB seguindo-os, 500 MB de arquivos diferentes), então o
  `files.txt` lista os outros como `caminho<TAB>o caminho que o guarda`, copiados dele no
  telefone. O APK tem uns 165 MB; a cópia no telefone, uns 1,5 GB. Não são symlinks: o servidor de um
  mundo não oferece aos clientes o código de um mod que tem um link para fora dele, e o tiro do
  jogo de tiro parava de funcionar. Hard links, o armazenamento dos apps do Android recusa. Na primeira execução de cada
  APK novo, o `client/android_boot.cpp` os copia para o armazenamento do app, e o `CNP_DATA_ROOT`
  aponta o `core/paths` para a cópia. O `HOME` é o armazenamento do app, então mundos, opções e
  mods do jogador ficam lá.
- **O servidor do mundo** roda como programa, como no desktop. Um APK só instala arquivos
  `lib*.so`, então ele vai como `lib/arm64-v8a/libcnp_server.so`, com `extractNativeLibs`. Roda a
  partir da pasta de bibliotecas, o único lugar de onde o Android ainda deixa um app executar um
  programa.
- **Voltar ao título** inicia a activity de novo num processo novo e encerra este: no desktop é
  um exec de si mesmo, que o `app_process` não consegue fazer. Sair, e a activity fechada pelo
  Android (voltar no título), também encerram o processo, e o próximo início é limpo.
- **O que a entrada Android do raylib não dá** está em `client/gfx/keyboard_android.cpp`: os
  caracteres do teclado na tela (pelo `KeyEvent.getUnicodeChar` do Java), as teclas dele que descem
  e sobem dentro de um quadro, toques mais curtos que um quadro, e o que precisa rodar na thread
  principal do app (o teclado, o modo imersivo, o reinício), passado por um pipe no looper dela.

## Num telefone (Redmi, Mali-G615, Android 16, 2026-12-08)

Funciona: a tela de título, um mundo novo com as suas 13 salas, os controles de toque, o teclado e o chat.

- **A primeira execução mede os gráficos.** O primeiro mundo em que se entra passa por cinco
  níveis (de um terço da resolução, visão de 64 blocos e sem nuvens, até resolução cheia, sombras e
  nuvens), mede o quadro da GPU com `glFinish` e fica com o melhor abaixo de 14 ms; depois escreve
  para onde vai o quadro (`graphics:` no logcat) e salva as opções. No Redmi: nível 1 22,8 ms,
  nível 0 18,1 ms, ficou no nível 0. As nuvens eram uns 45% de um quadro (antes de o ruído delas ser uma textura, 2026-12-26: desde então não medidas num telefone; os níveis do meio as têm leves. São uma opção, na
  página Vídeo); os portais são a maior parte que resta. Tudo pode ser mudado na página Opções.
- **Texto e painéis na resolução da própria tela.** O mundo é desenhado na resolução do nível, e
  o HUD, os menus e os botões de toque por cima, na da janela (`gfx_ui_native`); antes eram
  desenhados a um terço da tela e ampliados, borrados. O tamanho da interface começa no
  automático, pela altura da tela em mm (a densidade do display), até 1,5x num telefone: maior, a
  barra de atalhos passaria por baixo dos botões de toque. O menu do título
  desce, e as células dele diminuem se preciso, para deixar ao nome a sua faixa no alto. Os mods
  incluídos também aumentam o texto com a interface (`core.hud.zoom`, docs/MODDING.pt.md): cada
  bloco a partir do seu canto, painéis não mais altos que a tela, cliques onde as caixas são
  desenhadas. Com os controles de toque ativos, o quarto superior direito da tela dos mods é
  apertado em direção ao meio, longe dos botões de chat, menu e bolsa (o meio fica, e as miras
  com ele); o inferior direito não (ali também está a barra de atalhos):
  são os botões do pé da coluna que ficam mais altos, e uma faixa no canto inferior direito fica
  para os mods (as linhas de arma e munição do jogo de tiro).
- **O brilho começa em 40%** no telefone (o mínimo da página Opções): mundos iluminados só pelos
  seus blocos, games/yafps acima de todos, ficavam pretos na tela de um telefone.
- **Logs:** o printf vai para o logcat, tag `cnp`. O APK é depurável, então
  `adb shell run-as io.github.giacomo986.CubesAndPortals cat files/.local/share/cubes-and-portals/worlds/<mundo>/server.log`
  lê o servidor de um mundo.
- **Encontrados no telefone e corrigidos:** o cliente esperava 12 salas quando são 13, e no
  telefone entrava antes de a última estar pronta. Agora ele lê o número no log do servidor.
  Arquivos e pastas ligados por symlink faltavam na cópia.

## Notas

O primeiro toque depois de uma instalação nova vai para o Android: é o aviso, uma vez só, sobre a
tela cheia.

## Controles de toque

Feitos em 2026-12-08 em `client/gfx/touch_android.cpp`. Transformam os dedos nas teclas e no mouse
que o jogo já lê. Só ficam ativos dentro de um mundo, com o cursor capturado; fora disso um dedo é
um mouse, que é o que os menus querem.

- **Esquerda da tela: um joystick** que se centra onde o polegar toca, com zona morta de 35%. Dá
  W, A, S, D; empurrado até a borda para a frente, corre (Shift),
  menos no kart, onde o Shift é o nitro e tem botão próprio.
- **O resto à direita: um dedo que arrasta gira a visão.** Um toque curto, sem mover, usa ou coloca
  (o botão direito). Um dedo parado por 0,35 s cava ou bate (o botão esquerdo) até ser levantado.
- **Botões na borda direita,** desenhados como formas para não haver nada a traduzir: pular e
  descer (segurados), voar (só onde dá para voar), a bolsa, o menu e o chat. No kart ou num
  carrinho o botão de voar é o F de **sair** (uma porta com uma seta), e no kart há o botão do
  **nitro** (um raio) à esquerda de descer, segurado junto com o acelerador. No kart o fogo usa o
  power-up (o "left click" do texto da corrida), desenhado como uma caixa com uma gema; com o
  joystick puxado para trás ele vai para trás. Acima da saída, **voltar ao último checkpoint** (R),
  uma seta que gira. O botão da bolsa também a fecha. O botão
  voltar do telefone é o Esc.
- **Fogo,** o botão com a mira acima de descer: o botão esquerdo enquanto estiver apertado
  (atirar, cavar, bater). Arrastado, gira a visão também, e o mesmo polegar mira e atira.
- **Num tabuleiro ou numa mesa** (xadrez, cartas), onde o cursor está livre: um toque é o botão
  esquerdo onde está o dedo, e no lugar do botão do menu fica o **botão direito**, desenhado como
  um mouse com a metade direita cheia: abre o menu da mesa (empate, desistir, o relógio, o jogo,
  levantar-se). O botão voltar do telefone continua sendo o menu de pausa.
- **O teclado** aparece quando se escreve num campo (o nome de um mundo, o chat) e some quando se
  sai dele. A linha do chat sobe acima dele (Android 11 em diante).
- **A barra de atalhos:** tocar num espaço o seleciona.
- **A velocidade da visão** é a sensibilidade do mouse na página Opções.
- **O catálogo e a câmera** (acrescentados em 2026-12-20, pedidos no fórum): dois botões na fileira abaixo da
  de cima, uma grade de quatro quadrados para o catálogo (C, onde o mundo permite) e uma câmera para a terceira
  pessoa (V).
- **Opções > Botões de toque** (só no celular): um botão de cada vez, `<` e `>` para passar de um ao outro, com o
  que ele faz (as mesmas teclas da página Controles: Largar, Trocar de mão, Mochila, Correr, Usar / colocar,
  Esconder o HUD... ou Nenhuma, que o tira), a forma com que é desenhado ("O próprio" segue o que ele faz), o
  tamanho (de 50 a 200%) e a opacidade (de 10 a 100%), e "Mesmo tamanho e opacidade para todos". Enquanto a
  página está aberta todos os botões são desenhados, o que está sendo mudado com um anel amarelo, então cada
  mudança aparece na hora. Dois lugares ficam vazios para botões próprios. O lugar de um botão continua o mesmo,
  e ele só aparece onde a sua ação faz algo (um nitro espera um kart, onde quer que esteja). Guardados no
  arquivo de opções como `touch.<n>.action`, `.icon`, `.size`, `.alpha`; "Botões padrão" os devolve.
- **Mais tarde:** mudar os botões de lugar, como o Luanti acrescentou na 5.11.
