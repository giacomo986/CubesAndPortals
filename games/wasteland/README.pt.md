# A wasteland de Tobia

*[Read in English](README.md) · [Leggi in italiano](README.it.md)*

O mundo do noivo amaldiçoado (`docs/SPOSI_E_ORCO.it.md`, em italiano): um deserto sob uma tempestade
de areia, com uma estrada meio enterrada rumo ao norte. Um mod, `mods/wasteland`: `layout.luau` o
lugar, `predoni.luau` os saqueadores, `invitati.luau` o mecânico, os corrompidos e a primeira missão,
`hud.luau` a tela.

## Como chegar

O portão fica na praça, em 90.5 21 26.5: chapas e pneus. Ou `tools/wasteland.sh`, um sandbox com o
portal em frente ao ponto de partida.

## O que há, ao longo da estrada

* O avião virado do **mecânico** (z 74, à esquerda), o posto (128), o ônibus dos convidados sob a duna
  (172), quatro sucatas (206 a 292), o **forte dos saqueadores** (330) e a igrejinha do casamento
  (440). Em volta dunas, cânions vermelhos, destroços, ossos, postes de telégrafo.
* **Os Moltiplicati**: saqueadores, todos o mesmo homem. Estão vivos: com um quarto da vida largam a
  sucata e fogem.
* **Os corrompidos**: os convidados que a fratura estragou para sempre. Não se salvam, se eliminam.
* **A sucata**, a moeda: o mecânico conserta você (10) e vende chaves inglesas (6).
* **A lista de convidados**, a primeira missão: a lista está no fundo do ônibus (clique direito); cada
  convidado repete uma frase, e o nome certo o desmascara. O errado chama dois saqueadores. Feitos os
  quatro, uma luz marca a igreja.

Aqui não se cava nem se constrói.
`/wasteland meccanico | autobus | ospite N | forte | chiesa | spurgo | fila | palo | tamburino | trainati | casellante | rottami | nemici | capo` (admin).

## As companhias da estrada

Seis inimigos, cada um com o seu desafio (`banda.luau` é a parte comum, `incontri.luau` onde se encontram). Na primeira vez o primeiro
dos dois vem sozinho, depois com o que o complica. Os vivos se rendem, os corrompidos são eliminados; todos deixam sucata.

* **Lo Spurgo** (estrada soterrada, corrompido) cospe óleo onde você está. Numa poça velha ele também escorrega, e é a hora de bater. A
  chave inglesa batida no chão (botão direito) faz faísca. Eliminado sem fogo, deixa um **galão** para despejar.
* **La Fila** (estrada soterrada, corrompida): bancos de ônibus que andam. Desmonta-se pela cauda; um banco atingido fora de ordem pula
  para a frente e a acelera. O botão de parada fica no último (botão direito). O fogo leva o que toca.
* **Il Palo** (forte, vivo): um reflexo atravessa a areia, para em você e vem o tiro. Na sombra não acha ninguém. Com dois cabos de três
  cortados, cai. Sem companheiros, rende-se sozinho.
* **Il Tamburino** (forte, vivo): enquanto toca, os Moltiplicati atacam todos juntos, na batida. Calado, ficam perdidos.
* **I Trainati** (estrada aberta, vivos): duas motos e uma corrente esticada. Agache, pule, ou ponha um poste no meio.
* **Il Casellante** (estrada aberta, corrompido): cancela baixa para pular, alta para agachar, verde para passar. A lataria não sente
  nada: pague (uma sucata, botão direito) e a janela se abre. Uma corrente nas pernas também o abre.

## O que falta

O chefe (o Devorador de estradas), Tobia, os veículos, as outras quatro missões.

**São contados.** Os inimigos são contados (`conta.luau`): quem é vencido não volta mais, nem reabrindo o jogo; quem fica
vivo é reencontrado. `/wasteland nemici` diz quantos restam e traz todos de volta.
