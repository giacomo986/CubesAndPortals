# La wasteland di Tobia

*[Read in English](README.md) · [Leia em português](README.pt.md)*

Il mondo dello sposo maledetto (`docs/SPOSI_E_ORCO.it.md`): un deserto sotto una tempesta di sabbia,
con una strada mezza sepolta che va a nord. Una mod, `mods/wasteland`: `layout.luau` il luogo,
`predoni.luau` i Moltiplicati, `invitati.luau` il Meccanico, i corrotti e la prima missione,
`hud.luau` lo schermo.

## Come arrivarci

Il suo cancello è sulla piazza, a 90.5 21 26.5: lamiere e pneumatici. Oppure `tools/wasteland.sh`,
che apre un sandbox con il portale davanti a dove si nasce.

## Cosa c'è, lungo la strada

* L'aereo capovolto del **Meccanico** (z 74, a sinistra), la stazione di servizio (128), l'autobus
  degli invitati sotto la duna (172), quattro rottami (da 206 a 292), il **forte dei Moltiplicati**
  (330) e la chiesetta delle nozze (440). Intorno dune, canyon rossi, relitti, ossa, pali del telegrafo.
* **I Moltiplicati**: predoni, tutti lo stesso uomo. Sono vivi: a un quarto della vita lasciano i
  rottami e scappano.
* **I corrotti**: gli invitati che la frattura ha guastato per sempre. Non si salvano, si eliminano.
* **I rottami**, la moneta: il Meccanico ti rattoppa (10) e vende chiavi inglesi (6).
* **La lista degli invitati**, la prima missione: la lista è in fondo all'autobus (clic destro); ogni
  invitato ripete una frase, e chiamarlo col nome giusto lo smaschera. Il nome sbagliato chiama due
  predoni. Finiti tutti e quattro, una luce segna la chiesa.

Qui non si scava né si costruisce.
`/wasteland meccanico | autobus | ospite N | forte | chiesa | spurgo | fila | palo | tamburino | trainati | casellante | rottami | nemici | capo` (admin).

## Le compagnie della strada

Sei nemici con una sfida propria (`banda.luau` la parte in comune, `incontri.luau` dove si incontrano). La prima volta il primo dei due
è solo, poi arriva quello che lo complica. Sono contati (`conta.luau`): chi è battuto non torna più, nemmeno riaprendo il gioco.
`/wasteland nemici` dice quanti ne restano e li rimette tutti. I vivi si arrendono, i corrotti si eliminano; tutti lasciano rottami.

* **Lo Spurgo** (strada sepolta, corrotto): sputa olio dove stai. Su una pozza vecchia scivola anche lui, ed è il momento di
  colpirlo. La chiave inglese battuta a terra (clic destro) fa una scintilla. Finito senza fuoco lascia una **tanica** da versare.
* **La Fila** (strada sepolta, corrotta): sedili d'autobus che camminano. Si smonta dalla coda; un sedile colpito fuori ordine salta in
  testa e la fa correre. Il pulsante della fermata è sull'ultimo (clic destro). Il fuoco la prende dove tocca.
* **Il Palo** (forte, vivo): un riflesso attraversa la sabbia, si ferma su di te e parte lo sparo. All'ombra non ti trova. Due cavi
  tagliati su tre e viene giù. Se resta senza compagni si arrende da solo.
* **Il Tamburino** (forte, vivo): finché suona, i Moltiplicati attaccano tutti insieme sul colpo. Zittito, non sanno che fare.
* **I Trainati** (strada aperta, vivi): due moto e una catena tesa. Accucciati, salta, o mettici in mezzo un palo.
* **Il Casellante** (strada aperta, corrotto): sbarra bassa da saltare, alta da schivare accucciati, verde per passare. La lamiera non
  sente niente: pagalo (un rottame, clic destro) e apre la finestra. Anche una catena fra le gambe lo apre.

## Cosa manca

Il boss (il Divoratore di strade), Tobia, i veicoli, le altre quattro missioni.
