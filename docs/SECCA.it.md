# La Secca e la Lanterna

La sentinella dell'entità finale che si sconfigge con Vela. Mondo: `games/secca` (`tools/secca.sh`).

## Deciso da Giacomo (25 dicembre 2026)

* La sentinella di Vela è **la Lanterna**, e Vela ha una **colpa segreta**: quella notte era lei di vedetta,
  ed è stata lei a dire di seguire la luce.
* I concept: la battaglia in tre parti (luce, abbordaggio, buio) deve avere la stessa aria di quelle immagini.
* **La giacca** con le maniche troppo lunghe è l'indizio che prepara l'ultima forma di Tetrakar: chi ha salvato
  Vela non era il giocatore, ma la copia più alta dell'ingegnere. (26 dicembre)

## Proposte, da approvare

* Tutte le battute, il nome «Secca», «Nonno» e la madre fra le voci.
* Il faro riacceso come guida, e il pezzo della macchina incastrato nella lente (`secca:chiave_faro`).
* Numeri: tre catene da quattro colpi, cinque colpi al cuore, tempi del fascio e delle cariche; i tasti.

## Buchi lasciati apposta

* **Come ci si arriva dal sandbox.** I portali non raggiungono la Secca, la Morsalto sì: manca il viaggio.
* **L'entità finale non è nominata** da nessuno nella Secca. Il nome è deciso, Tetrakar (26 dicembre 2026); l'ultima forma pure (la copia più alta dell'ingegnere, allungata), e qui non si anticipa.
* `secca:chiave_faro` per ora è solo un oggetto: non apre niente.

## Come è fatta

* La nebbia, il cono del faro con le ombre e i fuochi sono del motore: `core.mist`, `core.mist_beam`,
  `core.mist_shade`, `core.mist_light` (`docs/API.md`).
* La nave si governa sulla macchina di chi gioca e dice al server dov'è; intanto il corpo sta fermo sotto a tutto.
  Non è fatta di blocchi. Dove si cammina ci sono blocchi invisibili sotto i modelli.
* I modelli li scrivono `tools/make_lanterna.py` e `tools/make_secca_ships.py` (che parte dalla Morsalto degli
  add-on), i suoni `tools/make_secca_sounds.py`, le trame `tools/make_secca_textures.py`.
* Nel mondo non nasce nessun'altra creatura.
* Mentre Vela aspetta, il ponte è fatto di blocchi e non può muoversi: si muove il mare con tutto quello che ha sopra,
  e la nave solo quanto reggono i piedi. Vele e bandiere hanno ossa proprie (`windy` in `tools/make_secca_ships.py`).
* I volti sono pezzi indossati (`core.mob_wear`): serve un motore con il commit 812d2aaf, prima non si disegnavano.
