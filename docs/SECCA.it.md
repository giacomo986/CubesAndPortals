# La Secca e la Lanterna

La sentinella dell'entità finale che si sconfigge con Vela. Mondo: `games/secca` (`tools/secca.sh`).

## Deciso da Giacomo (25 dicembre 2026)

* La sentinella di Vela è **la Lanterna**, e Vela ha una **colpa segreta**: quella notte era lei di vedetta,
  ed è stata lei a dire di seguire la luce.
* I concept: la battaglia in tre parti (luce, abbordaggio, buio) deve avere la stessa aria di quelle immagini.
* **Il camice da scienziato** (fino al 28 dicembre era una giacca) con le maniche troppo lunghe è l'indizio che prepara l'ultima forma di Tetrakar: chi ha salvato
  Vela non era il giocatore, ma la copia più alta dell'ingegnere. (26 dicembre)

## Proposte, da approvare

* Tutte le battute, il nome «Secca», «Nonno» e la madre fra le voci.
* Il faro riacceso come guida, e il pezzo della macchina incastrato nella lente (`secca:chiave_faro`).
* Numeri: tre catene da quattro colpi, cinque colpi al cuore, tempi del fascio e delle cariche; i tasti.

## Il viaggio

I portali non raggiungono la Secca, la Morsalto sì. Nel sandbox (add-on `morsalto`) si parla con Nina, la vedetta, a
prua: parte chi è sul ponte (`core.room_send`). Al ritorno ci pensa Vela, con la risposta "Riportami a casa.", prima
della battaglia e dopo il finale; riporta solo chi glielo chiede, nel punto d'arrivo del sandbox. Per ora parte
chiunque abbia la nave, senza aver fatto prima altro. Battute di Nina e di Vela sono proposte di Claude, da giudicare.
Si prova con `tools/secca.sh --viaggio`.

## Buchi lasciati apposta

* **L'entità finale non è nominata** da nessuno nella Secca. Il nome è deciso, Tetrakar (26 dicembre 2026); l'ultima forma pure (la copia più alta dell'ingegnere, allungata), e qui non si anticipa.
* `secca:chiave_faro` è la terza delle chiavi che il laboratorio vuole per l'ultimo atto (`finale.luau`, decimo braccio).
  Nel sandbox non si vede nella borsa, che non la conosce: resta da parte e ricompare in laboratorio.
* Il client e `tools/track.sh` rifanno il terreno di una partita salvata quando cambia `layout.luau`, non `schiena.luau`.

## Come è fatta

* La nebbia, il cono del faro con le ombre e i fuochi sono del motore: `core.mist`, `core.mist_beam`,
  `core.mist_shade`, `core.mist_light` (`docs/API.md`).
* La nave si governa sulla macchina di chi gioca e dice al server dov'è; intanto il corpo sta fermo sotto a tutto.
  Non è fatta di blocchi. Dove si cammina ci sono blocchi invisibili sotto i modelli.
* I modelli li scrivono `tools/make_lanterna.py`, `tools/make_morsalto.py` (la nave e i relitti) e
  `tools/make_secca_ships.py` (Vela e l'equipaggio, dagli add-on), i suoni `tools/make_secca_sounds.py`, le trame `tools/make_secca_textures.py`.
* Nel mondo non nasce nessun'altra creatura.
* Mentre Vela aspetta, il ponte è fatto di blocchi e non può muoversi: si muove il mare con tutto quello che ha sopra,
  e la nave solo quanto reggono i piedi. Vele e bandiere hanno ossa proprie (`tools/make_morsalto.py`).
* I volti sono pezzi indossati (`core.mob_wear`): serve un motore con il commit 812d2aaf, prima non si disegnavano.

## I pezzi della Morsalto

Chiesto da Giacomo il 27 dicembre 2026: nave rifatta, più dettagliata, senza facce che sfarfallano e scomposta in parti
da potenziare. Sono sei, ognuna a tre livelli, e stanno bene insieme in qualunque combinazione: un cubo appartiene a una
parte sola (`OWNS` in `tools/make_morsalto.py`), quindi due facce non coincidono mai. Aspetto ed effetti sono una
proposta di Claude, da giudicare; numeri in `pezzi.luau`.

| Parte | 1 (com'è adesso) | 2 | 3 | In battaglia, per livello |
| --- | --- | --- | --- | --- |
| `scafo` | legno rattoppato | cintura di ferro | legno scuro, vene di cristallo | un punto di danno in meno per colpo (mai sotto uno) |
| `vele` | pezze | a strisce, col teschio, una vela in più per albero | tela blu orlata di cristallo | velocità massima 12,5 / 14 / 15,5 |
| `cannoni` | cinque per lato, di ferro | doppi, di bronzo | di cristallo | ricarica 1,15 / 1 / 0,85 s; al terzo la catena prende due colpi |
| `motori` | due | tre, eliche in un cerchio | di cristallo | accelerazione e virata +20% per livello |
| `prua` | teschio | sperone e zanne | corna e corona | respiro fra due urli 6,5 / 5,5 / 4,5 s |
| `cabina` | una lanterna | tre lanterne e cannocchiale | stella di cristallo | la luce ti trova più piano: 100 / 85 / 70% |

`/secca pezzo cannoni 3` (o `tutti`) li prova; il livello resta salvato per tutto il server. Nel sandbox `/morsalto pezzo` fa lo
stesso con la nave volante: lì contano vele (velocità) e motori (spinta). I livelli sono gli stessi
nei due mondi: li tiene `mods/shipyard`, che sta in entrambi.

Come si guadagnano, deciso da Giacomo il 27 dicembre 2026: con i materiali raccolti. A bordo della Morsalto nella sandbox,
clic destro su Ferro: un pannello mostra i sei pezzi, che cosa dà il livello dopo e che cosa costa in assi, lingotti di
ferro e schegge di ametista (costi in `morsalto/works.luau` degli add-on, proposti da Claude). I livelli valgono per tutto
il server.
