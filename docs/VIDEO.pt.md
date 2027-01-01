# Gravar um vídeo do jogo

*[Read in English](VIDEO.md) · [Leggi in italiano](VIDEO.it.md)*

Como gravar e montar um vídeo de Cubes and Portals: os passos em resumo, o mundo para as gravações, a
gravação, as duas formas de montar, os vídeos já feitos, o roteiro com os comandos de cada tomada e o
que deixar fora do quadro.

## Em resumo

```sh
tools/film.sh                    # 1. o mundo para gravar (Release, tudo liberado, hora parada)
#                                  2. no jogo: F1 sem interface, F3 DESLIGADO, F11, /time, /shot
tools/video/rec.sh               # 3. Pause começa e para: clipes em ~/Video/CubesAndPortals-video/manual/
python3 tools/video/join.py OUT.mp4 a.mkv b.mkv c.mkv     # 4a. clipes inteiros com transições
python3 tools/video/voice.py && python3 tools/video/edit.py  # 4b. ou narração e montagem com títulos
```

Antes de apertar Pause: o jogo já aberto, o painel do F3 fechado, os comandos do chat já digitados e
4 segundos de espera depois de cada teletransporte.

## O mundo para gravar

```sh
tools/film.sh                 # na primeira vez cria worlds/film/, depois o retoma
NAME=Giacomo tools/film.sh    # o nome acima do personagem, nas tomadas em terceira pessoa
tools/film.sh --fresh         # do zero: mundos e marcas apagados
tools/film.sh --server        # só o servidor, que fica ligado; os clientes abrem e fecham
```

É o mundo de `tools/track.sh`, separado daquele em que você joga: a praça, todos os mundos liberados
e você como dono. Em cada sala há o mod `film` (`tools/film_mods/film`):

| Comando | O que faz |
|---|---|
| `/time noon\|dusk\|night\|HH:MM`, `/weather clear\|rain\|storm` | luz e tempo; depois ficam parados, então uma tomada refeita tem a mesma luz |
| `/mark NOME`, `/shot NOME\|N\|next`, `/shot`, `/unmark NOME` | guarda lugar, olhar e sala; volta lá de qualquer sala; lista; apaga uma |
| `/look GRAUS [PITCH]`, `/lookat X Y Z` | gira a vista com exatidão (0 norte, 90 leste) |
| `/creative on` + F | voar e não levar dano |
| `/go SALA`, `/tp X Y Z` | para uma sala, para um ponto (`/go` sozinho lista as salas) |

Sem fome e, se você morrer, a bolsa fica com você: nenhum túmulo no quadro. Com `--played` um cliente
por script (`--play-seconds`, `--walk-path`, `--use-at`) se vê e se ouve como uma partida.

No cliente:

| | |
|---|---|
| F1 | tira mãos, barra, mira e o que os mundos desenham na tela; avisos no centro e chat ficam |
| F3 | o painel de debug (FPS, chunks, rede): **deixe desligado**, estragou todos os clipes de 2026-12-05 |
| F11, V | tela cheia, terceira pessoa |
| Opções > Vídeo | 1920x1080, distância de visão no máximo, sombras ligadas, FOV fixo, FPS limitado a 60 |
| Opções > Mouse | sensibilidade baixa, para panorâmicas lentas |

- `/go SALA` só funciona a partir da sala em que o cliente entrou: para trocar de mundo, feche o
  cliente e abra de novo.
- O Inferno e a arena são muito escuros: brilho em 30-40%.
- Um kart usado do paddock fica onde você o deixa; as vagas vazias só se enchem quando o servidor
  reinicia.

## Gravar: `rec.sh`

```sh
tools/video/rec.sh         # começa; de novo para parar
tools/video/rec.sh stop    # para, se estiver gravando
```

- **A tecla.** Neste PC é **Pause** (Cinnamon, Configurações > Teclado > Atalhos personalizados,
  "Registra Cubes and Portals"): funciona com o jogo em primeiro plano. Um clique no início e um som
  no fim, que não entram no vídeo.
- **A imagem.** A tela com a janela "Cubes and Portals", a 60 fps, sem ponteiro; x264 ultrafast
  CRF 16: arquivos grandes (uns 400 MB por minuto), quase sem perda.
- **O som.** Só o jogo, numa saída falsa `cnp_rec` reenviada às caixas: YouTube e notificações ficam
  fora. **O jogo precisa já estar aberto** quando você aperta, senão o clipe fica mudo.
- **Os arquivos.** `~/Video/CubesAndPortals-video/manual/clip-AAAAMMDD-HHMMSS.mkv` (muda com
  `CNP_VIDEO_DIR`). Renomeie com o mundo (`arpg.mkv`): a montagem os pega pelo nome. Erros do ffmpeg
  em `$XDG_RUNTIME_DIR/cnp-rec/ffmpeg.log`.
- **Precisa** de X11 (não Wayland), `pactl`, `xdotool`, `ffmpeg`.

Aperte antes da ação e deixe rodar: clipes longos tudo bem. Jogue de verdade: tiros que acertam,
portais nos painéis, corridas nas paredes. As tomadas por script mostram os mundos, não o jogo.

## Montar

### Clipes inteiros com transições: `join.py`

```sh
cd ~/Video/CubesAndPortals-video/manual
python3 ~/dev/Cubes\ and\ portals/tools/video/join.py ../montagem.mp4 gara_kart.mkv arpg.mkv fronte.mkv
```

Os clipes na ordem dada, inteiros, com 1 s de transição entre um e outro (em rodízio: fade,
smoothleft, circleopen, fadeblack, dissolve) na imagem e no som, e um fade no início e no fim. Sai
1080p60 CRF 18: 7 minutos em uns 4 minutos, 770 MB. Para encurtar um clipe, corte antes:

```sh
ffmpeg -ss 12 -to 70 -i gara_kart.mkv -c copy gara_kart_curto.mkv   # do segundo 12 ao 70
```

O ponto certo se acha com `ffplay CLIPE` (mostra o tempo; setas ±10 s).

### Narração e títulos: `voice.py` e `edit.py`

- **`script.tsv`**: o texto da narração, `ID<TAB>texto` em inglês, uma linha por segmento.
- **`voice.py`**: as vozes com Piper (`~/.local/share/piper`, voz `en_US-ryan-high`, desacelerada a
  1.2), tom -10%, graves, -18 LUFS. Mostra a duração de cada voz: o segmento precisa durar pelo menos
  isso mais meio segundo.
- **`edit.py`**: em `SEGS` cada segmento é (clipe em `raw/`, início, duração, voz, título). `None`
  dá o título em fundo preto, `"END"` o encerramento. Títulos embaixo à esquerda, fades de 0.4 s, jogo
  a 30% sob a voz. A versão do encerramento está escrita no script: atualize.

Para trocar uma tomada: o clipe em `raw/`, mude a linha dele em `SEGS`, rode `edit.py` de novo.

## Vídeos feitos

| Data | Vídeo | Como | Notas |
|---|---|---|---|
| 2026-12-02 | [o primeiro](https://www.youtube.com/watch?v=WdtsBnpiZpA), 2:45, 0.21.0-alpha.5 | tomadas por script, `voice.py` + `edit.py` | bons: corrida, plataforma, ruínas, céu, tower defense; fracos: arena, câmaras, parkour, shooter; o som era o do PC inteiro |
| 2026-12-05 | [o segundo](https://www.youtube.com/watch?v=mxA13AFd6OE), 7:10, 0.21.0-alpha.8 | cinco clipes à mão com `rec.sh`, `join.py` | corrida, plataforma, shooter, ruínas, front; o painel do F3 ligado em todos |

Os arquivos ficam em `~/Video/CubesAndPortals-video/`: `raw/` tomadas por script, `manual/` clipes à
mão, `voice/`, `seg/` segmentos do `edit.py`.

Ainda a gravar, à mão: a arena com demônios caindo, um portal num painel nas câmaras de teste,
paredes e gancho no parkour, as backrooms, o sandbox, o motor (veja o roteiro).

## Roteiro

Para um vídeo completo. Cada tomada: o que se vê, como chegar, o nome da marca.

Ainda em aberto: uma segunda pessoa para mostrar o multijogador (sem ela, há os bots da pista e do
front); quanto mostrar do laboratório e do Hóspede sem revelar o final; a música, com uma licença
que o YouTube não conteste; legendas em inglês, italiano e português.

### 0. Abertura, 15-20 s: os portais

- atravessar um portal da praça para outro mundo sem corte — `apre-portale`;
- um kart pelo portal da pista do portal (`/track portal`) — `apre-kart`;
- pela portinha na sebe do jardim (praça, perto de 31 20 43) sair com um dezesseis avos da altura —
  `apre-giardino`;
- uma casinha 3x3 com a sala de bolso 15x15 dentro — `apre-tasca`.

### 1. O que é, 20-30 s

Um jogo de blocos em que os portais são de verdade: dá para ver através deles, atravessar sem
carregamento, e levam a outros mundos, até em outros servidores. 15 mundos, multijogador, mods em
Luau, open source, em alpha. Por baixo, o voo sobre a praça — `piazza-alto`.

### 2. A praça, 30-40 s

- os portões, construídos como o seu mundo: arena (28.5 21 64.5), ruínas (78.5 21 34.5), câmaras
  (84.5 21 84.5), backrooms (16.5 21 28.5), parkour (16.5 21 52.5), front (90.5 21 58.5), cano verde
  (40.5 21 26.5), fliperama (56.5 21 26.5) — `piazza-cancelli`;
- num portal se vê o mundo ao vivo — `piazza-finestra`;
- o portão do laboratório, uma moldura apagada de aço escuro — `piazza-chiavi`.

### 3. Os mundos, 30-45 s cada

| Mundo | O que gravar | Comandos | Marca |
|---|---|---|---|
| Pista | corrida contra bots, bônus, loops, pódio; garagem; fast food | `/track grand\|loops\|portal\|inferno`, `/track power shell`, `/garage` | `pista-via`, `pista-loop`, `pista-podio` |
| Inferno | cavernas, lava, fortalezas, o guardião | `/inferno hall`, `/inferno brazier 1` | `inferno-lava`, `inferno-guardiano` |
| Arena | cinco armas, ondas de demônios | `/go arena` | `arena` |
| Ruínas | aponte e clique isométrico, cidade, o Açougueiro | `/arpg town`, `/arpg butcher`, `/arpg level 20` | `arpg-citta`, `arpg-boss` |
| Câmaras de teste | cubos, pontes de luz, gel, funil, andar nas paredes | `/chamber 4`, `/chamber 16`, `/chamber 18`, `/chamber 19` | `camere-gel`, `camere-imbuto` |
| Backrooms | piscinas, subúrbio, palhaços | `/backrooms pool\|suburb\|party` | `back-piscina`, `back-clown` |
| Parkour | paredes, deslizes, gancho, a torre | `/parkour 1`, `/parkour tower 3`, `/parkour summit` | `parkour-muri`, `parkour-cima` |
| Plataforma | visto de lado, poderes, chefe | `/plat 1-1`, `/plat fire`, `/plat boss` | `plat` |
| Shooter de fliperama | o caça visto de cima, ondas | `/shmup wave 5`, `/shmup power` | `shmup` |
| Tower defense | torres, ondas | `/defense turrets`, `/defense wave 5` | `defense` |
| Ilhas no céu | homens-coruja, planadores, a Manta | `/skies village\|kit\|manta` | `cielo-alianti`, `cielo-manta` |

### 4. O sandbox, 60-90 s

- vilas e eventos: `/town`, `/town city`, `/village siege|feast|caravan` — `sandbox-villaggio`;
- o céu: `/time midnight`, `/sky aurora|meteors|eclipse|impact`, `/weather storm`,
  `/season winter` — `cielo-notte`;
- troféus e portais escondidos: `/trophies sites`, `/trophies go well` — `trofei-portale`;
- o seu quarto, a sala de bolso, o jardim com a joaninha — `stanza`, `tasca`, `giardino`;
- circuitos, álbum de fotos, `/workshop` — `circuiti`, `officina`.

### 5. A história, 30-45 s

As sete chaves; o laboratório e o Hóspede (`/laboratorio 1|2|3|4|fuga|leva`); o front
(`/vehicle heli|plane`); o assalto e a fuga de jipe — `lab-cancello`, `fronte`, `assalto-fuga`.

### 6. O motor, 45-60 s

- os portais: recursão, portais que se movem, salas maiores por dentro. Sessão à parte:
  `tools/portallab.sh` (`/lab room`, `/lab loop3`, `/lab tiny`, `/lab spin`);
- servidores amigos: precisa de dois servidores (README, "A sandbox with two portals... on three
  servers");
- os mods: um editor, uma linha mudada, F5 mostrando no jogo;
- o launcher, as três línguas, Linux, Windows e macOS.

### 7. Encerramento, 15 s

Onde baixar, que é uma alpha, como ajudar; a praça ao entardecer (`/time dusk`) — `chiusura`.

## O que deixar fora do quadro

- **O painel do F3.** Cobre o canto superior esquerdo e não sai na montagem sem cobrir também as
  pontuações dos mundos.
- **Depois de um teletransporte** o terreno distante tem buracos por uns 4 segundos, mais depois de
  um `/go` ou `/shot` para outra sala.
- **Os comandos no chat**: digite antes de gravar; o chat some sozinho.
- **Os avisos no centro** ficam mesmo com F1: espere sumirem.
- **O mundo das gravações não é o jogo lançado**: tudo liberado, você é dono, o assalto começa com
  100000 créditos. O vídeo não deve dizer que se começa assim.
- **Veículos pesados do front**: no chão mal se movem; melhor o avião ou o helicóptero.
- **Gravação travando**: build Release (`tools/film.sh` usa) e FPS limitado a 60.

## Depois de publicar

- O link nos três READMEs, no topo: a miniatura para o vídeo novo, os antigos ao lado.
- Uma linha em "Vídeos feitos", aqui e nas duas traduções.
- Os comentários dos jogadores no `TODO.md`, em "From a player's comment".
