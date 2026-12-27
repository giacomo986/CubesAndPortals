# La wasteland di Tobia

*[Read in English](README.md) · [Leia em português](README.pt.md)*

Il mondo dello sposo maledetto (`docs/SPOSI_E_ORCO.it.md`): un deserto sotto una tempesta di sabbia,
con una strada mezza sepolta che va a nord. Una mod, `mods/wasteland`: `layout.luau` il luogo,
`predoni.luau` i Moltiplicati, `invitati.luau` il Meccanico, i corrotti e la prima missione,
`buggy.luau` il buggy, `inseguimento.luau` e `corsa.luau` l'inseguimento (la parte del server e quella dello schermo),
`tobia.luau` lui nella chiesetta, `hud.luau` lo schermo.

## Come arrivarci

Il suo cancello è sulla piazza, a 90.5 21 26.5: lamiere e pneumatici. Oppure `tools/wasteland.sh`,
che apre un sandbox con il portale davanti a dove si nasce.

## Cosa c'è, lungo la strada

* L'aereo capovolto del **Meccanico** (z 74, a sinistra), la stazione di servizio (128), l'autobus
  della carovana sotto la duna (172), quattro rottami (da 206 a 292), il **forte dei Moltiplicati**
  (330), la chiesetta (440) e, da 500 in poi, la strada larga; a sinistra, dopo la chiesetta, il vecchio autodromo dei Moltiplicati. Intorno dune, canyon rossi, relitti, ossa, pali del telegrafo.
* **I Moltiplicati**: predoni, tutti lo stesso uomo. Sono vivi: a un quarto della vita lasciano i
  rottami e scappano.
* **I corrotti**: i passeggeri della carovana che la frattura ha guastato per sempre. Non si salvano, si eliminano.
* **I rottami**, la moneta: il Meccanico ti rattoppa (10) e vende chiavi inglesi (6).
* **La lista dei passeggeri**, la prima missione: la lista è in fondo all'autobus (clic destro); ognuno
  ripete una frase, e chiamarlo col nome giusto lo smaschera. Il nome sbagliato chiama due
  predoni. Finiti tutti e quattro, il Meccanico ha pronto il **buggy**.

Qui non si scava né si costruisce.
`/wasteland meccanico | autobus | ospite N | forte | chiesa | buggy | pesa N | tobia | arpione N | autodromo N | velo | chiesetta | spurgo | fila | palo | tamburino | trainati | casellante | catena | rottami | nemici | capo` (admin).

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
* **I Trainati** (strada aperta, vivi): due moto e una catena tesa, ognuna guidata per conto suo. A piedi: la corsia rossa dice dove passano; accucciati, salta, o mettici in mezzo un palo. Ogni due cariche ti girano intorno con la catena bassa (salta), poi rifiatano: è il momento di colpirli. Sul buggy ti affiancano e tirano la catena: spallate o arpione.
* **Il Casellante** (strada aperta, corrotto): sbarra bassa da saltare, alta da schivare accucciati, verde per passare. La lamiera non
  sente niente: pagalo (un rottame, clic destro) e apre la finestra. Anche una catena fra le gambe lo apre.

Un predone su tre, e Mirella, ha una **catena** (`frusta.luau`, `catene.luau`): striscia per terra, si ferma a tre passi, la fa girare sopra la
testa e la abbatte lungo la striscia rossa. Di lato non prende, e mentre la raccoglie è scoperto. A un quarto della vita i predoni si arrendono e
scappano: contano già come battuti, i rottami sono già presi, non c'è altro da fare. `/wasteland catena` ne porta due.

## La pesa dei camion: il primo incontro con Tobia

Fra il forte e la chiesetta, a sinistra della strada, un signore elegante si sta pesando. Cerca una ruota di scorta e non dice come si chiama.
Lui non si può ferire; quello che gli succede si vede qui per intero, prima di inseguirlo:

| | |
|---|---|
| Il primo colpo | mentre parla, un predone lo prende alle spalle. Lui ride, e ne resta uno in più |
| Ancora uno | altri predoni corrono a colpire **lui**, per diventare di più. Ogni colpo, anche i tuoi, fa due o tre copie, che se la prendono con chi trovano, te o i predoni (un abbraccio o un salto; il rosso per terra è sempre per te, ma ci può finire anche un predone). Ce ne stanno fino a venti e si disfa dopo un po'. E accende una luce della pesa: è la sua risata, che da sola scende. Ferma i predoni |
| Il lanciafiamme | un predone brucia lui e tutto quello che c'è in quella direzione: finché dura, ogni quinto di secondo esce una copia in fiamme. Abbattuto, il serbatoio fischia e scoppia: conviene allontanarsi, e farci restare gli altri |
| Tutti quanti | a cinque luci, o quando l'ultimo predone gli tira il tubo, le copie si montano sulle spalle: un gigante di oltre sei metri, con lui seduto in cima che ride. Si butta giù colpendo i due che fanno da piedi, tre volte. Pesta, spazza col braccio, lancia una copia; a ogni crollo quattro di loro si rialzano e continuano per conto proprio; perso un braccio, ride così forte che l'onda va saltata. Più colpi ha preso lui, più il gigante resiste |

Poi si rialza, si sistema il papillon, chiede scusa e se ne va facendo rotolare la ruota. Chi cade ricomincia da dove era arrivato. Solo dopo lo
si trova accanto al suo mezzo, e si ricorda di te.

`/wasteland pesa` porta lì prima che cominci, `/wasteland pesa 2` ai predoni, `/wasteland pesa 3` al gigante. File: `pesa.luau` (server), `colosso.luau`
(lo schermo), le clip `pesa_*`, `copia_*` e `gig_*` in `tools/make_buggy_clips.py`.

## Il buggy e l'inseguimento a Tobia

Il **buggy** sta nel cortile del Meccanico. G per salire e scendere, W e S gas e freno, Maiusc il nitro, clic sinistro l'arpione. Il mouse gira la
telecamera tutto intorno mentre si guida; lasciato fermo, dopo un paio di secondi torna dietro. Dove lo
si lascia, resta; riaprendo il gioco è di nuovo nel cortile.

L'**arpione** sta su una torretta, sul tetto, e spara sempre. Quattro angoli gialli segnano chi prenderebbe: quello più vicino al mirino, se si
mira con il mouse; se no, il più vicino a dove punta il buggy. Agganciato, lo si trascina, e ogni metro di strada gli costa vita, fino all'ultima. Se ne possono tirare tre per volta; da fermi, dopo
un po' si liberano. Il Palo viene giù dalla coffa, il Tamburino dal tetto, la Fila perde un sedile per colpo, i Trainati si tirano dietro il
compagno. Al Casellante il primo arpione prende le gambe e lo fa aprire, il secondo porta via l'uomo.

Con Tobia alleato, lui siede sul cuscino dietro: si tiene alla gabbia, si piega nelle curve, e quando c'è una corda tesa gira la manovella dell'argano.

Oltre la chiesetta la strada si allarga, e non finisce più. Lì c'è Tobia, in piedi accanto al suo mezzo. Ci si parla: non vuole saperne, sale e
parte. Non scappa dalle nozze, ne era contento: il Divoratore di strade l'ha inghiottito con la carovana, e adesso corre a un appuntamento
che non ricorda più e non vuole passeggeri, perché chi era con lui è stato mangiato. Lo si insegue in buggy, e se lo si perde lo si ritrova più avanti. Il suo
**carrozzone**: mezza cabina d'autobus, un vomere, il motore di un aereo.
Ha tre anelli rossi, e in ognuno va un arpione. Preso l'anello, si resta vicini con la corda tesa finché la barra non si riempie.

| Anello | Che cosa lo difende |
|---|---|
| dietro | quello che cade dal carrozzone: ruote, bidoni, rottami, una palla di ferro in fondo a una catena. Il rosso a terra dice dove |
| a sinistra | due Moltiplicati sui tricicli (arpione o spallata), e le sbandate del carrozzone |
| a destra | Tobia, che ci passeggia davanti. Colpito, ride e lascia una copia sulla strada: si aspetta che si sposti |

Gli arpioni messi restano. Chi si ribalta riparte da lì dietro. Con tre arpioni il carrozzone si ferma, ed è il buggy a trascinarlo
fino alla chiesetta: Tobia è legato lì, e ride ancora. Il velo di Lisandra, preso nella cripta allagata del cimitero, lo fa smettere
(prima di averlo preso non serve). Consegna l'anello per lei, e arriva la Morte.

`/wasteland tobia` riporta a prima che parta, `/wasteland arpione N` comincia dall'arpione N (4 è il traino), `/wasteland chiesetta` dalla scena del velo, `/wasteland velo` dà solo il velo.

## Il Gran Premio dei Moltiplicati

Missione secondaria, appena si ha il buggy. A sinistra della strada, dopo la chiesetta, c'è un vecchio **autodromo**: due giri contro tre tricicli, tutti
guidati dallo stesso uomo, che non sa mai se ha vinto. Sulla sabbia, oltre i cordoli, il buggy va più piano, e oltre le gomme a metà velocità; dopo quattro secondi sulla
sabbia, o due e mezzo oltre le gomme, si viene rimessi in pista e si resta fermi,
da 2 a 4 secondi, di più ogni volta. Chi si incastra preme **N** e torna nel punto più vicino della pista, fermo per un secondo e mezzo. Chi scende si ritira.

**Tre coppe**, ognuna più dura della precedente (più bombe, che scoppiano più largo: 3, 4 e 5 metri; attese più corte, avversari più veloci). Il **bronzo** dà 25 rottami e una marmitta che fa andare
il buggy più forte per sempre; l'**argento** 40 rottami e un verricello che rende la fionda più forte; l'**oro** 80 rottami, e la coppa viaggia sul buggy.
Quelle vinte stanno accanto a chi dà il via. Poi resta il proprio record da battere, uno per coppa.

- **Il rampino degli avversari**: prendono di mira chi è davanti (una fila di luci rosse, per quasi un secondo: chi scarta non viene preso), poi per due
  secondi si fanno tirare e lo rallentano. Può toccare al giocatore o a un altro di loro. Una sterzata secca o il nitro spezzano la corda prima, e chi la
  teneva sbanda.
- **La fionda**: l'arpione su chi è davanti fa lo stesso per il giocatore. Dopo due secondi, o sparando di nuovo, la corda si stacca e si parte di scatto.
  Su chi è di fianco o dietro manda in testacoda.
- **I tre**: il rosso sperona (suona, si accende di rosso e punta), il giallo usa sempre il rampino, il blu lascia chiazze d'olio.
- **Il pubblico**: gli abitanti delle wasteland lanciano bombe dal bordo, dove sta per passare qualcuno; il cerchio rosso dice dove cadono. Chi c'è dentro
  rallenta, il giocatore si fa anche male, ma non muore mai. Un arpione alla bomba in volo, o a chi l'ha in mano, la manda a chi segue. Si possono anche
  trascinare o investire; alla corsa dopo ci sono di nuovo.
- **La scorciatoia**: prima dell'ultima curva, a sinistra, un passaggio fra i rottami: più corto di una trentina di metri, stretto, e con gente sui muri che
  tira solo al giocatore.

Codice: `gara.luau` (la corsa), `pista.luau` (rampini, bombe, i tre caratteri, la fionda; le tre coppe in `LEVELS`), `pubblico.luau` (schermo), `L.short` in
`layout.luau` (la scorciatoia).

`/wasteland autodromo` porta lì con il buggy; `/wasteland autodromo bronzo`, `argento` o `oro` direttamente in griglia.

## Tobia alleato e il Divoratore di strade

Rinsavito, Tobia ha un'idea: sa fare una cosa sola, farsi picchiare e restare in uno di più, e là fuori c'è qualcuno di abbastanza grosso.
Si parla con lui nella chiesetta, si prende il buggy (lui sale dietro) e si corre sulla strada larga. Il **Divoratore di strade** è un verme
di camion, cisterne e un autobus, lungo quasi duecento metri. Ogni colpo è segnato in rosso a terra.

| Fase | Che cosa si fa |
|---|---|
| La caccia | esce dalla sabbia dove si accende un cerchio rosso e corre di fianco alla strada. Un arpione in ognuna delle quattro cisterne, corda tesa finché si strappa. Soffia fuoco di lato e sbanda |
| L'arrembaggio | Tobia è sul suo dorso e si fa colpire. Ogni colpo lascia una copia, che cammina fino a un motore: l'arpione tiene lontani i bracci. Cinque copie dentro e tossisce |
| La bocca | insegue il buggy (c'è uno specchietto) fino a una gola troppo stretta per lui. Incastrato, sputa rottami e ventagli di fuoco; quando Tobia gli tiene aperta la bocca, un arpione al cuore e si tira. Tre volte. Tobia non sta mai fermo: si appende al labbro mentre il mostro sputa, si accuccia su una lama mentre soffia fuoco, e per tenere aperta la bocca fa due torri di sé stesso, sei per parte |

Non si muore: chi si ribalta riparte dalla stessa fase, e le cisterne strappate restano strappate. Battuto, lascia la chiave della wasteland,
si spengono dieci anime e alla stazione torna il petrolio. Tobia resta qui, uno solo.

`/wasteland divoratore N` comincia dalla fase N (4: già incastrato nella gola).

## In più giocatori

Una conversazione della storia la sente anche chi è vicino (entro 9 nodi da chi parla): stesse battute, stesse risposte sullo
schermo, col nome di chi sta scegliendo. Quello che ne viene, un oggetto o una tappa della storia, va a tutti quelli che erano lì.
Le battute le fa scorrere chi ha cominciato, ma un po' più piano; se per 15 secondi non risponde può farlo chiunque, e se se ne va
la conversazione passa a chi è più vicino. Chi arriva a metà si unisce da quel punto. Le tappe dei due mondi (`core.storage`) sono
di tutto il server, anche per chi non c'era (`talk.luau`, uguale nei due mondi).

Quando Tobia è stato trainato alla chiesetta, e quando il Divoratore di strade è sconfitto, tutti quelli che sono sulla strada larga
vengono portati alla chiesetta insieme, in buggy o a piedi; non chi sta correndo il Gran Premio, né chi è ancora prima della
chiesetta (`to_church` in `buggy.luau`).

## I segni sopra le teste

Un punto esclamativo dorato sta sopra chi ha una missione nuova da dare, un punto di domanda sopra chi fa andare avanti quella in corso
(`mods/marks`; quando, lo dice il file di ogni personaggio, tramite `segni.luau`, uguale nei due mondi).

## Cosa manca

Il carburante, le altre quattro missioni.
