# O cemitério de Lisandra

*[Read in English](README.md) · [Leggi in italiano](README.it.md)*

O mundo da noiva amaldiçoada (`docs/SPOSI_E_ORCO.it.md`, em italiano): um cemitério sob uma noite
violeta que não acaba. Um mod, `mods/cimitero`: `layout.luau` o lugar, `monsters.luau` os mortos,
`stile.luau` o grau do combate, `duello.luau` os golpes do jogador, `lottatori.luau` como lutam os
esqueletos, `regia.luau` a câmera e as teclas, `anime.luau` o coveiro e a primeira missão, `hud.luau` a tela.

## Como chegar

O portão fica na praça, em 90.5 21 41.5: pedra escura entre duas lápides. Ou `tools/cimitero.sh`,
um sandbox com o portal em frente ao ponto de partida.

Chega-se a uma **cripta**, em primeira pessoa. No altar está uma **pá** de coveiro; uma escada
leva para cima, e depois da porta a câmera sai dos olhos e passa a ser a de um palco.

Ao sair da cripta a câmara deixa os olhos e sobe para trás dos ombros num só movimento; ao voltar a entrar faz o contrário.

## Como se luta

Dali em diante é um jogo de ação em terceira pessoa: a câmera escolhe o enquadramento de cada lugar, e o mouse
a gira para onde se quiser: daí em diante ela fica onde foi posta. O mouse fica preso na janela (Esc o solta).

| Teclas | Golpe |
|---|---|
| WASD | mover-se, conforme a câmera |
| mouse | girar a câmera |
| Clique esquerdo | três golpes seguidos, no chão e no ar; W, S, A, D segurados durante os golpes os mudam (abaixo) |
| Shift segurado, X | mirar num inimigo, passar a outro |
| Mira + W + clique | estocada, quebra a guarda |
| Mira + S + clique | lança para o alto (segurado: sobe-se junto) |
| No ar, S + clique | dobre de finados, direto para baixo |
| Espaço | pulo, pulo duplo, impulso na cabeça de um inimigo |
| Ctrl | arrancada para onde se segura a tecla, no ar também (uma vez por pulo); não protege, isso é da esquiva |
| Mira + A, D ou S + espaço | esquiva: na hora certa vale estilo |
| Clique direito segurado | luzes à distância |
| G | provocar |
| C, com W, S, A, D | a manopla demoníaca, para quem a encontrou (abaixo) |

O primeiro golpe é sempre o mesmo; a tecla segurada enquanto se continua decide o segundo e o terceiro, e dá para
misturar. Uma tecla apertada logo depois do clique ainda vale. Uma série diferente das últimas três vale mais estilo.

| Tecla | Chão, 2º golpe | Chão, 3º golpe | Ar, 2º golpe | Ar, 3º golpe |
|---|---|---|---|---|
| nenhuma | revés | quebra-pedra, empurra | vórtice, em volta | a prumo, crava no chão |
| W | rajada, quatro pontas | estocada, quebra a guarda | flecha, leva-o junto | cometa, arremessa nos outros |
| S | ceifada, derruba | lança para o alto | dobre de finados | dobre de finados |
| A, D | molinete, indo de lado | meia-lua, joga longe | roda, quatro cortes | relançamento, os dois de novo para cima (uma vez por pulo) |

No ar o primeiro golpe é um corte simples e um quarto clique é o dobre de finados. Enquanto se golpeia fica-se suspenso, e
o inimigo também. Depois do relançamento a série recomeça.

**As armas chegam uma de cada vez.**

* **A pá**, desde o início: golpes lentos. Pancada, revés e «enterra», que quebra a guarda; com W a estocada de pá, que também a
  quebra e empurra; com S a cavada, que lança para o alto. No ar só a queda. Afiada pelo coveiro, um terço de dano a mais. Onde a
  **terra está revolvida** a pá cava: há algo embaixo: seis montes compridos como uma cova, cada um com uma pá cravada e uma lanterna acesa (`tools/make_tumulo.py`).
* **La Promessa** (A Promessa), a espada da tabela acima: duas mãos de pedra a seguram aos pés da dama, no meio da alameda, e se
  abrem quando duas almas estão em paz.
* **A manopla demoníaca**, no altar da catedral.
* **A foice de Lisandra**, por último: larga, pega todos em volta. Ceifa, segunda colheita e «lua cheia», um giro inteiro que os lança
  para o alto; com W a colheita, que engancha de longe e puxa; com S o feixe, que levanta o grupo todo. No ar a asa negra e, em queda,
  a última hora.

**A manopla demoníaca** entra na mão esquerda assim que se pega. Para tirá-la, ou pô-la de novo: manopla na mão e botão
direito. Os lugares são `L.SPADA` e `L.GUANTO` em `layout.luau`.
Os golpes dela não contam entre os três da série: entram no meio, ou depois do último, e a
série continua.
A luva é feita à medida de cada corpo: `tools/make_guanto.py` refá-las todas a partir da forma das mãos.

| C com | No chão | No ar |
|---|---|---|
| nada, longe de todos | agarre: uma mão de luz puxa o inimigo até você; quem pesa demais puxa você até ele | agarre, e a série no ar recomeça (uma vez por pulo) |
| nada, de perto | impacto: ergue-o acima da cabeça e bate no chão; quem pesa demais leva o empurrão | meteoro: para baixo com ele embaixo |
| W | empurrão: arremessa-o nos outros | empurrão |
| S | gancho: os dois para cima | meteoro |
| A, D | chicote: gira-o contra os outros e solta | chicote |

No máximo dois inimigos atacam, um de cada vez, e nunca de fora do enquadramento; um brilho vermelho anuncia o
golpe. A tampa do escudeiro defende tudo pela frente, menos a estocada e o dobre de finados. Quem cai se levanta
no último de três pontos alcançados: a porta da cripta, a dama, a catedral.

## O que há

* A alameda de ciprestes, a praça com a dama velada, quatro mausoléus, a cabana do **coveiro** (à
  esquerda da alameda), a catedral com o ossário e a cripta alagada; em volta, túmulos sem fim.
* **Os mortos**: o esqueleto de terno e o escudeiro com a tampa de caixão, por toda parte no escuro;
  os espectros, que atravessam paredes, entre os mausoléus e na igreja; as gárgulas, que descem das
  torres sobre quem chega à porta; as **noivas de pedra**, que só andam quando ninguém olha.
* **O grau**: lutar sem ser atingido o faz subir, de D a SSS. A barra violeta é a fome da foice:
  cheia, o próximo golpe fere todos em volta.
* **Lumini**, a moeda que os mortos deixam: o coveiro vende unguento (10) e a pá afiada (25).
* **As lápides trocadas**, a primeira missão: quatro almas sob a pedra errada. Clique direito para
  falar, leve-as à sua e lute bem ali (C ou mais) para o braseiro acender.

Aqui não se constrói, e só se cava onde a terra está revolvida. `/cimitero becchino | anima N | lapide N | lisandra N | anello | borgo N | duomo N | celebrante N | spada | guanto | falce | allagata | nemici | capo` (admin).

## Os Novelli

Um casal de noivos esqueletos que dança valsa entre os túmulos (`novelli.luau`). Na primeira vez vêm sozinhos, na alameda.
Nos dois primeiros tempos quem está de costas para você fica exposto (um brilho dourado entre os ombros); no terceiro eles
giram, as lâminas resvalam, e as costas são do outro. Quando ele a inclina, no terceiro tempo ele a lança de salto:
esquive, e até ela voltar os dois estão expostos. A estocada no primeiro tempo (o círculo no chão) os separa. Quem cai de
joelhos fica assim pouco mais de três segundos: se o outro cair também, terminam o giro, fazem a reverência e se desfazem
juntos, com mais lumini; senão, quem resta pega o braço do outro e luta com ele. `/cimitero novelli` (admin) os chama.

## As outras companhias

Cada uma tem o seu desafio (`compagnia.luau` é a parte comum). Na primeira vez vêm sozinhas, depois com a que as complica. Fora do
quadro ninguém ataca, e um brilho vermelho anuncia cada golpe.

* **As Prefiche** (entre os mausoléus): três carpideiras de véu ligadas por um lenço. Enquanto choram, os mortos em volta se
  levantam. Atingir uma quando as três tomam fôlego sufoca todas; cortar o lenço as dispersa.
* **Os Portatori** (com elas): quatro coveiros sem cabeça e um caixão. Batem o pé duas vezes e avançam. Cada um que cai o inclina; a
  tampa é um trampolim; se cai, abre, a não ser que os quatro caiam depressa.
* **O Cerimoniere** (catedral), de cera: aceso é mole e prende a espada. Cinco luzinhas o apagam: duro, quebra, e fica mais baixo a
  cada vez. Chama branca é um jato de cera.
* **O Campanaro** (com ele): pendurado numa corda, alcança-se com o salto duplo. O toque do sino se pula. Com a corda cortada, no
  chão não sabe fazer nada, até achar outra.
* **O Velo** (cripta): pousa nos mortos e os deixa rápidos, com uma defesa para cada golpe. O golpe para cima o arranca. Se pegar
  você, esquive.

`/cimitero prefiche | portatori | cerimoniere | campanaro | velo` (admin) as chama ali na frente.

## O campanário e o pátio do casamento

À esquerda do portal dá para subir o campanário: uma escada junto às paredes, janelas coloridas e, no topo, o sino de bronze. Bata nele,
ou botão direito, e ele soa por todo o cemitério; atrás do altar abre-se uma porta (uma vez por todas naquele mundo). Além dela fica o
**pátio** onde seria o casamento: um piso redondo de pétalas de mármore cercado de velas, lápides no lugar dos convidados, as mesas
ainda postas, o arco de rosas negras. Três estelas, ao pé do campanário, na cripta alagada e na entrada do pátio, contam o que houve.

## Lisandra

O primeiro chefe (`lisandra.luau`; `nozze.luau` na máquina de quem joga, `volti.luau` para o rosto). Ela não é morta: é **libertada**.
Nove almas giram em volta dela, e são o único sinal de como vai a luta. As grades se fecham e a câmera mantém os dois no quadro.

1. **A noiva** (de nove almas a seis). Duas ceifadas para pular; a foice lançada que volta, e que um golpe na hora certa devolve
   contra ela; e o sumiço no véu, para descer ao seu lado um golpe que deixa a lâmina cravada no chão.
2. **A dança** (de seis a três). Círculos no chão para pular; uma corrente que fisga e puxa para a valsa dela; espinhos onde caem as
   pétalas do buquê; e os convidados que se levantam, dois de cada vez.
3. **A foice sozinha** (de três a zero). Ela se arranca das mãos dela e a deixa pendurada em correntes, chorando. Desce e fica
   cravada, ou atravessa o pátio rente ao chão: um golpe na hora certa a derruba.

Ela apara quem bate sem pausa. A estocada, enquanto ela carrega, a põe de joelhos. Quem cai recomeça do tempo a que tinha chegado. No fim
ela pergunta quem era: o nome quem diz é a alma da costureira, na primeira missão. Um errado acorda a foice; o certo a acalma, e traz a
Morte com a ampulheta. Daí em diante ela espera sob o arco e dá para conversar.

`/cimitero lisandra 1 | 2 | 3 | 4` (admin): cada um dos três tempos, e a pergunta. `/cimitero capo` recomeça tudo.

### O chão a vermelho

Durante toda a luta a Lisandra marca áreas vermelhas no chão (`zone.luau`; `rosso.luau` na máquina de quem joga): um vermelho mais vivo enche-as,
e quando estão cheias sobe o que estava anunciado. Silvas debaixo de quem fica parado; faixas onde ela corta o ar de longe e onde a foice se
crava; e a rosa do chão, quatro pétalas e depois as outras quatro, que vem sempre quando perde a primeira alma. Vermelhos são também o caminho
da foice lançada e o ponto onde ela cai sozinha.

### O véu

Na cripta inundada, ao fundo da água junto à estela (`velo_sposa.luau`): é para o Tobia, no fim da perseguição, que ainda está por fazer.
`/cimitero allagata` (admin) leva até lá.

### As missões no ecrã

À esquerda está sempre a próxima coisa a fazer, com as outras já começadas (`missioni.luau`, igual nos dois mundos; o que há vem de
`elenco.luau`). J abre a lista.

### Com outros jogadores

Uma conversa da história é ouvida também por quem está perto (a menos de 9 nós de quem fala): as mesmas falas, as mesmas
respostas no ecrã, com o nome de quem está a escolher. O que dela resulta, um objeto ou uma etapa da história, vai para todos os
que lá estavam. Quem começou faz avançar as falas, um pouco mais devagar; se não responder em 15 segundos pode fazê-lo qualquer
um, e se se for embora a conversa passa para quem está mais perto. Quem chega a meio junta-se a partir dali. As etapas dos dois
mundos (`core.storage`) são de todo o servidor, mesmo para quem não estava (`talk.luau`, igual nos dois mundos).

### Os sinais sobre as cabeças

Um ponto de exclamação dourado fica sobre quem tem uma missão nova para dar, um ponto de interrogação sobre quem faz avançar a que está
em curso (`mods/marks`; quando, di-lo o ficheiro de cada personagem, através de `segni.luau`, igual nos dois mundos).

## O anel e o Celebrante

Acalmada, Lisandra pede o anel: está com Dario, o padrinho, no mundo de Tobia (`games/wasteland`). De volta, ele a faz lembrar quem a
feriu de morte, e na catedral se acendem todas as velas. Ali reza a missa o **Celebrante** (`celebrante.luau`): cera e paramentos negros, três vezes
a altura de um homem. Doze velas giram em volta da cabeça dele e são o único sinal de como vai a luta. Lisandra luta ao seu lado:
ninguém pode feri-la, ela ceifa os coristas que você lança para o alto e o golpeia quando está de joelhos.

1. **A missa ao contrário** (de doze velas a oito). Lê um voto do fim para o começo, as letras giram em volta dele e as lâminas
   ricocheteiam. Quebram o voto o grau da luta, as chamas dele devolvidas e os coristas calados. O turíbulo se pula, da cera que cai se
   desvia.
2. **A procissão** (de oito a quatro). Corre pela nave e derruba as colunas; no fundo fica preso. De cima os golpes valem o dobro. O
   turíbulo gira largo: fica-se embaixo, ou por cima.
3. **A bênção de cabeça para baixo** (as últimas quatro). Vira a igreja e se luta sobre as abóbadas. Na última vela lê o último voto.

Quem cai recomeça do tempo a que tinha chegado. No fim Lisandra dá a sua foice e a chave do cemitério.

`/cimitero anello` (admin) põe o anel na bolsa e leva até ela; `/cimitero celebrante 1 | 2 | 3` começa a luta em cada um dos três tempos;
`/cimitero falce` dá a foice.

## A Aldeia Parada

Entre o anel e a catedral fica a aldeia da Lisandra (`borgo.luau`, `vuoto.luau`; o lugar é `L.BORGO` em `layout.luau`): arrancada da
colina, em pedaços no vazio, parada às onze e sete pela primeira racha: tudo o que lá aconteceu, a
resposta dela também, aconteceu com o relógio já parado. Enquanto esse minuto não passa, as velas do Celebrante
não se consomem. Entra-se pelo arco ao fundo do pátio, um portal por onde se vê a aldeia (`archi.luau`), e volta-se por aquele onde se chega. Quem cai volta à última pedra;
um inimigo jogado para fora da borda está vencido.

As lojas, a casa paroquial e a casa da noiva têm cada uma os seus, duas companhias e só. Vencidos esses, as pedras fazem uma ponte até a
praça: mais três, e então a alavanca sob a torre põe o relógio para andar, e na catedral começa a missa.

- **A Sombra** (`ombra.luau`) é tinta: a lâmina passa através dela. Um segundo depois ela repete o seu golpe, de onde você o deu, e só
  então está ali. Saia do lugar e pegue-a pelas costas; o golpe dela fere também os outros inimigos, em dobro.
- **O Vitral** (`vetrata.luau`) pousa três luzes. Vermelha: os golpes valem o dobro, dados e recebidos. Azul: nada pesa. Dourada: cura
  qualquer um. Só quebra golpeado de dentro de uma luz, e é ali que ele as fecha.
- **O Relojoeiro** (`orologiaio.luau`) deixa bolhas de tempo lento e volta três segundos quando está para cair. Enquanto carrega, a parte
  dourada do mostrador é o momento: golpeado ali, o tempo para para todos menos para você, e o que você lhe der chega de uma vez quando
  o tempo recomeça.

Cinco **lembranças** daquele dia são revividas onde aconteceram. Três almas ainda têm algo a fazer:

1. **Dom Celso**, o padre verdadeiro, preso na cera: três folhas do rito nas rochas em volta. Os votos do Celebrante começam rachados.
2. **Ada**, a carteira: quatro cartas, uma de cada vez, cada uma com uma pista para a caixa certa. Depois, há a última para ler à Lisandra.
3. **O tabelião**: vistas as cinco lembranças, pô-las em ordem. Dois corações a mais.

`/cimitero borgo 1 | 2 | 3` (admin): do começo; com a ponte já feita; com a praça já livre. `/cimitero ombra | vetrata | orologiaio` chama-os ali na frente.

## A catedral do Celebrante

Passado o minuto, o Celebrante foge e leva consigo uma igreja maior do que a do cemitério (`L.DUOMO` em `layout.luau`, 47 blocos de largura, 90 de
comprimento, 43 de altura). Chega-se lá por um arco na nave lateral da velha (`archi.luau`, `duomo.luau`; `gloria.luau` desenha o que se move). O caminho está
suspenso no vazio, e quem cai volta à última pedra:

1. velas grandes como rochedos, debaixo de uma chuva de cera marcada a vermelho; depois o primeiro **selo**, os ouvidos;
2. uma ponte atravessada por quatro turíbulos; depois o segundo, os olhos;
3. placas de vidro que aguentam um segundo; depois o terceiro, a boca, que abre as portas.

Cada selo tem duas companhias de guarda, e só se parte quando não resta ninguém.

A luta tem três partes, e em cada uma há primeiro outra coisa a golpear (`punti.luau`), com um fio de luz até quem ela serve:

| Parte | A golpear | O que acontece | Super golpe |
|---|---|---|---|
| A missa | as estantes com os livros ao contrário | o voto quebra-se | a ladainha: faixas de fogo à vez por toda a nave |
| A procissão | três âncoras, que ele também derruba quando corre | o grande sino cai-lhe em cima | o grande turíbulo, três passagens ao longo da nave |
| A bênção, com a igreja virada | três corações de cera, a tempo | o sol desaba sobre ele | tudo arde, menos o círculo que a Lisandra abre |

Onde o chão está vermelho, é lá que cai o golpe. No alto está o que lhe resta: doze velas, douradas enquanto algo o cobre, com escrito o quê.
Do coro trata a Lisandra, por toda a igreja. Entre a segunda parte e a terceira o Celebrante arranca o chão e vira a igreja: a câmara roda com ela
e cai-se de verdade sobre as abóbadas (`rovescio.luau`).

No fim volta a Morte, e a Lisandra não pode ir-se embora: porquê, não diz.

`/cimitero duomo 1 | 2 | 3 | 4` (admin): da primeira vela, da ponte, das placas, com as portas abertas. `/cimitero celebrante 1 | 2 | 3`: a luta.

## O que falta

As outras quatro missões, e Tobia no mundo dele.

**São contados.** Os inimigos são contados (`conta.luau`): quem é vencido não volta mais, nem reabrindo o jogo; quem fica
vivo é reencontrado. `/cimitero nemici` diz quantos restam e traz todos de volta.
