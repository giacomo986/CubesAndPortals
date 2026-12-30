# A casa

*[Read in English](README.md) · [Leggi in italiano](README.it.md)*

O único lugar de todos os mundos que não é feito de cubos: uma sala com cozinha, 9 metros por 6, cuja porta o aparelho de Bruno abre
(`mods/miccia/bracciale.luau`; a história está em `docs/STORY.pt.md`). Um mod, `mods/casa`: `layout.luau` o que detém um corpo
(blocos que ninguém vê, cortados na medida dos móveis), `init.luau` a porta, a alavanca e o que se desenha, `modelli.luau` a lista
dos modelos. Os modelos trazem a própria luz (`docs/MODDING.pt.md`, "Um modelo que traz a própria luz").

## Como chegar

Depois do final de Pepe e Bruno, você tem o aparelho. Para experimentar: `/give NOME miccia:bracciale` no sandbox, segure-o, botão
direito. Da primeira vez a porta leva alguns segundos para abrir: a sala é iniciada ali, e para um minuto depois que o último sai.

## Lá dentro

A alavanca ao lado da porta traz a noite, e de novo o dia, para todos. No espelho perto da escrivaninha você se vê: a única coisa
feita de cubos ali dentro. Se a porta por onde se entrou não existe mais, a porta de fora está fechada: dois cliques com o botão direito nela levam de volta à praça.

## Como é feita

`tools/casa` (Blender com Cycles, depois Python): baixa os móveis, constrói a sala, calcula a luz dos dois estados, limpa-a e escreve
aqui os modelos. Os móveis são da Poly Haven, em domínio público: veja [CREDITS.md](CREDITS.md).
