# A história

*[Read in English](STORY.md) · [Leggi in italiano](STORY.it.md)*

O enredo de Cubes and portals, seus personagens e o que já está no jogo. Combinado com Giacomo em
11 e 12 de dezembro de 2026; o que é apenas proposta diz isso.

## Premissa

Você é o engenheiro. Estudando portais e a quarta dimensão, você descobriu uma **entidade que
devora mundos**. Começou a construir uma máquina para detê-la. Um acidente obrigou você a ligá-la
incompleta: a máquina **partiu o mundo** em muitos mundos, e os pedaços deixaram a entidade do
lado de fora. Você ficou preso nisso. Acorda no sandbox sem memória, e a recupera mundo a mundo.

A fratura só adiou o encontro. As lembranças são o que você precisa para terminar a máquina e
enfrentar a entidade.

## Os mundos são pedaços

| Mundo | O que era |
|---|---|
| Sandbox | Onde você acorda |
| Câmaras de teste | Seu laboratório de testes, seus primeiros portais; onde você viu a entidade pela primeira vez |
| Inferno | O núcleo da máquina, exposto |
| Arena | Sua primeira defesa contra o que saía da brecha |
| Cripta (ruínas) | Algo mais antigo que todos, que subiu quando o mundo se partiu |
| Backrooms | Não é um mundo: o espaço entre os pedaços, onde a máquina costurou mal |
| Parkour | A queda, quando o piso do laboratório cedeu |
| Pista de kart | Onde você testava os motores da máquina; o tempo a bater é o seu |
| Laboratório | A sala do acidente, a brecha |

As **sete chaves** são peças da máquina e lembranças. Cada uma espera atrás da prova do seu
mundo; pegá-la devolve uma lembrança.

## As sentinelas e a entidade

- Os chefes que o jogo tem hoje (l'Ospite no laboratório, o Custode na cripta, a última onda da
  arena) são as **sentinelas** da entidade.
- A **entidade** ainda não está no jogo. É um metamorfo da quarta dimensão, visto como a seção 3D
  de um corpo 4D que muda sem se mover, e é enfrentada em vários mundos, um após o outro.

## Multijogador

Os outros jogadores são **cópias do engenheiro**, partidas junto com o mundo. A página do
despertar diz isso: "Se encontrar alguém com o mesmo olhar que você, não é um sonho."

## O final

Vencida a entidade, a máquina completa **junta o mundo de novo**. Todos os mundos partidos
continuam acessíveis: o que foi construído e conquistado fica, e o sandbox continua depois dos
créditos.

## Como é contada

Por enquanto texto: páginas, avisos, os comentários do próprio engenheiro. Cenas animadas curtas
mais tarde.

Já no jogo (`mods/keys`, 11 de dezembro de 2026):

- **O despertar**: na primeira vez que um jogador está no sandbox, uma frase ("e eu, quem sou?"); a página
  inteira é mostrada por um ponto de interrogação dourado que flutua ao lado do spawn, a quem entra nele.
- **As lembranças**: a página de cada chave é uma lembrança em primeira pessoa, mostrada quando a
  chave é pega e relida com `/journal`; com as sete, a última lembrança conta o acidente.
- **Os primeiros passos**: uma frase em primeira pessoa na primeira vez que um jogador entra em
  cada mundo temático ("Fui eu que ergui estes muros. Não lembro quando.").
- **Os créditos do laboratório**: a sentinela cai, algo além dos mundos sentiu o golpe, a máquina
  não está terminada.
- A pista diz "meu tempo antigo", as backrooms "minha lanterna".

As páginas longas estão só em italiano: uma página é montada no servidor, que não conhece a língua
do jogador. A solução é o cliente mandar sua língua ao entrar, e um `core.tr(player, texto)` para
os mods.

## Personagens

### Capitã Vela Morsalto

Uma capitã pirata num navio voador, o **Morsalto**, com o nome da família que perdeu. Uma
sentinela (ainda não construída) levou sua família e a deixou à beira da morte; uma das cópias
partidas do engenheiro a salvou, e ela se sente em dívida. Atravessa os mundos lutando sua
própria guerra.

- **Primeiro encontro**, nas backrooms: um assobio ao longe cresce até virar o grito dela, que
  afina o tecido entre os mundos; num salão enorme do Level 0, alto o bastante para um navio, uma
  fenda se abre no fundo e o Morsalto sai navegando sob o teto. Ela desce por uma corda e confunde
  você com a cópia que a salvou: "Você! Eu te devo a vida." Não era
  você, e ela não sabe. Essa dúvida atravessa todo o enredo. A dívida ela paga na hora: segura
  você, grita de novo e você está na saída, diante do portal de casa ("Estamos quites. Aquela é a
  sua porta.").
- **"Você era mais alto"** (um fio aberto): no primeiro encontro escapa dela "...Você era mais
  alto, porém. Ou talvez não." Ninguém responde ali. Volta mais adiante: a cópia que a salvou era
  outra fratura do engenheiro, e essa diferença é a primeira pista.
- **Seu papel**: leva você aonde os portais não chegam (pedaços soltos, ilhas entre os mundos) e é
  a chave desses caminhos; conhece as sentinelas e mapeou seus ninhos, então indica as peças da
  máquina; descobre que a cópia que a salvou está morta (ou é você, de outra fratura) e fica mesmo
  assim; sua sentinela é um chefe enfrentado juntos, depois do qual a dívida está paga e ela
  escolhe vir para a luta final.
- **Construídos como protótipos** (dezembro de 2026, `vela` e `morsalto` entre os add-ons): ela e seu navio
  voador, chamados por comando. A bordo ela fica ao leme e se afasta se um jogador o assume; os outros
  personagens da história podem ir junto. Da parte dela no enredo ainda não há nada.

### Tobia e Lisandra, os noivos amaldiçoados

A fratura os atingiu durante o casamento e os jogou em mundos diferentes. Procuram um ao outro sob
uma maldição, e as maldições se espelham: ele não pode morrer, ela não pode parar de trazer a morte.

- **Tobia** é imortal. Cada golpe deixa no chão uma cópia dele morrendo, que se move e pode agir
  (bater, agarrar, rastejar) por alguns segundos antes de morrer, e quanto mais apanha mais ri como
  um louco. É vencido sem golpeá-lo (empurrado, amarrado, preso), pois cada golpe o multiplica.
- **Lisandra** é uma bruxa com uma foice, cercada de mortos-vivos e espectros.
- **Seus mundos**: o de Lisandra é um **cemitério**, o de Tobia uma **terra devastada
  pós-apocalíptica**. Eles se encontram num dos mundos da batalha final, e ali a maldição se
  desfaz.
- Propostas, ainda não aprovadas:
  - O cemitério: uma noite que não acaba, neblina baixa, criptas e mausoléus como masmorras, seus
    mortos-vivos como as criaturas do mundo, espectros que atravessam paredes; Lisandra não é
    combatida mas libertada (a aliança encontrada, o nome dito).
  - A terra devastada: deserto, fortes de sucata, perseguições em veículos armados, o combustível
    como recurso escasso (os galões do mod oil); Tobia lidera um bando de saqueadores que venera o
    homem que não morre.

### Pepe "Miccia" e Bruno

Dois amigos meninos que vagam entre os mundos. **Pepe**, pequeno, é louco por explosivos e tenta
criar o explosivo mais forte do mundo, falhando toda vez. **Bruno**, grandão e lento, ajuda e
sempre diz "Você vai se machucar, Pepe." "Desta vez não!"

- **O primeiro encontro** (feito em 14 de dezembro de 2026, `incontro` entre os add-ons): na sandbox,
  vinte segundos depois da página do despertar, anunciados pelo estouro, uma vez por jogador. Saem de um rasgo aberto no ar, na fumaça de uma bomba, e chegam discutindo sobre uma bomba
  que acabou de falhar na mão de Pepe, percebem o jogador e conversam; Pepe quer juntar o mundo de
  novo com uma explosão maior e não diz por que isso lhe importa tanto; vão embora por um rasgo que
  Bruno abre com o aparelho no pulso alguns passos adiante, e que se fecha atrás deles. `/incontro` o repete; as falas estão em `incontro/scene.luau`.
- Encontrados várias vezes, cada vez com uma nova bomba que falha: fuligem que os deixa pretos, uma
  cratera minúscula, uma flor, uma bomba que sai quicando, uma que explode para dentro e puxa os
  blocos.
- **O mal-entendido**: estavam testando uma bomba no dia da fratura, e Pepe tem certeza de que foi
  ele quem partiu o mundo. Esclarece-se quando o engenheiro recupera a memória.
- **O papel deles**: pedem ingredientes estranhos de outros mundos (enxofre do inferno, cristais
  das ilhas, petróleo bruto), o que leva a explorar; cada fracasso deixa algo útil (uma bomba de
  fumaça, uma carga que escava); no fim a única bomba que funciona, na hora certa (uma passagem
  selada, a casca de uma sentinela, a batalha final). E Bruno tinha um pouco de razão: Pepe perde
  as sobrancelhas.

## Motor e ferramentas

- **Para Tobia** (feito em 12 de dezembro de 2026): `core.mob_undying(id, on)`, uma criatura que
  nunca perde o último ponto, e `core.mob_blows(id)`, cada golpe que levou de qualquer fonte. A
  cópia morrendo é do mod: uma criatura com o modelo dele, alguns segundos de ação, depois
  `core.mob_hurt` a mata e toca sua animação de morte.
- **A entidade** (proposta): seções de uma forma 4D (um tesserato, um 24-células) girando na
  quarta dimensão, cada seção um modelo feito antes por um script do Blender e trocado quadro a
  quadro; suas fases em salas diferentes, movendo os jogadores entre elas; a voz do ElevenLabs ou
  do gerador de sons local. Falta no motor: trocar de modelo a cada quadro sem custo, uma barra do
  chefe que segue o jogador entre as salas.
- **Cenas animadas** (proposta): no motor, no estilo do jogo. As câmeras que voam e desaceleram
  existem (`core.focus_view`, as vistas isométrica e lateral); faltam um caminho de câmera por
  vários pontos, o HUD escondido com faixas pretas, e um arquivo de cena (planos, texto, sons) que
  um mod toca. Um vídeo pré-renderizado precisaria de um player de vídeo no cliente: uma
  dependência nova, não vale a pena neste estilo.
- **O navio de Vela**: um corpo de muitos blocos que se move, na física dos veículos.
- **Os espectros de Lisandra**: criaturas que atravessam blocos, provavelmente novas para o motor.
- **Os saqueadores da terra devastada**: bots dirigindo veículos em campo aberto (os bots do front,
  adaptados).
- Modelos e vozes para cada personagem.

## Ainda a decidir

- A entidade: sua forma, suas fases, por quais mundos passa a luta final.
- A sentinela de Vela.
- Quem era a cópia mais alta, e quando volta o "você era mais alto" de Vela.
- O cemitério e a terra devastada em detalhe (as propostas acima).
