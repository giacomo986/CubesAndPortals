# La soglia e la battaglia di Tetrakar

Mondo: `games/soglia` (`tools/soglia.sh`, comandi `/battaglia` ed `/entita`). Prima tappa: il corpo a quattro
dimensioni, da guardare. Seconda tappa: i sette mondi paralleli, prima in arene provvisorie e poi veri, uno dopo l'altro. Tutto del 27
dicembre 2026.

## Che cosa ha deciso Giacomo

Il 27 dicembre 2026: si combatte su mondi paralleli, ognuno con una sezione di Tetrakar; si passa dall'uno all'altro con i
portali; a ogni tacca persa quel mondo si chiude e le battaglie negli altri si intensificano; molta varietà, richiami ai
mondi del gioco, un ruolo per ogni personaggio. La valle di Basoalth coi soldati e le isole con la Manta ne fanno
parte. Il resto qui sotto è una proposta di Claude che gli è piaciuta come piano; numeri, battute e colpi non li ha ancora
provati.

## Come funziona oggi

* **L'anello** ha sette portali, uno per mondo, e in mezzo il corpo. Il corpo dell'anello avanza di un taglio per ogni tacca.
* **In ogni mondo** si colpisce il corpo. Con la pistola dei portali in mano si tiene premuto il sinistro per sparare: la pelle vale 1, i solchi viola 3. Arrivati a 36 (5 in più per
  ogni mondo già chiuso) il taglio scivola e il nocciolo resta scoperto per 10 secondi, mezzo in meno per ogni mondo chiuso.
* **La tacca** cade dopo 12 colpi al nocciolo, 6 al massimo ogni volta che si scopre.
* **Il mondo si chiude**: dopo cinque secondi si torna all'anello, il portale si spegne, la partita è salvata.
* **Chi cade** riparte dall'anello con la salute piena; una tacca tolta non torna mai.
* **Un mondo lasciato solo** per 25 secondi si ricuce piano, e dopo 40 il nocciolo comincia a guarire.

| Mondo | Sezione | Colpo suo, che resta negli altri quando si chiude | Aiuto che dà quando si chiude |
| --- | --- | --- | --- |
| Secca | le dita | torri dal pavimento, segnate in rosso | bordata della Morsalto ogni 14 secondi |
| Cripta | il guscio | colate di lava che restano; il nocciolo si nasconde dopo 4 colpi | porte di Bruno fra i mondi aperti |
| Cimitero | la parete | sottosopra: si vola cinque secondi, e un frammento cade dove si era | nocciolo scoperto 3 secondi in più (Lisandra) |
| Wasteland | la parete che corre | il serpente attraversa il mondo | una copia di Tobia prende un colpo ogni 18 secondi |
| Laboratorio | il guscio che gira | un quarto di giro attorno al centro, con la scarica dove si esce | Dado rimonta chi cade, ogni 40 secondi |
| Basoalth | la mano | il pugno dall'alto | i soldati colpiscono in ogni mondo e tengono quelli vuoti |
| Isole | il dorso, sopra la testa, che scende | la raffica: ci si salva dietro un riparo | la Manta riprende chi cade nel vuoto |

I colpi arrivano ogni 6 secondi circa, fino a 2,6 con sei mondi chiusi, e si alternano quello del mondo e uno ereditato.

`/battaglia` (admin): `capo` da capo, `1`-`7` nel mondo, `0` sull'anello, `apri N` scopre il nocciolo, `togli N` toglie la
tacca, `ferma` e `via` i colpi del nemico.

Codice: `mondi.luau` (i sette mondi e il taglio in ognuno, uguale su server e schermo), `battaglia.luau` (server),
`mostra.luau` (il corpo e la luce), `schermo.luau` (colpi, segni, barra). Un mondo solo, con le arene a 800 blocchi l'una
dall'altra: cambiare stanza costa almeno 3 secondi, un portale nello stesso mondo niente, e ci si vede attraverso.

### La Secca (vera, dal 27 dicembre 2026)

Rifatta il 28 dicembre: Giacomo non capiva le torri di relitti ("le navi in verticale") e ha chiesto fari da abbattere che sparano
raggi e navi che combattono. Si combatte dalla Morsalto, riparata e potenziata, con Vela a prua. La nave aspetta al molo: si sale
dalla passerella. Il primo a bordo tiene il timone, dalla parte giusta della ruota; tutti quelli a bordo hanno cannoni e arpione.
Accovacciandosi vicino al molo si scende. I cannoni sono sui fianchi: spara il fianco verso cui si guarda.

1. **I fari.** Quattro, accesi dal nemico attorno a sé. Ognuno spara un raggio lungo una striscia rossa segnata sul mare, che brucia
   per 3,2 secondi. Quattro bordate lo abbattono, e mentre spara valgono doppio. Al secondo faro spento arriva una loro nave.
2. **Le navi.** Tre relitti armati, che girano attorno e sparano (il cerchio rosso dice dove cade la palla). Si affondano a bordate,
   si speronano di prua, o si prendono con l'arpione e si trascinano: contro un'altra nave, contro un faro, o addosso al nemico. Una
   corda regge 16 secondi.
3. **La speronata.** Le dita sono chiuse, con un varco che gira. L'urlo di Vela lo ferma per 6 secondi, il faro lo illumina, e ci si
   entra di prua con la rincorsa. Due volte. La mano manda onde: si prendono di prua.

**L'urlo e la flotta affondata** (la supermossa di Vela, chiesta da Giacomo il 28 dicembre). A nocciolo scoperto, invece delle bordate, si
può tenere la prua puntata sul nocciolo: Vela prende fiato (da 6,5 a 8,5 secondi, secondo il livello della prua) e il nocciolo l'aspetta,
ma non più di 28 secondi. Poi l'urlo apre il mare, e tutto attorno al nemico risalgono otto delle navi che aveva affondato, con gli
equipaggi ai cannoni: una bordata tutte insieme, poi di prua dentro il nocciolo. Toglie quattro tacche (un atto intero), e l'atto dopo è già
cominciato: una delle tre navi in meno, oppure un dito già spezzato. Alla fine tornano giù, stavolta in pace. Posti e tempi in
`secca_pianta.luau` (`P.FLEET`, `P.BLOWS`), il resto in `secca.luau` (`breathes`) e `secca_flotta.luau` (il disegno); le animazioni `url_*` le
fa `tools/make_flotta_clips.py`.

A nocciolo scoperto bastano due bordate. Qui l'eco non viene: non c'è dove camminare. `/battaglia 1 1`, `1 2`, `1 3`. Codice:
`secca.luau` (server), `secca_pianta.luau` (molo, fari, misure), `secca_schermo.luau` (timone, telecamera e quel che si vede).
Modelli e suoni sono quelli di `games/secca`. Battute, numeri e atti sono proposte di Claude; che la nave torni riparata e
potenziata, i fari coi raggi e le navi che combattono sono decisi da Giacomo; come funzionano è una proposta.

### La Cripta (vera, dal 27 dicembre 2026)

Il guscio non si apre a colpi: lo aprono le bombe di Pepe. I colpi ai solchi, o all'eco, ne staccano **polvere nera**; tre
mucchi portati nella pentola, accanto a Pepe e Bruno, fanno una bomba. Ogni bomba scopre il nocciolo per quattro colpi:

1. **Le rovine.** Pepe la lancia da fuori.
2. **La lava sale** ogni 17 secondi e resta 6 secondi: ci si salva sulle tombe. Bruno apre un varco nel guscio, ma il
   congegno deve scaldarsi per 9 secondi: se l'eco arriva sotto il palco ne perde 4. Un colpo la ferma un momento.
3. **Le stanze di prova.** La polvere cade su quattro pezzi appesi sopra la cripta: ci si arriva da un portale e si salta
   dall'uno all'altro. Da fuori non passa più niente: Bruno prende la bomba, entra lui e la accende.

**La bomba di famiglia** (la supermossa di Pepe e Bruno, chiesta da Giacomo il 28 dicembre). A nocciolo scoperto cadono altri tre mucchi di
polvere, per terra. Portati sulla piattaforma, Pepe ci monta accanto una bomba sempre più grande; il nocciolo lo aspetta, ma non più di 42
secondi: se si richiude prima, la polvere messa resta lì per la volta dopo. Al terzo mucchio Bruno apre una porta sotto la bomba, che
cade fra due porte messe una sopra l'altra, sempre più veloce, mentre i due si contendono il fiammifero (si vede in un riquadro). La miccia
si accende da sola, l'ultima porta si apre accanto al nocciolo, e la bomba ci entra e scoppia dentro. Toglie quattro tacche (un atto
intero), e la pentola dell'atto dopo ha già un mucchio dentro. Mentre cade il nocciolo non si può colpire da fuori, e il muro sta fermo.

Dove e quando sta in `cripta_pianta.luau` (`P.BOMB`, `P.SHAFT`, `P.BOOMS`), il resto in `cripta.luau` (`builds`, `falls`, `booms`) e
`cripta_bomba.luau` (il disegno). Le animazioni `bom_*` dei due e il mazzuolo li fa `tools/make_famiglia_clips.py`.

`/battaglia 2 1`, `2 2` e `2 3` partono da lì. Codice: `cripta.luau` (server), `cripta_pianta.luau` (il terreno e la marea),
`cripta_schermo.luau`, `faces.luau`. Modelli e battute registrate sono quelli del laboratorio. Le battute nuove, i tre atti
e i numeri sono proposte di Claude; che sia Bruno ad accendere la bomba è deciso.

### Il cimitero e la wasteland (veri, dal 27 dicembre 2026)

Sono **i due lati dello stesso muro**. Ogni colpo buono da una parte apre per 25 secondi un punto debole dall'altra: il primo che lo
prende vale 1,6 volte. Un portale nel mezzo porta di là finché i due mondi sono aperti; vicino a quel passaggio si intravede chi
combatte dall'altra parte, ma gli sposi non si incontrano e non si toccano. Codice: `parete.luau`.

**Il cimitero**, con Lisandra. Terza persona, come nel suo mondo: sinistro per la combo, destro per il guanto che afferra e lancia, Ctrl
per lo scatto. Il muro è a metà fra due mondi e solo la falce lo taglia.

1. **I pezzi.** Il muro lascia cadere pezzi che saltano addosso. Il terzo colpo della combo ne lancia uno in aria: Lisandra salta e lo
   falcia contro il muro. Più colpi prende in aria, più vale.
2. **Le travi.** Il muro spinge una trave lungo la navata (la corsia rossa lo dice 1,6 secondi prima). È un blocco vero: cinque colpi
   sulla punta la alzano, e lei la taglia.
3. **La falce piantata.** Lisandra è appesa alla falce, piantata nella crepa: le si lanciano i pezzi col guanto, e lei li usa come mazze.

**Con che cosa si colpisce** (deciso da Giacomo il 28 dicembre). Con qualsiasi arma o attrezzo, anche aggiunto da un mod; con un blocco, del
cibo, delle frecce o a mani vuote non parte nessun colpo, la combo si azzera e un avviso lo dice. Nel mondo normale del cimitero la regola è
più stretta: solo le armi di quel mondo. Il controllo lo fa il server a ogni colpo (`armed` in `cimi.luau`) e non ha un elenco di nomi: chiede
al motore che cos'è l'oggetto in mano (`core.item_kind`). È attrezzo ciò che scava o si consuma con l'uso, è arma ciò che fa danno; per ciò che
funziona solo con il codice di un mod (archi, pistole, guanti) lo dichiara il mod con `core.item_counts_as(oggetto, "weapon")` o `"tool"`
([MODDING.it.md](MODDING.it.md)). Il guanto sul tasto destro è dell'arena e vale sempre. Mosse e danno sono uguali per tutti.

**Lisandra non aspetta più** (chiesto da Giacomo il 28 dicembre). Da sola rincorre i pezzi e li falcia, lancia la falce in giro per il
cortile, si mette davanti a chi sta per essere assalito e, appesa alla falce, chiama i morti dalle tombe, che tengono fermi i pezzi. Quello
che fa da sola vale un terzo di quello che si fa insieme. Il cortile ha una cappella, una cripta e un campanile in cui si entra, tombe,
bare, spose di pietra e gargolle.

**La supermossa di Lisandra** (chiesta da Giacomo il 28 dicembre). A nocciolo scoperto lei pianta la falce nella navata, si inginocchia e
chiama i morti. Le servono 9 secondi, e intanto i pezzi del muro vanno addosso a lei: se la raggiungono perde 1,6 secondi, se con il terzo
colpo se ne spezza uno ne guadagna 1,2. Le candele attorno a lei e la barra sotto il suggerimento dicono a che punto è, e dalle tombe
spuntano le mani. Il nocciolo l'aspetta, ma non più di 24 secondi: se si richiude prima, metà della chiamata le resta per la volta dopo.
Poi si alzano in quaranta: scheletri, scudieri e spettri da tombe, cappella, cripta e navata, più le spose di pietra e le gargolle, che
lasciano il loro posto. Corrono, saltano dal ciglio e restano sul nocciolo a graffiare, mordere, scavare e strappare, visti anche in un
riquadro. Tolgono quattro tacche (un atto intero) e il muro dell'atto dopo comincia già incrinato (34 su 100, poi 50). Alla fine lei li
congeda e salgono in cielo: sono anime recuperate, non perse. Col guanto si può sempre lanciare un pezzo al nocciolo: vale una tacca.

Quando e da dove si alza ognuno sta in `cimi_pianta.luau` (`P.DEAD`), il resto in `cimi.luau` (`voices`) e `cimi_morti.luau` (il disegno).
Le animazioni le fa `tools/make_risorti_clips.py`: `evoca_*` per lei, `ris_*` per i morti, su uno scheletro solo (`risorti.gltf`) che
indossano tutti.

**La wasteland**, con Tobia. Il muro gira su ruote in mezzo a una strada ad anello, e lo si insegue in buggy (aspetta nel piazzale: ci si
sale andandoci sopra, o con G). Sinistro: arpione. Una piastra si strappa tenendo la corda tesa, cioè andando nel verso opposto al muro.

1. **Le piastre.** Tre da strappare.
2. **Gli ingranaggi.** Il muro corre il doppio e tiene chiuse le piastre. Si affianca il camion di Tobia e si suona (destro): lancia una
   sua copia negli ingranaggi, il muro rallenta per 11 secondi. Due piastre.
3. **Il tiro alla fune.** Tobia ha arpionato il muro e tira nel suo verso: si tira nell'altro. Ogni 14 secondi il muro si gira. Due piastre.

**Le bombe e le carcasse** (chieste da Giacomo il 28 dicembre). Il muro lancia bombe a chi guida: il cerchio a terra si chiude e, col
destro al momento giusto, la bomba torna indietro; troppo presto non vale. L'arpione prende anche le carcasse sulla strada (ruote, rottami,
jeep): restano sospese sopra il buggy e il sinistro le lancia contro il muro. Nel secondo atto una carcassa blocca gli ingranaggi per 6
secondi, come una copia di Tobia.

**Lanciare Tobia** (chiesto da Giacomo il 28 dicembre). A nocciolo scoperto Tobia, sul camion, è segnato d'oro: lo si arpiona (o ci si
affianca e si suona) e sale sul tetto del buggy; col sinistro, mirando al nocciolo, lo si lancia dentro. Là si moltiplica fino a 32, toglie
quattro tacche in cinque secondi (un atto intero, da solo) ed esce portandosi via una piastra dell'atto dopo; le copie svaniscono e lui torna
sul camion. Se si sbaglia mira torna sul camion e si può riprovare. Finché è sul tetto o dentro, il nocciolo resta aperto.

Ha animazioni sue (`tools/make_nocciolo_clips.py`, clip `noc_*` in `nocciolo_tobia.gltf`, che è solo uno scheletro indossato dal corpo e dal
viso di sempre): in posa sul tetto, a palla e di testa in volo; bussa tre volte e ascolta; colpito, ride e si sdoppia; poi c'è chi strappa
blocchi d'oro, chi dà testate o pugni, chi salta o pesta col tacco in cima, chi si tuffa; caricano tutti insieme per l'ultimo colpo, volano
via a stella, e lui atterra sul camion, si spolvera e si raddrizza il papillon. Chi guida lo vede in un riquadro a destra
(`core.render.camera`); intanto il muro non lancia bombe, e la scheggia di un altro mondo aspetta che sia tornato.

Tutto il resto, a nocciolo scoperto, vale meno: arpione e bomba una tacca, carcassa due. Chi cade torna in strada più avanti e perde la corda.

`/battaglia 3 1`-`3 3`, `/battaglia 4 1`-`4 3`. In questi due mondi l'eco non viene e non restano frammenti da raccogliere: le mani sono già
occupate. Codice: `cimi.luau`, `cimi_pianta.luau`, `cimi_schermo.luau`; `strada.luau`, `strada_pianta.luau`, `strada_schermo.luau`.
Modelli e suoni sono quelli dei loro mondi. Il muro a due lati, la falce, le copie negli ingranaggi e gli sposi che si intravedono erano
nel piano approvato; atti, battute e numeri sono proposte di Claude.

### Il laboratorio (vero, dal 27 dicembre 2026)

Una stanza alta quanto è larga, aperta verso la gabbia. La gabbia gira e la stanza gira con lei: un quarto alla volta,
ogni 24 secondi o prima se si colpiscono i solchi o l'eco. Una parete diventa il pavimento, e chi c'è dentro cade fin lì
senza farsi male. Ogni lato ha le sue cose sopra e **un freno**: gradoni, pilastri da saltare, condotte, lampade con il
pavimento che morde fra l'una e l'altra. Tirati i freni che servono, Dado afferra la gabbia con le braccia della macchina
e una **piastra lancia dentro** chi ci sale: da fuori le scariche fermano ogni colpo, dentro il nocciolo si colpisce con
qualsiasi arma, anche di spada. Quattro colpi e la gabbia si libera.

1. Due freni, nessuno in giro.
2. Tre freni, e a ogni giro arrivano gli Scarti.
3. Tutti e quattro, la stanza gira da tutte e due le parti. Mentre tiene la gabbia, Scarti ed eco vanno da Dado: a pezzi
   la lascia, e si rimonta standogli accanto tre secondi.

**Tiro critico** (la supermossa di Dado, chiesta da Giacomo il 28 dicembre). Mentre la gabbia è ferma, tasto destro su Dado: si ripiega,
diventa un dado e vola nella gabbia. Rimbalza dal nocciolo a una parete; se si clicca mentre è sulla parete (1,6 secondi) la stanza gira
di un quarto, quella parete diventa il soffitto, e lui ricade sul nocciolo più grande di prima. Cinque pareti. Poi si ferma su una faccia:
uno, anzi no, sei. Tacche: una al secondo rimbalzo, una al quarto, e la faccia ne toglie due se la stanza è stata girata almeno tre volte,
altrimenti una sola (e l'ultima si finisce dalla piastra). Se chiude l'atto, tornando tira un freno dell'atto dopo. Tempi in
`labo_pianta.luau`, il resto in `labo.luau` (`rolls`) e `labo_tiro.luau` (il disegno); il dado e le animazioni `dad_*` li fa
`tools/make_tiro_clips.py`.

`/battaglia 5 1`, `5 2` e `5 3` partono da lì. Codice: `labo.luau` (server), `labo_pianta.luau` (i quattro lati),
`labo_schermo.luau`. Il motore ha imparato a inclinare la vista in prima persona: `core.view_roll(gradi, true)`. Battute,
numeri e forma dei lati sono proposte di Claude.

### La valle di Basoalth (vera, dal 27 dicembre 2026)

Guerra aperta: rossi e blu, dietro gli stessi sacchi, sparano alla legione che avanza e alla mano. La mano cala come un
**pugno** su qualcuno, dov'era un attimo prima (l'ombra rossa lo dice 1,9 secondi prima), resta a terra 5 secondi e risale.
A terra è di blocchi: ci si sale e lo si colpisce con qualsiasi arma. Colpire i solchi o l'eco la fa arrabbiare: cala subito.
Crepata abbastanza si apre, e il nocciolo resta scoperto per quattro colpi.

1. **Le cariche.** Tre cariche sul campo: farci cadere sopra il pugno. Ne servono due.
2. **Il carro.** Il carro dei blu è senza colpi, i colpi li hanno i rossi: portarne due da un lato all'altro. Spara da solo
   appena il pugno è a terra.
3. **Basoalth.** Inghiottito con la scheggia, tiene giù il pugno da dietro per 10 secondi: si sale dalle nocche e si colpisce la
   crepa in cima.

**Tregua** (la supermossa della valle, chiesta da Giacomo il 28 dicembre). A nocciolo scoperto compaiono, uno alla volta, tre segni
sulla mano: basta tenerci lo sguardo per 1,5 secondi (il secondo e il terzo si muovono), con qualunque cosa in mano. Al primo sparano i
blu, al secondo i rossi: una tacca ciascuno. Al terzo è tregua: Basoalth strappa un pezzo della sua montagna, quattro rossi e quattro
blu ci saltano sopra (l'ultimo rosso resta appeso e lo tira su un blu), lui la scaglia nel nocciolo, loro si buttano un attimo prima,
ognuno col paracadute dell'altra parte, e la carica rimasta sopra esplode. Vale quel che manca all'atto, e lascia l'atto dopo già
cominciato: un colpo nel carro, oppure la mano crepata a metà. Tempi e posti in `valle_pianta.luau`, regole in `valle.luau` (`marks`,
`truces`), disegno in `valle_tregua.luau`; animazioni `tre_*` e montagna: `tools/make_tregua_clips.py`.

Dietro i sacchi al centro c'è una **mitragliatrice** per chi non ha niente per sparare. `/battaglia 6 1`, `6 2`, `6 3`. Codice:
`valle.luau` (server), `valle_pianta.luau` (campo e pugno), `valle_schermo.luau`. Modelli e suoni sono quelli dell'assalto.
Battute, numeri e atti sono proposte di Claude; che Basoalth afferri la mano da dentro è nel piano approvato.

### Le isole delle nuvole (vere, dal 27 dicembre 2026)

Si combatte in aria. Chi si butta dal bordo apre le ali da solo; quattro correnti azzurre rimandano su; il dorso della mano fa da
cielo. La mano chiama i fulmini dove uno sta per trovarsi: un segno rosso lo dice 1,5 secondi prima. Raffiche vive inseguono e
spingono, e due uomini gufo in volo le colpiscono. Chi cade non muore: lo riprendono.

1. **I parafulmini.** Quattro isole più in alto, un parafulmine ciascuna: basta stargli accanto poco più di un secondo. Il fulmine
   buca la mano e dopo 5 secondi quell'isola crolla.
2. **La Manta.** Aspetta oltre il bordo: ci si butta e si è in groppa. Si vola dove si guarda, anche in salita; accovacciandosi si
   scende. Si attraversa una nube carica e si scarica contro la mano, quattro volte.
3. **Il tuffo.** Si sale più in alto della mano e si picchia sulla crepa nel palmo, due volte.

A nocciolo scoperto la Manta porta fin dentro la gabbia, così ci arriva anche chi ha solo la spada. `/battaglia 7 1`, `7 2`, `7 3`.

**L'occhio del ciclone** (28 dicembre, chiesto da Giacomo). A nocciolo scoperto, in groppa alla Manta, si attraversano sei nubi cariche in cerchio
attorno alla mano: a ogni nube il vento gira più forte, alla quarta arriva un branco di mante. Alla sesta il ciclone solleva le isole crollate e
le scaglia; intanto si viene portati in alto, e si chiude con un tuffo sul nocciolo col fulmine addosso. Vale un atto intero e una parte del
seguente; se ci si ferma per 16 secondi il ciclone si spegne e si ricomincia. Provarla: `/battaglia 7 1`, poi `/battaglia apri 7`.
Codice: `P.EYE` in `isole_pianta.luau`, `isole_ciclone.luau` (quello che si vede).

Codice: `isole.luau` (server), `isole_pianta.luau` (isole, correnti, nubi), `isole_schermo.luau`. Il volo in groppa è del motore:
`core.body_glide` e `core.body_balloon` insieme. Battute, numeri e atti sono proposte di Claude; Manta da cavalcare, parafulmini e
tuffo erano nel piano approvato.

### Chi combatte da vicino

* **L'eco**: una copia del corpo alta tre blocchi, con lo stesso taglio, che cammina nell'arena; una per giocatore, fino a
  tre. Conta ogni arma del gioco, pugni e frecce compresi: un colpo vale 2 solchi più il suo danno (fino a 8). Dopo 34 danni
  si rompe e ne torna un'altra in 7 secondi.
* **I suoi colpi**, alternati, ognuno annunciato in rosso: un tentacolo che le gira tutto attorno (7 blocchi, 4 danni), basso
  da saltare o alto da schivare abbassandosi; un affondo in linea retta su un giocatore (10 blocchi, 5 danni), da schivare
  di lato.
* **Il suo nocciolo**: anche quando quello grande è scoperto, l'eco tiene chiuso il suo e i colpi rimbalzano. Si apre per 1,7
  secondi dopo ogni suo colpo, e ogni volta se ne prendono al massimo 2.
* **Sottosopra**: vola anche l'eco, e non colpisce nessuno finché non si è a terra da 1,6 secondi. Il colpo dopo arriva 4,5
  secondi più tardi del solito, e il tempo del nocciolo scoperto si ferma finché si è in aria.
* **I frammenti**: tre da ogni eco rotta, uno dal pugno, dal frammento del cimitero e, tre volte su dieci, da una torre. Si
  raccolgono passandoci sopra, fino a cinque, e si lanciano col destro: 10 solchi, 3 colpi al nocciolo o 10 danni a un'eco.
  Con l'arco in mano il destro tende l'arco.
* **Corredo provvisorio**: chi entra senza riceve pistola, spada, arco e 64 frecce. Codice: `echi.luau`.

## Il ventre, l'ottava tacca

Chiusi i sette mondi la soglia si rovescia come un guanto e inghiotte chi è sull'anello (`ventre.luau`, pianta in
`ventre_pianta.luau`, disegno in `ventre_schermo.luau`; prova con `/battaglia 8` o `/battaglia 8 1`..`5`). Non si combatte: si cammina al
buio fra cinque pezzi di mondi mangiati. Ogni stanza ha tre bocche: una va avanti, le altre si ripiegano sull'inizio della
stessa stanza, dove poi si chiude più in fretta. Chi viene preso ricomincia la stanza. Chi è dentro va avanti insieme.

| Stanza | Come si trova la strada | Volte |
| --- | --- | --- |
| Backrooms | si segue l'urlo di Vela | 1 |
| Ponte bruciato | l'urlo è vero, le voci dalle altre bocche mentono (sono frasi già sentite nel gioco) | 2 |
| Camera di prova | quando ascolta bisogna restare immobili; l'urlo arriva proprio allora | 2 |
| Cantina delle casse | l'urlo non arriva più: due ombre entrano in due bocche, si segue la più alta | 2 |
| La piazza del sandbox, vuota | davanti alla porta vuota si accende il congegno di Bruno e si resiste 16 secondi mentre la piazza si chiude | 1 |

* **I ricordi della copia più alta**: la bambina sul ponte e il camice da scienziato; il risveglio, anni prima; il congegno dato a Bruno. Nella
  piazza lui c'è, di spalle, e quando si esce esce anche lui: Nina se ne accorge per prima.
* **L'aspetto** è quello di chi gioca, coi suoi colori e i suoi vestiti: `core.render.player` lo disegna in un ricordo.
* Stanze, battute, numeri e il trucco delle due ombre sono proposte di Claude. L'idea del ventre e dell'urlo che guida era già nel piano approvato.
* **Le anime** che fanno luce sono sempre tre: il conto vero sta nel mondo del cimitero e da qui non si legge ancora.

## Il più alto, la nona tacca, e la fine

Passato il ventre, sull'anello la forma si ripiega dentro la copia più alta dell'ingegnere (`alto.luau`, disegno in
`alto_schermo.luau`; prova con `/battaglia 9`, che dà per chiusi i sette mondi e per passato il ventre; `9 1`..`9 7` con
altrettanti attrezzi già tolti, `9 8` da quando resta solo l'uomo, `9 9` dalla leva).

* **È chi lo guarda.** Dal 28 dicembre, su richiesta di Giacomo, ha il modello del giocatore: ognuno, sul proprio schermo, combatte sé stesso
  (specie, colori, vestiti), con le ossa allungate (`core.render.as_player`). Si allunga ancora di più quando perde l'ultimo attrezzo.
* **Il duello.** Si para: finché si para un colpo vale poco. Ogni suo colpo ha un segno rosso, e quando è finito il petto resta
  scoperto per circa due secondi: lì ogni colpo vale quattro. Vale qualunque arma, da vicino o da lontano.
* **Gli attrezzi.** Ha la spada e sette attrezzi del giocatore, uno per mondo. Rotta la guardia si cade in uno dei mondi chiusi,
  nell'ordine in cui sono stati chiusi (se non lo si sa, in quello della lista). Lì usa solo quell'attrezzo: se manca tutti, chi ha
  combattuto in quel mondo lo afferra; cinque colpi e l'attrezzo è perso per sempre.

| Mondo | Attrezzo | Come si scansa | Chi lo afferra |
| --- | --- | --- | --- |
| Secca | arpione | si esce dalla linea | Vela, con la cima |
| Cripta | bombe | si esce dai cerchi | Pepe e Bruno |
| Cimitero | falce | si salta | Lisandra |
| Wasteland | copie | non si resta in mezzo | Tobia, con le copie sue |
| Laboratorio | portali | ci si allontana dal portale blu | Dado, che gliene chiude uno addosso |
| Basoalth | raggio | ci si sposta di lato | i soldati rossi e blu |
| Isole | salto | si esce dal cerchio | la Manta |

* **A mani vuote** gli escono di dosso i pezzi delle sentinelle: un braccio che gira basso o alto (salto o accovacciati) e le torri.
* **La piega** (29 dicembre, chiesta da Giacomo al posto di «Tutti insieme»: «lo spazio che si piega su se stesso fino a collassare sul
  nemico»). È la supermossa di chi gioca, e si guadagna combattendo. A mani vuote lui combatte su un quadrato di 28 blocchi dell'anello, segnato da
  tre righe accese. Ogni volta che la sua guardia finisce resta **stordito** per una decina di secondi, e in quel tempo si può fare una piega sola:
  si guarda un lato, si tiene il tasto destro e si alza lo sguardo. Il lato si alza davvero, dietro agli occhi, e resta su mentre si continua a
  combattere. La metà lontana si rovescia e diventa il soffitto, la destra e la sinistra diventano pareti; fatte le tre, due ante del soffitto
  chiudono i due lati rimasti. Alla quarta volta si guarda in alto e si tira giù.
  - **Il giro**: stordito, piega, e lui si rialza per ripicca e chiama altri; entra anche chi i giocatori hanno aiutato; si combatte finché è
    stordito di nuovo. Se nessuno finisce la piega in tempo si riprende con mezza guardia, e si riprova.

    | Dopo la piega | Lui è | Chiama | Entrano |
    |---|---|---|---|
    | 1 | solido, senza il braccio e i pezzi che teneva altrove | i morti della valle | i rossi e i blu, Lisandra |
    | 2 | un foglio: di profilo non si vede, e si copia | gli scarti del laboratorio | Dado, Tobia |
    | 3 | una riga, nella stanza chiusa | le raffiche delle isole | Vela, Pepe e Bruno, la Manta |

  - Quelli che chiama sono pezzi suoi: ognuno abbattuto gli costa guardia, e quando lui è stordito vanno in pezzi tutti. Ogni alleato rifà in
    piccolo la sua mossa, su uno di loro o su di lui. L'ultimo pezzo di guardia però lo può togliere solo un giocatore.
  - **Il finale** (com'era): la stanza si stringe attorno a lui, con gli alleati che tirano anche loro, passa attraverso chi gioca e diventa un
    cubetto. Arrivano i sette mondi chiusi, un cubo ciascuno, si attaccano a croce come un cubo a quattro dimensioni aperto, e rientrano uno
    nell'altro fino a un punto. Dura 7 secondi da quando si chiude la quarta.
  - In alto quattro tacche dicono quante dimensioni gli restano, e la barra d'oro quanto resta stordito. Mollare fa ricadere il lato; da nove
    decimi in su si chiude da solo. In più giocatori ognuno può tenere un lato: vale il primo che arriva in fondo.
  - È solo da vedere: il terreno vero resta dov'è, e chi gioca è tenuto nel quadrato.
  - Codice: `piega.luau` (numeri, posti, dove va ogni pezzo), `alto.luau` (`stuns`, `stunned`, `gets_up`: chi decide), `alto_ondate.luau` (chi
    chiama e chi aiuta), `alto_piega.luau` (gesto e disegno), `alto_aiuti.luau` (gli alleati). Il motore disegna i blocchi a pezzi con
    `core.render.world_pieces`. Provarla: `/battaglia piega 1`, fino a 4: già stordito, con le pieghe prima già fatte.
* **La crepa.** Il punto si riapre e del nemico non c'è più niente: ne esce l'uomo che aveva mangiato, in ginocchio, grande com'era. Nel petto
  ha la crepa da cui il nemico era entrato: ogni tanto si riapre e ne spuntano pezzi, lui la richiude con le mani e parla per la prima volta.
  Gli sposi arrivano ai due lati del velo: quattro colpi a tempo di tamburo, i loro e quello del giocatore, la chiudono un quarto alla volta;
  un colpo fuori tempo la fa riaprire un momento. Le pose sono `crepa_*` in `tools/make_fight_clips.py`.
* **La leva** la abbassa il giocatore. L'uomo se ne va, il velo cade, gli sposi si toccano per la prima volta, arriva la Morte, la
  Morsalto risale da sotto l'anello.
* Chi cade si rialza lì vicino e lui riprende fiato (30% della guardia; 15% mentre lo si piega). La guardia cresce con il numero dei giocatori.
* L'andamento viene dal piano approvato. Battute, numeri, quale attrezzo sta in quale mondo e il colpo a tempo sono proposte di Claude.

## Come ci si arriva, il conto delle anime e che cosa succede dopo (28 dicembre 2026)

* **Ci si arriva dal laboratorio.** Finito l'ultimo atto la breccia resta aperta: tasto destro sulla leva, Dado chiede se si va, e si
  passa nella Soglia (`core.room_send`). La stanza `soglia` si avvia da sola, nel gioco del menù e in `tools/track.sh`.
* **La Morte sull'anello.** Tasto destro su di lei: dice quante anime mancano ("Ne mancano otto. Io ho tempo. Loro no."), o che il conto
  torna. Un secondo tasto destro entro 9 secondi riporta a casa: quello che è fatto resta fatto (`patto.luau`).
* **Il conto** lo tiene `mods/pact`, uguale in tutti i mondi del server: cimitero e wasteland dicono quante ne hanno rimesse in
  ordine, comprese le dieci del Celebrante, che prima nessuno contava.
* **La soglia è di due terzi.** Il piano dice 40 su 60, ma le missioni secondarie costruite oggi ne danno 31 in tutto: ne bastano **21**.
  Quando le missioni ci saranno tutte il conto torna da solo a 40 su 60. Si cambia in `mods/pact/init.luau`: `SHARE` è la parte
  che serve, `THERE` quante ce ne sono in ogni mondo. Per provare: `/battaglia anime N`.
* **La nave è quella del giocatore.** Nella Secca della battaglia ogni parte si vede al livello comprato nel cantiere, e conta: i
  cannoni per la ricarica, vele e motori per la velocità, lo scafo per i colpi che toglie, la prua per l'urlo di Vela. Nel finale Nina la rimette
  a nuovo coi pezzi della macchina: tutte e sei le parti passano al livello 3, e restano così anche nella Secca vera.
* **I titoli di coda**, poi tutti a casa.
* **Le nozze** (`mods/wedding`) sono nella sandbox, vicino a dove si nasce, in un posto piano e libero che il mod si cerca da solo
  senza toccare un blocco. Suona una campana, sulla mappa c'è un segno, e la festa comincia quando un giocatore arriva al tappeto.
  La vedono tutti insieme, allo stesso punto. Poi decide il conto: o gli sposi restano lì, sotto l'arco, e ci si parla; o se ne vanno
  insieme alla Morte, e restano una falce, un velo e una fede. Per provarle: `/nozze vivi`, `/nozze via`, `/nozze dopo vivi`,
  `/nozze dopo via`, e `/nozze vere` per tornare alla storia.
* **Dal 28 dicembre**, chiesto da Giacomo: i visi stanno sulla testa mentre ci si muove, gli sposi ballano un valzer in presa con giro e
  casqué (`tools/make_nozze_clips.py`), gli invitati ballano, e se Tarantolone è stato battuto o perdonato viene a ballare anche lui
  (`/nozze orco` per vederlo subito; `/nozze minuto N` salta al secondo N).
* Battute, tempi e aspetto della festa sono proposte di Claude.

## Le schegge degli altri mondi

Fra un atto e il successivo di ogni mondo il taglio scivola: chi è lì si trova per 30-60 secondi in un pezzo di un altro mondo
del gioco, con le sue regole (`schegge.luau`, terreno in `schegge_pianta.luau`, disegno e telecamere in `schegge_schermo.luau`;
prova con `/battaglia scheggia 1`..`8`). Due per mondo, mescolate a ogni partita, e nessuna si ripete finché non sono uscite
tutte. Intanto quel mondo aspetta, e si torna all'inizio dell'atto nuovo.

| N | Scheggia | Regola | Si supera |
| --- | --- | --- | --- |
| 1 | Parkour | il pavimento cade alle spalle, poi due muri su cui correre e una corda (tasto destro) | arrivando in fondo in 40 s |
| 2 | Pista dei kart | un giro contro il proprio miglior giro (la prima volta contro un fantasma a 13,5 m/s) | arrivando prima |
| 3 | Sparatutto | telecamera dall'alto, 27 cubi in tre ondate | abbattendone 18 |
| 4 | Gioco a piattaforme | vista di lato: il nemico è una lama sottile che va e viene | saltandogli tre volte sul bordo |
| 5 | Arena | dieci Scarti al chiuso, quattordici colpi a testa, poi la spada | battendoli tutti in 40 s |
| 6 | Tower defense | il nocciolo cammina verso il cristallo; tre torri subito e una dopo 9 s | rompendolo prima che arrivi |
| 7 | Landa | vista dall'alto, un'orda di 22 e una pozione sola | battendoli tutti in 34 s |
| 8 | Backrooms | un corridoio al buio, con qualcosa dietro | arrivando alla luce |

L'ottava non sta nel mazzo: è un portale dell'anello cucito male, fra il secondo e il quarto in cui si entra. Chi supera una
scheggia trova il nemico più lento per 50 secondi (aspetta quasi il doppio fra un colpo e l'altro) e la vita piena; chi la perde
non perde niente. Numeri, regole e testi sono proposte di Claude.

## Un corpo solo

Tutte le forme sono tagli dello **stesso** corpo (`at(x, y, z, w)` in `corpo.luau`): un taglio è un punto e tre angoli,
cioè quanto x, y e z sono girati verso w (`C.CUTS`). Lungo w si incontrano una dopo l'altra:

| `/entita` | Taglio | Che cosa si vede |
| --- | --- | --- |
| 1 | prima del palmo | cinque dita staccate, con le sagome di Ospite, Lanterna, Celebrante, Divoratore e Custode |
| 2 | dentro il palmo | le dita sono una mano; andando avanti il palmo cresce e diventa un pugno |
| 3 | dentro una parete lungo w | il guscio, chiuso da ogni lato |
| 4 | nel mezzo | la gabbia, con il nocciolo dorato scoperto |
| 5 | nel mezzo, girato di poco | la stessa gabbia, a scale: nessun cubo si è mosso |
| 6 | girato di 90 gradi | la parete: lungo w il corpo è sottile |

Il nocciolo si vede solo in certi tagli, e non c'è bisogno di nasconderlo: è la forma a farlo. All'interno ci sono i
mondi mangiati (pannelli delle camere, carta da parati e moquette delle backrooms, prato, mattoni dell'inferno). Le
piastre della pelle appartengono al corpo, quindi quando il taglio si sposta scorrono con lui.

## Come si disegna

`core.render.blocks` (motore, `docs/MODDING.it.md`) disegna 26 x 26 x 26 blocchi come un corpo solo, con texture e luce
del mondo. Il taglio si calcola in Luau, un quarto a fotogramma, 15 volte al secondo; il motore lo ricostruisce su un
altro thread mentre si vede quello di prima.

## Misure

27 dicembre 2026, PC di Giacomo, schermo vero a tutto schermo, senza vsync né limite di FPS:

| Forma | FPS in media | Peggiore 1% | Peggiore 1% mentre cambia | In più a fotogramma |
| --- | --- | --- | --- | --- |
| nessuna | 1700 | 878 | - | - |
| le dita | 1417 | 401 | 404 | 0,12 ms |
| la mano | 1347 | 422 | 402 | 0,15 ms |
| il guscio | 1185 | 627 | 531 | 0,26 ms |
| la gabbia | 1136 | 749 | 724 | 0,29 ms |
| la gabbia girata | 1024 | 704 | 741 | 0,39 ms |
| la parete | 1027 | 607 | 638 | 0,39 ms |

Altri 0,1 ms circa, già compresi, sono il calcolo del taglio. Senza l'altro thread il peggiore 1% scendeva a 92.

Combattendo, con un corpo sull'anello e uno in ogni mondo aperto (stesso PC, schermo vero, registrazione ogni due
secondi): da 710 a 1130 FPS in media ogni venti secondi, peggiore 1% mai sotto 177 dopo il caricamento.

Le dà `/entita misura`. **Android non è misurato**, né un PC lento.

## Proposte di Claude, da giudicare

* Le sagome delle dita, i colori, i solchi viola accesi, il pozzo e i pezzi di mondi attorno.
* La grandezza: 39 blocchi per lato.
* L'eco e i frammenti (Giacomo ha chiesto un modo di combattere da vicino, fra avatar e cose da lanciare): i numeri e l'aspetto.

## Manca, per le prossime tappe

* Tarantolone che batte il tempo solo se perdonato: oggi il tamburo c'è sempre, da lontano. Dal suo mondo qui non si legge niente.
* Le schegge provate a mano: muri e corda del parkour, guida del kart, comandi dall'alto e di lato.
* Nel ventre le anime sono ancora tre luci fisse: il conto vero oggi si vede dalla Morte sull'anello e attorno alla clessidra nel finale.
* Le armi vere che ognuno porta con sé dalla storia: oggi il corredo è uguale per tutti. Il corpo non è solido: ci si passa attraverso.
* La forza del nemico non cambia con il numero dei giocatori.
