# Mudanças

*[Read in English](CHANGELOG.md) · [Leggi in italiano](CHANGELOG.it.md)*

Uma entrada para cada alfa distribuída, a mais nova no topo. Como elas são numeradas e como se faz
uma alfa: [docs/BUILDING.pt.md](docs/BUILDING.pt.md#versões).

## 0.26.0-alpha.1 — 2027-01-01

Em resumo:

- **A história pode ser jogada até o fim**: o laboratório do engenheiro refeito do zero, a batalha dos sete mundos paralelos,
  o casamento, e uma casa que não é feita de cubos.
- **A Secca**, um mar de névoa aonde se chega com a Morsalto e a Vela, e um farol que caça de ouvido.
- **Pepe e Bruno em todos os mundos da história.**
- **Anda-se nas paredes e nos tetos**, com os painéis e as botas de gravidade.
- **As quedas voltam a machucar**, a não ser com as botas antiqueda nos pés.
- **Atualize o cliente e o servidor, e com eles os add-ons.** Uma 0.25 ainda entra em uma 0.26 e vice-versa, mas sem as novidades:
  não se anda nas paredes, e não se entra num mundo com muitíssimos add-ons. Os mundos salvos se abrem como estão; só o terreno do laboratório e da wasteland é refeito, mantendo a bolsa e as missões (o arquivo antigo fica ao lado,
  `.old`).
- **Com os mundos novos o jogo pesa mais**: os arquivos para baixar são o dobro, e no Android ele ocupa cerca de 1,5 GB.

Uma por uma:

- O protocolo é 142 (era 139). Atualize tanto o cliente quanto o servidor: cada um faz a sua metade dos pontos sobre a gravidade, sobre a espada e sobre os arquivos.
- **Anda-se nas paredes e nos tetos.** Duas coisas novas. O **painel de gravidade**, um bloco que brilha: ande contra um deles numa parede e
  você continua subindo, depois pelo teto, enquanto houver painéis sob os pés; fora deles cai como sempre. As **botas gravitacionais**,
  para calçar: de mão vazia, um clique direito numa parede ou num teto, mesmo longe, e aquilo vira o seu chão; outro clique e você
  volta. Os outros veem você andando lá em cima. Pedido da comunidade, e os mods também podem fazer isso (`core.body_gravity`).
- **As quedas voltam a machucar.** Fazia um tempo que cair em chão plano não custava nada, de qualquer altura. Agora é um ponto de vida
  por bloco além do terceiro, contado quando se toca o chão. De graça como antes: água, escadas, escorregadores, cordas, asa-delta, e as
  mãos que agarram uma beirada. De graça também: descer de onde algo lançou você, passar por um portal para um lugar mais baixo, dirigir,
  e ser levado pelo jogo. Com menos gravidade, cai-se mais leve.
- **Botas antiqueda.** Nos pés, nenhuma queda custa nada. Botas de ferro, duas penas e dois novelos de lã. Nos mundos feitos de saltos
  (câmaras de testes, parkour, plataforma, arena, laboratório, pista, ilhas do céu) você já chega com elas. E `/rule fall_damage off`
  tira o dano de queda de um mundo inteiro, onde houver as botas.
- **O painel de gravidade mostra para onde é o alto.** A face que está para cima é dourada, e é o alto de quem olha: dois jogadores em
  duas paredes veem douradas duas faces diferentes do mesmo painel. Os mods também podem fazer isso (`core.node_up_face`).
- **Câmaras de testes: a número 19, "a parede é um chão".** Painéis de gravidade e portais juntos, para atravessar um fosso. Também nos
  mundos já começados.
- **A espada golpeia com uma mão só.** Em primeira pessoa o golpe é um corte do alto à direita até embaixo à esquerda, com o braço
  esquerdo parado: antes, os dois braços subiam na frente dos olhos. Um clique rápido mostra o golpe inteiro, a quem golpeia e a quem
  olha. Golpeando enquanto se anda, pula ou agacha, as pernas continuam andando em vez de deslizar na pose do golpe. Toda arma que um mod
  acrescenta se move assim, seja qual for o nome. Foi um pedido da comunidade, para um mod de espadas de luz.
- **Quem para, para.** Visto de fora, um jogador continuava andando no lugar, ou ficava na pose do pulo, por meio segundo.
- **Abóbora, melancia e fatia de melancia têm um ícone próprio.** Nas casas as duas primeiras eram um quadrado de listras laranja e um
  de listras verdes, e a fatia era minúscula. Os blocos colocados continuam como antes.
- **As mãos não atravessam mais o corpo.** Quando um personagem passa de um gesto a outro (a picareta erguida, o arco esticado, o
  deslize) o braço fazia o caminho mais curto, muitas vezes pela barriga. Agora a mão contorna o corpo. Vale para todos os
  personagens, também os dos mods.
- **Os moradores das vilas não se desligam mais.** Num mundo com muitas lojas o jogo podia desligar todos ("villagers switched off" no
  chat), porque procuravam lugar para edifícios demais no mesmo instante. Agora procuram um de cada vez, sem travadas.
- **Um mundo pode ter o dobro dos arquivos.** O sandbox com muitos add-ons chegava ao limite de 8192 modelos, texturas e sons, e ficava
  de fora o código dos mods na máquina de quem joga: sem casamento, sem porta de casa. Agora são 16384.
- **`/evento`: os eventos novos, ao vivo.** Para os admins: abre uma lista com um botão para cada encontro com Pepe e Bruno, para o
  final e para os golpes dos aliados; com um nome (`/evento inferno`, `/evento piega 2`) vai direto até lá, de qualquer mundo, e o
  evento começa sozinho. No Limiar, no primeiro minuto, nenhum golpe derruba quem está assistindo.
- **Pepe e Bruno em cada mundo da história, com um número que sempre cresce.** Doze encontros novos: Inferno, Backrooms, Wasteland, o
  vale dos dois exércitos, a arena, o parkour, as ilhas do céu, a charneca, o cemitério, a pista, as câmaras de teste e a Secca. Alguns
  se veem da estrada, outros é preciso procurar. O número da bomba conta os encontros feitos, em qualquer ordem; vale também para o
  laboratório e para a cripta. `/prove` e o diário dizem quais você viu e quantos faltam. As casas do bairro das Backrooms com a luz
  acesa se reconhecem da rua: têm as janelas iluminadas.
- **Parkour: dá para ver as cordas que salvam Pepe e Bruno.** O tiro prende duas cordas no braço de um guindaste, na beira da
  chegada da primeira corda: cada um dos dois agarra a sua com as duas mãos, balança nela e se solta em cima da plataforma. O
  guindaste aparece também nos mundos já começados.
- **Cemitério: os mortos que voltam a dormir cavam de novo a própria cova.** Um depois do outro, eles se ajoelham, cavam com as mãos,
  deitam no buraco e puxam a terra por cima. Enquanto Pepe e Bruno falam, o enquadramento mantém os dois na imagem.
- **Pista: o kart com a bomba anda para o lado certo.** Sai do boxe de frente, vira as rodas dianteiras antes da curva e segue o
  traçado que essas rodas lhe dão. Continua na contramão: é a ideia do Pepe.
- **Câmaras de teste: a janelinha acima da câmara 06 tem um bloco só.** Por ela passa um portal, não quem joga. Ela encolhe também nos
  mundos já começados.
- **Quem se afasta de uma conversa recupera os cliques.** A alguns passos de quem falava, a frase ficava aberta e o botão esquerdo não
  fazia mais nada: nada de portal azul. Agora a caixa se fecha, e a conversa continua quando a pessoa volta. Com
  mais jogadores, ela segue com quem ficou.
- **Secca: dá para escapar do farol.** O feixe travava no primeiro toque e girava mais depressa que o navio: quem não estivesse já
  atrás de um destroço afundava em quinze segundos. Agora ele só persegue quem fica dentro dele, gira mais devagar e, depois de uma
  mordida, perde o navio por um tempo; dos círculos vermelhos se sai virando. Um círculo azul marca o abrigo mais próximo, de onde se
  atira nas correntes.
- **Secca: a abordagem e o escuro também dão para entender.** A pé, um círculo azul marca o próximo abrigo e um aviso diz quando a luz
  chega; quem cai recomeça ao lado do navio velho, não no convés dele, de onde não se saía; nas tábuas do farol uma sacudida faz
  tropeçar, não refazer toda a subida. No escuro a tela diz quando fazer Vela gritar, quando atirar e quando sair da frente, e cada
  investida dá uma mordida só, um pouco mais leve.
- **Secca: o farol procura, não sabe onde você está.** Ele gira sozinho entre os destroços e se vira quando ouve: velas cheias, tiros,
  arranques. Quanto mais barulho, mais depressa chega. No terceiro barulho do mesmo lugar, morde ali. Uma barra «Ruído» e um aviso
  dizem o que ele entendeu: «Não sabe onde você está», «Ouviu alguma coisa», «Ele vê você!». Uma mordida
  cala os canhões por cinco segundos: correr e atirar não compensa.
- **Secca: a abordagem quem faz é você.** Com as correntes quebradas, o monstro fica atordoado: encoste devagar na cauda, no círculo azul,
  e lance os arpéus com o botão esquerdo. A câmera mostra o dorso e o farol a alcançar, e no alto está sempre o objetivo, com os
  metros que faltam.
- **A Morsalto dá um arranque.** Em batalha, **Espaço**: de lado com A ou D, para trás com S, senão para a frente. Motores melhores o
  recarregam antes.
- **A Lanterna ataca até enquanto afunda.** Atingida no coração, bate a cauda sobre o navio: fora do círculo vermelho. Depois some na
  névoa e volta por outro lado, com sombras falsas de si que o grito da Vela desfaz.
- **Navio e monstro mais nítidos.** A Lanterna foi refeita com pedaços de navios de verdade, e os dois têm tábuas, pregos e veios nítidos
  também de perto. Para os mods: um modelo pode pedir texturas em pixels (`docs/MODDING.pt.md`).
- **Bordas suaves.** Novo botão no fim do painel Vídeo, ligado nos computadores e desligado no Android; vale a partir do próximo início.
- **À Secca se vai mesmo de navio, e com Vela.** Nina não parte se você não estiver a bordo. A Morsalto sobe, Vela grita, o céu se rasga
  e o navio entra; entre um mundo e outro há um trecho de escuro com faíscas correndo em volta; depois uma segunda fenda, e o navio sai
  na névoa. Quem fica no chão a vê sumir. Um clique pula a chegada.
- **A Morsalto vem buscar você.** `/morsalto` rasga o céu: ela sai da fenda, encosta em quem a chamou e lança uma corda, a céu aberto ou entre as folhas: clique
  direito para subir, e de novo para descer. Dá para mais de uma pessoa.
- **A estatueta da Morsalto funciona também olhando para o céu.** Antes só respondia a um clique direito num bloco próximo, e no ar não
  acontecia nada. No fim do encontro com a Vela um aviso agora diz como usá-la. Onde não há céu, como nas Backrooms, um aviso diz que
  o navio só vem ao ar livre: antes ele ficava preso no teto.
- **A Morsalto atraca.** No leme, **F**: ela desce até o chão que tem embaixo, para e lança a corda; **F** de novo e parte. Atracada, o
  leme não a move. Também com `/morsalto attracca` e `/morsalto disattracca`.
- **A Morsalto tem um só posto de comando, na popa.** O leme fica sempre no tombadilho, em cima da cabine: no sandbox, na viagem e na
  Secca. Duas escadas, uma de cada lado da porta, unem convés e tombadilho; sobe-se andando, também em voo e nas curvas. Em cada nível
  das partes, o lugar de quem governa e as escadas ficam livres. As bujarronas estão presas aos seus cabos, com as escotas a bordo.
- **Descer em pé num navio não é mais uma queda.** Depois de uma descida de mais de vinte blocos, mesmo só para atracar, o primeiro
  degrau matava. Pular no convés de uma altura machuca como antes.
- Para quem faz mods: `core.craft.mount` também monta um veículo em outro. Ele continua sólido e segue quem o carrega sem se afastar.
- **Pepe se apresenta uma vez só.** Antes só contava um encontro visto até o fim: quem ia embora no meio ouvia de novo "Io sono Pepe,
  detto Miccia" no mundo seguinte, e no sandbox ele dizia isso sempre. Agora basta ter ouvido uma vez, em qualquer mundo.
- **Bruno se protege e tosse como deve ser.** Quando se agacha, as mãos ficam na cabeça, e ele espia; quando tosse, o punho segue a
  boca, sem passar pelo pescoço. `/evento valle` começa mesmo com a cratera de uma granada na frente.
- **Um final para quem encontra todos.** Depois da última batalha e do casamento, Pepe e Bruno chegam ao sandbox com o teste número cem.
  O que sai dele fica ali, suspenso sobre a grama. Depois reaparecem de vez em quando, e o número continua.
- **Uma casa que não é feita de cubos.** No fim desse final, Bruno lhe dá o aparelho dele. Na mão, o botão direito abre uma porta para
  uma sala hiper-realista, com a luz de verdade da janela; ao lado da porta, uma alavanca traz a noite. No motor: um modelo pode
  trazer a própria luz, já calculada, em dois estados entre os quais passar aos poucos (`docs/MODDING.pt.md`), e as texturas de um
  modelo podem ser JPEG.
- **Na casa há um objeto para cada mundo**: a estufa acesa, a motosserra apoiada na lenha, a partida de xadrez vermelhos contra azuis,
  o veleiro, o cristal com sua balista e os outros. Nenhum é explicado: a lista está em `games/casa/README.pt.md`. À noite a estufa
  ilumina o canto do sofá.
- **A casa tem uma porta de verdade.** Da grama é uma porta como as outras, com batente, folha e maçaneta: aparece fechada, para quem
  anda contra ela, e gira nas dobradiças só quando a sala está toda carregada. Antes se viam o redemoinho verde, o preto e os blocos
  que sustentam a sala. As paredes do vão, que da grama iam para a sala e da sala iam para a grama, não existem mais. Para os mods: os
  portais entre salas podem ser planos (`core.room_portal_set`, último argumento) e `core.portal_ready` diz quando o mundo do outro
  lado está pronto para ser visto.
- **A porta da casa fica aberta atrás de quem passa.** Ao voltar para a grama ela estava fechada de novo e se reabria, e na primeira vez
  que se entrava se via por um instante o redemoinho verde. Agora ela se escancara, quase ao lado do batente.
- **O jogo não trava mais enquanto se leem os modelos de um mundo.** Atrás da porta da casa caía a 4 quadros por segundo, com quadros
  de até 240 ms. Agora a leitura e a descompressão das texturas ficam em uma thread à parte, que dá passagem ao jogo, e à placa se manda
  um pouco por quadro: o mais longo dura cerca de 16 ms, e a porta não abre mais tarde do que antes. Vale para todos os mundos.
- **Um espelho mostra o que há além dos portais.** No da casa, no vão da porta não havia a grama. Mostra no máximo duas aberturas; as
  outras parecem fechadas.
- **Um espelho funciona também visto através de um portal.** Da grama, o da casa era uma chapa cinza. E um que está fora da tela não é
  mais desenhado.
- **A porta da casa funciona também posta uma segunda vez.** Levada para outro lugar, às vezes nunca se abria, e na casa não havia mais a
  porta para sair. Valia para todo portal entre salas fechado e posto de novo com o mesmo nome.
- **Pepe e Bruno interpretam os seus gestos.** As bombas são lançadas com um braço, olhando para o alvo: antes era o gesto do cabo de
  guerra, virado para quem ouve. Eles se ajoelham junto ao pavio, estendem a pulseira, acendem o bolo, olham para o aparelho enquanto
  esquenta, e do chão se levantam em vez de já aparecerem de pé. Para ir embora correm, e entram no rasgo um de cada vez. Vale para todos
  os encontros, o laboratório, a cripta e o casamento. São oito clipes novos, `bom_*`, de `tools/make_famiglia_clips.py`.
- **Passar perto de muitos portais não desliga mais um mod.** Trinta segundos depois de perder uma sala de vista o jogo a fechava sem
  avisar, e um desenho dela podia ir parar no mod de outra: na arena Pepe e Bruno ficavam mudos e no escuro.
- **Uma criatura se vira, não dá um salto.** Antes passava de uma direção para a outra em um só quadro; agora meia volta dura um terço de
  segundo.
  Vale também para os convidados do casamento, onde Vela e Dado não dançam mais dentro de uma cadeira.
- **No arpg, quem chega depois que você quebra um barril não fica mais com o lugar dele.** Pepe podia ficar com a borda dourada do alvo
  e a barra «BARREL» no topo da tela.
- **Quem desce de um bloco não se agarra mais à parede por um instante**, e uma criatura que passa por cima de um baú não fica mais indo e
  voltando no mesmo lugar.
- **Um portal entre salas guarda o seu lugar por três segundos depois que o último jogador por perto foi embora.** Quando se
  atravessava um, as duas salas tiravam todos os seus portais e os punham de volta.
- **Um mod que está em dois mundos, visto através de um portal, desenha os modelos certos.** Usava os números do mundo em que se está.
- **O servidor se fecha sem cair.** Com vários mundos abertos, pará-lo podia derrubá-lo no meio, e os mundos ainda não fechados
  perdiam o que tinha mudado desde o último salvamento: usavam a memória comum (`core.shared_storage_*`) do primeiro, já fechado.
- **Por trás de uma porta plana não se passa mais.** Quem se encostava atrás dela saía do outro lado.
- **Uma porta retirada não deixa mais um buraco.** Um portal temporário para outro mundo, depois de fechado, podia continuar desenhado
  onde estava.
- **Cemitério: só se luta com as armas daquele mundo.** A pá, La Promessa e a foice fazem combos e dano, a luva golpeia como
  antes. Com qualquer outro objeto na mão não sai nenhum golpe nem luz, e o arco não se estica: um aviso o diz. Para os mods:
  `archery:pre_draw`, que pode ser cancelado.
- **O laboratório do engenheiro foi refeito do zero.** Cinco lugares: a entrada com sete fechaduras, a oficina com sete
  provas, o estúdio com a fita, a sala da máquina e a galeria ao norte. Na oficina você conserta **Dado**, o velho robô
  assistente, que depois luta ao lado dos jogadores: ele pode ser desmontado, e volta a ficar de pé quando você leva a
  cabeça até ele e segura o botão direito por três segundos. **L'Ospite** tem quatro partes (a gaiola, o desabamento, o
  escuro, a máquina) e só o núcleo dourado pode ser ferido; quem cai recomeça da parte em que estava. Depois, a fuga de kart
  em uma estrada que desaba. Com as chaves do cemitério, da wasteland e do farol você volta para o último ato. Em um jogo
  salvo o terreno do laboratório é refeito, mantendo bolsa e missões.
- **`core.render.blocks`**: um mod desenha um corpo de até 28 x 28 x 28 blocos, com as texturas e a luz do mundo, do tamanho e
  virado como quiser; construído fora do thread dos quadros. `tools/soglia.sh` mostra para que serve: um mundo preto com o
  corpo de quatro dimensões do último inimigo, `/entita` de `1` a `6`.
- **A batalha dos sete mundos paralelos** (`games/soglia`). Do anel do Limiar sete portais levam a outros tantos
  mundos, cada um com uma fatia do último inimigo e uma marca. Tirada a marca o mundo se fecha: seu golpe passa para os
  outros, que ficam mais duros, e quem lutava ali vem ajudar. Quem não tem com que atirar golpeia o eco
  dele, uma cópia pequena que anda pela arena, com qualquer arma, ou lança os estilhaços que ele deixa. `/battaglia` (admin). Vários corpos de
  `core.render.blocks` com números vizinhos agora aparecem todos: antes, cada par virava um só.
- **A Cripta da batalha** (`/battaglia 2`). Pepe e Bruno estão
  lá, a pólvora preta que cai dos sulcos vai para o caldeirão e vira a bomba que abre a casca, em três atos: as ruínas, a lava
  que sobe, as salas de teste suspensas onde Bruno entra e a acende. `/battaglia 2 3` começa no terceiro.
  Com o núcleo aberto, mais três montes fazem a bomba grande do Pepe: Bruno a faz cair entre duas portas, cada vez mais rápido, enquanto
  os dois discutem quem acende o pavio, e a última porta se abre dentro do núcleo.
- **O laboratório da batalha** (`/battaglia 5`). A sala gira com a jaula, um quarto por vez, e uma parede vira o chão: em cada
  lado há um freio para puxar. Depois Dado segura a jaula e uma placa lança você para dentro, diante do núcleo.
  Ou se joga o próprio Dado (botão direito): ele é um dado, quica de parede em parede, e cada vez que a sala gira sob ele cai maior sobre o núcleo. É viciado. Para mods:
  `core.view_roll(graus, true)` inclina a visão em primeira pessoa.
- **O vale da batalha** (`/battaglia 6`). Vermelhos e azuis juntos contra a legião e contra a mão, que desce como um punho de
  blocos: faça-o cair sobre as cargas, leve os projéteis dos vermelhos ao tanque dos azuis, suba nos nós dos dedos enquanto
  Basoalth o segura. Com o núcleo descoberto, a trégua: mantenha o olhar em três alvos, vermelhos e azuis atiram juntos, e Basoalth lança no núcleo um pedaço da sua montanha com os soldados em cima.
- **A Secca da batalha** (`/battaglia 1`). Na Morsalto consertada, com a Vela na proa: quatro faróis que lançam raios sobre o
  mar e caem a bordadas, navios inimigos que lutam e se afundam, se abalroam ou se arrastam com o arpão, depois de proa na brecha que o grito dela mantém parada.
  Com o núcleo aberto e a proa apontada para ele, a Vela enche os pulmões, abre o mar com um grito, e os navios afundados sobem em volta, atiram juntos e o abalroam.
- **As ilhas da batalha** (`/battaglia 7`). No ar, com asas e correntes: para-raios em ilhas que depois desabam, nuvens carregadas
  nas costas da Manta, um mergulho na rachadura da palma. Com o núcleo descoberto, o olho do ciclone: seis nuvens carregadas em círculo,
  chega o bando, o vento arremessa as ilhas caídas, e termina num mergulho com o raio no corpo.
- **O cemitério e a wasteland da batalha** (`/battaglia 3`, `/battaglia 4`): os dois lados da mesma parede. No cemitério, em terceira
  pessoa, o combo lança pedaços dela para o alto e a Lisandra os ceifa; na wasteland a parede gira no meio de uma estrada em anel, e do
  buggy arrancam-se as placas com o arpão, com as cópias do Tobia lançadas nas engrenagens. Um bom golpe de um lado abre um ponto fraco
  do outro. A Lisandra também luta sozinha, entre criptas, capelas e túmulos; e quando o núcleo se abre, protegida enquanto se concentra, ela chama os mortos: quarenta se levantam das covas e se lançam contra ele. Na wasteland devolvem-se as bombas da parede (botão direito,
  quando o círculo se fecha) e arpoam-se carcaças para jogar nela. Quando o núcleo se abre, dá para arpoar o próprio Tobia e lançá-lo lá dentro: ele se multiplica, causa um dano enorme e volta para o seu caminhão.
- **O fim, e o casamento.** Da alavanca do laboratório se passa à última batalha, em uma partida normal. As almas postas em ordem no
  cemitério e na wasteland são contadas juntas (`mods/pact`): a Morte, no anel, diz quantas faltam, e no fim elas decidem a sorte dos
  noivos; bastam 21 das 31 que existem hoje. A Morsalto da batalha é a que o jogador melhorou, e o final a deixa como nova. Depois dos
  créditos, o casamento na sandbox (`mods/wedding`, `/nozze`): a valsa dos noivos, os convidados que dançam e,
  se foi vencido ou perdoado, o ogro Tarantolone.
- **As lascas dos outros mundos** (`games/soglia`, `/battaglia scheggia 1`-`8`): entre um ato e outro da batalha o corte escorrega e por meio
  minuto se joga num pedaço de outro mundo, com a câmera e as regras dele: parkour, kart, jogo de tiro, plataforma, arena, tower defense,
  charneca, backrooms. Quem supera uma deixa o inimigo mais lento. Para mods: `core.body_parkour`, parkour para um jogador só.
- **O mais alto e o fim** (`games/soglia`): a última marca se luta no anel, contra a cópia mais alta do engenheiro, que tem as armas e a
  aparência de quem a enfrenta: cada um vê a si mesmo. Quebrada a guarda dele, cai-se em um dos mundos fechados, e quem lutou lá lhe tira uma ferramenta. De mãos vazias, é a vez de quem joga: toda vez que ele fica atordoado, com o olhar dobra-se em volta dele um lado do anel, e cada dobra lhe tira uma dimensão. Por pirraça ele chama outros inimigos, os aliados também entram, e se segue até tudo se fechar num ponto. Depois o véu, a alavanca e os noivos. `/battaglia 9`.
- **O ventre** (`games/soglia`): fechados os sete mundos, o limiar engole quem está nele. Cinco salas no escuro, onde se segue o grito de Vela e
  não as vozes, e as lembranças da cópia mais alta do engenheiro. `/battaglia 8`.
- **No cemitério da batalha só armas e ferramentas golpeiam**, inclusive as de mods. Para mods: `core.item_counts_as` diz que um item é uma
  arma ou uma ferramenta quando os números dele não dizem; o que se gasta com o uso (enxada, tesoura) agora conta como ferramenta.
- **Para mods: `core.render.player` e `core.render.as_player`** desenham o jogador, com espécie, cores e roupas, numa cena ou no lugar de uma
  criatura, também esticado.
- **A jaqueta encontrada no velho navio** agora é um jaleco de cientista queimado na barra.
- **`core.view_free(on, lift, rest)`**: para onde volta a câmera em torno de quem dirige, em graus a partir de trás: aquilo em torno do
  que se gira continua à vista.
- **Montar algo com asas**: `core.body_glide` e `core.body_balloon` juntos, e se voa para onde se olha, também para cima.
- **A Secca, o mar de névoa da Lanterna.** Com o add-on `morsalto`: chame o navio, suba e fale com Nina, na proa; vai quem está
  a bordo. Lá Vela enfrenta a sentinela que levou a família dela, em três partes: a luz, a abordagem, o escuro. O final dá a
  lente do farol, a chave que faltava para o último ato do laboratório; Vela leva para casa quem pedir. `/secca 1`, `2`, `3`,
  `fine` ou `capo` (admin) começam dali.
- **O Morsalto em seis partes**, cada uma com três níveis: as melhoradas com Ferro a bordo valem no sandbox e na batalha.
- **Dado guia a luta contra l'Ospite.** Em cada parte diz a cada jogador uma coisa de cada vez, conforme o que tem na mão
  e o que já fez; a barra de missões a mantém escrita e uma marca azul fica no ponto a alcançar. Em pedaços, explica
  antes de tudo como consertá-lo. Dá para consertá-lo com a corda na mão, um golpe não interrompe mais a mão, e por 12
  segundos depois nada o atinge. As válvulas no fundo agora se fecham.
- **Missão secundária no laboratório: o braço de Dado.** Consertado Dado, fala-se com ele com o botão direito: falta-lhe o
  braço de soldador. Três peças, cada uma com uma ferramenta da oficina: a célula atrás de uma rede (portais), a mira nas
  costas do Varredor, que foge (gelo), o cano emparedado no escritório. Monta-se à mão, experimenta-se contra quatro
  Scarti, e daí em diante Dado atira: nos Scarti, nas esferas que vêm contra ele e no núcleo do Hóspede quando está aberto.
- **Pepe e Bruno no laboratório.** Na prateleira alta do escritório, aonde se sobe com a corda, há um botão com um aviso para
  não apertar. Ele perturba a quarta dimensão: as luzes falham, o ar se rasga, e o portal de Bruno se abre sozinho bem ali,
  com os dois dentro e mais surpresos do que quem olha. Pepe tem a bomba número sessenta e dois, Bruno diz que ali não, mas
  o pavio já está aceso: Pepe a lança contra a parede, e dentro está o cano. `/laboratorio arma` começa na missão,
  `/laboratorio armato` a dá por terminada.
- **O portão do laboratório** é de ferro enferrujado, com dentes que se mordem. Com a sétima chave abre aos solavancos, trava
  na metade, treme, e então cede de uma vez com um estrondo. `/laboratorio portone` o mostra de novo.
- **A lanterna faz um cone de luz**: vê-se o facho no ar, com a poeira, e onde chega ilumina de verdade paredes, objetos e
  criaturas. Para os mods: `core.light_beam` e o efeito `"cone"`.
- **A fuga de kart.** Vencido l'Ospite, o alarme dispara: o laboratório está para sofrer uma variação de fase na quarta
  dimensão, e é preciso ir embora. Lá fora, em volta da estrada, o céu se abre para outros universos: um planeta cortado ao
  meio com as camadas à vista, pedaços de mundos à deriva, e outros karts correndo a mesma estrada ao lado e de cabeça para
  baixo: quem os dirige é quem olha, com o seu kart e o seu aspecto. Para os mods: `core.sky_cosmos` e `core.render.own_body`.
- **As falas já não ficam debaixo das barras.** O jogo conta quantas barras há sobre os itens (saúde, armadura, nitro,
  fome, experiência, fôlego) e as palavras vão logo acima da última; nitro e armadura já não se cobrem. Para os mods:
  `core.hud.above` e `core.hud.bar`.
- **L'Ospite, última parte:** ao enganchá-lo vê-se a corda de verdade, laranja, com o gancho cravado, e os braços da
  máquina o seguram com cabos de ferro. Os pedaços dos tentáculos agora seguem a curva também na diagonal.
- **Depois da lava o chão volta por um motivo.** Dado manda subir a plataforma de reserva: a lava escoa, as placas sobem
  fumegando do poço e se encaixam, e quem tinha caído lá embaixo sobe com elas.
- **Uma bobina para o gancho, na última parte do Ospite.** Nos três braços apagados da máquina há bobinas ainda boas: passe
  por cima e uma se monta na arma de corda, onde se vê. Só assim a corda, enganchada, manda um choque após o outro; cada um o
  torna um pouco mais sólido, até que mais um braço consiga agarrá-lo. Uma para cada jogador.
- **Corda: sobe-se mais de três vezes mais rápido** (Shift, de 3 para 10 metros por segundo), onde houver uma corda.
- **O laboratório, depois do primeiro teste.** As ferramentas aparecem na mão. Com uma ferramenta na mão, o botão direito aperta
  o que está à frente, e os comandos da ferramenta ficam escritos na tela. A viga da corda brilha e a lanterna acende o
  botão certo. No lugar dos vidros há redes: param o corpo, não os portais. Os dois geradores do Hóspede são arrancados à
  mão, entrando pelo portal, ou quebrados por uma das suas esferas. Ao entrar na sala o alarme dispara e o Hóspede sai da
  brecha atacando. No escritório há o posto do engenheiro: console, telão, gravador de fita. Os sete pedestais diante do
  portal sumiram, também nos mundos salvos.
- **Um portal, um corpo ou um modelo atrás de um vidro é visto através do vidro**: antes era desenhado por cima.
- **Veículos e corpos não tremem mais.** Tudo o que é movido por outra máquina (os outros jogadores, dirigindo ou a pé,
  as criaturas, a carreta de Tobia na perseguição, os caixões e o gigante da balança) anda de modo uniforme entre uma
  mensagem do servidor e a seguinte. Com dois jogadores num só PC, a irregularidade do buggy do outro caiu de 35-44%
  para 2-3%.
- **Quem é arrastado fica deitado e se debate**, seja quem for: alguns nadavam no ar e outros eram arrastados de pé.
- **Cordas e arpões são de quem os dispara.** A corda que reboca a carreta de Tobia é vista por todos; a que prende o
  Devorador de estradas sai do buggy de quem atirou, e só ele vê a barra; a torreta aparece também nos buggies dos outros.
- **Depois do Devorador de estradas, e depois que Tobia é rebocado, todos voltam à igrejinha**, também quem está a pé:
  antes um amigo ficava no cânion.
- **História**: Tobia está feliz em se casar, e foi engolido pelo Devorador de estradas quando voltava: é o que dizem as
  falas dele antes da perseguição e diante do véu. Lisandra assinou o pacto para que não morressem os dois.
- **O Grande Prêmio está mais cruel**: os triciclos têm um gancho e por dois segundos são puxados por quem está à frente,
  também o jogador, atrasando-o (uma virada brusca ou o nitro arrebenta a corda); da borda os habitantes jogam bombas, com
  um círculo vermelho onde caem. O arpão em quem está à frente agora é um estilingue, e numa bomba a devolve a quem vem atrás.
  Um dos três abalroa, um engancha, um vaza óleo. Há um atalho entre as sucatas, e três taças: bronze, prata e ouro. A areia
  deixa mais lento, e quem passa do muro de pneus volta à pista e fica parado, de castigo; **N** põe de volta quem ficou preso. As rodas
  dos triciclos giram. Num jogo salvo o terreno da wasteland é refeito, mantendo bolsa e missões.
- **Para mods**: na máquina de um jogador `core.mob_pos` dá o lugar em que a criatura é desenhada, que se move a cada
  quadro; `core.player_body` dá o número pelo qual os outros conhecem o corpo de um jogador, para `core.body_spot`.

## 0.25.0-alpha.1 — 2026-12-26

- O protocolo ainda é 139, mas atualize o cliente e o servidor: os mundos desenham com funções que só o cliente desta
  versão tem. Os mundos são lidos como estão. Os dois mundos dos noivos têm lugares novos: num jogo salvo o terreno
  desses dois é refeito na primeira vez que ele é aberto, mantendo bolsa e missões (o arquivo antigo fica ao lado,
  `.old`).
- **A wasteland de Tobia tem o segundo ato.**
  - **A balança dos caminhões**, onde se conhece Tobia: um senhor elegante atrás de um estepe, que os saqueadores
    golpeiam para virar mais. Cada golpe faz duas ou três cópias, que atacam você e também os saqueadores; um saqueador
    tem um lança-chamas; e no fim todas sobem umas nas outras num gigante de mais de seis metros.
  - **A perseguição começa por um motivo**: você fala com ele, ele não quer saber, sobe no seu veículo e vai embora.
  - **O Devorador de Estradas**, um verme de caminhões com quase duzentos metros, enfrentado de buggy em três partes com
    Tobia como aliado, que não para de brincar com o próprio dom.
  - **O arpão fica numa torreta** no teto do buggy: mira-se com o mouse, dispara sempre e arrasta os inimigos.
  - **O Grande Prêmio dos Multiplicados**, uma missão secundária num velho autódromo. Saqueadores com correntes, chaves
    de cano e pés de cabra; as motos acorrentadas e o pedágio foram refeitos.
- **O cemitério de Lisandra está completo.** O Celebrante tem barra de vida e vira a igreja de cabeça para baixo com
  você dentro; Lisandra luta por conta própria ao seu lado; portais pelos quais se enxerga levam ao vilarejo e à
  catedral; a Morte entra e sai por uma porta sombria; as cartas podem ser entregues e com Lisandra, já calma, dá para
  falar de novo; a terra revirada tem uma lanterna em cima. Lá só voam o dono do servidor e os admins.
- **As conversas da história são de todos.** No multiplayer quem está perto de quem fala vê as mesmas falas e respostas,
  e o que sai dali, um objeto ou um passo da história, vai para todos eles. Também nas cenas dos add-ons (Pepe e Bruno,
  Vela).
- **Sinais sobre as cabeças**: `!` para quem tem uma missão nova, `?` onde uma continua, nos mundos dos noivos e nos
  vilarejos.
- **Idiomas**: cada fala dos dois mundos está em inglês e em português do Brasil.
- **Gráficos**: nuvens sete vezes mais leves, e uma versão leve para PCs fracos (Opções > Vídeo > Nuvens); os modelos
  mantêm a forma na sombra e ao entardecer; vidros quebrados e bancos são desenhados na ordem certa; aparecem os rostos
  que os mods põem nas criaturas.
- **Xadrez**: peças de metal, prata contra aço escuro, pelo menu da mesa, e uma lanterna ao lado da mesa da praça.
- **Para mods**: `core.hud.tr`, `core.view_free`, `core.view_roll`, `core.mob_hand`, `core.body_turn`,
  `core.stream_ahead`, `core.no_fall` ([docs/API.md](docs/API.md)).
- **Ainda não testados**: os dois mundos num celular, e com vários jogadores a despedida na balança, o Celebrante e o
  vilarejo.

## 0.24.0-alpha.5 — 2026-12-24

- O protocolo é 139 (a 0.24.0-alpha.4 tinha 138). Atualize o cliente e o servidor: os mundos novos desenham com funções
  que só o cliente desta versão tem. Os mundos são lidos como estão.
- **Dois mundos novos, os dos noivos amaldiçoados**, cada um com seu portão na praça:
  - **O cemitério de Lisandra.** Chega-se a uma cripta, e além da porta a câmera sobe para trás dos ombros: um jogo de
    ação em terceira pessoa, com a visão girada pelo mouse, mira travada no inimigo, esquivas, salto duplo, arrancada e
    sequências de golpes que mudam com a tecla mantida, no chão e no ar. Uma pá, uma espada, uma luva demoníaca e uma
    foice, cada uma com golpes próprios; almas perdidas para levar de volta à paz; Lisandra para enfrentar e não matar;
    uma vila parada às 11:07; e o Celebrante em sua catedral.
  - **A wasteland de Tobia.** Uma estrada sob uma tempestade de areia: saqueadores, um mecânico, os passageiros perdidos
    de uma caravana, um buggy com arpão e a perseguição a Tobia.
  - Doze inimigos próprios, com corpos, golpes e pontos fracos seus. Cada golpe pesado é mostrado antes de cair, e quem
    é vencido não volta. As missões ficam na tela; J abre a lista. O segundo ato da wasteland ainda não existe.
- **O Ogro Tarantolone e Borgo Campana**, na sandbox. Um ogro que dança e derruba as árvores em que toca: lute com ele,
  com os ataques desenhados no chão antes de chegarem, ou vença-o na dança (G), três rodadas em tela dividida com três
  músicas. Ali as teclas 1 e 2 ajustam o atraso do som. Borgo Campana é uma vila em ruínas que pode ter você como
  prefeito: obras para reconstruir, um problema ao amanhecer, confiança, impostos e toque de recolher. `/borgo` diz
  onde fica.
- **O jogo encontra as melhores configurações de vídeo para o PC.** Um teste de 10 a 20 segundos começa sozinho na
  primeira execução, e Opções > Vídeo > "Testar este PC" o refaz quando quiser, também durante uma partida. Testa até
  cinco níveis, mostra o melhor que mantém 60 FPS e pergunta antes de mudar o que você tinha escolhido.
- **Itens**: cada um tem seu ícone, e um bloco feito de caixas é segurado e cai com sua própria forma, não mais como um
  cubo.
- **Animações**: os braços não atravessam mais o corpo no trabalho, no sono e em uma dúzia de outros movimentos, e as
  pessoas seguram as ferramentas do lado certo.
- **Corrigidos**: um portão que podia ficar fechado para sempre enquanto seu mundo iniciava; corpos desenhados pretos ao
  lado de outro mundo; sons pedidos antes de chegarem os arquivos de um mundo, que ficavam mudos.
- **Android**: o APK voltou à página da release (a 0.24.0-alpha.4 não o tinha), com os botões que se mudam em
  Opções > Botões de toque. Os mundos novos ainda não foram testados em um telefone.

## 0.24.0-alpha.4 — 2026-12-21

- **Windows: Jogar volta a abrir os mundos.** O menu procurava `cnp_server` ao seu lado, mas o pacote Windows traz
  `cnp_server.exe`, então todo mundo parava em "não há cnp_server ao lado deste programa". O protocolo é o 138
  (a 0.24.0-alpha.3 tinha o 137).
- **Câmaras de teste: portais que cortam.** Os portais, os da arma e os fixos, são planos na parede: um corpo ou um
  cubo que os atravessa é cortado na face e o resto sai do outro lado, e através deles você se vê. Um cubo pode ser
  pego e segurado através de um portal, ou empurrado para dentro para sair do outro. O cubo, a arma, os braços e as
  portas foram refeitos.
- **Android: botões de toque do seu jeito.** O catálogo e a terceira pessoa têm um botão à direita. Opções > Botões
  de toque muda a ação, a forma, o tamanho e a opacidade de cada botão, e tem dois lugares livres para mais.

## 0.24.0-alpha.3 — 2026-12-20

- O protocolo continua o 137, mas atualizem cliente e servidor: os mundos desenham com funções que só o cliente
  desta versão tem. Os mundos são lidos como estão.
- **O launcher baixa sozinho os add-ons** quando abre, e os mais novos quando saem: a raposa, o lagarto, os
  personagens da história e as suas cenas, carregados em todos os mundos. Não os exemplos, que o botão da página Mods
  ainda traz. Cada um se desliga na página Mods, ou todos tirando a pasta deles em Caminhos.
- **O Ospite refeito**, com um esqueleto novo: tentáculos de cinco partes em vez de três, cada um dos catorze olhos
  num osso próprio, o corpo que respira e incha. Os olhos olham em volta e piscam; fechados, deixam uma órbita
  violeta. Todas as animações são novas: parado, flutua com uma onda descendo cada tentáculo; em movimento nada
  como uma lula, inclinado para a frente, e na perseguição (a última fase) os tentáculos vão atrás dele, a boca
  aberta e os olhos apertados; o laser carrega tremendo cada vez mais, com o olho grande inchando, e dá um coice
  ao disparar; a invocação o fecha numa bola de olhos fechados e depois o abre como uma flor; ele estremece quando
  é atingido, e a morte dura mais: ele se contorce, os olhos se apagam um a um, ele desaba. **Todos os olhos dele
  seguem quem olha para ele**, até os dos lados e de trás, que se esforçam para virar; o corpo se vira para você
  devagar, assim o olho grande, agora com a pupila em fenda, te segue antes dele. Cores novas: violeta escuro,
  iluminado de cima e sombrio embaixo, com veias, ventosas e uma linha em cada tentáculo que brilham, assim ele
  aparece no escuro do laboratório. **O orbe** que ele cospe é refeito em cubos: uma casca violeta rachada sobre um
  coração branco incandescente, dois anéis de lascas girando, um brilho e um rastro de luz e faíscas; ao atingir
  uma parede ou alguém ele **estoura num splash**: um clarão, uma onda, faíscas, uma névoa violeta e gotas que
  voam e caem. Lançamento e splash têm sons próprios. **A chegada dele** é uma cena: as luzes do laboratório piscam
  e morrem, a borda da brecha acende dando a volta, rachaduras de luz a atravessam e ela se rasga num redemoinho do
  vazio com um coração que pulsa (um shader novo do motor, `core.render.fx("breach", ...)`), enquanto raios saltam
  no anel e faíscas são sugadas para dentro; do centro um ponto incha girando, e no clarão o Ospite irrompe, se
  abre, abre os olhos um depois do outro e ruge, com uma onda de choque no chão e as luzes voltando; depois a brecha
  se fecha num ponto. Tem um som próprio, do estrondo que sobe à explosão.

- **O despertar** não abre mais uma página logo que você chega: o personagem diz uma frase, como ao entrar nos
  outros mundos, e ao lado de onde você acorda flutua um ponto de interrogação dourado de cubinhos; entrando nele
  se lê a página inteira, quantas vezes quiser.
- **A portinha do jardim** na praça não perde mais metade da sebe: o portão da pista, a cada início, tirava as
  árvores até oito blocos em volta e levava junto as folhas da sebe; agora só as que estão no próprio portão.
- **O jogo de plataforma**: uma criatura nova, a **cuspideira**, uma planta em três canos do 1-1 e do 1-2 que de vez
  em quando sobe e cospe duas sementes no jogador mais próximo (é um golpe; só o fogo a apaga; fica embaixo enquanto
  você está junto ao cano), com um som próprio. O broto, o casco de espinhos, o zumbidor e a fornalha do castelo
  foram refeitos em cubos, a partir de desenhos feitos com o Gemini, e agora são animados: um gingado, uma
  corridinha, asas batendo, um passo pesado; a cuspideira mastiga. `tools/creature_cubes.py` faz criaturas assim,
  que um mod move inteiras: sem ossos, ou em ossos próprios com um clipe em loop.
- **O jogo de plataforma**: quem caía no buraco em movimento pousava fora da faixa do nível e ficava nela a partida
  toda, andando torto depois de cada queda até cair da passarela em direção à câmera; agora é posto na faixa assim que
  sai do céu. Depois do mastro a caminhada até a porta do castelo não fica mais pendurada na borda da base: dá a volta
  nela e entra no nível seguinte.
- **Através de um portal vê-se quem está do outro lado**: jogadores, monstros, personagens e objetos a até 24
  blocos da boca distante, em outro mundo ou outro servidor, como no mesmo mundo longe. Antes um portal para outro
  mundo não mostrava ninguém, a menos que sua boca ficasse perto do spawn daquele mundo.
- **A entrada e a saída da pista** ficam num portal de verdade: zebras brancas e vermelhas, uma faixa quadriculada
  com dois faróis, uma área quadriculada na frente. A moldura quadriculada da saída, apagada pela pavimentação do
  paddock, enfim aparece.
- **O portal da cidade do arpg** é um rasgo no ar nas duas pontas: uma fenda de luz que se abre num oval com um
  túnel de estrelas atrás, uma onda de choque quando se abre, e se fecha de novo quando você volta.
- **Os sons do arpg**: golpes, flechas, os feitiços do feiticeiro, o grito e o salto do guerreiro, poções, ouro e
  coisas apanhadas ou que caem (uma única ou de um conjunto toca como um sino), um novo nível, uma missão entregue, o
  portal da cidade, as armadilhas. Vista de cima, os sons ouvem-se agora a partir da personagem e não da câmara
  distante: antes as vozes e os golpes das criaturas não se ouviam. Manter o botão premido para andar já não mexe os
  braços como quem escava.
- **Rostos que mudam**: o robô, o humano, a mulher, o homem toupeira e o homem rã piscam, olham de lado, dormem,
  mexem a boca quando escrevem no chat, sorriem com `:)` e mostram um golpe, uma longa queda, uma luta e a pouca
  saúde (o robô não olha de lado). A espécie de um add-on também pode (a raposa e o lagarto fazem isso).
- **Sons para cada corpo**: cada um tem os seus passos em terra, pedra e madeira, um grito quando é golpeado, um quando
  morre e um chamado, para uma linha no chat ou o novo `/call`. Agora você ouve os passos, os golpes e a morte dos
  jogadores por perto, não só os seus. A toupeira e o sapo da vila têm voz e passos próprios.
- **Criaturas e pessoas em cubos**: quarenta e cinco habitantes, inimigos e chefes refeitos em cubos pequenos, de todos
  os lados, e a partir deles também as estatuetas e os ídolos do arpg. O gigante Basoalth do assalto persegue você
  curvado para a frente, com as garras, com cotovelos e joelhos; o açougueiro segura o cutelo na mão.
- **Ferramentas**: as de madeira, cobre, ferro, ouro e diamante se movem como a ferramenta que são, não como picareta.
- **Terreno**: os biomas têm uns quinhentos blocos de largura em vez de duzentos, e há maciços: nos picos e, menos,
  na tundra e no deserto, o chão sobe com cristas e selas até o espaço que o mundo tem. A "Altura" do mundo novo na
  tela de título (`--world-top`) agora conta: em 256 as montanhas chegam a uns 200, em 64 ficam colinas de topo
  arredondado. A praça fica no meio da planície. Num mundo criado antes, o chão já explorado fica como estava, e o
  novo o encontra com um degrau.
- **Mundo**: as árvores ficam longe dos portais da praça, as dos mundos antigos são tiradas em volta deles, e um tronco
  mostra o corte por baixo. Um item ou um bloco largado de muito alto pousa no chão em vez de ficar enterrado
  debaixo dele. Voando ou posto muito alto num mundo alto, dá para descer de novo: ficava-se preso em y 96 sob as
  nuvens, ou no ar depois de um teletransporte, esperando um chão que nunca chegava.
- **O tempo pelos portais**: a chuva, a tempestade ou a neve do mundo atrás de um portal são vistas através dele,
  cada mundo com o seu céu: da pista se vê chover no sandbox, com o céu cinzento na abertura, e a chuva se ouve
  pelo portal.
- **Mods**: `core.mob_ride` leva um trabalhador em qualquer coisa de um mod (perdia os últimos dígitos de um id grande).
  `core.render.eye()` diz a um pass onde está o olho, para onde olha e se o jogador está no mundo desenhado ou olha
  para dentro dele por um portal; `core.render.time()` é um relógio para animá-lo. Um mundo visto por um portal agora
  recebe o que o seu servidor diz (`core:net_message`), sem ticks, e o seu código é carregado antes que alguém
  entre: o que ele desenha na abertura aparece mesmo num mundo nunca visitado.
  `core.play_sound("core:face_<expressão>", x, y, z)` faz o corpo mais próximo de um ponto mostrar um rosto.
  `core.render.slice` corta um modelo onde ele atravessa um rasgo no céu, e `rooms` no manifesto de um mod pode
  dizer a quais salas levar o mod de um jogador, não só `all`.
- **No meio de um portal**, um personagem, uma criatura ou um navio é cortado na abertura e o resto sai do outro
  lado, como já acontecia com os corpos feitos de caixas; para outro mundo é só cortado.
- **Luz**: um modelo grande, como um navio, com o centro dentro de um bloco não é mais desenhado preto.
- **Os add-ons da história** (num [repositório](https://github.com/giacomo986/CubesAndPortals-addons) à parte): o primeiro encontro
  com Pepe e Bruno, com respostas a escolher (em italiano), que chegam e vão embora por rasgos abertos no ar; personagens com rostos que mudam; uma tripulação que
  passeia pelo Morsalto e pela jangada, com Vela ao leme.

## 0.24.0-alpha.1 — 2026-12-13

- Joga só com servidores desta versão (protocolo 137): atualize ambos. Os mundos são lidos como estão.
- **Uma história** ([docs/STORY.pt.md](docs/STORY.pt.md)): você é o engenheiro cuja máquina incompleta partiu o mundo
  nos mundos temáticos para deixar de fora uma entidade que devora mundos, e levou sua memória. Na
  primeira vez no sandbox uma página te desperta; cada chave devolve uma lembrança em primeira
  pessoa, mostrada quando você a pega e de novo com `/journal`; cada mundo temático tem uma frase
  na primeira vez que você entra; os créditos do laboratório dizem que o chefe era só uma
  sentinela. Por enquanto as páginas são só em italiano.
- **Mods**: `core.mob_undying(id, on)` impede que uma criatura perca o último ponto, e
  `core.mob_blows(id)` conta cada golpe que ela levou de qualquer fonte, não só da mão de um jogador.
- **Veículos**: quem está encostado num deles não passa mais através, e quem pula num deles em
  movimento cai de novo em cima. `core.craft.blocks` faz um de blocos de verdade, sobre o qual se anda
  enquanto ele se move (protocolo 137; só cubos inteiros, e ainda não se constrói nele). O convés de um
  inclinado de lado fica onde é visto, também sob os pés. Quem está parado num veículo em movimento
  está parado para todos, só anda quando anda de verdade e não desliza mais no convés.
- **Luz**: o que está a céu aberto perto de algo construído no alto (um navio, as próprias mãos) não
  fica mais preto até o mundo ser carregado de novo. A sombra do que se move não treme mais, sobretudo
  no convés de um navio.
- **Personagens**: o humano, o homem-toupeira e o homem-sapo foram refeitos em cubinhos, e há uma
  **mulher** (rabo de cavalo, cabelo longo ou chanel). As manchas do sapo agora estão na pele; o seu
  primeiro estilo é um chapéu de pescador. As vinte peças de armadura foram refeitas em cubos e sob medida
  para quem as usa, cada material com o seu aspecto; o elmo esconde cabelo e chapéus. Os acessórios,
  o jetpack e as duas mochilas também são em cubos, apoiados no pescoço e nas costas de cada um; a chama do
  jetpack fica apagada quando não se voa. Em cubos também as dezoito peças que se vestem em `games/arpg`,
  de novo com a borda dourada nos únicos e verde nos conjuntos. Uma peça posta por um mod
  também se ajusta à espécie de um add-on, e sob as perneiras já não se vê a pele no joelho dobrado. As faces de duas peças já não ficam no mesmo plano, e não cintilam. Os add-ons podem acrescentar quantas espécies
  quiserem (251, protocolo 137), e a página do personagem também volta para trás.
- **Estatuetas**: no catálogo criativo (procure "statuette") há uma estatueta de cubos de cada inimigo e de cada habitante das
  vilas; um clique direito no chão faz aparecer ali essa criatura (`mods/statuettes`, também
  no Inferno). Em `games/arpg`, `/arpg idols` dá as mesmas para os seus inimigos e a gente da cidade, na bolsinha
  sob a bolsa. Os baús das zonas e o depósito da cidade foram refeitos em cubos.

## 0.23.0-alpha.1 — 2026-12-11

- **Uma progressão nova** ([docs/PROGRESSION.md](docs/PROGRESSION.pt.md), com todos os números):
  - **O cobre é um nível** entre pedra e ferro: ferramentas (nível 1, duração 190) e armadura (10
    pontos).
  - **O ouro** cava como o ferro (nível 2, era 0) e dura o dobro; encantado, recebe sempre o nível
    pago e o dobro da chance de um segundo encantamento.
  - **A obsidiana** se forma onde a água chega à lava parada, e se faz também com um balde de lava e
    um de água na mesa (duas, os baldes voltam); só uma ferramenta de diamante a recolhe; a receita
    de oito pedras e um carvão acabou. Água sobre lava que corre, e lava derramada ao lado da água,
    fazem pedra, com um chiado.
  - **Os monstros crescem** a cada 300 nós do spawn (vida até 1,8 vezes, golpes mais frequentes,
    mais experiência); fácil e difícil mudam também a vida deles. O corredor bate 4.
  - **Experiência**: cobre, ferro e ouro dão experiência ao cavar; a mesa de encantamento tem um
    botão **Consertar** que gasta níveis.
  - **O jetpack queima combustível**: baldes de lava (90 s) e galões (240 s), pegos sozinhos da
    bolsa, com uma barra e avisos; no criativo o voo continua livre.
  - **O petróleo** (`mods/oil`): poços raros em planícies e desertos, bombas com tubos de
    perfuração (também para lava e água), dutos, cisternas, refinarias que fazem combustível e
    betume, e o asfalto. Bomba, cisterna e refinaria ainda são cubos, com suas texturas. Um poço
    é uma jazida de alguns milhares de baldes logo acima do bedrock, que a bomba esvazia até a
    última célula, o petróleo antes da lava de uma caverna; um duto toma a forma do percurso,
    estendendo-se só para os dutos, bombas, cisternas e refinarias ao lado; a perfuração atravessa
    o piche sob a poça.
  - **Biocombustível**: a refinaria também aceita colheitas (trigo, melancias, abóboras) e, sem
    petróleo dentro, faz um galão verde de biocombustível com dezesseis trigos (64 trigos, 4
    galões). O jetpack, a fornalha e as máquinas o queimam como um galão de combustível.
  - **O kart do sandbox gasta combustível**: um tanque de 600 s, enchido pela mochila um galão
    (combustível ou biocombustível) por vez, 300 s cada, gasto só enquanto anda; seco, você desce.
  - **Galões vazios**, brancos, dois com quatro placas de ferro: a refinaria os enche (dois por balde
    de petróleo, um para o biocombustível) e quem queima um galão devolve o vazio.
  - **A refinaria despeja num tanque**: com um tanque ao lado o combustível ou biocombustível vai
    para ele como líquido, âmbar ou verde atrás do vidro, e um galão vazio clicado no tanque se
    enche; o petróleo ela tira de outro tanque ao lado.
  - **Ícones do petróleo**: bomba, refinaria, tanque, asfalto e piche aparecem na mochila como
    cubos vistos de cima (tools/make_oil_icons.py), não mais como sua face plana; o duto como um
    trecho com flanges.
  - **As cisternas** são vidro numa armação de aço e mostram o nível, em oitavos, na cor do líquido
    (a lava brilhando); cisternas que se tocam face a face são uma só, de qualquer forma, de até 512
    blocos, enchida de baixo uma camada por vez, nivelada em cada camada;
    guardam também leite; uma cisterna não é posta onde juntaria dois líquidos. Um bloco se apoia
    em bomba, cisterna ou refinaria como em qualquer bloco (antes a abria).
  - As partes transparentes dos modelos de blocos (vidro, a água de uma cisterna) são desenhadas
    depois de todas as partes sólidas e da célula mais longe para a mais perto, só pela frente: a
    água não treme mais ao mover a vista e uma cisterna cheia não aparece mais através de uma
    parcial em cima.
  - O mar é azul até o horizonte: o fundo visto através da água era sombreado só até 32 células da
    vista, então os chunks perto eram azuis e os longe claros como terra seca. Além daquele cubo um
    mapa da superfície da água, de 256 colunas, dá a profundidade, e além dos chunks carregados,
    onde o fundo ainda não está, o céu visto através do mar é desenhado como um fundo profundo.
  - As chamas das tochas tremulam: a chama e o seu núcleo se esticam, se estreitam e balançam,
    cada tocha num ponto seu do clipe (a tocha de cinábrio acesa também). Até 24 células: além
    disso as células com um clipe, de tocha ou de fogo, são desenhadas paradas e sessenta por
    chamada, como os modelos parados.
  - **Peças de máquinas** (`mods/parts`): chapas de ferro e de cobre, engrenagens de ferro, uma
    serpentina de cobre, uma válvula e um manômetro; bomba, tubo de perfuração, duto, cisterna,
    refinaria e jetpack são feitos delas.
  - **Os presentes dos mundos**: o primeiro nível de dificuldade 4 ou mais de cada mundo dá, além
    do baú, algo seu (trilhos energizados, baldes de lava, um elmo de diamante, poções, uma porta
    de bolso, uma mochila, galões de combustível).
  - **Economia**: cercos e escoltas não pagam mais rubis que o tesouro não tem; os trabalhadores
    pagam as ferramentas pelo que valem seus materiais e param de comprar com os baús cheios;
    tochas 32 por rubi; o artesão conserta por rubis; o tower defense dá tudo só na primeira
    partida a cada 20 minutos; as ilhas do céu pedem 9 ferro por 3 cristais.
  - **Objetivos**: 25, com ferramentas de cobre, armadura de ferro, obsidiana e combustível.
  - Ainda não jogado à mão: verificado por scripts e pelo carregamento de cada mundo.
- **Ícones e modelos na mão** para tudo o que se segura: as mesas de jogo (cartas, xadrez, cartas
  francesas, scala quaranta), cama, porta, flores e cogumelos, mudas, cana-de-açúcar, placas,
  trilhos e desvios, os fios, as portas lógicas e os chips dos circuitos e dos tubos, os minimapas,
  o fast food, o kart, o espelho, a estalactite e as peças do petróleo; texturas de verdade para
  bomba, cisterna, refinaria, asfalto, lâmpadas dos circuitos, porta de bolso, bancada, barraca,
  prateleira de troféus e os blocos do pântano. Antes eram cubos de uma cor ou o nome escrito.
- **Nomes sem repetição**: cinco mesas diferentes se chamavam todas "Mesa". Agora são a mesa de
  cartas, de trabalho, de encantamentos, de cartas francesas e de scala quaranta; nomes próprios
  também para a câmera fotográfica e a de segurança, as molduras, as lâmpadas, os blocos compactos
  ("Bloco de carvão"), as placas, os chips, a neve, os fragmentos, os altares e o resto dos 61
  itens que tinham o nome de outro. Um mod dá a um item um nome próprio com uma linha de
  `assets/lang` cuja chave é o id inteiro.
- **Uma tocha da mão esquerda**: com tochas na mão esquerda, um clique direito num bloco que
  nada mais pega (nenhum bloco na mão direita, nada para abrir ou usar) põe uma tocha ali, no
  chão, numa parede ou no teto.
- **Mods**: `core.worn_item(player, "offhand")` diz o que está na mão esquerda, e
  `core.worn_take(player, square, count)` tira de um quadrado vestido ou da mão esquerda, onde
  `core.take_item` nunca chega.
- **/oilwell** (admin): onde fica o poço de petróleo mais perto, calculado pela semente mesmo onde
  ninguém esteve ainda, com distância e direção; `/oilwell tp` leva você ao lado da poça.
- **Protocolo 136**: um mundo pode ter até 4096 modelos (eram 1024); com os modelos na mão o
  sandbox tem 1141, e um cliente 135 não entra num mundo com mais de 1024.

- **O texto dos mods cresce com a interface**: contadores, barras, painéis e dicas que os mundos
  desenham (os de tiro, o arcade, o de plataforma, a pista, o action RPG, as mesas de cartas e os
  outros) crescem com Opções > Vídeo > tamanho da interface, 1,5x num celular, onde eram
  pequenos. Para quem faz mods: `core.hud.zoom(x, y, k)`.
- **Título**: o menu deixa ao nome do jogo o seu espaço no alto; no celular o nome ficava
  escondido.
- **Pista de kart**: num kart estacionado se entra com o clique direito em qualquer ponto dele, não
  só na traseira (o quarto que fica na sua célula): a mira encontra um bloco cuja forma entra nas
  células em volta.
- **Android**: no xadrez e nas mesas de cartas um botão no lugar do menu faz o clique direito,
  então o menu deles abre também no celular (não dava).
- **Android**: no kart o joystick empurrado até a borda não liga mais o nitro: o nitro tem botão
  próprio, um raio à esquerda de descer. O botão de voar só aparece onde dá para voar; no kart
  ou num carrinho é a saída (F), desenhada como uma porta. No kart o botão de fogo é desenhado
  como o power-up que ele usa, e voltar ao último checkpoint (R) tem um botão.
- **Android**: os contadores dos mundos no canto superior direito ficam longe dos botões de chat,
  menu e bolsa.
- **Android**: pular, descer, fogo e voar ficam mais altos e deixam o canto inferior direito
  para os textos dos mundos (a linha de munição do jogo de tiro ficava embaixo deles).
- **Arena (yafps)**: uma motosserra, na bolsa desde o início: derruba de uma vez o demônio à sua
  frente (o Guardião ela só fere), e um demônio derrubado assim deixa balas, cartuchos e células
  onde cai. Três usos, um volta a cada 20 segundos (a barra sob a sua linha, SERRA na linha de
  munição).
- **Arena (yafps)**: pegar uma arma que já está na bolsa dá só a sua munição, não uma segunda
  cópia; as cópias juntadas antes são tiradas ao entrar.
- **Arena (yafps)**: as armas têm uma bolsa própria. Ao entrar, a bolsa que você carrega (a do
  sandbox) fica de lado, intacta, e as armas estão nas primeiras casas mesmo com ela cheia; ao
  sair, as armas ficam na arena e a sua bolsa está como você a deixou. Uma chave ganha lá sai com
  você. Para quem faz mods: `core.own_bag(mod)`.
- **Front e assalto**: o mesmo, as suas armas numa bolsa própria; o front dá as suas seis armas
  cada vez que se entra na batalha, não só a primeira vez desde que o servidor começou.
- **Arena (yafps)**: os gazers voam atrás de você: acham o caminho pelo ar, contornando paredes,
  subindo poços e passando por portas a qualquer altura, voam na sua própria altura e oscilam para
  cima e para baixo enquanto atiram, onde antes ficavam parados num canto sempre à mesma altura.
  Para quem faz mods: uma criatura registrada com `hover` faz isso sozinha.
- **Arena (yafps)**: chegue perto demais de um ghoul, um imp ou um gazer e ele golpeia você (a
  coronha do fuzil, uma garra, uma mordida) em vez de recuar para atirar. Para quem faz mods:
  `core.mob_close(name, damage, reach)`; um modelo com os dois clipes toca "attack" no golpe e
  "shoot" no tiro.
- **Arena (yafps)**: um demônio novo a partir da terceira onda, o harrower: alto e ossudo, com um
  lançador ao longo de cada antebraço cujos dardos perseguem você (corra de través, ou ponha uma
  parede no meio) e um soco que bate mais forte que todos. Para quem faz mods:
  `core.mob_homing(name, turn, speed)`.
- **Arena (yafps)**: o Guardião foi refeito com aço: pistões nas pernas, placas nos joelhos e nas
  canelas, e a cada passo um estrondo de metal e o zumbido de um servo. A cada quinze segundos
  mais ou menos (mais vezes quando está na metade da vida) ele para, o lançador de mísseis nas
  costas sobe por cima da cabeça com um alarme, e oito mísseis saem um depois do outro e
  perseguem você: corra, ponha um pilar no meio ou derrube-os a tiros. Para quem faz mods:
  `core.mob_pose(id, clip, seconds)`, e o evento `yafps_game:guardian_now` leva direto ao
  Guardião; na arena, `/boss` (admin) faz o mesmo à mão.
- **Arena (yafps)**: um demônio que atira não fica mais preso pulando contra um degrau: ver você do
  alto do pulo o fazia parar ali e cair de volta (o harrower na plataforma do portal do hub).
- A contagem de jogadores na linha de depuração conta jogadores, não também as criaturas e coisas
  à vista.
- **Cartas**: spider na mesa francesa, ao lado da paciência: 104 cartas em dez colunas, desce-se de
  qualquer naipe, uma sequência de um naipe se move junta e sai da mesa do rei ao ás (voa inteira para o seu lugar no alto); com um
  naipe, dois ou quatro. Arraste, clique e clique, ou clique duplo para mandar uma sequência para
  onde cabe melhor; a mesa joga sozinha quando ninguém se senta.
- **Portais**: um corpo empurrado por um golpe (o tiro de um demônio, uma caixa, um empurrão que
  se soma à sua velocidade) por um segundo não passa mais por uma abertura para outro mundo: na
  arena os tiros dos demônios jogavam o jogador de volta pela porta por onde tinha entrado.
- **Gama** em Opções > Vídeo, de 1.0 a 2.5: dobra a luz, clareia as sombras e deixa quase igual
  o que já está iluminado (o brilho, ao lado, é um mínimo que achata). 1.5 no celular, também
  num que já tem as suas opções.
- **A arena e o Inferno não são mais pretos** onde nenhuma lâmpada chega: cada um tem uma luz de
  fundo própria (fria na arena, vermelha no Inferno), e a arena tem mais painéis: baixos ao longo
  das paredes do hub, uma faixa em volta das colunas na altura dos olhos, ao longo das passarelas
  da fundição e em volta do reator. Para quem faz mods: `core.world_glow(r, g, b)`, a luz mínima
  de um mundo. Os painéis novos são construídos com uma arena nova; uma já feita mantém as suas
  paredes.
- **Android**: a tela fica acesa enquanto o jogo está aberto. O celular a escurecia depois de um
  minuto sem toques, e o toque que a acordava era do celular: "Jogar precisa de dois toques".
- **Cartas**: as cartas da paciência não voam mais de onde a partida anterior as deixou (cada
  partida tem os seus números de carta, como no spider).
- **Arena (yafps)**: um símbolo de infinito depois de PISTOL: nunca acaba, e o "B" embaixo é da
  metralhadora.
- **Os backrooms, as câmaras, o laboratório e a cidade do arpg** têm uma luz de fundo própria como
  a arena e o Inferno (core.world_glow): fraca onde nenhuma lâmpada chega, não preta.

## 0.22.0-alpha.1 — 2026-12-08

- **Android (novidade)**: o jogo roda em celulares Android, um APK arm64 para Android 8 em
  diante (`cubes-and-portals-0.22.0-alpha.1-android-arm64.apk` na página da versão; é assinado com
  uma chave de teste, então o celular pede para permitir a instalação desta fonte). Traz o próprio
  servidor de mundos: o modo single player funciona sem rede e dá para entrar em outros
  servidores. Controles de toque: um joystick à esquerda, arrastar à direita para olhar, tocar para
  usar, segurar para cavar; botões para pular, descer, voar, a bolsa, o menu, o chat e o tiro
  (segurado, e arrastado para mirar). O teclado na tela aparece para nomes de mundos e o chat. O
  primeiro mundo em que se entra mede os gráficos do celular e escolhe uma configuração; tudo pode
  ser mudado em Opções. O APK tem 55 MB; o primeiro início copia ~500 MB de dados do jogo.
  Detalhes e limites: docs/ANDROID.pt.md.
- **Texto e painéis nítidos em baixa resolução**: quando o mundo é desenhado numa resolução mais
  baixa, HUD, menus e texto agora são desenhados na da janela, não ampliados.
- **Corrigido**: a barra de progresso ao iniciar um mundo ia e voltava; agora só cresce.
- **Fornalha**: uma fundição deixada pela metade quando o servidor parou é concluída quando ele
  volta; o relógio da fornalha segue o tempo real.
- **Windows**: voltar à tela de título não pede mais a senha de novo; o launcher e a verificação de
  atualizações não fazem mais piscar um console ao baixar.
- **Flatpak**: o app id agora é `io.github.giacomo986.CubesAndPortals`. Um Flatpak instalado antes
  precisa ser reinstalado; os mundos dele ficam em `~/.var/app/io.github.giacomoperin.CubesAndPortals`
  e podem ser copiados.
- **Para quem faz mods**: `core.get_block` responde nil onde a coluna não está na memória, em vez de
  ar; `core.node_solid(nil)` é verdadeiro e `core.node_name(nil)` é vazio. Todas as mods incluídas
  foram revistas: o que não se conhece não é cavado, queimado, empurrado, alagado nem esquecido
  (placas, câmeras e chips numa coluna distante ficam).
- **Primeira vez**: as linhas de depuração (F3) começam escondidas para quem joga pela primeira vez.
- **Assalto**: sons próprios -- uma fortaleza tomada, os pilares e o escudo, as esferas de Basoalth,
  o seu crescimento, passos e rugido, o desabamento do salão, o caminho de casa, a loja e as tirolesas.
- **Sem carregamentos no jogo**: ao entrar num mundo o título fica ("Entrando ...") até o terreno
  em volta do spawn chegar e ser desenhado. `/tp`, `/go` e o envio para outra sala carregam primeiro
  o destino e partem depois de uma contagem (3, 2, 1, mais enquanto ainda está chegando, 12 s no
  máximo), e enquanto isso se joga. O ponto onde se volta depois de morrer está sempre carregado.
- **Céu**: longe do centro do mundo (alguns milhares de blocos) as nuvens não se quebram mais em
  quadrados.
- **No alto**: acima do teto do mundo (um `/tp` a y 100, voando) o terreno embaixo continua
  chegando e sendo desenhado; antes havia só céu.
- **Longe**: a um milhão de blocos do centro as bordas dos blocos voltam a ser retas e as sombras
  lisas; antes iam em zigue-zague e em degraus. Uma abertura perto do spawn para uma tão longe
  mostra a mesma imagem que para uma próxima. Caminhada, criaturas, karts, máquinas, caixas, uma
  abertura vista numa abertura e o que os mods colocam também são exatos lá: toda posição é um
  double, dos dois lados e na rede (protocolo 135: clientes e servidores mais velhos não se
  conectam).
  A cem milhões de blocos o mundo não some mais aos pedaços ao virar a câmera (atrás via-se o
  céu), as nuvens ficam suaves, o `/tp` aceita coordenadas tão longe exatas, e os blocos podem ser
  cavados e colocados até um bilhão de blocos (paravam em 16,7 milhões).
- **Spawn**: num mundo com colinas e sem praça o spawn ficava debaixo da terra, e quem morria
  voltava dentro de uma colina; agora fica na superfície acima.
- **Longe, o resto**: além de um milhão de blocos um bloco colocado por um mod com jogadores
  perto chegava a eles na célula errada, e o mesmo com `core.watch_cell`; agora está certo a
  qualquer distância. A cem milhões o lugar onde um jogador tinha parado, a cama dele,
  `core.player_place` de um mod, os itens no chão, as criaturas que um mod cria ou move, uma borda
  para se pendurar, uma esteira ou um trilho, um assento numa máquina em movimento, o fantasma de
  um projeto, o texto 3D, `core.view_cut` e os tornados erravam até 8 blocos: agora são exatos.

Sobe o MINOR: o servidor fala o protocolo 135, então clientes e servidores anteriores a esta versão
não conseguem se conectar.

## 0.21.0-alpha.9 — 2026-12-07

- **Mesas de cartas**: scala quaranta numa mesa própria, e uma mesa francesa com buraco, canastra,
  machiavelli, hold'em, blackjack, copas e paciência (klondike); bots ocupam os lugares vazios, as
  regras estão no menu de cada jogo. As cartas são arrastadas na mão e na mesa, a roda aproxima o
  feltro, o botão do meio segurado inclina sobre ele; cada jogador escolhe nas Opções da mesa como
  as cartas sobem e voam. Uma mesa de cada tipo fica na praça, e as duas podem ser fabricadas.
- **Pista**: a pista do Inferno corre nas duas salas: posições, minimapa, placar, power-ups e pódio
  batem dos dois lados, os bots também dirigem lá, e quem ainda está no Inferno no fim é trazido de
  volta para o pódio.
- **Motor do kart**: um dois tempos gravado em cinco rotações, misturadas com a velocidade, mais
  baixo; a partida está 11 dB mais suave.
- **Opções > Vídeo**: o contorno do bloco pode ser escondido (também F9).
- **Launcher**: a página Mods pega o repositório de add-ons com um clique.
- **Corrigido**: um pacote local podia levar chaves deixadas por um servidor rodado nas mods de um
  jogo.

O servidor fala o protocolo 134, como o da alpha.8.

## 0.21.0-alpha.8 — 2026-12-04

Do relato de um jogador no Discord:

- **Corrigido**: um carrinho que subia ou descia um bloco nos trilhos parava ali com a visão
  travada; o servidor o colocava de volta sem parar.
- **Os trilhos** fazem curva enquanto sobem: uma curva logo no pé ou no topo de uma rampa não
  descarrila mais o carrinho, e ferrovias em espiral funcionam. Coloque os trilhos como sempre, eles
  tomam a forma sozinhos. Uma curva já colocada a toma quando um trilho ao lado é colocado ou
  quebrado.
- **O fogo** fica na face em que foi aceso, tremula e queima mais devagar: uma tábua dura cerca de
  dois minutos.

O servidor fala o protocolo 134, como o da alpha.7; para as curvas, tanto o jogo quanto o servidor
precisam desta versão.

## 0.21.0-alpha.7 — 2026-12-04

De um comentário de um jogador no YouTube, e correções antes do vídeo:

- **Fogo**: o isqueiro (a pederneira e aço, um item só: ferro e pederneira, ou carvão; 64 usos)
  acende fogo na face de um bloco. O fogo queima madeira, folhas, lã e plantas, sobe nas árvores e
  queima casas, apaga com água ou quando não tem mais o que queimar, e incendeia jogadores, animais
  e zumbis. Ele se espalha no máximo doze passos de onde foi aceso, então uma floresta não queima
  inteira; `/rule fire_spread off` o mantém onde foi aceso. O **balde de lava** se enche e se
  derrama como o de água.
- **Espelhos** (um vidro e um lingote de ferro, fazem dois): pendurados numa parede mostram o quarto
  e você nele, em primeira pessoa também; espelhos lado a lado são um vidro só.
- **Tocha de cinábrio**: uma tocha vermelha de verdade, em pé, na parede e na mão. Uma tocha sobre
  pó de cinábrio não pisca mais.
- **Chat**: ao digitar `/` aparecem os comandos que combinam, com o que fazem; `/help PALAVRA` acha
  um.
- **Opções**: a música tem um volume próprio, ao lado do volume do jogo.
- **Pista**: uma corrida termina um minuto depois do primeiro a chegar; os bots que chegaram seguem
  devagar em vez de parar atravessados; quem dá voltas sozinho depois de uma corrida não ganha
  pódio; perto da linha, Espaço volta a pular durante a corrida.
- **Corrigido**: enterrado na areia nem sempre dava para cavar e sair, e a vista tremia; letras com
  acento no chat; o andaime não quebrava; o carrinho parava nos trilhos que sobem mais de quatro
  blocos; neve e chuva subiam com você ao pular; o servidor travava enquanto gerava terreno novo
  para um jogador.
- **Removido**: Ctrl e um clique não movem mais a ponta de um portal.

O servidor fala o protocolo 134; clientes da alpha.6 ainda entram, sem a ajuda dos comandos.

## 0.21.0-alpha.6 — 2026-12-02

Os pacotes da 0.21.0-alpha.5 nunca foram publicados: a build para macOS falhava. Esta alfa traz tudo
dela, e mais:

- **Corrigido**: o pacote para macOS volta a ser construído (um aviso nos cabeçalhos do Luau o parava).

- **Ferramentas**: `tools/film.sh`, um mundo para gravar vídeo: hora e tempo parados, sem fome, `/mark`
  e `/shot` guardam os lugares da câmera entre as salas; [docs/VIDEO.it.md](docs/VIDEO.it.md) o roteiro
  de um vídeo do jogo. `/look` e `/lookat` apontam a vista com exatidão, `tools/film.sh --server`
  mantém o servidor ligado entre um cliente e outro, e `--played` do cliente faz uma corrida por script
  parecer jogada, para gravá-la.

## 0.21.0-alpha.5 — 2026-12-02

- **As estantes de troféus** são fabricadas (três tábuas debaixo de um lingote de ouro) e postas
  onde você quiser; um clique direito escolhe qual dos seus troféus cada uma mostra. A sala não
  põe mais sozinha duas filas de pedestais inquebráveis: os que já estavam lá agora são estantes,
  quebradas como madeira.
- **A sua sala** começa como uma plataforma de madeira de 16 por 16, aberta e suspensa no vazio,
  com a porta de saída em cima, para você construir e aumentar; não é mais um mundo inteiro como o
  sandbox. Uma sala criada antes continua como era.
- **Pista**: a volta não começa mais passando pela linha de largada. Na linha, o Espaço abre um
  menu: voltas sozinho (posto na linha, uma contagem de três), uma corrida de três voltas contra
  cinco bots pilotos, ou uma corrida com os jogadores esperando naquela linha quando todos
  estiverem prontos. Todos num grid aleatório, posição e volta na tela e a ordem de chegada no fim.
  Os bots dirigem karts com a física dos jogadores, loops, paredes e o portal incluídos, cada um
  com suas cores, pegam as caixas e usam o que tiram (e são atingidos pelos seus), mantêm cada um
  sua faixa, e correm também na pista do Inferno, pelas duas salas; uma corrida entre jogadores
  também passa pelo Inferno. O Espaço na linha não é mais um pulo.
- **Pista**: dois karts que se tocam se empurram com metade da batida cada um, bots incluídos, e
  num loop, numa parede ou curva inclinada só ao longo da estrada; um bot tirado da trajetória
  tenta voltar pouco depois. Loops e paredes têm um verso com espessura: os karts que dão a volta
  não aparecem mais através deles. Passando na linha de largada sem volta em curso aparece para
  apertar Espaço; afastar-se muito da pista é voltar aos boxes: fora da corrida, ou a volta
  sozinho para.
- **Pista**: dois power-ups novos -- o casco azul com asas voa sobre a pista até quem lidera e
  explode nele e em quem está perto, e a bala transforma o kart numa bala que voa sozinha pela pista
  por alguns segundos, atravessando tudo. O raio cai do céu e deixa eletricidade estática nos karts que deixou lentos.
  Uma corrida termina quando você a termina -- CHEGADA, posição e tempo na tela, o cronômetro
  parado, depois a classificação da corrida -- os bots ainda correndo atrás de você; os bots
  largam para a frente (recuavam do grid) e fazem um loop mesmo devagar.
- **Pista**: uma sexta pista cronometrada, a pista do portal: duas faixas com um braço que sai do
  lado sul (uma colina, um grampo, um salto na volta) e um portal na faixa da esquerda que o pula.
- **Pista**: um pódio ao lado da linha de largada de cada pista. Terminada a corrida os três
  primeiros sobem nele, cada um com o seu kart estacionado na frente, o vencedor erguendo uma taça
  de ouro sobre a cabeça e os outros acenando, e a câmera o mostra por alguns segundos.
  Cada um como é, a sua espécie nas suas cores, o seu kart com as peças da garagem.
- **Pista**: numa corrida, um minimapa à direita da tela: o circuito e onde estão todos -- você em
  branco, os bots em laranja, os outros jogadores em azul.
- **Pista**: o pódio fica onde a câmera na estrada o vê, ao ar livre: um construído atrás de uma
  encosta ou debaixo de um loop muda de lugar, e ao lado de uma largada numa trincheira (a do
  Inferno) escava-se um nicho na rocha para ele. O do anel não perde mais os degraus quando o
  servidor reinicia. Sair do kart durante a cerimônia devolve a sua visão.
- **Pista**: "numa linha de largada aperte Espaço" aparece por alguns segundos depois de entrar no
  kart e depois só perto de uma linha, não mais no paddock inteiro. Entra-se no kart, e usa-se o
  balcão do fast food, mesmo com comida na mão: o clique era tomado por comer.
- **Pista**: um kart que passa pelo portal não volta mais às vezes a partir parado do outro lado.
- **Pista**: a pista dos loops enfim pode ser completada: seu ponto de controle no loop alto à
  esquerda ficava onde nenhum kart o cruza de cabeça para baixo.
- **Pista**: no Inferno o kart fantasma tem seu piloto, e depois de ganha a chave corre no ritmo do
  recorde. A volta do engenheiro para a chave é de 24 s (era 32).
- **Pista**: as barras de fome e de experiência também estão lá, como no Inferno por onde a pista
  passa, e dirigir um kart não gasta comida. Um fast food no paddock, com drive-thru: a pé
  o balcão dá hambúrgueres, sanduíches, batatas fritas e refrigerantes; de kart, pede-se no painel
  do cardápio e retira-se na janela.
- **Pista**: o motor do kart liga com seu próprio som quando você entra, e fica mais agudo ao
  acelerar em vez de mais alto; os pneus cantam quando o kart derrapa.
- **Corrigido**: a primeira travessia para outro mundo travava por cerca de um terço de segundo.
- **Corrigido**: um kart saindo de um portal tropeçava: as rodas recomeçavam paradas e o freavam.
- **Corrigido**: numa máquina lenta um kart que cruzava a toda velocidade era recusado na moldura
  do Inferno.
- **Corrigido**: um kart preso contra uma parede entre criaturas era puxado de volta a cada golpe.
- **Câmaras**: a câmara de teste 18, com o funil e o painel inclinado. No funil você se move com as
  teclas de andar e volta ao centro quando para; Ctrl o solta. A câmara 18 pode aparecer num sítio
  da sobrevivência.
- **Ermos**: o ajudante tem um nome antigo e se cura rápido o bastante para se ver; o salto do
  guerreiro é um pulo de verdade com seus movimentos, e o golpe cai onde ele aterrissa; o que as
  criaturas deixam cai onde pode ser apanhado; as paredes entre a câmera e você ficam ralas.
- **Ilhas do céu**: as hastes da Manta são guardadas por rajadas; o planador da tempestade tem sua
  asa; os planadores fazem curvas largas e se inclinam nelas.
- **A base** tem sons: armas, portões, itens, ondas, as vozes dos demônios. **Backrooms**: as
  piscinas têm seu som de água.
- **Sandbox**: metade das árvores no terreno gerado de agora em diante.
- **Mais rápido**: as plantas são desenhadas muitas de uma vez (um bosque perto da praça de 50 a
  cerca de 600 fps), e as vistas pelas aberturas da praça custam menos (de 169 a 230 fps no pior
  canto).
- **Corrigido**: a vida máxima de um mundo (os ermos) não segue mais você para outros mundos.
- **Passaporte**: o correio para um servidor amigo espera até esse servidor dizer que o recebeu.
- **Add-ons**: têm um repositório próprio (CubesAndPortals-addons), trazem suas imagens e peças de
  kart, e as skins dos jogadores aparecem em todo mundo e através de uma boca. O launcher tem uma
  página Caminhos para mais pastas de mods, pode ligar uma pasta em vez de copiá-la, e de duas
  cópias de um mod carrega uma e diz qual.
- **Teclas**: todo texto que cita uma tecla mostra a definida em Opções > Controles.
- **Staff**: `/lab` e `/vlab` são comandos de admin; todos os comandos estão em
  [docs/COMMANDS.pt.md](docs/COMMANDS.pt.md).
- **Mods**: `core.view_cut`, `core.sound_loop_gain`, `core.sound_loop_pitch` (protocolo 132), o `"kart"`
  de `core.craft.make`, `core.craft.place` e `core.ecs.wear`, `{key:NOME}` em qualquer texto,
  `track_game:kart_part`, as imagens de um mod ao lado do seu `init.luau`
  ([docs/API.md](docs/API.md), [docs/MODDING.pt.md](docs/MODDING.pt.md)).
- **Modding**: o que um mod guardou com `core.storage_set` já pode ser lido enquanto ele carrega, e uma
  chave escrita nesse momento é salva (antes o arquivo só era lido depois dos mods).
- **Ferramentas**: `tools/typecheck.sh` verifica de novo: desde uma atualização do Luau não
  verificava nada e dizia "0 type errors"; agora para se o próprio verificador falha, e os 27
  erros que achou estão corrigidos.
- **Ferramentas**: `tools/track.sh --lap NOME[:VOLTAS[:bots]]` faz sozinho as voltas de uma pista,
  ou uma corrida contra os bots.

## 0.21.0-alpha.4 — 2026-11-28

- **Backrooms**: o subúrbio sem fim, um quarto nível sobre as piscinas: ruas e casas todas iguais,
  vazias, iluminadas por candeeiros; chega-se por escadas, buracos e portais, também nas backrooms
  profundas (precisa de um mundo das backrooms novo: agora têm altura 96). Na festa, palhaços que
  vêm ao seu encontro só quando não olha para eles, e balões a sério. Um Smiler apaga as luzes da
  sala onde está.
- **Backrooms**: a escada de uma piscina fica na água, sem um buraco de ar pela borda.
- **Corrigido**: o peixe cozido pode ser comido. Um cogumelo castanho, um favo e uma cana-de-açúcar
  são uma pequena dentada cada.
- **Corrigido**: blocos mudados por um mundo podiam não ser desenhados até se afastar e voltar
  (o gel num chão, a ilha de um portal escondido).
- **Corrigido**: os blocos que um mundo coloca enquanto joga (uma ponte de luz, o lugar de um portal
  escondido) podiam não chegar ao ecrã enquanto o servidor os tinha: ficava de pé no nada, ou preso
  numa ponte.
- **Inferno**: o guardião do coração tem uma barra de vida no ecrã, e de vez em quando lança uma bola
  de fogo que cai perto de si e manda um muro de fogo pelo chão: salte por cima.
- **Pista**: o kart fantasma está virado para o lado certo, tem piloto e inclina-se como o kart real.
- **Tower defense**: as torres têm ícones e seguram-se na mão em miniatura; `/go defense` leva ao
  campo.
- **Câmaras de teste**: as gotas de gel caem mais devagar.
- **Staff**: `/go [ROOM]` lista as salas ou leva você ao spawn de uma, `/tp X Y Z|X Z|NAME`
  move você na sala em que está; cada mundo tem um comando admin de atalhos de teste (`/chamber`,
  `/labphase`, `/track`, `/arpg`...), listados em [docs/COMMANDS.pt.md](docs/COMMANDS.pt.md).
- **Corrigido**: blocos que um mod coloca de novo (o túnel da fuga do assalto depois de uma nova
  tentativa) podiam ficar desenhados quebrados num cliente enquanto o servidor os tinha inteiros:
  uma mudança de bloco ultrapassava o chunk em que estava.
- **Corrigido**: sair de um mundo enquanto o fantasma amaldiçoado te segurava te deixava, ao
  voltar, andando por ele sem conseguir se soltar.

## 0.21.0-alpha.3 — 2026-11-24

- **Tower defense**: um mundo novo atrás de um portão na praça, sozinho ou junto. Monstros dos
  outros mundos saem de uma fenda e andam até um cristal; cinco torres construídas numa bancada com
  o que você minerou (flechas, braseiro, gelo, raio, portal), melhoráveis até o nível 3,
  barricadas que os monstros contornam, e um chefe a cada quinta onda.
  As torres se viram para os alvos e o que atiram se vê: flechas, fogo, gelo, raios, portais.
  Cada uma mira no monstro mais perto, mais longe, mais adiantado, mais atrasado, mais forte ou
  mais fraco, como se escolhe no seu painel. Cada onda segurada dá
  materiais para guardar; `/defense` mostra os recordes.
- **O mundo das nuvens**: um mundo novo atrás de um portão na praça: ilhas sem fim sobre um mar
  de nuvens, pontes, cristais do céu, **homens-coruja** em aldeias (andam, planam entre ilhas,
  trocam e indicam o caminho) e **correntes ascendentes** que vagam devagar e te levam de volta
  para cima depois de uma queda. No fim da estrada do céu a **Arraia das Nuvens**, um chefe para um
  ou vários, com a vida na tela: suas rajadas se veem voando, para-raios a derrubam, homens-coruja
  vêm ajudar, luta-se com ela na ilha central, depois as pontes caem e ela é finalizada planando.
  Dá a **asa-delta da tempestade**, que os ventos da tempestade continuam levantando, e funciona
  em todo mundo.
- **Motor**: `core.cloud_sea(base, top)`, as nuvens do céu desenhadas uma segunda vez mais abaixo,
  para um mundo de ilhas.
- **Backrooms**: dois níveis novos, por distrito no lugar dos antigos: o hotel (carpete
  vermelho, corredores de portas fechadas) e a festa (paredes rosa, confete, balões, bolos). E as
  **backrooms profundas**, um mundo à parte atrás de uma porta rosa perto da entrada: mais níveis
  novos, e portais que a cada dez minutos levam a outro lugar.
- **Troféus**: vinte, pelos mundos aonde você vai, as sete chaves e cinco portais escondidos pela
  terra. As taças ficam numa estante no seu quarto; `/page trophies` lista todos, com uma dica e
  para que lado do spawn fica cada portal escondido.
- **Cinco portais escondidos** no sandbox, onde o terreno da semente tem lugar: um velho poço com
  uma corda, um arco no ponto mais alto que só abre no inverno, uma moldura no fundo de um lago profundo, uma porta numa
  encosta e um círculo de pedras que só abre à noite. Cada um leva a uma ilha no céu ou a uma
  caverna de cristais, com um diamante e cinco rubis para quem chegar primeiro.
- Passar pelo portal do jogo de plataformas ou do jogo de tiros de arcada conta como ir àquele
  mundo.
- **Fantasmas próprios**: a melhor volta de cada jogador numa pista fica guardada também como
  fantasma. `/ghost mine` corre contra a sua, `/ghost NOME` contra a de um amigo, `/ghost record`
  contra o recorde da pista, `/ghost off` contra nenhum; `/laps` lista a melhor volta de todos na
  pista, não só as cinco do quadro.
- **Várias pistas de peças num mundo**: cada linha de largada posta é uma pista própria, com um
  dono; só o dono tira as linhas dela, e um jogador pode ter oito. Antes, uma linha de largada nova
  tirava a pista anterior, fosse de quem fosse.
- **Minimapa**: mapa, bússola e um lingote de ouro; em qualquer lugar da bolsa, mantém no canto
  superior direito um pequeno mapa da terra em volta, como está construída, com portais e vilas.
  Duas melhorias: o minimapa buscador (quatro lápis-lazúlis) marca portais escondidos a até 128
  blocos, o minimapa profundo (um diamante e dois rubis) mostra diamante, rubi e ouro no subsolo.
- Para quem escreve mods: `core.map_cell(x, z)` na máquina do jogador, o topo de uma coluna e a
  sua cor.
- **Portais de atalho na pista**: `/pieces` dá uma ferramenta de portal; dois cliques numa estrada
  põem um par de portais de través, e um kart que entra no primeiro sai do segundo.
- Para admins: `/trophies sites`, `/trophies go ID [place] [NOME]`, `/trophies home [NOME]`.
- Para admins: o histórico dos blocos mudados (`/inspect`, `/rollback`) só é guardado com
  `--block-history`; sem ela, nada é anotado.
- Para admins: `--map-tiles PASTA` desenha um arquivo de mundo visto de cima, em tiles PNG e um
  `index.html` que mostra as coordenadas do bloco sob o ponteiro. Com o servidor desligado, ou numa
  cópia feita com `/backup`.

## 0.21.0-alpha.2 — 2026-11-22

Joga com a 0.21.0-alpha.1 (protocolo 131) e mantém os mundos dela.

- **Tamanho da interface** em Opções > Vídeo: auto, pequena, normal ou grande. A barra, a
  mochila, a vida, o chat, os avisos e todos os painéis crescem ou diminuem; auto escolhe pelo
  tamanho real da tela.
- **Os painéis cabem na tela**: um alto demais (o do robô) é desenhado menor em vez de sair dela.
- **ESC fecha** os painéis do robô, da oficina, do portal e do território; o da mesa de
  encantamento não quebra mais com ele.
- **Os primeiros objetivos dão para fazer**: Madeira conta o tronco de qualquer árvore, qualquer
  tronco dá tábuas, e as tábuas de cada madeira viram tábuas comuns, então a picareta de madeira,
  o barco e a cama saem da primeira árvore. As dicas dizem as receitas certas, e **J** abre a
  lista de todos os objetivos.
- Para quem escreve mods: `core.hud.scale()`, o fator do tamanho da interface.

## 0.21.0-alpha.1 — 2026-11-22

**Não joga com a 0.20.0-alpha.1** (protocolo 131): a cor da luz através de um bloco, as
palavras que o Tab completa no chat, as abas de um baú e as roupas de uma criatura são novas na
rede.

- **O vitral colore a luz das lâmpadas que passa por ele**: uma tocha ou uma lâmpada atrás de um
  vidro vermelho ilumina o chão de vermelho. A luz do dia continua passando branca.
- **Escrevendo há um cursor**: o chat, os campos dos painéis dos mods, os da tela inicial e a busca
  do baú se movem com Esquerda, Direita, Home, End e Delete. No chat, o **Tab completa** um comando
  depois de uma `/`, ou o nome de um jogador; Tab de novo passa pelos outros que servem.
- **As palavras das placas somem aos poucos com a distância** em vez de sumir de repente.
- **A primeira hora**: os objetivos agora servem de guia -- um tronco, uma picareta de madeira,
  atravessar um portão e voltar, uma chave, uma cama, depois o resto -- e o próximo aparece
  pequeno à esquerda com a sua dica (`/goals hide`, `/goals show`).
- **As tarefas aparecem no mapa**: o caminho de uma entrega até a outra aldeia, o lugar de uma
  exploração e o caminho de volta ao prefeito.
- **Ossos e carne servem para algo**: dois ossos fazem seis farinhas de osso, que fazem uma
  plantação subir um estágio na hora; o fazendeiro compra farinha de osso, o pescador compra carne
  para isca.
- **Circuitos**: fios, fios isolados e cabos vão também em paredes e tetos, e dobram esquinas; as
  **portas de barramento** (AND, OR, XOR, NOT) trabalham nos dezesseis canais de um cabo; a
  **bancada de chips** guarda um circuito montado, com os seus pinos de entrada e saída, como um
  chip que o faz funcionar onde for colocado.
- **Duas novas câmaras de testes**: a 16, uma **ponte de luz** estendida através dos portais sobre
  um poço; a 17, **géis** derramados através dos portais -- o azul te lança por cima de um muro, o
  laranja te faz correr por cima de um vão. As câmaras de um sítio da sobrevivência agora são uma
  fileira só dele, escolhida pela sua dificuldade e em parte espelhada, que fica depois de
  reiniciar.
- **As cartas como itens**: quem ganha uma mão numa mesa de cartas fica com uma das suas cartas.
  Cada uma das quarenta tem a sua figura, pode ser segurada e posta no chão, e o museu da aldeia
  quer todas para os seus pedestais (o sete de ouros paga mais). Um lugar atrás de uma parede não é
  mais oferecido, e o leque de cartas fica acima dos punhos.
- **Os sons em loop são ouvidos através de portais e janelas**, dando a volta, como os outros
  sons; um mod que quebra leva os seus loops com ele. **Novos loops**: a lava que ronca, o motor de
  um kart dirigido (mais alto quanto mais rápido), o queimador do balão e uma música calma conforme
  a terra (planície, deserto, frio, mar; `--no-mod music` para ficar sem).
- **De onde vem um golpe**: ao ser ferido, a borda da tela fica vermelha por um instante, mais do
  lado de onde veio o golpe ou a flecha, e em volta toda, mais fraca, numa queda ou queimadura.
- **O fantasma amaldiçoado** (`mods/ghost`): uma nova criatura do escuro, à noite e nas cavernas,
  rara. De longe só um tremeluzir; se te alcança, se apossa de você, te leva ao precipício mais
  próximo ou a outros monstros e joga no chão as coisas da sua bolsa, até cinco golpes, seus ou de outros
  monstros, o quebrarem. Flutua, estica as garras, agarra e morre num esqueleto só seu.
- **Karts**: uma caixa de itens dá a quem lidera o que defende a vantagem e ao último o que o faz
  alcançar, e o HUD mostra a sua posição. Um **fantasma** dirige ao seu lado a volta recorde da
  pista (na pista do Inferno, a do engenheiro). Os karts **se batem** e se afastam.
- Para quem escreve mods: `core.node_glass(id, opacity, tint)` deixa passar a luz na cor do bloco;
  `core.player_launch(..., add)` soma à velocidade em vez de defini-la, e move também um kart;
  `core:hurt {player, damage}` diz que o golpe de uma criatura ou uma flecha atingiu
  um jogador; `core.render.model(..., alpha, tint, clip, time)` desenha um modelo transparente, tingido e posado
  por um clip dele; `maps:route`
  aceita `~R;` antes dos pontos para um fim alcançado dentro de R.
- **O prop hunt foi removido** do gongo da arena, que agora só inicia a luta.
- **Os karts são monopostos**, e os power-ups valem só na pista onde são usados: o raio, a
  tinta, o alvo de um casco teleguiado e o toque de uma estrela alcançam só quem corre naquela
  pista.
- **Arpg**: figuras pintadas no inventário em cinco raridades; um cinto de três poções ao lado dos
  globos; os mercadores recompram as últimas doze coisas vendidas; oito materiais de criaturas,
  objetos e baús; catorze missões em quatro cadeias, com uma marca sobre quem as dá; o Açougueiro e
  o Guardião refeitos; armas, escudos e peças de armadura novas para cada espécie; os baús e o
  depósito da cidade agora são modelos; a saída da cripta é um corredor selado com uma sala só
  dela, e as suas escadas têm meios degraus.
  Um **ajudante** para os guerreiros, contratado com o guardião do portão: segue você, luta com a
  arma que recebe, veste oito peças de equipamento, bebe as suas poções de vida e o guardião o
  levanta quando cai. **Armadilhas** escondidas na maioria das áreas depois da primeira (fogo,
  choque, espinhos, gelo, gás, ou uma horda). A criatura sob o ponteiro tem um **contorno**, a que
  você está enfrentando em dourado; a contagem de uma missão de abate aparece a cada morte e as
  suas criaturas voltam se sobrarem poucas; o covil do Açougueiro se fecha com uma parede de luz
  vermelha enquanto ele vive; quem cai nos andares de baixo da cripta volta ao topo da escada.
- **O catálogo criativo tem abas** por tipo de item, e uma caixa de busca.
- **Correções**: um meteorito não cai mais no chão de uma caverna ao lado de um jogador; uma
  tarefa se pega no quadro da aldeia; um caminho que termina numa ponte tem a sua placa; as
  formigas do jardim andam lado a lado e nenhum inseto sai pela portinha; a pedreira de um robô
  ajudante desce em espiral além das 24 camadas (até 96) do lado da base livre de construções dos
  jogadores; o F8 não mostra mais o fundo dos lagos; uma fornalha antiga arruma o que estava nas
  fileiras erradas; as portas abrem com o fio isolado aceso e com uma porta lógica acesa voltada
  para elas; um mundo sem arquivo não faz mais crescer sem fim o seu arquivo temporário.
- Para quem escreve mods: `core.is_liquid(id)`; `core.keep_loaded` mantém no máximo 256 colunas
  para todos os mods de um servidor juntos; `core.mob_wear(id, slot, model, tint)` veste uma
  criatura; `core.container_tabs` dá abas a um contêiner; `core.item_kind(name)`;
  `core.outline(id, r, g, b, px, a)` desenha um contorno em volta de uma criatura e
  `core.cursor_creature()` diz qual está sob o ponteiro.
- **Bibliotecas atualizadas**: raylib 6.2, Luau 0.748, Flecs 4.2.0, Jolt 5.7.0, SQLite 3.54.1.

## 0.20.0-alpha.1 — 2026-11-20

**Não joga com a 0.19.0-alpha.1** (protocolo 127): numa sala de um servidor com várias, depois da
primeira, só se entra com um tíquete assinado para aquela sala, que um cliente mais antigo não
pede.

- **Acabaram os clarões verdes no céu do front**: a ponta distante de uma janela (o mapa da galeria
  sobre o campo) não é desenhada, e a sua abertura não se repete mais -- no céu,
  a cada mudança nos portais do mundo -- nem a da própria janela, no piso da galeria, sem parar.
- **Nas salas só se entra pelos seus portais**: entrando direto, uma sala depois da primeira do
  servidor só pode ser olhada; um tíquete para uma sala não deixa mais entrar em outra do mesmo
  servidor. `cnp_join_probe --room NOME` entra direto numa sala, para testes.
- **Logo depois de entrar**, as criaturas, os trilhos e as coisas na mão perto de você são lidos
  antes do resto dos modelos do mundo, e um trilho ou outro bloco com modelo ainda não lido é
  desenhado como as suas caixas em vez de não aparecer.
- **Uma sala que começa com o servidor rodando** não para mais as outras: elas ficavam paradas até
  três segundos enquanto uma sala do inferno carregava, agora no máximo cerca de um quarto de
  segundo.
- **Os portões de um mundo de sobrevivência** liberam os portais de que ninguém está perto, para que
  ali também os portais entre salas construídos à mão tenham bocas para pegar emprestadas.
- **O golpe do prop hunt sempre acha quem se esconde**: não achava ninguém quando o corpo de quem
  se escondia tinha um id já usado (alguém que entrou depois que outro saiu). Para quem escreve
  mods: o `target` de `core:hit` é o id que todas as outras chamadas recebem, como
  `core.spawn_mob` o dá, e não mais um número que `core.body_player` não sabia ler.
- **Quem se esconde no prop hunt é atingido onde está o seu bloco**: acabaram os golpes que acertam o
  ar vazio acima dele ou erram a sua borda de baixo, e quem está disfarçado de laje, escada ou cerca
  é desenhado com essa forma, não como um cubo inteiro.
- **As pilhas de itens no chão são salvas com o mundo**: depois de reiniciar elas estão onde
  estavam, inclusive as gastas, encantadas e coloridas, com o resto dos seus cinco minutos pela
  frente.
- **Um kart estacionado mantém a pintura e as peças do seu último piloto** para todos, também depois
  de reiniciar, e ocupa o seu tamanho real, não o de um bloco só.
- **Xadrez**: um adversário que sai no meio (fecha o jogo, se afasta, passa por um portal) é esperado
  por 60 segundos; depois a partida é de quem ficou, e o tabuleiro fica livre para outra.
- **Os sons em loop giram sem buracos**: chuva, motores e ambientes não param mais por um frame a
  cada volta (mais de um quinto de segundo numa máquina lenta).
- **Um jogador que o código de um mundo manda para outra sala** (`core.room_send`) não faz mais o
  cliente travar ao chegar.
- Para quem escreve mods: `core.cell_look(x, y, z, tint, pieces)`, no cliente, veste o modelo com
  que o bloco de uma célula é desenhado, como `core.ui_model` faz com uma prévia.
- **A documentação também está em português**: `docs/`, os guias dos mundos, `contrib/` e este
  changelog, ao lado do inglês e do italiano; `docs/API.md`, gerado, está em inglês.
- **Para testes**: o cliente cronometrado sabe dar clique esquerdo (`--click-at x,y,z[,s]`,
  `--left-at t[,s]`) e gravar o que toca (`--record-audio FILE.wav`, numa saída que ninguém ouve
  com `tools/null_sink.sh`); `tools/audio_check.py` diz quando houve som e com que volume.
  `--left-at t,s,x,y` põe o ponteiro ali durante o clique (frações da tela: de cima, como no arpg,
  o clique vai aonde ele está), e `--left-at` pode ser dado mais de uma vez; uma caminhada guiada
  pelo código do mundo (`core.walk`, o botão segurado do arpg) agora anda também numa corrida
  cronometrada.
- **O front e o assalto dividem armas, granadas, bots e máquinas**: um só arquivo que os dois
  carregam (`battle.luau`, o do front_game; o do assalto é um link para ele), então uma correção
  num é uma correção no outro. Duas correções que só o assalto tinha chegam ao front: um tanque
  preso na borda de uma cratera é erguido para fora depois de um momento, e os soldados numa
  máquina se movem com ela no mesmo tick em vez de um tick atrasados. Um arquivo de um mod agora
  pode ser um link para o de outro mod: ele é empacotado, e enviado aos jogadores, com o nome que
  tem no mod.
- **A oficina**: `/workshop` leva um jogador para uma sala plana só dele, onde os pedaços de níveis
  (zonas) são feitos sem coordenadas: uma varinha escolhe o volume por dois cantos, desenhado na
  tela, e um painel dá um nome a ele, diz para que serve, salva, monta um nível com ele para testar
  (e volta) e o propõe. Lá os blocos colocados não se gastam e os blocos cavados não dão nada; a
  bolsa é a mesma em todas as salas, então não há catálogo. Um servidor precisa do modelo
  `[room workshop-*]` no seu arquivo de salas; os mundos da tela de título e `tools/track.sh` o
  escrevem. O menu de qualquer moldura de portal também tem "minha oficina".
- **O dono pode entrar na sala ou na oficina de um jogador** pelo nome: o servidor lia o nome do
  jogador depois de perguntar se ele podia entrar, então `--owner` era recusado como um estranho.
- `--no-plaza`: uma sala sem praça e sem mais nada da sobrevivência (as oficinas usam isso).
- **Câmaras de testes feitas nas oficinas**: a oficina tem os blocos das câmaras, colocados com um
  pincel a partir de uma paleta (sem bolsa: `/workshop blocks`), e um novo, o fundo de um poço. Um
  nível de câmaras montado com zonas funciona por regra -- cada botão, botão de apertar, alvo e
  torreta controla a porta mais perto dele, as saídas de cubos soltam cubos, as plataformas lançam
  no alvo mais perto, um pedestal dá a arma. As quinze câmaras continuam; o nível de um local de
  sobrevivência é feito com as zonas aprovadas quando há alguma, e a última sala tem um botão para
  mais câmaras, mais difíceis a cada uma vencida.
- Para mods: `zones:watch` / `zones:block` dizem a um mundo onde os seus próprios blocos foram
  colocados.
- **O arpg feito nas oficinas**: a oficina também tem os blocos do arpg, e as terras de um local de
  sobrevivência são montadas com as zonas de arpg aprovadas quando há alguma -- bandos onde estão
  os marcadores `mob`, o senhor no `exit`, baús em `loot`, coisas para quebrar em `trigger`.
  `/zone try` agora monta um nível com o piso na altura do jogador.
- **Os backrooms feitos nas oficinas**: os seus blocos na oficina, e o nível de um local de
  sobrevivência novo montado com as zonas de backrooms aprovadas -- entra-se pelo `start`, o rádio
  leva ao `exit`.
- **O parkour feito nas oficinas**: os seus blocos na oficina, e o percurso de um local de
  sobrevivência novo montado com as zonas de parkour aprovadas -- as suas plataformas são os
  lugares para onde uma queda leva de volta, o `exit` é o topo.
- **O Inferno feito nas oficinas**: os seus blocos na oficina, e a fortaleza de um local de
  sobrevivência novo montada com as zonas de inferno aprovadas -- os braseiros para acender, o
  portão, o guardião no `exit`.
- **O front e o assalto feitos nas oficinas**: o campo do front entre as bases é montado de novo a
  cada rodada com as zonas de front aprovadas (os seus marcadores `key` são os pontos), e os vales
  do assalto antes das suas três primeiras fortalezas com as zonas de assalto aprovadas. Para mods:
  `zones:scatter` coloca zonas lado a lado sobre um campo aplainado.
- **Zonas propostas**: `/zone propose` pede aos admins, que são avisados, e `/page zones` lista o
  que espera, com mostrar, aprovar e recusar; `/zone show` monta uma zona sozinha para olhar.
- Para mods: `core.room_send` inicia uma sala do arquivo de salas que está parada (ou uma que o seu
  modelo cria) em vez de responder 0; `zones:do` executa uma linha de `/zone` como se um jogador a
  tivesse dito.
- **O handler de um mod que emite um evento próprio** e depois muda um campo de texto do evento que
  está tratando não derruba mais o servidor nem devolve texto de memória já liberada (isso parava o
  servidor do front num build de debug).
- **`cnp_netshape` no Windows**: o relay que deixa uma conexão lenta e com perdas compila e roda lá
  também; o build do Windows parava nele.
- **Para desenvolvedores**: uns trinta avisos do compilador a mais no código do próprio motor, um
  build de debug que confere cada índice de contêiner, e um servidor que libera a memória dos seus
  mods quando para -- cada jogo deixava dezenas de megabytes para o LeakSanitizer. Como compilar com
  AddressSanitizer: [docs/BUILDING.pt.md](docs/BUILDING.pt.md#warnings-e-sanitizers).

## 0.19.0-alpha.1 — 2026-11-19

**Não joga com servidores 0.18** (protocolo 126): o código de um mundo pode estar em `api = 2`, que
um cliente 0.18 não sabe executar. Os mundos são lidos como estão.

**API de mods 2.** Uma chamada que responde sim ou não (`core.loaded`, `core.node_solid`,
`core.has_perm` e outras 139) dá `true` ou `false` a um mod que diz `api = 2`; um que diz
`api = 1`, ou nada, continua recebendo 1 ou 0. Todos os mods do jogo estão na 2. Como passar um:
[docs/MODDING.pt.md](docs/MODDING.pt.md#api-ou-seja-para-qual-motor-o-mod-foi-escrito).

- **Um mod desligado por um erro é avisado no chat** aos admins daquele mundo (a permissão `logs`),
  com o erro, em vez de só no log do servidor.
- **Os backrooms**: entrar num nível não levava a lugar nenhum -- o handler do nível parava numa
  variável usada acima de onde é declarada. Agora leva, e do nível 5 em diante as luzes voltam a se
  apagar como deviam.
- **O Inferno tem de novo os seus robôs ajudantes**: desde que vieram as plantas (0.10) o mod dos
  ajudantes precisava delas, e o mundo do inferno não as tinha, então deixava os ajudantes de fora
  sem dizer nada.
- **Barcos, carrinhos, comércio e encomendas** não param mais num jogador que saiu no mesmo
  instante: o que teria caído aos pés dele não cai, em vez de o handler inteiro falhar.
- **Os pontos de captura do front**: as bandeiras e o mastro eram colocados uma vez, no começo,
  mesmo em terreno ainda não carregado, e nunca mais -- `core.loaded` responde 0 ou 1, e 0 é
  verdadeiro em Luau. Agora eles esperam o terreno.
- **O front e o assalto** ignoram uma mensagem de mira de um cliente que não seja de seis números;
  bastava uma para parar o jogo para todos.
- **O ensopado de cogumelos** leva os dois cogumelos marrons e o vermelho que sempre listou; estava
  sendo feito com um só cogumelo marrom.
- **Para quem faz mods**: `docs/api.d.luau` carrega de novo num editor (uma descrição tinha escapado
  do seu comentário) e agora declara `core.ecs`, `craft`, `net`, `render`, `hud`, `register_abm` e
  `register_lbm`, o `MapgenStage` inteiro e os payloads dos eventos com tipos. Todo mod do jogo
  passa limpo na checagem de tipos -- todos em `--!strict` agora, os jogos grandes também -- e
  `tools/typecheck.sh` confere os seus do mesmo jeito:
  [docs/MODDING.pt.md](docs/MODDING.pt.md#verificar-os-tipos-toolstypechecksh).
- **Para quem faz mods**: `require("@self/x")`, o "dentro de mim" do Luau -- de um `init.luau` ao
  lado, de `a.luau` em `a/`. Escreva assim num `init.luau` em vez de `./x`, que ainda carrega mas
  que um editor agora lê como a pasta de cima.
- **Dois testes novos**: `mods_smoke` inicia o sandbox e cada jogo e falha num mod que não carregou
  ou foi desligado; `api_types` falha quando uma parte de `core` escrita à mão não tem tipo. Um
  terceiro, `mods_play`, manda para cada mundo um jogador sem janela que conversa, quebra blocos e
  anda; um quarto, `mod_notice`, confere que um mod desligado é avisado ao dono e a mais ninguém.
- **Para quem faz mods**: `.luaurc` e `.vscode/settings.json` configuram para o repositório um
  editor com o Luau Language Server -- strict, e `core` com tipos de `docs/api.d.luau`.
- **Cada push é conferido** (`.github/workflows/check.yml`): o build com avisos como erros, os
  testes que não precisam de tela, os tipos de cada mod e as traduções.
- **Salas de demonstração no laboratório de portais**, ideias do Portal Explorer do optozorax feitas
  com pares simples: uma sala que leva a ela mesma (`/lab room`), três e cinco salas em volta de uma
  esquina (`loop3`, `loop5`), uma cabine maior por dentro (`booth`).
- **Uma porta vista através de um portal mostra o que há depois dela**, não o céu atrás da sala: as
  aberturas desenhadas a cada quadro agora são as que cobrem mais tela, contando as vistas através
  de outra, em vez das mais próximas à vista direta (`/lab loop3x`).

## 0.18.0-alpha.1 — 2026-11-18

**Não joga com servidores 0.17** (protocolo 125). Os mundos são lidos como estão; um mundo do jogo
de plataforma já salvo fica com os blocos antigos até ser iniciado de novo com `--fresh`.

- **Tubos de itens** (mod `pipes`): redes que separam, guardam e buscam, configuradas com chips
  (extrator, receptor, transbordo, terminador, anunciador, estoque...). Um tubo de pedidos abre um
  painel com uma busca para pedir à rede qualquer coisa que ela tenha ou saiba fazer, e uma bancada
  de trabalho e uma fornalha automáticas fabricam e fundem em cadeia. Três demonstrações funcionando
  a leste do spawn; o guia é [docs/PIPES.pt.md](docs/PIPES.pt.md).
- **As placas** têm o texto escrito nas suas tábuas no mundo, em pé ou penduradas, em qualquer uma
  de oito direções.
- **A sua sala**: `/myroom` escolhe quem pode entrar (uma lista negra ou uma lista branca) e se os
  outros podem espiar pela moldura; `/myroom leave` leva você de volta ao spawn.
- **O jogo de plataforma**: um nível de castelo com lava e um chefe, um mastro para escorregar até
  o castelo, tijolos que quebram, o power-up de fogo com uma aura, um power-up para cada jogador.
- **O shooter de fliperama**: um hangar e uma decolagem, oito power-ups, uma fortaleza voadora, um
  segundo nível de dez ondas e um porta-aviões no fim; vários pilotos podem jogar juntos.
- **Armas em primeira pessoa** para todas as espécies, e **o homem-raposa**, uma nova espécie
  adicional.
- **Português**: os tubos e `/myroom` traduzidos também.

## 0.17.0-alpha.1 — 2026-11-14

**Não joga com servidores 0.16** (protocolo 124). Os mundos são lidos como estão; uma bolsa salva
antes ganha uma mão esquerda vazia.

- **Tochas** têm um modelo de verdade na mão e vão no chão, nas paredes e no teto. Uma tocha, ou
  qualquer bloco que dá luz, segurada em qualquer uma das mãos ilumina em volta como faria colocada
  -- dobrando esquinas, não atravessando paredes -- e todo mundo vê.
- **A mão esquerda**: uma segunda coisa para segurar, trocada com H, na figura da bolsa e ao lado da
  hotbar, vista por todos.
- **Opções > Controles**: toda tecla menos ESC pode ser mudada, para outra tecla ou para os botões
  do meio e laterais do mouse. Mods podem acrescentar teclas próprias ali (`core.register_key`).
- **Português**: o jogo e um README em português do Brasil.
- **Dois jogos novos** atrás de portões na praça: um jogo de plataforma visto de lado, com
  power-ups, canos e uma sala bônus, e um shooter de fliperama pilotado visto de cima.
- **Salas**: portais entre salas de um servidor construídos pelo menu de uma moldura, salas
  iniciadas e paradas a partir de um arquivo, uma sala só sua para cada jogador, dificuldade e
  regras em cada sala.
- **Molduras de portal** têm uma cor, podem mudar a escala ou ser uma janela, e pertencem a quem as
  construiu.
- **Zonas**: pedaços de um nível salvos do mundo, e níveis montados com eles.
- **O homem-lagarto**, uma espécie adicional, e espécies adicionais guardadas pelo nome em todo
  servidor.
- A medalha balança presa no seu alfinete; o jetpack voa no tamanho do corpo; dirigindo em primeira
  pessoa só os braços de quem dirige são desenhados.

## 0.16.0-alpha.1 — 2026-11-10

**Não joga com servidores 0.15** (protocolo 123). Os mundos são lidos como estão; lâmpadas em
colunas salvas antes desta versão brilham na sua cor quando são acesas de novo.

- **Cidades e rodovias**: os mundos novos têm cidades ligadas por rodovias, povoados em volta delas
  e vilas espalhadas pela natureza, com uma placa de direção onde dois caminhos se cruzam. Cada
  mundo escolhe a sua profundidade e a sua altura.
- **Luz colorida**: cada lâmpada ilumina na sua cor.
- **Circuitos** (mod `circuits`): fio de liga que leva energia sem enfraquecer, fio isolado em
  dezesseis cores, cabos de dezesseis sinais, elevadores, dezesseis portas lógicas e lâmpadas
  coloridas, tudo funcionando com cinábrio.
- **O corredor** (`mobs:runner`): um monstro noturno raro que dispara, escala paredes e pula em
  você de 7 blocos de distância. Os zumbis também escalam, até 6 blocos, e os que escalam se agarram
  numa borda quando caem e sobem.
- Monstros mortos se desfazem em vermelho. O arco mira na mira em primeira pessoa.
- **Humano, toupeira e sapo refeitos**, com chapéus, medalha e os outros acessórios feitos sob
  medida para cada corpo; um cubo com dois portais substitui a estrela no boné, na cartola e na
  medalha.
- **A resolução** funciona em todo modo de exibição, tela cheia incluída, sem redimensionar a
  janela: o jogo é escalado para preenchê-la.
- As criaturas do jardim falam muito menos. Uma fornalha termina as fundições que venceram enquanto
  você estava fora. Uma janela flutuante mantém o seu tamanho.
- Para admins: `/mute` também impede comerciar, entrar numa partida, acrescentar donos a um
  território e a caixa de cartas. De duas cópias de uma bolsa fica a que mais se moveu, a outra vai
  para `/oldbags`.

## 0.15.0-alpha.2 — 2026-11-08

- **Opções de vídeo** (Opções, depois Vídeo): janela, sem bordas ou tela cheia, resolução, VSync,
  limite de FPS, distância de visão, campo de visão, sombras, luz, detalhe dos portais, brilho para
  o escuro, e um céu de tempestade simples: sem as nuvens em redemoinho do mundo final, para as
  máquinas que não dão conta delas.
- **Uma joaninha para montar**: sele uma no jardim e ela te carrega como um pônei, com o seu
  próprio andar e a sua corrida. Montada para fora pela portinha ela cresce até o seu tamanho,
  domada: espera selada onde você desce e continua lá depois de reiniciar.
- O kart do final: F sai dele.
- **Todo item tem a sua figura e algo para segurar**: as armas do front, do assalto e da arena têm
  ícones em vez do nome no espaço; armaduras, tinturas, o fragmento e o resto são segurados como
  eles mesmos em vez de um cubo.
- Para admins: `/story` mostra ou define as chaves e o final de um jogador; `/time` agora funciona
  em todo mundo, não só no sandbox.

## 0.15.0-alpha.1 — 2026-11-08

**Não joga com servidores 0.14** (protocolo 120). Os mundos são lidos como estão, mas um mundo do
front já salvo mantém as paredes antigas em volta das portas novas: apague `front.world` para que
sejam construídas de novo.

- **O front**: o lança-foguetes tem uma mira de vidro e, mantido sobre um veículo inimigo por 1,2 s,
  trava (LOCKING, LOCKED) e o seu foguete persegue o veículo. As portas para as bases ficam
  embutidas na parede, 2 por 3, e se vê através delas direito. Sob o piso de vidro da galeria fica o
  campo inteiro em miniatura, em 1:32, com a batalha em cima; ninguém no campo consegue vê-lo. Cada
  base tem uma pista de pouso.
- **Portais que mudam a escala**: uma abertura do tamanho de uma porta para uma minúscula encolhe
  quem passa, criaturas e caixas que rolam também; e **aberturas que se movem**, carregadas ou
  giradas livremente para qualquer lado, atravessadas de acordo com o modo como se movem. Para mods:
  `core.portal_scale`, `core.body_scale`, `core.body_size`, `core.portal_move`, e
  `core.portal_window` para uma vista de mão única que nada atravessa.
- **Um jardim visto enorme**, por uma portinha perto do spawn: formigas em fila, joaninhas e
  borboletas no seu tamanho real, com as suas vozes.
- **O kart**: uma variante dragão para cada um dos cinco espaços da garagem, uma garagem que vale
  em todas as salas e montada também no Inferno, caixas de item no Inferno e, depois do final, o
  kart anda em qualquer lugar do sandbox. Uma câmera que sai suave dos loops.
- **Andaimes** de postes e tábuas: montados e desmontados por robôs, escalados pelos jogadores.
- **Uma quarta espécie**, o cavaleiro, nos dados mas desligada por enquanto.
- **Sombras em corpos e modelos**, e nuvens que ficam paradas quando você está pequeno.
- **Coisas menores**: as poções duram depois de sair e de reiniciar; no arpg os botões segurados
  repetem a habilidade, e a cripta tem os seus sons; power-ups e a tocha têm sons; trilhos
  colocados por um mod tomam a sua forma; uma peça de pista recolhida devolve o terreno; eclipses
  desenhados em toda máquina; o baralho ilustrado está completo; `/mute` não se engana com
  maiúsculas, pontuação e aspas; traduções alinhadas.

## 0.14.0-alpha.1 — 2026-11-05

- **Abelhas**: ninhos selvagens entre as flores dos prados e colmeias de tábuas se enchem de mel (um
  frasco pega uma garrafa, comida) e de favos, ajudam os campos em volta a crescer e picam quem os
  rouba sem fumaça. Abelhas criadas: um fumigador as acalma (uma baforada de fumaça que todos veem),
  uma rede pega a rainha de um ninho selvagem, e um apiário a recebe com quadros para encher mais
  rápido, um forro de lã para o inverno e um infusor que faz mel luminoso, de brasa ou de cristal
  com o que há em volta; uma prensa o transforma em cera, lâmpadas de mel, cera de brasa para a
  fornalha, ametista e de vez em quando um diamante.
- **O céu**: chuvas de meteoros à noite, que de vez em quando deixam um meteorito numa cratera; a
  aurora sobre o frio no inverno; um eclipse raro que solta de dia as criaturas da noite (`/sky`).
- **Voar**: uma asa-delta (segurada, ela abre quando você sai de uma altura; você fica pendurado de
  bruços na barra) e um balão de ar quente (pule para subir com o queimador roncando, agache para
  descer, até acima das nuvens). Montar num pônei enquanto voa com o jetpack não faz mais o pônei
  voar.
- **Câmeras e telas**: uma câmera posta no chão, numa parede ou no teto aparece ao vivo em qualquer
  tela ligada a ela; clique direito na tela para pegar os controles e girar a câmera com W A S D, a
  cabeça dela girando para todos. Uma câmera que vê alguém energiza o cinábrio ao lado.
- **Uma câmera que tira fotos**: segure o botão direito para olhar pelo visor, clique esquerdo para
  fotografar; a foto é um instantâneo que todos veem como foi tirado, guardado num álbum (`/album`)
  e pendurado em molduras.
- **O museu da vila**: o curador fica com o primeiro de cada peixe, minério, gema e achado, e com
  fotos de lugares raros, e paga em rubis; o quadro da vila guarda um jornal do que os jogadores
  fizeram ali.
- **Um passaporte** com carimbos dos servidores amigos, e cartas e encomendas mandadas entre eles.
- **Depois do final**: quem derrotou l'Ospite encontra as ferramentas dos mundos no sandbox -- uma
  arma de corda, uma arma de portais e um kart -- numa versão menor.
- Uma casa maior por dentro (portas de bolso para salões próprios), um esconde-esconde de objetos
  em volta do gongo da arena, pistões desenhados como pistões e alcançando de duas a cinco células,
  pó de cinábrio desenhado ligado do jeito que conduz, chuva que se ouve.
- A comida também se come com um clique direito no ar.
- Para mods: `require` (um mod em vários arquivos), `core.sound_loop`, `core.body_block`,
  `core.body_glide`, `core.body_balloon`, `core.body_rope`, `core.render.camera`/`screen`/
  `camera_read`/`photo`, `core.render.fx` "streak", "aurora" e "smoke", `core.sky_eclipse`,
  `core.fed_send` com `core:arrived` e `core:fed_message`.
- **Protocolo 116**: não joga com servidores nem clientes 0.13.

## 0.13.0-alpha.1 — 2026-11-04

- Montar um pônei agora é cavalgar, não andar fantasiado de pônei: ele vai para onde você olha e A
  e D o viram, leva um momento para arrancar e para parar, anda de ré devagar, sobe um bloco no
  passo sem diminuir e pula dois, não sobe escadas nem voa. Ele fica virado para onde vai e vira no
  seu próprio ritmo em vez de girar com o mouse, para você e para todos que olham; num mundo jogado
  sozinho você o vê também da sela. Para mods: `core.body_mount`.
- F1 esconde as mãos, a hotbar, a mira e o que os mods desenham por cima da tela.
- Voar alto sobre as nuvens não deixa mais você congelado no ar, sem conseguir se mexer.
- Uma porta fechada em cima de você enquanto está no vão não te prende mais: você sai andando.
- Os tijolos das torres em ruínas são uma parede de tijolos, não um tijolo desenhado no preto.
- As poças dos pântanos são fechadas por todos os lados, e nenhuma árvore cresce de dentro de uma.
- **Protocolo 115**: não joga com servidores nem clientes 0.12.

## 0.12.0-alpha.1 — 2026-11-03

- O quanto o sandbox é difícil: pacífico, fácil, normal ou difícil. Escolhido quando um mundo é
  criado ("Monstros" na página de mundo novo), na página Editar de um mundo salvo, ou durante o jogo
  (`/difficulty`, `/peaceful`, ou o novo botão **Mundo** do menu de pausa); mantido depois de
  reiniciar. Pacífico não deixa sair nenhum monstro e manda embora os que estão por perto, e o que
  só os monstros deixam continua sendo encontrado: o gerador de uma masmorra, agora quieto, deixa de
  vez em quando o que as suas criaturas deixariam (ossos, carne, pólvora, flechas); o altar das
  profundezas dá o seu coração e fragmentos sem acordar o guardião; as vilas não têm cercos. Fácil
  corta pela metade o golpe de uma criatura, quantas saem e a fome; difícil aumenta cada um pela
  metade. Servidores: `--difficulty`, `--peaceful`.
- As regras do mundo (`/rule`, a página Mundo): manter a bolsa ao morrer num mundo de
  sobrevivência, o sol se movendo, o tempo mudando sozinho, a fome. A página Mundo também define o
  tempo, a hora e a estação para um admin.
- Objetivos: 21 coisas para fazer no sandbox, da primeira madeira e uma noite na cama até uma vila,
  uma relíquia, o coração do guardião e a chave de cada mundo, avisados com um sino quando são
  alcançados e listados com dicas em `/page goals`.
- Tempestades: o raio ilumina a terra, à noite também, com um clarão e uma tremulação; debaixo de
  uma tempestade as criaturas do escuro saem e não queimam.
- Agachado, você não cai mais de uma borda: para nela e desliza ao longo dela.
- Criaturas: atingidas e miradas no modelo inteiro (um guardião na cabeça); jogadores e criaturas
  empurram uns aos outros para o lado; uma que te persegue no sol procura primeiro a sombra, se
  houver.
- O mapa mostra a terra como está construída -- árvores, casas, estradas, água -- onde já foi vista,
  e pinta de novo o que está perto quando muda; relíquias e vilas são marcadas nele, como já eram os
  portais.
- Placas de pressão (ligadas debaixo de um jogador ou de uma criatura) e armadilhas de espinhos (de
  pé enquanto têm energia, um golpe duas vezes por segundo) para os circuitos de cinábrio; as portas
  também abrem com uma placa.
- Pôneis, na grama de dia: clique direito em um com uma sela (três couros e um lingote de ferro)
  para montá-lo -- mais rápido, a meio galope com o sprint, um pulo mais alto -- e Ctrl (ou um
  clique direito no chão) para descer. Você senta montado, pés nos estribos e mãos nas rédeas,
  subindo com o passo dele; as pernas dele andam e galopam embaixo de você, vistas também em
  primeira pessoa.
- Sela, turfa e ensopado de cogumelos têm modelos próprios na mão e figuras na bolsa.
- Duas terras raras nas planícies: pântanos de lama, poças, juncos e salgueiros sobre turfa (um
  combustível), e bosques de cogumelos gigantes sobre micélio com cogumelos luminosos sob os chapéus
  (uma luz); dois cogumelos marrons e um vermelho fazem um ensopado.
- Barracas de feira: abasteça uma, defina o preço e o lote, e outros jogadores compram dela enquanto
  você está fora; o dinheiro espera no caixa.
- A tradução italiana cobre também as mensagens dos mods (vilas, tempo, pedras de caminho, plantas,
  as provas dos mundos), e a inglesa os mundos escritos em italiano.
- Para mods: `core.difficulty`, `core.set_difficulty`, `core.peaceful`, `core.set_peaceful`,
  `core.rule`, `core.set_rule`, `core.day_cycle`, `core.set_day_cycle`, `core.mob_leave`,
  `core.sky_flash`; `core.overcast` num servidor escurece o dia que as criaturas leem.
- **Protocolo 114**: não joga com servidores nem clientes 113.
- O cubo de armazenamento das câmaras de testes agora é uma caixa de verdade: cai, desliza, tomba
  nas bordas, rola e quica, e fica do jeito que caiu; jogado ou empurrado, ele vira enquanto vai, e
  através de um portal continua virando. Os cubos batem uns nos outros e se empilham; você fica em
  pé neles, e um jogado em você te empurra para trás. Câmara de testes 14, os degraus: duas paredes
  altas demais para subir, um cubo levado ao pé de cada uma é o caminho para cima. Câmara de testes
  15, três cubos: uma parede meio nó mais alta, alcançada só de dois cubos empilhados, e esses dois
  só de um terceiro. Para mods: `core.mob_tumble(id)`, um worker transformado em caixa rígida
  (Jolt), desenhado virado como está em todo cliente.
- Cair num portal de piso e sair por um de parede não leva mais você um nó longe demais: você sai
  dentro da abertura da parede, onde a imagem mostrava, até onde um corpo cabe.
- Um bloco que um mod coloca e gira na hora, onde o mundo ainda não está carregado, mantém o giro:
  as portas das câmaras de testes às vezes ficavam de lado, e peças de pista podiam sair sem giro.
- O vidro é desenhado de novo onde estava faltando -- nas câmaras de testes ele não era desenhado
  de jeito nenhum, visto direto ou através de um portal: o renderizador perdia o shader quando a
  mistura mudava.
- Entre dois portais de piso ou de teto você mantém a direção em que ia: só a inclinação segue o
  portal (olhando para baixo ao entrar num, para cima ao sair do outro), e o horizonte inclinado
  volta suave ao nível.
- Um portal de teto te leva quando a sua cabeça chega nele, não os pés: pulando ou voando para
  dentro de um, a vista não entra mais no teto primeiro. (As paredes já iam pela cabeça, os pisos
  pelos pés, que chegam neles primeiro.)
- `tools/portallab.sh`: uma cena para conferir portais a olho -- vidro através de uma abertura de
  parede e de uma de piso, uma abertura de teto para pular dentro.
- Saindo de um portal, a vista não é mais girada: você olha para onde a travessia manda o seu
  olhar, e só um horizonte inclinado é posto de volta no nível, com uma transição suave entre um
  quarto e pouco mais de meio segundo. (A câmera de um kart ainda se nivela.)
- Câmaras de testes: um cubo carregado através do campo dissolvente não fica mais nas suas mãos; ele
  se desfaz ali, eletrificado (consumido com bordas azuis queimando, faíscas), e todos os outros o
  veem se desfazer onde estava. O tubo da saída de cubos não pisca mais visto de baixo.
- **Portais entre servidores construídos no mundo**: um anel de ouro de `portal:server_frame` (oito
  molduras de portal em volta de um rubi). O clique direito de um admin abre o seu menu: o nome, os
  servidores amigos para os quais ele está disponível, e os portais que eles oferecem a este
  servidor, um clique para conectar. O outro servidor aceita a ligação quando o seu portal é
  oferecido de volta; antes, os dois conferem que se ouvem, que falam um protocolo em comum e que
  os buracos têm o mesmo tamanho. Os servidores amigos compartilham isso como `portals` (ligado por
  padrão para amigos novos; acrescente de novo um antigo). Uma ligação feita dura mesmo com um dos
  servidores, ou os dois, desligados, e só acaba quando um admin a solta de um dos lados ou a chave
  de assinatura de um servidor muda. Três caixas no menu dispensam uma checagem cada (o outro
  servidor online, um protocolo em comum, buracos do mesmo tamanho), cada uma com o seu aviso.
- `/friend add` com um nome que já existe substitui aquele amigo: um servidor cuja chave mudou é
  acrescentado de novo com o mesmo nome.
- Câmaras de testes 11-13: a longa queda (num portal de piso no fundo de um poço, saindo por um no
  piso subindo, até uma saliência), três torretas sentinelas com desprezo de sobra (derrubadas por
  um cubo jogado ou levantadas por trás), e um campo dissolvente que fecha os seus portais e
  dissolve o que você carrega. Zonas de gatilho abrem portas e portais e acordam torretas.
- Parkour: a plataforma de impulso mira o lançamento no ponto de chegada, onde quer que você a
  toque.
- RPG de ação: você chega num salão com a câmera normal, e a vista de cima começa na porta dele; os
  caminhos para casa e de volta ficam virados para a câmera. Armaduras, elmos, luvas, botas e cintos
  servem no humano, no homem-toupeira e no homem-sapo.
- Os trilhos sobem e descem um degrau sozinhos, a partir dos trilhos ao lado.
- Assalto: um tanque custa 220 (eram 350), e um preso num buraco é erguido para fora.
- O prefeito de uma vila num mundo com praça diz o que a vila acha dos arcos.
- O texto do launcher é mais denso: letra menor, duas colunas, mais coisa numa tela.

## 0.11.0-alpha.1 — 2026-11-01

Protocolo 113: não joga com servidores nem clientes 0.10 (o launcher busca a versão que um servidor
quer). Lê os mundos da 0.10.

- **O launcher** (`cnp_launcher`), agora o que todo pacote abre, com o visual da tela de título:
  - **Versões**: a do pacote e outras baixadas da página de releases, lado a lado; uma é a padrão
    que Jogar inicia. Um download só roda se o `release.manifest` assinado da release o listar e o
    tamanho e o hash baterem; uma versão é removida com um segundo clique que diz quantos mundos ela
    criou.
  - **Mundos**: jogados direto da lista; um de outra linha de salvamento pergunta antes, e uma
    versão mais nova copia um mundo em `backups/` antes de abri-lo.
  - **Mods**: em todos os mundos ou por mundo, os do jogo (só leitura) e os seus; do que cada um
    precisa, o que pede, ligado e desligado, removido, e acrescentado soltando uma pasta ou um
    `.cnpmod` na janela.
  - **Seguir um servidor**: um servidor listado como "needs version X" (ou que recusa esta versão)
    manda o jogo de volta ao launcher, que inicia X, baixando se preciso, naquele servidor.
  - O jogo sozinho continua lá: `cnp_client`, ou `AppRun game` / `flatpak run ... game`.
- Os seus próprios mods: `~/.cubes-and-portals/mods` (Windows `%APPDATA%\cubes-and-portals\mods`)
  carrega no sandbox de todo mundo; a pasta `mods/` e o `mods.conf` (`off = a, b`) de um mundo
  acrescentam mods e os desligam ali. Servidores: `--user-mods DIR`, `--no-mod NOME`.
- Os pedestais mostram o que guardam, flutuando e girando sobre eles (`core.show_item`): a arma das
  câmaras, os fragmentos das ruínas, a próxima chave do altar das chaves.
- `/giveup`: abandona a prova de um mundo; você morre e volta ao sandbox do lado de fora do seu
  portão.
- Os comandos de chat são em inglês (`/journal`, `/giveup`, `/town`, `/pieces`, `/vehicle`), e todo
  comando está em `docs/COMMANDS.pt.md`.
- O status de um servidor diz quais protocolos ele fala.
- Parkour, a corda: o servidor fica sabendo onde ela se prende e quando é solta, e a descida de um
  balanço não é mais uma queda. Antes, cada balanço machucava, alguns matavam, e o renascimento
  deixava a corda presa, então o corpo voltava de repente para ela no meio do balanço.
- Parkour: o corpo e a vista giram em volta de um canto interno numa corrida na parede, o pulo de
  canto pode vir antes do canto, e as faixas de perigo continuam sem interrupção de bloco em bloco.

## 0.10.0-alpha.2 — 2026-11-01

Protocolo 111, como a 0.10.0-alpha.1: joga com os servidores e clientes dela e lê os mundos dela
(as suas esmeraldas carregam como rubis).

- `/time [day|noon|dusk|night|midnight|dawn|HH:MM]` (admin), `/kill [nome]` (você mesmo para
  qualquer um, outra pessoa para um moderador) e `/creative on|off`: modo criativo, voar sem o
  jetpack, sem dano, cavar rápido; livre num mundo só seu, de admin num servidor. Funciona também no
  mundo `--quick`, e a alquimia volta a carregar lá.
- A esmeralda agora é o rubi, em todo lugar: minério, gema, bloco de armazenamento, o dinheiro das
  vilas, pedras de caminho, marcos, saques. Carmesim, para não ser confundido com o cinábrio. Mundos
  salvos antes carregam as suas esmeraldas como rubis.
- O Flatpak se atualiza sozinho: instalado uma vez a partir do repositório
  (`flatpak install --user https://giacomo986.github.io/CubesAndPortals/cubes-and-portals.flatpakref`),
  `flatpak update` traz cada release nova. O repositório é assinado e fica no GitHub Pages; o
  `.flatpak` das releases ainda instala, mas um instalado a partir de um arquivo nunca é atualizado.
- As releases alfa e beta saem marcadas como pré-releases.
- A documentação e este changelog estão em inglês, cada um com o seu gêmeo italiano ao lado
  (`<nome>.it.md`).
- A lista de mundos salvos da tela de título marca os criados por uma versão anterior: uma moldura
  âmbar e a versão que os criou, ou "versão antiga" para um de antes de os mundos a guardarem (o
  novo arquivo `version` de um mundo, escrito uma vez quando ele é criado).
- Parkour: uma corrida na parede interrompida por uma parede atravessada no caminho (um canto
  interno) passa para essa parede com um pulo dentro de 0,4 s (`core.parkour`). O percurso de
  parkour tem mais duas estações antes da torre: duas vigas de corda seguidas, e uma corrida na
  parede em volta de um canto interno; depois duas vigas fazendo um canto, três em S e três em U.
- O Inferno: os seus drops têm usos (lingotes de ouro, resistência ao fogo no alambique, pó de
  cinza para um isqueiro e lanternas de brasa, blocos de quartzo e comparadores); campos de
  basalto, florestas de fungos e desertos de cinza; baús ao longo das fortalezas; bolas de fogo
  acendem incêndios curtos (novo evento `core:burst`); sons e cinza no ar; e uma moldura acesa no
  Inferno abre o caminho de volta para lá, com a gêmea construída oito vezes mais longe no mundo de
  cima.
- O Inferno junto a um local de sobrevivência é um nível próprio do local, separado do Inferno
  aberto: uma fortaleza de braseiros conforme d (túneis, uma ponte sobre a lava, uma galeria de
  espectros, colunas de basalto, um braseiro sob a lava, o escuro), o guardião no seu salão, e um
  caminho de volta ao começo. O coração da praça é sempre d 1. Num nível, uma moldura de obsidiana
  não leva a lugar nenhum e os baús dão menos.
- Líquidos: as suas superfícies ondulam (a onda sombreada pela inclinação, a lava mais devagar), e
  todas as faces deles balançam um pouco de lado, as colunas cheias também; um canto encostado num
  bloco fica parado, então o líquido gruda no bloco sem fresta nem sobreposição. A lava é um pouco
  transparente: o que está embaixo dela some na sua cor com a profundidade, quase desaparecendo a
  oito nós, e longe do olho ela é opaca. A opacidade de um líquido agora limita o alfa do arquivo de
  textura (as figuras das lavas eram opacas não importa o que o mod dissesse); as lavas estão em
  130.
- `tools/track.sh --fresh` faz do jogador o dono: o catálogo criativo (C) fica aberto.
- Melancias e abóboras são cultivadas: uma fatia é uma semente de melancia, uma abóbora dá quatro
  sementes de abóbora; semeada em terra arada, uma haste cresce em quatro estágios como o trigo e,
  crescida, põe um fruto numa célula livre ao lado, um de cada vez.

## 0.10.0-alpha.1 — 2026-10-31

Protocolo 111 (110 os trilhos, 111 até 24 bocas por sala): não joga com os servidores da 0.9, nem
os clientes deles com os seus. Lê os mundos da 0.9.0-alpha.4; um mundo novo pode ser sandbox ou
sobrevivência.

- Modo **sobrevivência** (menu de mundo novo, `--survival`): sem praça, um spawn aleatório em
  terra, os mundos temáticos atrás de portais espalhados com uma dificuldade de 1-10 que cresce com
  a distância, um nível para cada portal (parkour e backrooms gerados; arena, Inferno, front e
  assalto em escala), uma saída escondida que se abre quando o nível é vencido, um baú de recompensa
  na volta, chaves só a partir da dificuldade 4, o laboratório em algum lugar ao acaso. Boatos e
  direções (pagos, do prefeito) sobre portais por perto. Sem catálogo criativo e a bolsa num túmulo
  ao morrer. APIs novas `core.seed`, `core.plaza`, `core.bag_to_container`, o evento `core:died`;
  `/perm PERMISSÃO nobody`.
- O catálogo (C) pede a permissão `creative` (moderador para cima; no próprio mundo, o dono).
- Carrinhos nos trilhos: curvas, subidas e descidas, trilhos energizados por cinábrio (estações
  quando desligados), desvios. Os trilhos são percorridos nos dois sentidos e as curvas parecem
  curvas; as rodas batem nas juntas.
- Pedras de caminho: uma por vila ao lado do poço, fabricáveis para territórios; pagando uma
  esmeralda a cada 200 nós abre-se um portal de verdade para uma pedra já tocada, por cinco minutos.
- O painel criativo mostra de novo a mochila, o jetpack e a mochila de braços: um contêiner
  carregado recusava tudo o que se usa nas costas, os espaços do catálogo também.
- Caminhos entre vilas refeitos: uma rede (cada vila ligada às vizinhas), curvas suaves, um piso
  conforme o terreno (arenito, pedras, cascalho, terra batida) com bordas irregulares, placas de
  direção nas pontas, marcos com uma lanterna a cada 100 blocos. Mundos já explorados mantêm os
  caminhos antigos.
- Caravanas de vilas ainda não visitadas, com os produtos da sua terra, pelos caminhos; o mercador
  diz o caminho em voz alta e o marca no mapa. `/village incoming`.
- Eventos das vilas: caravanas de mercadores e de mulas entre as vilas (para comprar ou escoltar),
  cercos noturnos raros com aviso e recompensa, uma festa da colheita no fim do verão com barracas,
  música e fogos de artifício (novo `mods/fireworks`). Anúncios com o sino e no quadro; `/village`
  para os admins. `farm:season` traz também os dias que faltam.
- A mesa de xadrez também joga damas italianas e trilha; o gongo da arena começa rodadas de PvP de
  três minutos com placar e classificação. API nova `core.body_player`.
- Modelos na mão e ícones para todo item e bloco novo que não os tinha (as cadeiras no inventário
  não são mais quadrados de tábuas).
- Decoração: vitrais e painéis de vidro nas dezesseis cores, muretas, azulejos esmaltados,
  quadriculados e de pedra, cadeiras (você se senta nelas, e o corpo não gira com a câmera) e mesas
  de todas as madeiras, tapetes, lanternas de ferro e de vidro. Do carrinho também se desce com F.
  `core.player_clip` aceita uma direção para a qual o corpo fica virado.
- Ferrovias refeitas no Blender: dormentes e trilhos de verdade, curvas em arco, subidas sobre
  aterros, trilhos energizados que acendem, desvios com alavanca; um carrinho de mina de verdade; o
  jogador entra passando por cima da borda e viaja sentado; em primeira pessoa se veem o carrinho e
  as mãos nas bordas dele, e o carrinho segue a direção dos trilhos quando a vista gira. Um jogador
  agora também vê em si mesmo a pose e o que veste por causa de um mod do servidor (a mensagem
  OwnPose).
- Plantas: copiar uma construção, traçá-la como fantasma, mandar construí-la à mão, pelo construtor
  da vila ou por um robô. APIs novas: `core.held_id`, `core.held_set_id`, `id` em `core.give_item`,
  `core.ghost_cell`, `core.ghost_clear`, `core.node_colour`.
- Tarefas das vilas: seis tipos, um quadro ao lado do poço, pagas pelo tesouro, um desconto com o
  mercador depois de cinco.
- Criação de animais: ovelhas tingidas (lã colorida), leite (queijo e bolo; o balde fica), cochos
  que fazem um curral, a ordem "Cuide dos animais" do robô. APIs novas: `core.mob_kind`,
  `mob_love`, `mob_keep`, `mob_shear_now`, `mob_become`, `mob_voice`; `core:used_mob` nos animais
  também.
- Pesca conforme a água: percas, carpas, trutas, bacalhaus, enguias, atuns e um peixe-dourado raro;
  todos se cozinham e o pescador-sapo os compra.
- Alquimia: um alambique, frascos e cinco poções (visão noturna, rapidez, pele de pedra, cura,
  pressa, respirar debaixo d'água). Você se afoga: quinze segundos de ar debaixo d'água, depois
  perde vida. APIs novas: `core.night_sight`, e uma origem para `core.player_factors`, para que os
  efeitos de mods diferentes se somem.
- As Cavidades sob a rocha-mãe: cavernas luminosas, lava, cristais, espreitadores e um guardião. O
  mundo agora tem blocos até y -64.
- Um chunk embaixo do jogador só chega depois do de cima: acabaram as cavernas vistas de cima através
  de um chão que ainda não chegou.
- Estruturas raras com um enigma: templos no deserto, naufrágios, ruínas submersas.
- A bússola que aponta para casa e o mapa que se preenche enquanto você explora.
- Os portais não têm mais um máximo por mundo: o servidor mantém ativos os 32 mais perto dos
  jogadores. As molduras de portal não param mais em 16.
- O barco balança nas ondas. Barco e carrinho têm um ícone.
- Tijolos de pedra são feitos com pedra lisa: a receita antiga era a dos tijolos.
- O sandbox tem tempo: chuva, neve na tundra e nos picos, tempestades com raios e trovões. A chuva
  rega os campos.
- Estações: folhas que mudam de cor, campos parados no inverno sem lâmpadas, neve em todo lugar no
  inverno. Os mercadores dobram a comida no inverno e a madeira no outono.
- Barcos: cinco tábuas, clique direito na água para entrar, numa margem para sair. Vão ao dobro da
  velocidade do nado, viram com A e D, desviam das criaturas, batem uns nos outros e os remos se
  ouvem.

## 0.9.0-alpha.4 — 2026-10-27

Protocolo 109, como a 0.9.0-alpha.2: joga com os servidores dela e lê os mundos dela. A
0.9.0-alpha.3 não saiu: o pacote do macOS não compilava.

- Quem mantém um servidor tem uma administração completa: papéis, bans, kick, mute, uma lista de
  acesso, um console, RCON, reinícios agendados, manutenção, uma mensagem do dia, regras para
  aceitar, rollback de blocos, backups e webhooks. O manual é [docs/ADMIN.pt.md](docs/ADMIN.pt.md).
- Servidores amigos compartilham bans, presença, chat e a mochila: quem passa por um portal para um
  amigo leva a mesma mochila.
- A lista do Multijogador mostra os jogadores, a versão e a mensagem do dia de cada servidor.
- O título avisa quando há uma alfa mais nova no GitHub.
- O README também está em inglês.

## 0.9.0-alpha.2 — 2026-10-26

Protocolo 109, como a 0.9.0-alpha.1: joga com os servidores dela e lê os mundos dela.

- O jogo fala italiano e inglês: Options, Language escolhe o idioma (no começo, o do sistema). Um
  idioma novo é um arquivo em `assets/lang/`.
- No Multijogador a conta é do servidor: você escolhe o servidor, depois um nome e uma senha para
  ele.
- Na fuga do assalto os bots a bordo atiram nas armadilhas na hora certa.
- A praça do spawn é tranquila: acabou a lâmpada piscando e os faróis acendendo em turnos.
- Os pacotes não têm mais modelos de terceiros, e são feitos a partir de um clone do repositório; o
  código é público, sob a licença MIT, e as fontes Blender dos modelos estão em `assets/blender/`.

## 0.9.0-alpha.1 — 2026-10-25

Protocolo 109: não joga com os servidores da 0.8.0-alpha.1. Lê os mundos dela.

- Online, em mundos com muitos soldados (o assalto, o front), soldados e jogadores não pulam mais de
  um lugar para outro: os corpos viajam em pacotes pequenos, então um pacote perdido para poucos
  por um momento; quem sai da vista some na hora em vez de ficar parado; até 96 são vistos.
- O servidor escreve no log quando não dá conta, e por quê.

## 0.8.0-alpha.1 — 2026-10-25

Protocolo 108: não joga com os servidores da 0.7.0-alpha.5. Lê os mundos dela.

- Um mundo novo, **o assalto**, jogado junto contra Basoalth (pela praça do sandbox, em 90.5 21
  76.5): quatro fortalezas para tomar uma depois da outra, créditos e uma loja, aliados saindo dos
  quartéis, construtores que consertam, põem escadas nas muralhas e ninhos de sacos de areia, bots
  que explodem o portão da fortaleza; o salão do núcleo com os seus pilões; Basoalth crescendo até
  virar um gigante, o piso desabando e a fuga de jipe por um túnel de lava com curvas, subidas e
  descidas, válvulas, pedregulhos e tanques para acertar e atrasá-lo.
- O vale do assalto: um céu vermelho com nuvens em redemoinhos girando, tornados que sugam e
  arremessam, uma cadeia de vulcões com correntes de lava, um rio de lava com uma ponte e ilhotas.
- Quem morre volta com todas as armas e munição cheia.
- Nas máquinas: os degraus têm rampas mais longas e são subidos sem parar (em todos os mundos);
  como passageiro você atira com a sua própria arma e 1-9 a escolhe; sentado você fica sentado com
  a arma, numa torreta com as mãos na arma, virado para onde olha.
- Máquinas e objetivos não somem mais quando há muitos soldados por perto.
- Atrás do vidro você vê o que está lá (antes, os corpos passavam na frente dele); as nuvens não são
  mais pontilhadas.
- Karts: derrapagem com Ctrl, marcas de pneu na estrada, as chamas do nitro, e uma garagem para
  fazer o seu próprio kart.
- As ruínas: uma cidade, três zonas, classes e itens com propriedades; barris, caixotes e urnas para
  quebrar; feitiços e golpes com efeitos novos.
- Parkour: a corda vai para onde está a mira, em terceira pessoa também.
- Bolsa e criativo com espaços menores e a barra embaixo; um baú catálogo.
- O baralho ilustrado tem cartas novas de ouros, copas e espadas.
- Os passos são mais baixos.

## 0.7.0-alpha.5 — 2026-10-18

Protocolo 100: não joga com os servidores da 0.7.0-alpha.4. Lê os mundos dela.

- Você entra no front por uma galeria na crista, no meio do caminho entre as bases e bem acima do
  campo, com uma janela para assistir à batalha. Dois portais, um vermelho e um azul, levam ao
  bunker da base: o que você atravessa escolhe o time. Do bunker você volta à galeria.
- A batalha dos bots começa mesmo que só haja alguém assistindo da galeria.
- As máquinas são sólidas: duas máquinas colidem em vez de se atravessarem, quem está a pé não entra
  no casco, sobe nele e é carregado.
- Quem dirige vê a máquina se mover na hora, sem esperar o servidor: o cliente a simula e a alinha
  com a do servidor.
- Soldados em armas fixas (antiaérea, metralhadora, morteiro) olham para onde a arma aponta.
- Corrigido um crash do servidor quando duas máquinas nasciam no mesmo instante.
- O baralho ilustrado tem também o 2, o 3 e o 4 de ouros.

## 0.7.0-alpha.4 — 2026-10-18

Protocolo 99, como a 0.7.0-alpha.3: joga com os servidores dela e lê os mundos dela.

- No front você mira: com o botão direito a arma sobe para o meio da vista, os tiros vão para onde
  você olha e você anda devagar. Um novo fuzil de precisão com luneta. Do quadril os tiros se
  espalham. As armas são vistas seguradas, apontadas, disparadas e recarregadas de fora também.
- Em terceira pessoa os tiros vão para onde está a mira, mesmo com um soldado ou uma máquina na
  frente; passando da primeira para a terceira pessoa e de volta, a mira fica no mesmo ponto.
- Os soldados bots estão mais ao alcance: só veem para a frente, esperam um momento antes de
  atirar, atiram rajadas menos precisas e causam menos dano. Eles lutam de quatro jeitos (a
  sentinela com o fuzil de precisão, o de assalto com a metralhadora, o cauteloso que se protege, o
  antitanque com o lança-foguetes), mantêm a sua arma enquanto ela tem munição e ela é vista nas
  mãos deles.
- Os bots usam as máquinas: dirigem jipes e tanques, pilotam o helicóptero, o avião e o
  bombardeiro, ocupam ninhos, morteiros, obuses e antiaéreas, e entram em máquinas dirigidas pelos
  companheiros, jogadores também.
- Máquinas novas: o bombardeiro (uma fileira de seis bombas, com o ponto de impacto marcado, e uma
  torreta nas costas) e a antiaérea, que trava em helicópteros e aviões e lança mísseis que os
  perseguem.
- Nas máquinas: F põe você no lugar livre mais perto (por trás do jipe você entra atrás) e 1-9
  trocam de lugar sem trocar a arma na mão. As janelas das máquinas são transparentes.
- Os painéis de vidro são transparentes.
- O front vai ser o prêmio de quem vencer o Hóspede no laboratório; por enquanto continua aberto a
  todos.

## 0.7.0-alpha.3 — 2026-10-18

Protocolo 99: não joga com os servidores da 0.7.0-alpha.2.

- Um mundo novo, o front: um campo de batalha entre uma base vermelha e uma azul, com três pontos
  para capturar (fazenda, vila, bunker no morro) e 150 tickets por time. Você entra pela porta do
  bunker entre os sacos de areia na praça. Soldados bots completam os times até 8.
- No front: fuzil automático e metralhadora, pistola, granadas e lança-foguetes. As explosões cavam
  o chão e derrubam o que fica pendurado.
- Máquinas: jipes de quatro lugares com metralhadora, tanques que sobem degraus e atravessam
  paredes, helicópteros com foguetes, aviões com metralhadoras e bombas, ninhos de metralhadora,
  morteiros e obuses que atiram para onde a mira aponta. Você entra e sai com F, 1-9 trocam de
  lugar, o mouse mira e guia o que voa. Uma máquina destruída pega fogo, solta as peças e afunda.
- Sentado numa máquina o corpo fica preso a ela; ao volante do jipe as mãos ficam no volante, e em
  primeira pessoa só se veem os braços.
- Cartas: as cartas jogadas, recolhidas, compradas e distribuídas voam para a mesa uma de cada vez;
  o cursor sobre uma carta jogada a levanta e diz quem a jogou.
- Corrigido: depois de sair de uma máquina ou morrer nela, o servidor podia parar de aceitar o
  movimento (granadas que não saíam, tiros que não chegavam).

## 0.7.0-alpha.2 — 2026-10-17

Protocolo 97: não joga com os servidores da 0.7.0-alpha.1.

- Multijogador: os outros jogadores e as criaturas se movem suaves, não mais aos trancos,
  deslizando de uma posição recebida para a seguinte.
- Multijogador: quem voa é visto voando (não mais andando quando voa baixo).
- Voar: o corpo se inclina na direção em que voa e plana quando é solto.
- Pista: ícones para o jetpack e as ferramentas do cronômetro.
- Cartas: o naipe de paus, o verso e o ás de ouros ilustrados.

## 0.7.0-alpha.1 — 2026-10-17

Protocolo 96: não joga com os servidores da 0.6.0-alpha.2.

- Personagem: além do robô, um humano, um homem-toupeira e um homem-sapo, cada um com três estilos
  (cabelo curto, cabelo comprido, barba; lanterna de mineiro, óculos de proteção, óculos; manchas,
  coroa, vitória-régia), as três cores e os acessórios de antes. O esqueleto e os clipes do robô,
  braços próprios em primeira pessoa. Os acessórios foram refeitos para servir em cada espécie (o
  sapo usa o boné virado para trás); um acessório na cabeça toma o lugar da lanterna, da coroa ou
  da vitória-régia.
- Karts: mochila, armadura e a coisa na mão ficam no piloto, não mais no kart (o jetpack ia parar
  na cabeça e em primeira pessoa cobria a vista).
- Karts: você sai com F, não mais com o botão direito, que fazia sair sem querer.
- Personagens esculpidos no Blender: o humano, a toupeira e o sapo são superfícies contínuas e lisas
  (não mais primitivas coladas) que dobram nos cotovelos e nos joelhos; o cabelo cobre a nuca. A
  medalha e as pontas do cachecol balançam só para a frente, sem entrar no peito.
- Ferramentas: picareta, machado, pá, espada e enxada de madeira, pedra, ferro, ouro e diamante,
  cada uma com a sua forma; elas se gastam com o uso.
- Mochila de braços: uma mochila de metal com dois braços articulados, uma ferramenta em cada
  garra; ela cava com a melhor entre a mão e os braços e soma as espadas.
- Vilas: cada trabalhador pega dos baús a melhor ferramenta do seu ofício, o artesão faz ferramentas
  de ferro, e as de ferro e diamante são compradas.
- Editor de pistas: B (ou o botão "pick from afar") escolhe de longe; em vez da hotbar, uma grade
  com todas as peças, clique para testar uma, W para ficar com ela. A/D não travam mais ao remover
  curvas inclinadas e paredes, que antes continuavam colocadas.
- Peças de pista: elas são colocadas também dentro do terreno, que é removido (e 3 blocos acima da
  estrada); só outra peça as impede.
- Jetpack: o som é bem mais baixo e sobe um pouco enquanto você se move.
- ARPG: a sala de chegada é segura, as criaturas ficam de fora; W A S D interrompem a caminhada por
  clique.

## 0.6.0-alpha.2 — 2026-10-14

Joga com os servidores da 0.6.0-alpha.1 (protocolo 93); os mundos salvos são lidos.

- Pista: caixas de power-up depois de cada linha de chegada, como nos jogos de kart: turbo, turbo
  triplo, banana, casco, casco teleguiado, tinta, estrela, raio. Dá para guardar dois.
- Editor de pistas (em /pezzi): clique direito numa peça oferece as que encaixam na ponta aberta,
  Undo remove a última, Close circuit fecha o circuito sozinho, nivelando primeiro. As peças na mão
  e no chão são vistas em miniatura.
- Pista: a ferramenta das caixas, o painel criativo e o jetpack para voar por cima dela.
- Pista: loops duas vezes mais altos; o kart não tropeça mais ao sair dos loops.
- Luz contra o escuro: F8 mostra onde as criaturas saem, os robôs iluminam esses lugares, uma âncora
  os mantém trabalhando.
- Ajudantes: uma pedreira com a sua escada para sair, e Close no painel do programa.
- Portais: entre salas do mesmo servidor não há tíquete, e um tíquete vencido é renovado em vez de
  recusado.

## 0.6.0-alpha.1 — 2026-10-12

Não joga com os servidores da 0.5 (protocolo 93); os mundos salvos continuam sendo lidos.

- O robô é personalizado: Robot, no menu inicial ou na pausa, escolhe uma cor primária, uma
  secundária e uma de destaque (16 cores) e um acessório na cabeça (boné, cartola, fones de ouvido)
  e um no pescoço (cachecol, gravata-borboleta, medalha), com o robô girando ao lado. Os outros
  jogadores o veem, também quando ele é mudado no meio do jogo.
- Luz nova: escuridão de verdade, luz suave, lâmpadas iluminando as faces viradas para elas, sol e
  lua com sombras. A luz de antes continua nas opções (Light: classic), e as sombras podem ser
  reduzidas ou desligadas.
- Tela cheia: F11 ou nas opções.
- Cartas: à mesa o robô se senta e segura as cartas na mão.

## 0.5.0-alpha.1 — 2026-10-11

Não joga com os servidores da 0.4 (protocolo 91); os mundos salvos continuam sendo lidos, e as
áreas já geradas mantêm o terreno que tinham.

- Mundo: oceanos, mares, praias, rios, lagos de altitude e gargantas, com pontes onde os caminhos
  os atravessam; debaixo da terra, minas abandonadas e criptas.
- As saídas dos mundos ficam seladas em vermelho até aquele mundo ser vencido; os arcos na praça
  levam à saída de cada mundo.
- O Inferno carrega os mods de jogo do sandbox: o que você leva na bolsa vale lá também; fome,
  experiência e chaves são as mesmas em todas as salas.
- Pista: uma pista nova com três loops, a câmera seguindo o kart nos loops, e nenhum clarão verde
  ao atravessar o Inferno.
- A pista do Inferno: uma moldura de obsidiana a mais removida do portal de saída; descendo e
  subindo de novo no kart no Inferno você volta à pista desenhada direito, e a vista escolhida
  continua.
- Xadrez: oito variantes. Parkour: sempre correndo, e você se agarra nas bordas.
- Um mundo novo começa em cerca de 25 segundos (eram 80), com uma barra no título.

## 0.4.0-alpha.1 — 2026-10-10

A primeira alfa distribuída.

- Pacotes: Linux (tarball, AppImage, Flatpak), Windows (zip), macOS (`.dmg`, nunca testado num Mac).
- A versão está escrita no canto inferior direito do menu: informe-a ao relatar um bug.
- No Windows: sem stack dump num crash, e voltando ao menu a senha tem de ser digitada de novo.
