# Il cimitero di Lisandra

*[Read in English](README.md) · [Leia em português](README.pt.md)*

Il mondo della sposa maledetta (`docs/SPOSI_E_ORCO.it.md`): un cimitero sotto una notte viola che non
passa. Una mod, `mods/cimitero`: `layout.luau` il luogo, `monsters.luau` i morti, `stile.luau` il
grado del combattimento, `duello.luau` le mosse del giocatore, `lottatori.luau` come combattono gli
scheletri, `regia.luau` la telecamera e i tasti, `anime.luau` il Becchino e la prima missione, `hud.luau` lo schermo.

## Come arrivarci

Il suo cancello è sulla piazza, a 90.5 21 41.5: pietra scura fra due lapidi. Oppure
`tools/cimitero.sh`, che apre un sandbox con il portale davanti a dove si nasce.

Si arriva in una **cripta**, in prima persona. Sull'altare c'è una **pala** da becchino; una scala porta su,
e passata la porta la telecamera esce dagli occhi e diventa quella di una regia.

All'uscita dalla cripta la telecamera esce dagli occhi e si alza alle spalle in un movimento solo; rientrando fa il contrario.

## Come si combatte

Da qui in poi è un gioco d'azione in terza persona: la telecamera sceglie l'inquadratura di ogni luogo, e il
mouse la gira dove si vuole: da allora resta dove la si è messa. Il mouse resta nella finestra (Esc lo libera).

| Tasti | Mossa |
|---|---|
| WASD | muoversi, secondo l'inquadratura |
| mouse | girare la visuale |
| Clic sinistro | tre colpi in fila, a terra e in aria; W, S, A, D tenuti durante i colpi li cambiano (sotto) |
| Maiusc tenuto, X | mirare a un nemico, passare a un altro |
| Mira + W + clic | affondo, rompe la guardia |
| Mira + S + clic | montante, lancia in aria (tenuto: si sale con lui) |
| In aria, S + clic | campana a morto, giù di schianto |
| Spazio | salto, doppio salto, rimbalzo sulla testa di un nemico |
| Ctrl | scatto dove si tiene il tasto, anche in aria (una volta per salto); non protegge, quello lo fa la schivata |
| Mira + A, D o S + spazio | schivata: al momento giusto vale stile |
| Clic destro tenuto | lumi da lontano |
| G | provocare |
| C, con W, S, A, D | il guanto demoniaco, per chi l'ha trovato (sotto) |

Il primo colpo è sempre lo stesso; il tasto tenuto mentre si continua decide il secondo e il terzo, e si possono
mescolare. Un tasto premuto un attimo dopo il clic vale ancora. Una serie diversa dalle ultime tre vale stile in più.

| Tasto | A terra, 2° colpo | A terra, 3° colpo | In aria, 2° colpo | In aria, 3° colpo |
|---|---|---|---|---|
| nessuno | rovescio | spaccapietra, respinge | vortice, tutto intorno | a piombo, lo pianta a terra |
| W | raffica, quattro punte | affondo, rompe la guardia | freccia, lo porta con sé | cometa, lo scaglia sugli altri |
| S | falciata, li atterra | montante, lancia in aria | campana a morto | campana a morto |
| A, D | mulinello, spostandosi di lato | mezzaluna, li sbalza via | ruota, quattro tagli | rilancio, di nuovo su tutti e due (una volta per salto) |

In aria il primo colpo è il volo; un quarto clic è la campana a morto. Finché si colpisce si resta sospesi, e così il
nemico. Dopo il rilancio la serie ricomincia da capo.

**Le armi arrivano una alla volta.**

* **La pala**, dall'inizio: colpi lenti, il doppio di quelli della spada. Badilata, manrovescio e «seppellisci», che rompe la
  guardia; con W la vangata, che la rompe anche lei e respinge; con S lo sterro, che lancia in aria. In aria solo la fossa, di
  schianto. Affilata dal Becchino, un terzo di danno in più. Dove la **terra è smossa** la pala scava, e sotto c'è
  qualcosa: sono sei cumuli lunghi come una fossa, ognuno con una pala piantata e una lanterna accesa (`tools/make_tumulo.py`).
* **La Promessa**, la spada della tabella qui sopra: la stringono due mani di pietra ai piedi della dama, a metà del viale, e si
  aprono quando due anime sono in pace.
* **Il guanto demoniaco**, sull'altare della cattedrale.
* **La falce di Lisandra**, per ultima: larga e ampia, prende tutti quelli intorno. Mietitura, seconda messe e «luna piena», un giro
  intero che li lancia in aria; con W il raccolto, che aggancia da lontano e tira a sé; con S il covone, che solleva tutto il gruppo.
  In aria l'ala nera e, giù di schianto, l'ultima ora.

**Il guanto demoniaco** si infila sulla mano sinistra appena lo si prende. Per toglierlo, o rimetterlo: guanto in mano e
tasto destro. I posti sono `L.SPADA` e `L.GUANTO` in `layout.luau`.
I suoi colpi non contano fra i tre della serie: si mettono fra uno e l'altro, o dopo
l'ultimo, e la serie va avanti.
Il guanto è su misura per ogni corpo: `tools/make_guanto.py` li rifà tutti da come sono fatte le loro mani.

| C con | A terra | In aria |
|---|---|---|
| niente, lontano da tutti | presa: una mano di luce tira il nemico da te; chi è troppo pesante tira te da lui | presa, e la serie in aria ricomincia (una volta per salto) |
| niente, da vicino | schianto: lo alza sopra la testa e lo batte a terra; chi è troppo pesante prende la spinta | meteora: giù con lui sotto |
| W | spinta: lo scaglia sugli altri | spinta |
| S | gancio: su tutti e due | meteora |
| A, D | frusta: lo fa girare addosso agli altri e lo lascia | frusta |

I nemici attaccano al massimo in due, uno per volta, e mai da fuori dell'inquadratura; un bagliore rosso
annuncia il colpo. Il coperchio dello scudiero para tutto da davanti, tranne affondo e campana a morto.
Chi cade si rialza all'ultimo dei tre punti raggiunti: la porta della cripta, la dama, la cattedrale.

## Cosa c'è

* Il viale con i cipressi, la piazza con la dama velata, quattro mausolei, la capanna del
  **Becchino** (a sinistra del viale), la cattedrale con l'ossario e la cripta allagata; intorno,
  tombe senza fine.
* **I morti**: lo scheletro in abito da sepoltura e lo scudiero col coperchio di bara, dappertutto al
  buio; gli spettri, che passano i muri, fra i mausolei e in chiesa; i gargoyle, che scendono dalle
  torri su chi arriva al portone; le **spose di pietra**, che camminano solo quando non le guardi.
* **Il grado**: combattere senza farsi colpire lo alza, da Dolente (D) a Santo Macabro (SSS). La
  barra viola è la fame della falce: piena, il colpo dopo fa male a tutti quelli intorno.
* **I lumini**, la moneta, che lasciano i morti: il Becchino vende l'unguento (10) e la pala affilata (25).
* **Le lapidi scambiate**, la prima missione: quattro anime sotto la pietra sbagliata. Clic destro per
  parlarle, portarle alla loro, e lì combattere bene (da Crudele, C, in su) perché il braciere si accenda.

Ritrovata la sua pietra e detto l'ultimo saluto, l'anima **sale in pace** (`rise.luau` i tempi, `cielo.luau` la luce, `ascesa.ogg` il coro): il
cielo si apre, i raggi scendono, lei si alza a braccia aperte e in cima è solo luce. La telecamera la segue da dietro, nessuno può
colpire chi guarda e le spose di pietra stanno ferme. Le anime strappate a Lisandra hanno raggi più brevi. `/cimitero pace N` la mostra senza contare niente.

Qui non si costruisce, e si scava solo dove la terra è smossa. `/cimitero becchino | anima N | lapide N | pace N | lisandra N | anello | borgo N | duomo N | celebrante N | spada | guanto | falce | allagata | nemici | capo` (admin).

## I Novelli

Due sposi scheletrici che ballano il valzer fra le tombe (`novelli.luau`). La prima volta arrivano da soli sul viale.
Per i primi due tempi quello che ti dà la schiena è scoperto (un bagliore d'oro fra le spalle); sul terzo girano, le
lame rimbalzano, e la schiena è dell'altro. Quando lui la piega in un casqué, al terzo tempo la lancia di tacco:
schivala, e finché non torna sono scoperti tutti e due. L'affondo sul primo tempo (il cerchio a terra) li separa. Chi
finisce in ginocchio ci resta poco più di tre secondi: se cade anche l'altro finiscono il giro, si inchinano e si
sbriciolano insieme, e i lumini sono di più; se no chi resta raccoglie il braccio dell'altro e combatte con quello.
`/cimitero novelli` (admin) li chiama lì davanti.

## Le altre compagnie

Ognuna ha la sua sfida (`compagnia.luau` la parte in comune). La prima volta si incontrano da sole, poi con quella che le complica.
I nemici sono contati (`conta.luau`, gli elenchi in `monsters.luau`): chi è battuto non torna più, nemmeno riaprendo il gioco; chi
resta vivo si ritrova. `/cimitero nemici` dice quanti ne restano e li rimette tutti in piedi.
Fuori dall'inquadratura nessuno colpisce, e ogni colpo è annunciato da un lampo rosso.

* **Le Prefiche** (fra i mausolei): tre donne velate legate da un fazzoletto. Finché piangono i morti attorno si rialzano. Colpirne
  una mentre tutte e tre prendono fiato le soffoca; tagliare il fazzoletto le disperde.
* **I Portatori** (con le Prefiche): quattro becchini senza testa e una bara. Pestano due volte e caricano. Ognuno che cade la fa
  pendere; il coperchio è un trampolino; se cade si apre, a meno di abbatterli tutti in fretta.
* **Il Cerimoniere di cera** (cattedrale): acceso è molle e la spada resta dentro. Cinque lumi lo spengono: indurito si spezza, e
  ogni volta è più basso. La fiamma bianca è uno schizzo di cera.
* **Il Campanaro** (con il Cerimoniere): appeso a una corda, si raggiunge col doppio salto. Il rintocco si salta. Tagliata la corda,
  a terra non sa fare niente, finché non ne trova un'altra.
* **Il Velo** (cripta): si posa sui morti e li rende veloci, con una parata per ogni colpo. Il montante lo strappa via. Se prende
  te, liberati schivando.

`/cimitero prefiche | portatori | cerimoniere | campanaro | velo` (admin) le chiama lì davanti.

## Il campanile e la corte delle nozze

A sinistra del portale il campanile si scala: una scala lungo i muri, finestre colorate e in cima la campana di bronzo. Colpiscila,
o tasto destro, e suona per tutto il cimitero; dietro l'altare si apre una porta (una volta per tutte in quel mondo). Oltre c'è la
**corte** dove dovevano essere le nozze: un pavimento tondo di petali di marmo con le candele attorno, lapidi al posto degli invitati,
i tavoli ancora apparecchiati, l'arco di rose nere. Tre stele, ai piedi del campanile, nella cripta allagata e all'ingresso della corte,
raccontano com'è andata.

## Lisandra

Il primo boss (`lisandra.luau`; `nozze.luau` sulla macchina di chi gioca, `volti.luau` per il viso). Non si uccide: si **libera**.
Nove anime le girano attorno e sono l'unico segno di come va. Le sbarre si chiudono e la telecamera tiene in quadro tutti e due.

1. **La sposa** (da nove anime a sei). Due falciate da saltare; la falce lanciata che torna, e che un colpo a tempo le rimanda
   addosso; e la sparizione nel velo, per calare di fianco a te un colpo che lascia la lama piantata a terra.
2. **Il ballo** (da sei a tre). Cerchi a terra da saltare; una catena che aggancia e tira dentro il suo valzer; rovi dove cadono i
   petali del bouquet; e gli invitati che si alzano, due alla volta.
3. **La falce da sola** (da tre a zero). Le si strappa di mano e la lascia appesa alle catene, in lacrime. Cala e resta piantata,
   oppure attraversa la corte rasoterra: un colpo a tempo la butta giù.

Para chi colpisce senza pause. L'affondo, mentre carica, la mette in ginocchio. Chi cade riprende dal tempo a cui era arrivato. Alla
fine chiede chi era: il nome lo dice l'anima della sarta, nella prima missione. Uno sbagliato sveglia la falce; quello giusto la calma,
e porta la Morte con la clessidra. Da lì in poi aspetta sotto l'arco e ci si può parlare.

`/cimitero lisandra 1 | 2 | 3 | 4` (admin): ognuno dei tre tempi, e la domanda. `/cimitero capo` ricomincia tutto.

### Il terreno in rosso

Per tutto lo scontro Lisandra segna a terra delle aree rosse (`zone.luau`; `rosso.luau` sulla macchina di chi gioca): un rosso più vivo le
riempie, e quando sono piene quello che era annunciato viene su. Rovi sotto chi sta fermo; strisce dove taglia l'aria da lontano e dove la
falce si pianta; e la rosa del pavimento, quattro petali e poi gli altri quattro, che arriva sempre quando perde la prima anima. Rossa è
anche la strada della falce lanciata e il punto in cui cala da sola.

### Il velo

Nella cripta allagata, in fondo all'acqua accanto alla stele (`velo_sposa.luau`): è per Tobia, alla fine dell'inseguimento, che è ancora da
fare. `/cimitero allagata` (admin) porta lì.

### Le missioni sullo schermo

A sinistra resta sempre la prossima cosa da fare, con quelle in più già cominciate (`missioni.luau`, uguale nei due mondi; che cosa c'è lo dice
`elenco.luau`). J apre l'elenco.

### In più giocatori

Una conversazione della storia la sente anche chi è vicino (entro 9 nodi da chi parla): stesse battute, stesse risposte sullo
schermo, col nome di chi sta scegliendo. Quello che ne viene, un oggetto o una tappa della storia, va a tutti quelli che erano lì.
Le battute le fa scorrere chi ha cominciato, ma un po' più piano; se per 15 secondi non risponde può farlo chiunque, e se se ne va
la conversazione passa a chi è più vicino. Chi arriva a metà si unisce da quel punto. Le tappe dei due mondi (`core.storage`) sono
di tutto il server, anche per chi non c'era (`talk.luau`, uguale nei due mondi).

### I segni sopra le teste

Un punto esclamativo dorato sta sopra chi ha una missione nuova da dare, un punto di domanda sopra chi fa andare avanti quella in corso
(`mods/marks`; quando, lo dice il file di ogni personaggio, tramite `segni.luau`, uguale nei due mondi).

## L'anello e il Celebrante

Calmata, Lisandra chiede l'anello: lo tiene Dario, il testimone, nel mondo di Tobia (`games/wasteland`). Riportarglielo le fa ricordare
chi l'ha colpita a morte, e nella cattedrale si accendono tutte le candele. Lì dice la messa il **Celebrante** (`celebrante.luau`): cera e paramenti
neri, alto tre volte un uomo. Dodici candele gli girano attorno alla testa e sono l'unico segno di come va. Lisandra combatte con te:
nessuno può farle male, miete i coristi che lanci in aria e colpisce lui quando è in ginocchio.

1. **La messa al contrario** (da dodici candele a otto). Legge un voto dalla fine all'inizio, le lettere gli girano attorno e le lame ci
   rimbalzano. Lo spezzano il grado del combattimento, le sue fiamme rimandate indietro e i coristi messi a tacere. Il turibolo si
   salta, la cera che cade si schiva.
2. **La processione** (da otto a quattro). Corre lungo la navata e butta giù le colonne; in fondo resta incastrato. Dall'alto i colpi
   valgono il doppio. Il turibolo gira largo: ci si sta sotto, o sopra.
3. **La benedizione capovolta** (le ultime quattro). Gira la chiesa e si combatte sulle volte. All'ultima candela legge l'ultimo voto.

Chi cade riprende dal tempo a cui era arrivato. Alla fine Lisandra dà la sua falce e la chiave del cimitero.

`/cimitero anello` (admin) mette l'anello in borsa e porta da lei; `/cimitero celebrante 1 | 2 | 3` fa cominciare lo scontro da ognuno dei
tre tempi; `/cimitero falce` dà la falce.

## Il Borgo Fermo

Fra l'anello e la cattedrale c'è il paese di Lisandra (`borgo.luau`, `vuoto.luau`; il luogo è `L.BORGO` in `layout.luau`): strappato alla
collina, in pezzi nel vuoto, fermato alle undici e sette dalla prima crepa: tutto quello che vi è
successo, la risposta di lei compresa, è successo a orologio già fermo. Finché quel minuto non passa le candele del
Celebrante non si consumano. Ci si entra dall'arco in fondo alla corte, un portale da cui si vede il borgo (`archi.luau`); si torna da quello dove si arriva. Chi cade
torna sull'ultima pietra, chi butta giù un nemico l'ha battuto.

Botteghe, canonica e casa della sposa hanno ognuna i suoi, due compagnie e basta. Battuti quelli, le pietre fanno un ponte per la piazza:
altre tre, poi la leva sotto la torre fa ripartire l'orologio, e nella cattedrale comincia la messa.

- **L'Ombra** (`ombra.luau`) è inchiostro: la lama le passa attraverso. Un secondo dopo rifà il tuo colpo, da dove l'hai dato, e solo
  allora c'è. Ci si sposta e la si prende alle spalle; il suo colpo fa male anche agli altri nemici, il doppio.
- **La Vetrata** (`vetrata.luau`) posa tre luci. Rossa: i colpi valgono doppio, dati e presi. Azzurra: niente pesa. Oro: guarisce chiunque.
  Si rompe solo colpendola da dentro una luce, ed è lì che lei le chiude.
- **L'Orologiaio** (`orologiaio.luau`) lascia bolle dove il tempo va piano e quando sta per cadere torna indietro di tre secondi. Mentre
  carica, la parte d'oro del quadrante è il momento: colpito lì, il tempo si ferma per tutti meno che per te, e quello che gli dai arriva
  tutto insieme quando riparte.

Cinque **ricordi** di quel giorno si rivedono dove sono successi. Tre anime hanno ancora qualcosa da fare:

1. **Don Celso**, il prete vero, chiuso nella cera: tre fogli del rito sugli scogli attorno. I voti del Celebrante partono incrinati.
2. **Ada**, la postina: quattro lettere, una alla volta, ognuna con un indizio per la cassetta giusta. Dopo, a Lisandra c'è da leggere l'ultima.
3. **Il notaio**: visti i cinque ricordi, metterli in fila. Due cuori in più.

`/cimitero borgo 1 | 2 | 3` (admin): da capo; col ponte già fatto; con la piazza già libera. `/cimitero ombra | vetrata | orologiaio` li chiama lì davanti.

## La cattedrale del Celebrante

Passato il minuto, il Celebrante scappa e si porta via una chiesa più grande di quella del cimitero (`L.DUOMO` in `layout.luau`, larga 47 blocchi,
lunga 90, alta 43). Ci si arriva da un arco nella navata laterale della vecchia (`archi.luau`, `duomo.luau`; `gloria.luau` disegna quello che si muove). La strada
è sospesa nel vuoto e chi cade torna sull'ultima pietra:

1. candele grandi come scogli, sotto una pioggia di cera segnata in rosso; poi il primo **sigillo**, le orecchie;
2. un ponte attraversato da quattro turiboli; poi il secondo, gli occhi;
3. lastre di vetro che reggono un secondo; poi il terzo, la bocca, che apre le porte.

Ogni sigillo ha due compagnie a guardia, e si rompe solo quando non c'è più nessuno.

Lo scontro ha tre parti, e in ognuna c'è prima altro da colpire (`punti.luau`), con un filo di luce che porta a chi serve:

| Parte | Da colpire | Che cosa succede | Super mossa |
|---|---|---|---|
| La messa | i leggii con i libri al contrario | il voto si spezza | la litania: fasce di fuoco a turno per tutta la navata |
| La processione | tre ancore, che travolge anche lui se corre | la grande campana gli cade addosso | il grande turibolo, tre passaggi lungo la navata |
| La benedizione, a chiesa capovolta | tre cuori di cera, in tempo | il sole gli crolla addosso | tutto brucia, meno il cerchio che apre Lisandra |

Dove il pavimento è rosso, il colpo arriva lì. In alto c'è quanto gli resta: dodici candele, dorate finché qualcosa lo copre, con scritto che cosa.
Del coro si occupa Lisandra, per tutta la chiesa. Fra la seconda parte e la terza il Celebrante strappa il pavimento e rovescia la chiesa: la
telecamera gira con lei e si cade davvero sulle volte (`rovescio.luau`).

Alla fine torna la Morte, e Lisandra non può andarsene: il perché non lo dice.

`/cimitero duomo 1 | 2 | 3 | 4` (admin): dalla prima candela, dal ponte, dalle lastre, con le porte aperte. `/cimitero celebrante 1 | 2 | 3`: lo scontro.

## Cosa manca

Le altre quattro missioni, e Tobia nel suo mondo.
