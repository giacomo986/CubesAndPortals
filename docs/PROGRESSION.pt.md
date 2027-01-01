# A progressão

*[Read in English](PROGRESSION.md) · [Leggi in italiano](PROGRESSION.it.md)*

Como quem joga cresce no sandbox e atrás dos portais, e por que os números são esses. Escrito em
2026-12-09, depois de uma análise do jogo inteiro: as progressões do sandbox e dos portais eram
duas estradas que não pediam nada uma à outra, os níveis dos metais tinham buracos (o ouro não
cavava nada, o nível 3 do diamante não servia para nada, o cobre não tinha ferramentas), o jetpack
voava sem limite com 7 lingotes de ferro, os monstros não cresciam e a economia tinha torneiras
sem fundo. Aqui está como é agora; onde um número é uma estimativa ainda não jogada à mão, ele diz.

## Os atos

Um princípio: **cada ato tem um material novo, um mundo que o põe à prova e uma recompensa que
serve ao ato seguinte**.

| Ato | Tempo aproximado | Onde / d dos portais | Material | O que abre | Monstros |
|---|---|---|---|---|---|
| 0. Primeiros passos | 0-30 min | o spawn, d 1 | madeira, pedra | mesa, cama, o primeiro portal | base |
| 1. Cobre e ferro | 30 min-2 h | até 600, d 1-3 | cobre, ferro | fornalha, carrinho, vila, os sete portais fáceis | até 1,2x |
| 2. O profundo | 2-5 h | 600-1200, d 4-6 | ouro, diamante, cinábrio | as primeiras chaves, os circuitos, o alambique, o petróleo | 1,2-1,4x |
| 3. Maestria | 5-10 h | 1200-1800, d 7-9 | obsidiana, encantamentos | as sete chaves, o laboratório | 1,4-1,6x |
| 4. Depois do Ospite | 10 h ou mais | além de 1500, d 10 | as ferramentas dos mundos | o front, o assalto | até 1,8x |

Os tempos são estimativas, a medir jogando.

## Os metais

| Nível | Nível de escavação | Picareta (velocidade) | Dano da espada | Duração | Armadura (cabeça/peito/pernas/pés) |
|---|---|---|---|---|---|
| Madeira | 0 | 2 | 3 | 59 | 1/3/2/1 |
| Pedra | 1 | 5 | 4 | 131 | -- |
| **Cobre** (novo) | 1 | 6,5 | 4 | 190 | 2/4/3/1, duração 10 por unidade |
| Ferro | 2 | 9 | 5 | 250 | 2/6/5/2 |
| **Ouro** | **2** (era 0) | 15 | 3 | **64** (era 32) | 2/5/3/1, **14** por unidade (era 7) |
| Diamante | 3 | 12 | 6 | 1561 | 3/8/6/3 |

- **O cobre** fica entre a pedra e o ferro: extraído com pedra, rende 2-5 por bloco, e agora faz
  ferramentas, armadura, bombas, dutos e refinarias.
- **O ouro** é o metal "mágico": cava como o ferro, mas dura pouco; encantado recebe **sempre** o
  nível pago (nunca o de baixo) e o dobro da chance de um segundo encantamento.
- **O diamante** tem um propósito no seu nível 3: **só o diamante recolhe a obsidiana**. A
  obsidiana se faz **derramando água sobre lava parada** (uma fonte: as poças das cavernas, um balde
  derramado), ou com **um balde de lava e um de água** na mesa (duas obsidianas, os baldes voltam
  vazios), não mais com oito pedras e um carvão. Água sobre lava que corre (os rios do Inferno) faz
  **pedra**, e também a lava derramada onde toca a água (`mods/lakes`, com um chiado). Lava e água
  que o gerador deixou lado a lado ficam como estavam: a rocha se forma só quando uma das duas chega. Vai na mesa de encantamento (quatro) e no portal do
  Inferno feito à mão.
- **O profundo** (`--world-depth`): os veios abaixo de y 0 favorecem os minérios ricos quanto mais
  fundo (diamante, ouro, cinábrio, lápis), o carvão é raro e o rubi não está lá (fica nos picos).
- Os cristais das cavidades ficam no nível 1: os fragmentos são necessários cedo (pele de pedra,
  as encomendas). Falta decidir se passam ao 3 (`mods/deep/init.luau:29`).

Os modelos e ícones das ferramentas e da armadura de cobre são os de ferro recoloridos.

## A experiência

- **Cavar**: carvão 1, **cobre 0,5**, **ferro 1**, **ouro 2** (antes os três metais davam 0),
  cinábrio 2, lápis 3, diamante e rubi 5. **Matar**: 3 vezes o multiplicador do monstro (abaixo).
- **Encantar**: I-III custam L lápis e L níveis. O teto continua III: um item guarda dois bits
  por encantamento, um limite do motor.
- **Consertar** (novo, o ralo da experiência): o botão **Consertar** da mesa de encantamento deixa
  novo a ferramenta ou a peça de armadura na mão por 1 nível a cada quarto da duração gasta (pelo
  menos 1), sem lápis.

## O voo

O jetpack (4 chapas de ferro, 2 válvulas e 1 ouro, veja **As peças**) agora **queima combustível**: um tanque de até 600 s de
voo, guardado por jogador também entre mundos. Gasta só no ar (não no chão, não pulando). Quando
está para acabar, pega sozinho da bolsa:

| Combustível | Segundos de voo |
|---|---|
| Galão de combustível (`oil:fuel_canister`) | 240 |
| Galão de biocombustível (`oil:biofuel_canister`) | 240 |
| Balde de lava (`fire:bucket_lava`), o balde volta vazio | 90 |

Avisos aos 15 e 5 s se a bolsa não tem nada para queimar; no zero o voo desliga e você cai. Uma
barra à direita da hotbar mostra quanto resta. Um galão na mão, com clique direito, carrega na hora.
No criativo, e nos mundos que não têm lava nem galões (a pista), o voo continua livre. O carvão não
é combustível do jetpack, de propósito: o jetpack comeria o da fornalha.

## A gravidade

| O quê | Receita | Números |
|---|---|---|
| Painel de gravidade | `ferro vidro ferro / vidro fragmento-de-cristal vidro / ferro vidro ferro`, 8 painéis | luz 13; 4 lingotes de ferro, 4 vidros e 1 fragmento por 8 |
| Botas gravitacionais | `painel botas-de-ferro painel / - fragmento-de-cristal -` | 2 pontos e 195 usos, como as botas de ferro; alcançam 32 blocos; contando os painéis, 5 lingotes de ferro, 1 vidro e 1 fragmento e um quarto |

O fragmento (`deep:shard`) vem dos cristais das cavidades profundas. Ao contrário do jetpack, nenhum dos dois
queima nada: um painel leva só aonde alguém pôs painéis, e as botas só onde há uma parede em que ficar.
Depois de 4 s sem nada sob as solas as botas soltam.

## As quedas

| O quê | Receita | Números |
|---|---|---|
| Botas antiqueda | `pena botas-de-ferro pena / lã - lã` | nenhuma queda custa nada; sem armadura e sem desgaste; 4 lingotes de ferro, 2 penas, 2 lãs |

Uma queda custa um ponto por bloco além do terceiro, de 20: de 8 blocos 5 pontos, de 23 a vida. As botas ocupam o
lugar das da armadura e das gravitacionais: ou umas ou outras.

## O petróleo

| O quê | Receita (CF chapa de ferro, CC chapa de cobre, E engrenagem: veja **As peças**) | Números |
|---|---|---|
| Poço | -- | no máximo um por quadrado de 512, cerca de dois em três; planícies e deserto; jazida de y 2 a 9-16, de 9-13 de raio, com cerca de 2000-4000 células (uma bomba alcança toda ela, petróleo primeiro), poça e piche na superfície; um admin acha o mais perto com `/oilwell` (`/oilwell tp` leva até ele) |
| Bomba | `CF manômetro CF / E balde E / CF válvula CF` | um balde a cada 3 s; um carvão, quatro baldes; tubo até 96 para baixo |
| Tubo de perfuração | 3 CF em coluna, 8 tubos | clique direito na bomba: desce um bloco |
| Duto | 3 CC em fila, 6 dutos | rede de até 64 dutos; cada um se une só aos dutos e máquinas ao lado |
| Cisterna | `CF vidro CF / vidro válvula vidro / CF vidro CF`, 2 cisternas | de vidro, mostra o nível; 16 baldes por bloco, de água, lava, petróleo, leite, combustível ou biocombustível; cisternas que se tocam face a face são uma só, de qualquer forma (até 512 blocos, um líquido, nunca misturado), enchida de baixo uma camada por vez; um bloco quebrado perde o que tinha |
| Galão vazio | `P P / P P`, 2 galões | branco; a refinaria o enche, e quem queima um galão (fornalha, bomba, refinaria, jetpack, kart) o devolve |
| Refinaria | `CC manômetro CC / tijolo fornalha tijolo / E serpentina E` | 1 balde de petróleo e 2 galões vazios: 2 galões e 1 betume em 8 s; galões cheios e betume saem na sua última fileira; com um tanque ao lado o combustível é despejado nele (sem galões vazios: primeiro um tanque que já o contém, um vazio só se nenhum contém), e um clique direito no tanque com um galão vazio o enche; o petróleo ela tira também de um tanque ao lado; guarda 8 baldes; um carvão, duas refinações |
| Biocombustível | colheitas na primeira fileira da refinaria: trigo e fatia de melancia 1 ponto, abóbora 4, melancia 8 | 16 pontos (64 trigos, 4 galões) e 1 galão vazio: 1 galão de biocombustível e nenhum betume em 8 s, quando não há petróleo; guarda 64 pontos |
| Asfalto | betume e cascalho (4) ou betume e 2 pedregulhos (2) | anda-se 1,3 vezes mais rápido |

A bomba extrai petróleo e lava (consumindo-os) e água (infinita de uma fonte com pelo menos duas
fontes ao lado). A fornalha queima também os galões e os de biocombustível (16 fundições) e os baldes de lava (24, o balde
volta na fileira do produto).

**A fazer**: modelos de verdade para bomba, cisterna e refinaria (hoje cubos com suas texturas), dutos que se unem aos vizinhos, uma cisterna
que mostre quanto está cheia.

## As peças

Do que as máquinas são feitas (`mods/parts`), cada uma um passo na bancada antes delas:

| Peça | Receita (F lingote de ferro, C lingote de cobre) | Faz | Em |
|---|---|---|---|
| Chapa de ferro | `F / F` | 1 | bomba, tubo de perfuração, cisterna, jetpack |
| Chapa de cobre | `C / C` | 1 | duto, refinaria, válvula, manômetro |
| Engrenagem de ferro | `- F - / F chapa-de-ferro F / - F -` | 2 | bomba, refinaria, válvula |
| Serpentina de cobre | `- C - / C - C / - C -` | 1 | refinaria |
| Válvula | `- engrenagem - / chapa-de-cobre F chapa-de-cobre` | 1 | bomba, cisterna, jetpack (2) |
| Manômetro | `vidro / cinábrio / chapa-de-cobre` | 1 | bomba, refinaria |

Uma bomba custa 18 ferro além do balde, 6 cobre, um vidro e um cinábrio; uma refinaria 6 ferro, 10
cobre, um vidro e um cinábrio além da fornalha e dos tijolos; um par de cisternas 12 ferro, 4 cobre e
4 vidros; o jetpack 16 ferro, 8 cobre e um ouro.

## Os monstros

Cada 300 nós a partir do spawn é um **anel**. Para zumbis, corredores, esqueletos e lurkers do
profundo:

- vida x (1 + 0,1 x anel), até 1,8x; e pela dificuldade: fácil 0,75, normal 1, difícil 1,25;
- golpeiam mais vezes: um golpe a cada 1/(1 + 0,06 x anel) do seu tempo, no máximo 0,65;
- a experiência por matá-los cresce com eles: 3 x o multiplicador deles.

O corredor bate 4 (era 3, como o zumbi, contra o próprio comentário). O dano por dificuldade
continua o do motor (fácil a metade, difícil uma vez e meia).

## As chaves e os presentes dos mundos

No survival as chaves vêm dos níveis de d 4 ou mais (a partir de uns 900 nós do spawn), e o
objetivo da chave diz isso. O **primeiro** nível de d 4 ou mais de cada mundo dá, além do baú, o
**presente** desse mundo:

| Mundo | Presente | O raro (5% por degrau de d) |
|---|---|---|
| Pista | 12 trilhos energizados | um carrinho |
| Inferno | 3 baldes de lava | um diamante |
| Arena | um elmo de diamante | um peitoral de diamante (era de ferro) |
| Arpg | 2 poções de cura e 2 de pele de pedra | dois diamantes |
| Câmaras de teste | uma porta de bolso | quatro lingotes de ouro |
| Backrooms | uma mochila | dois diamantes |
| Parkour | 4 galões de combustível | um jetpack |

## A economia

As torneiras fechadas:

| O quê | Antes | Agora |
|---|---|---|
| Cerco | 5 rubis por defensor mesmo com o tesouro vazio | o que o tesouro paga, no máximo 5 |
| Escolta de caravana | paga além do tesouro | no máximo o que o tesouro tem |
| Ferramentas vendidas aos trabalhadores (diamante: enxada/machado/picareta/pá) | 15/15/15/15 | 11/16/16/6 |
| Ferramentas de ferro | 5 | 2 picareta e machado, 1 pá e enxada |
| Ferramentas de pedra e madeira | 2-3 | 1 |
| Ferramentas de cobre | -- | 1 |
| Tochas | 16 por um rubi | 32 |
| Preço de ferramentas e tochas | até 2x com pouco estoque | no máximo o preço base, cai com o estoque; com 8 lotes nos baús o trabalhador não compra mais |
| Tower defense | completo em toda partida | completo na primeira a cada 20 minutos do seu mundo, depois um quarto e nenhum diamante |
| Ilhas do céu | 6 ferro, 3 cristais | 9 ferro, 3 cristais (15 ferro um diamante) |

O ralo novo: **o artesão da vila conserta** por rubis a ferramenta ou a armadura na mão, por
max(1, valor x parte gasta), com valor madeira e pedra 1, cobre 2, ferro 3, ouro 4, diamante 12; os
rubis vão para o tesouro da vila.

Ainda abertos, a observar: os cristais do céu não voltam a crescer, mas as ilhas são infinitas (5
cristais, um diamante); uma ferramenta vendida a um trabalhador vale o mesmo gasta ou nova.

## Os objetivos

Vinte e cinco (eram 21). Novos: **ferramentas de cobre**, **armadura de ferro**, **obsidiana**,
**combustível**; a dica da chave diz onde estão as das terras.

## A verificar jogando

Nada disto foi jogado à mão: foi verificado pelo verificador de tipos, pelo carregamento de todos
os mundos (`tests/mods_smoke.sh`) e por testes com script (a cadeia bomba, cisterna, dutos e
refinaria; a vida dos monstros; a receita da obsidiana). A testar com um jogador: o jetpack em voo
(quando queima, os avisos, a barra), a perfuração com clique direito, a bomba em água e lava, o
asfalto, o botão Consertar, o artesão, os encantamentos no ouro, o tower defense depois dos 20
minutos, e os tempos dos atos.

## Onde estão os números

| O quê | Arquivo |
|---|---|
| Ferramentas de metal, combustíveis | `mods/furnace/init.luau` (`METALS`, `FUELS`) |
| Armadura | `mods/armor/init.luau` |
| Minérios, veios do profundo | `mods/ore/init.luau` |
| Experiência, encantamentos, conserto | `mods/enchant/init.luau` |
| Monstros e anéis | `mods/mobs/init.luau` (`RING`, `HARDER`) |
| Obsidiana | `mods/infernoportal/init.luau` |
| Jetpack | `mods/jetpack/init.luau` |
| Painel e botas de gravidade | `mods/gravity/init.luau` |
| Quedas e botas antiqueda | `src/core/physics/fall.h`, `mods/falls/init.luau` |
| Petróleo | `mods/oil/init.luau` |
| Peças | `mods/parts/init.luau` |
| Recompensas e presentes dos portais | `mods/gates/init.luau` (`REWARD`) |
| Preços, conserto do artesão | `mods/villagers/trade.luau` |
| Cercos, caravanas | `mods/villagers/events.luau` |
| Tower defense | `games/defense/mods/defense_game/init.luau` |
| Ilhas do céu | `games/skies/mods/skies/init.luau` |

As durações estão escritas duas vezes, em `mods/enchant` e em `mods/villagers/trade.luau` (o motor
não diz a duração de um item): quem as muda em `furnace`, `tools` ou `armor` muda também lá.
