# La casa

*[Read in English](README.md) · [Leia em português](README.pt.md)*

L'unico posto di tutti i mondi che non è fatto di cubi: un soggiorno con la cucina, 9 metri per 6, di cui il congegno di Bruno apre la
porta (`mods/miccia/bracciale.luau`; la storia è in `docs/STORY.it.md`). Una mod, `mods/casa`: `layout.luau` ciò che ferma un corpo
(blocchi che nessuno vede, tagliati a misura dei mobili), `init.luau` la porta, la leva e quello che si disegna, `modelli.luau`
l'elenco dei modelli. I modelli portano con sé la loro luce (`docs/MODDING.it.md`, "Un modello che porta la sua luce").

## Come arrivarci

Dopo il finale di Pepe e Bruno si ha il congegno. Per provarla: `/give NOME miccia:bracciale` nel sandbox, tenerlo in mano, tasto
destro. La porta compare chiusa e si apre da sé quando la stanza è tutta caricata (`core.portal_ready`): la prima volta ci mette
qualche secondo, perché la stanza si avvia allora, e si ferma un minuto dopo che l'ultimo è uscito. Lontano dalla porta l'anta torna
chiusa. L'apertura è piatta, sulla faccia del muro da tutte e due le parti: niente vano, e le pareti sono solo quelle del mondo in cui si è.

## Lì dentro

La leva accanto alla porta porta la sera, e di nuovo il giorno, per tutti. Allo specchio vicino alla scrivania ci si vede: la
sola cosa fatta di cubi, lì dentro. Se la porta da cui si è entrati non c'è più, l'uscio è
chiuso: due tasti destri lì sopra riportano in piazza.

## Un oggetto per ogni mondo

Sono cose che in una casa ci possono stare, e nessuna è spiegata. Il piccolo mondo di cubetti sulla scrivania è il sandbox; la partita
di scacchi interrotta, rossi contro blu con un fiore in mezzo, la valle dei due eserciti; le due tazze ai suoi capi, una blu e una
arancione, le stanze di prova; la stufa accesa l'Inferno, e la motosega appoggiata alla legna l'arena; il registratore il laboratorio;
l'orologio fermo la pista; la torcia gialla le Backrooms; la corda all'attaccapanni il parkour; la manta le isole del cielo; il
cristallo con la piccola balestra davanti la difesa; il veliero la Secca; la vanga ancora sporca di terra il cimitero; la pianta nella
latta arrugginita la Wasteland; la botte la landa e la cripta; il gamepad davanti al televisore il platform e lo sparatutto; il
disegno di un cubo dentro un cubo, con la riga del nome vuota, la Soglia. Li mette `tools/casa/casa_oggetti.py`.

## Com'è fatta

`tools/casa` (Blender con Cycles, poi Python): scarica i mobili, costruisce la stanza, calcola la luce dei due stati, la pulisce e
scrive qui i modelli. I mobili sono di Poly Haven, di pubblico dominio: vedi [CREDITS.md](CREDITS.md).
