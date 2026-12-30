# La casa

*[Read in English](README.md) · [Leia em português](README.pt.md)*

L'unico posto di tutti i mondi che non è fatto di cubi: un soggiorno con la cucina, 9 metri per 6, di cui il congegno di Bruno apre la
porta (`mods/miccia/bracciale.luau`; la storia è in `docs/STORY.it.md`). Una mod, `mods/casa`: `layout.luau` ciò che ferma un corpo
(blocchi che nessuno vede, tagliati a misura dei mobili), `init.luau` la porta, la leva e quello che si disegna, `modelli.luau`
l'elenco dei modelli. I modelli portano con sé la loro luce (`docs/MODDING.it.md`, "Un modello che porta la sua luce").

## Come arrivarci

Dopo il finale di Pepe e Bruno si ha il congegno. Per provarla: `/give NOME miccia:bracciale` nel sandbox, tenerlo in mano, tasto
destro. La prima volta la porta ci mette qualche secondo ad aprirsi: la stanza si avvia allora, e si ferma un minuto dopo che
l'ultimo è uscito.

## Lì dentro

La leva accanto alla porta porta la sera, e di nuovo il giorno, per tutti. Allo specchio vicino alla scrivania ci si vede: la
sola cosa fatta di cubi, lì dentro. Se la porta da cui si è entrati non c'è più, l'uscio è
chiuso: due tasti destri lì sopra riportano in piazza.

## Com'è fatta

`tools/casa` (Blender con Cycles, poi Python): scarica i mobili, costruisce la stanza, calcola la luce dei due stati, la pulisce e
scrive qui i modelli. I mobili sono di Poly Haven, di pubblico dominio: vedi [CREDITS.md](CREDITS.md).
