# Diario di lavoro

Che cosa si è fatto in una sessione, perché, dove sta e come si prova. Le regole di ogni sistema stanno nei documenti
loro (in fondo); qui c'è il filo. La più recente in cima.

## 30 e 31 dicembre 2026

Pepe e Bruno in tutti i mondi, la casa iperrealistica con una porta vera, gli specchi, i modelli letti in sottofondo, la
battaglia della Secca rigiocata da capo a fondo e il viaggio in nave per arrivarci.

### In breve

| Che cosa | Chiesto perché | Come si prova |
| --- | --- | --- |
| Pepe e Bruno in ogni mondo, `/evento` | Vederli dal vivo senza cercarli | `/evento`, poi un pulsante |
| Porta della casa | Le pareti intorno al portale sembravano rovesciate | `/evento casa` |
| Specchi | Non mostravano il sandbox, né funzionavano visti dal prato | `/evento casa`, guardare lo specchio da dentro e da fuori |
| Modelli in sottofondo | Aprire la stanza portava a 14 FPS | Entrare in casa la prima volta |
| Corde, cimitero, kart, finestrella | Gesti poco chiari o sbagliati | `/evento parkour`, `cimitero`, `pista` e le stanze di prova |
| Secca, parte 1 | Il faro puntava e non si scappava più | `tools/secca.sh` |
| Secca, parti 2 e 3 | Rigiocarle e sistemarle | `tools/secca.sh`, poi `/secca 2` e `/secca 3` |
| Viaggio in nave | Si va nella Secca solo a bordo, con l'urlo di Vela | `tools/secca.sh --viaggio` |
| Corda | La nave si avvicina a chi la chiama | `/morsalto`, clic destro sulla corda |
| Attracco | Un comando per fermarsi e ripartire | Al timone, F |
| Secca, seconda revisione | L'abbordaggio non era chiaro, il faro puntava sempre, nave e mostro poco definiti | `tools/secca.sh`, o `/secca abbordo` |
| Scatto | Schivare con la nave | In battaglia, Spazio |
| Varco | La nave chiamata deve uscire dal portale | `/morsalto` |
| Colpo di spada | Consiglio della community: si muoveva anche il braccio sinistro | Una spada in mano, clic |
| Mani nel corpo | Alzando il piccone la mano sinistra passava dentro la pancia | Terza persona, piccone, clic |
| Abitanti spenti | «villagers switched off» in chat | Un mondo con molte botteghe |

### Pepe e Bruno

* **Ogni scena rivista.** Clip loro per lanciare, ripararsi, tossire, correre via e girarsi (`tools/make_famiglia_clips.py`).
  Pepe si presenta una volta sola, in qualunque mondo lo si senta.
* **Parkour.** Due corde sul braccio di una gru: ognuno afferra la sua, dondola e si lascia andare (`mods/miccia/parkour.luau`).
* **Cimitero.** I morti si riscavano la fossa (clip `riscava`, `tools/make_fight_clips.py`). La telecamera che girava di continuo
  nel filmato era colpa dello script che lo girava, non del gioco.
* **Pista.** Il kart esce di muso su una traiettoria che le sue ruote possono fare. La scrive `tools/make_kart_via.py`, insieme
  alla clip: si cambia lì, non a mano.
* **Stanze di prova.** La finestrella sopra la stanza 06 è di un blocco, anche nei mondi già iniziati.

### La casa

* **Porta.** Resta chiusa finché il mondo di là non è arrivato (`core.portal_ready`), poi gira sui cardini. Il portale è piatto,
  quindi non ha più pareti proprie.
* **Non si riapre più da sola.** Chi attraversa per un attimo non è in nessuna delle due stanze: ora il server tiene il portale
  per tre secondi (`kMouthKept` in `src/server/main.cpp`).
* **Specchi.** Mostrano quello che c'è oltre un portale, per due aperture al massimo, e funzionano visti attraverso un portale.
* **Modelli.** Li legge un thread a parte (`src/client/render/model_reader.*`, `model_pictures.*`) e vanno alla scheda a strisce.
  Misurato su questo PC, nel mezzo secondo peggiore: da 4 a 102 FPS. Il fotogramma più lungo è passato da 242 a circa 16 ms.

### La battaglia della Secca

Numeri, tabella di che cosa è cambiato e prove: [`docs/SECCA.it.md`](SECCA.it.md). In due righe: dal faro si scappa virando, il
cerchio azzurro segna sempre il riparo più vicino, e lo schermo dice che cosa fare nel momento in cui serve.

Dopo una seconda partita di Giacomo: il faro cerca a orecchio, l'abbordaggio lo fa chi gioca coi rampini, la nave scatta, la Lanterna
batte la coda mentre affonda e torna da un'altra parte fra ombre false. Regole, numeri e prove nello stesso documento, alla voce
«Seconda revisione». Nave e mostro li scrivono `tools/make_morsalto.py` e `tools/make_lanterna.py` con lo stesso pennello,
`tools/cubes.py`: assi, chiodi, venature. Tutti e due vogliono numpy e PIL, che il Python di sistema qui non ha: si usa quello di
`tools/casa`, `~/.cache/cnp-casa/py/bin/python3`. Nel motore, le trame a pixel restano nitide da vicino se il modello lo chiede, e nel
pannello Video c'è «Bordi smussati».

### Il viaggio, la corda, l'attracco

Come si vede e dove sta ogni pezzo: [`docs/SECCA.it.md`](SECCA.it.md#il-viaggio). File nuovi:

| File | Che cosa fa |
| --- | --- |
| `morsalto/corda.luau` (add-on) | Sul server: dove si ferma la nave, la corda, chi ci sale, l'attracco |
| `morsalto/viaggio.luau` (add-on) | Sul server: la partenza, Vela, il varco, chi viene mandato nella Secca |
| `morsalto/vista.luau` (add-on) | Sullo schermo: corda, varchi, inquadrature della partenza |
| `passaggio.luau` (add-on e `games/secca`) | Quello che c'è fra i due mondi. **Due copie uguali: si cambiano insieme** |
| `games/secca/mods/secca/arrivo.luau` | Sullo schermo: l'arrivo nella nebbia |

Nel motore è cambiata una cosa sola: «In viaggio fra 3 ...» non compare sopra la scena di un mod che ha tolto la barra
(`src/client/main.cpp`). Per questo il client va ricompilato.

### Il colpo di spada

* **Prima persona.** Ogni oggetto usava il gesto del piccone, a due braccia. Le armi hanno ora un fendente loro (`sword_slash` nelle
  `robot*_arms`, `tools/make_sword_arms.py`: si cambia lì, poi si rilancia). Con un blocco o a mani nude si muove solo il braccio
  destro. Piccone, ascia e pala tengono il gesto di prima.
* **Che cos'è un'arma.** Lo dice il danno dato a `register_item`, che dal protocollo 141 arriva al client: il nome non conta, e una
  spada che scava un po' di tutto, come la Promessa del cimitero, resta una spada.
* **Terza persona.** Il colpo durava quanto il clic: con un clic breve la spada si alzava e tornava giù. Ora dura sempre mezzo
  secondo. In movimento le gambe continuano a camminare (clip `<nome>_up`, fatte dal motore quando legge il modello).
* **Chi si ferma.** Visto da un altro, un corpo camminava sul posto o restava nella posa del salto per mezzo secondo.

### Le mani attorno al corpo

* **La causa.** Fra una clip e l'altra il motore mescola le rotazioni per 0,2 s, per la via più corta: dal fianco al manico del piccone
  quella via è la pancia. Non era un difetto delle clip, e capitava con molte coppie (arco, scivolata, nuoto, armi da fuoco).
* **La correzione** sta in `src/core/media/arm_way.cpp`. Leggendo un modello si misurano busto e braccia; quando comincia un passaggio
  si guarda se una mano entrerebbe, e si cerca il giro più piccolo del braccio che la tiene fuori. Il giro resta lo stesso fino alla
  fine del passaggio. Costa circa un decimo di millisecondo (fra 0,06 e 0,15), solo quando la clip cambia.
* **Quanto vale.** Su 133 corpi e 158.208 passaggi, quelli che entravano di oltre 1,5 cm sono scesi da 13.272 a 632. Il più ostinato è
  il cavaliere, per l'armatura larga. La prova è `ctest -R arm_way`; con `--all` elenca i passaggi rimasti.
* **Quello che resta** è nelle clip stesse. `spin_slash` (solo ARPG) fa passare la mano destra nel fianco per 0,04 s.

### Gli abitanti spenti

Ogni bottega senza edificio cercava un lotto, tutte nello stesso tick: con molte botteghe si superava il limite di lavoro di un gestore
e il motore spegneva la mod. Ora `find_lot` (`mods/villagers/land.luau`) è una coda che lavora a pezzi, legge ogni colonna una volta sola
e avverte con una funzione quando ha trovato. **Regola per le mod:** una ricerca lunga nel tick va divisa in pezzi.

### Difetti trovati provando, e perché

Vale la pena ricordarli: quasi tutti tornerebbero.

* **Un clic fa due cose.** Il clic destro su Nina prendeva anche la corda, perché il server la provava a ogni clic. Corda e timone
  ora hanno due messaggi diversi (`rope`, `use`).
* **`ev.cancel` in `core:input` ferma gli altri ascoltatori.** Un secondo ascoltatore dello stesso mod non sente niente: i clic
  passano tutti da quello di `init.luau`.
* **Dopo `core.player_place` la posizione letta è ancora la vecchia, per qualche tick.** Così chi scendeva veniva riportato sul
  ponte, e due arrivi insieme finivano uno dentro l'altro. Va ricordato chi si è appena spostato.
* **Un posto a sedere sta al massimo a 8 blocchi** dal centro di chi porta (`Ride::kMax`): oltre, `core.craft.seat` rifiuta.
* **La nave non si ferma al centimetro.** Un punto buono per la corda ha posto anche tutto intorno.
* **Nei mod non c'è `os`.** Per misurare un costo si legge `mods ... (worst N)` nel log del server. Un mod che dà errore si spegne
  e basta: cercare `disabled` nel log.
* **Una scena si guarda a grandezza piena, non solo a miniature.** Nell'urlo Vela era di profilo dietro la ruota del timone, e il viso
  non si vedeva: se n'è accorto Giacomo. Uscendo dalla cabina era anche senza occhi né bocca: il viso di un personaggio lo mette il
  mod che lo crea (`faces.luau`), e la nave non lo faceva.
* **Chiamata a prua, Vela restava ferma** fra un barile e la murata. Il primo passo del percorso ora può essere in diagonale (`crew.luau`).
* **Una rampa invisibile davanti al primo riparo.** `layout.luau` spianava le costole del dorso e prendeva per costola anche il piede di
  un albero. Adesso ciò che è più alto della cella verso il centro non è dorso. Se si rifà il mostro, rigiocare la parte a piedi.
* **Fare rumore conveniva.** Il faro si voltava piano: chi sparava di continuo rompeva le catene in 24 secondi, chi si nascondeva in
  130. Ora si volta tanto più in fretta quanto più forte è il rumore. Non bastava: guardava dove il rumore era stato, e a vele
  piene si restava sempre un passo avanti alla luce. Finché il rumore dura, ora il punto ascoltato segue la nave. E dopo ogni
  morso i cannoni tacciono cinque secondi: prima il faro perdeva la nave per tre, e in quel tempo si sparava gratis.
* **Le ombre false c'erano, ma alle spalle.** Un effetto fuori dall'inquadratura non esiste: la prima si mette davanti alla prua.
* **Le due navi non erano uguali.** Il timone stava sul tetto della cabina nella Secca e sul ponte nell'add-on. Se n'è accorto
  Giacomo: ora la nave è una, col timone a poppa e due scale.
* **Le scatole solide della nave si spingevano fra loro.** Il motore separa due veicoli che si toccano: vicine pochi centimetri,
  scale e murate si scostavano fino a 6 metri. Ora sono montate sullo scafo (`core.craft.mount`) e non si scostano.
* **Chi saliva le scale con la nave in virata cadeva fra un gradino e l'altro.** Il client portava il corpo solo finché stava sopra
  la stessa scatola. Ora in aria vale anche quella accanto (`stood_on` in `src/client/main.cpp`).
* **Scendere con la nave contava come cadere.** Il server vede solo le altezze di chi sta in piedi: dopo 23 blocchi di discesa il primo
  gradino uccideva. Ora su un veicolo la caduta finisce quando lo si tocca (`session.cpp`, con un controllo in `session_test`).
* **Un modello ha al massimo 16384 facce**, e le vele della Morsalto ci sono vicine a tutti i livelli: una corda in diagonale ne costa
  tante quante i suoi cubi. Se si supera, `make_morsalto.py` si ferma e quel modello non viene scritto: guardare l'esito.
* **Rimettere qualcuno a bordo di una nave in corsa** vuol dire metterlo dove la nave sarà fra due decimi, non dov'è (`LEAD`).
* **Una media nasconde gli scatti.** Per un calo di FPS si contano i fotogrammi sopra 16, 33 e 100 ms.

### Che cosa si è provato

* Il viaggio intero, da soli e in due, con un secondo giocatore che guarda da terra; il salto con un clic; la Secca che non si apre.
* L'urlo di Vela uscita dalla cabina, già al timone, chiamata da prua, e con un giocatore fermo dove lei si mette.
* La chiamata dal bosco, dal prato, dalla cima degli alberi, da sotto la tettoia del punto di partenza e nelle Backrooms.
* Attracco e ripartenza con F e con i comandi; corda in salita e in discesa.
* Le tre parti della battaglia con un pilota automatico, fino all'ultimo cuore.

**Non provato:** più di due giocatori insieme; il viaggio su Android e su Windows; la voce di Vela, che nel viaggio non parla (si
sentono l'urlo e lo squarcio, le frasi sono scritte).

### Ancora aperto

* La difficoltà della battaglia dopo la seconda revisione: da giudicare.
* Il ritorno dalla Secca è quello di prima, senza scena: Vela riporta a casa chi glielo chiede.
* Gesti per Pepe e Bruno mentre parlano: proposta, non fatta.
* L'idea che i mondi siano cresciuti intorno alle cose della casa: in [`docs/STORY.it.md`](STORY.it.md), da confermare.
* `/go` subito dopo l'arrivo in una stanza può rispondere «Could not go to», e poco dopo funziona. Visto nella Secca, causa non
  trovata.
* Niente è pubblicato su GitHub.

### Dove sta il resto

| Argomento | Documento |
| --- | --- |
| Che cosa cambia per chi gioca | [`CHANGELOG.it.md`](../CHANGELOG.it.md) |
| Comandi | [`docs/COMMANDS.it.md`](COMMANDS.it.md) |
| Portali piatti, `core.portal_ready`, specchi, viaggi mostrati da un mod | [`docs/MODDING.it.md`](MODDING.it.md) |
| Secca, viaggio, corda, attracco | [`docs/SECCA.it.md`](SECCA.it.md), [`games/secca/README.it.md`](../games/secca/README.it.md) |
| Trama e personaggi | [`docs/STORY.it.md`](STORY.it.md) |
| La nave e i personaggi come add-on | `README.it.md` del repository degli add-on |
