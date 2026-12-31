# A casa

*[Read in English](README.md) · [Leggi in italiano](README.it.md)*

O único lugar de todos os mundos que não é feito de cubos: uma sala com cozinha, 9 metros por 6, cuja porta o aparelho de Bruno abre
(`mods/miccia/bracciale.luau`; a história está em `docs/STORY.pt.md`). Um mod, `mods/casa`: `layout.luau` o que detém um corpo
(blocos que ninguém vê, cortados na medida dos móveis), `init.luau` a porta, a alavanca e o que se desenha, `modelli.luau` a lista
dos modelos. Os modelos trazem a própria luz (`docs/MODDING.pt.md`, "Um modelo que traz a própria luz").

## Como chegar

Depois do final de Pepe e Bruno, você tem o aparelho. Para experimentar: `/give NOME miccia:bracciale` no sandbox, segure-o, botão
direito. A porta aparece fechada e se abre sozinha quando a sala está toda carregada (`core.portal_ready`): da primeira vez leva alguns
segundos, porque a sala é iniciada ali, e para um minuto depois que o último sai. Longe da porta a folha volta a ficar fechada. A
abertura é plana, na face da parede dos dois lados: nenhum vão, e as paredes são só as do mundo em que se está.

## Lá dentro

A alavanca ao lado da porta traz a noite, e de novo o dia, para todos. No espelho perto da escrivaninha você se vê: a única coisa
feita de cubos ali dentro. Se a porta por onde se entrou não existe mais, a porta de fora está fechada: dois cliques com o botão direito nela levam de volta à praça.

## Um objeto para cada mundo

São coisas que uma casa pode ter, e nenhuma é explicada. O pequeno mundo de cubinhos na escrivaninha é o sandbox; a partida de xadrez
interrompida, vermelhos contra azuis com uma flor no meio, o vale dos dois exércitos; as duas xícaras nas pontas, uma azul e uma
laranja, as salas de teste; a estufa acesa o Inferno, e a motosserra apoiada na lenha a arena; o gravador o laboratório; o relógio
parado a pista; a lanterna amarela as Backrooms; a corda no cabide o parkour; a manta as ilhas do céu; o cristal com a pequena balista
na frente a defesa; o veleiro a Secca; a pá ainda suja de terra o cemitério; a planta na lata enferrujada a Wasteland; o barril a landa
e a cripta; o gamepad na frente da televisão o plataforma e o jogo de tiro; o desenho de um cubo dentro de um cubo, com a linha do nome
vazia, o Limiar. Quem os coloca é `tools/casa/casa_oggetti.py`.

## Como é feita

`tools/casa` (Blender com Cycles, depois Python): baixa os móveis, constrói a sala, calcula a luz dos dois estados, limpa-a e escreve
aqui os modelos. Os móveis são da Poly Haven, em domínio público: veja [CREDITS.md](CREDITS.md).
