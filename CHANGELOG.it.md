# Cambiamenti

*[Read in English](CHANGELOG.md) · [Leia em português](CHANGELOG.pt.md)*

Una voce per ogni alpha consegnata, la più recente in cima. Come si numerano e come si fa
un'alpha: [docs/BUILDING.it.md](docs/BUILDING.it.md#versioni).

## 0.26.0-alpha.1 — 2027-01-01

In breve:

- **La storia si può giocare fino alla fine**: il laboratorio dell'ingegnere rifatto da capo, la battaglia dei sette mondi
  paralleli, il matrimonio, e una casa che non è fatta di cubi.
- **La Secca**, un mare di nebbia in cui si arriva con la Morsalto e Vela, e un faro che dà la caccia a orecchio.
- **Pepe e Bruno in ogni mondo della storia.**
- **Si cammina sui muri e sui soffitti**, con i pannelli e gli stivali di gravità.
- **Le cadute fanno di nuovo male**, a meno di avere ai piedi gli stivali anticaduta.
- **Aggiorna client e server, e con loro gli add-on.** Una 0.25 entra ancora in una 0.26 e viceversa, ma senza le novità: non si
  cammina sui muri, e non si entra in un mondo con moltissimi add-on. I mondi salvati si aprono come sono; si rifà solo il terreno del laboratorio e della wasteland, tenendo borsa e missioni (il vecchio file resta accanto,
  `.old`).
- **Con i mondi nuovi il gioco pesa di più**: i file da scaricare sono il doppio, e su Android occupa circa 1,5 GB.

Una per una:

- Il protocollo è 142 (era 139). Vanno aggiornati sia client che server: ognuno fa la sua metà dei punti sulla gravità, sulla spada e sui file.
- **Si cammina sui muri e sui soffitti.** Due cose nuove. Il **pannello di gravità**, un blocco che si illumina: se ne trovi uno su un muro
  e ci cammini contro, continui in su, poi sul soffitto, finché hai pannelli sotto i piedi; fuori dai pannelli cadi come sempre. Gli
  **stivali gravitazionali**, da mettere ai piedi: a mano vuota, un clic destro su un muro o un soffitto, anche lontano, e quello diventa il
  tuo pavimento; un altro clic e torni giù. Gli altri ti vedono camminare lassù. Chiesto dalla community, e lo possono fare anche i mod
  (`core.body_gravity`).
- **Le cadute fanno di nuovo male.** Da un po' atterrare su un terreno piano non costava niente, da qualunque altezza. Ora è un punto di
  vita per ogni blocco oltre il terzo, contato quando si tocca terra. Gratis come prima: acqua, scale, scivoli, funi, deltaplano, e le
  mani che prendono un bordo. Gratis anche: scendere da dove qualcosa ti ha lanciato, passare in un portale verso un posto più basso,
  guidare, ed essere spostati dal gioco. Con meno gravità si atterra più piano.
- **Stivali anticaduta.** Ai piedi, nessuna caduta costa niente. Stivali di ferro, due piume e due gomitoli di lana. Nei mondi fatti di
  salti (camere di prova, parkour, platform, arena, laboratorio, pista, isole del cielo) si arriva con gli stivali già addosso. E
  `/rule fall_damage off` toglie il danno da caduta a un mondo intero, dove ci sono gli stivali.
- **Il pannello di gravità dice dov'è il su.** La faccia che sta in su è dorata, ed è il su di chi guarda: due giocatori su due muri
  vedono dorate due facce diverse dello stesso pannello. Lo possono fare anche i mod (`core.node_up_face`).
- **Camere di prova: la numero 19, «il muro è un pavimento».** Pannelli di gravità e portali insieme, per superare una fossa. Anche nei
  mondi già iniziati.
- **La spada colpisce con una mano sola.** In prima persona il colpo è un fendente dall'alto a destra al basso a sinistra, con il
  braccio sinistro fermo: prima si alzavano tutte e due le braccia davanti agli occhi. Un clic veloce fa vedere il colpo intero, a chi
  lo dà e a chi guarda. Se si colpisce camminando, saltando o accovacciati, le gambe continuano a camminare invece di scivolare nella
  posa del colpo. Ogni arma aggiunta da una mod si muove così, qualunque nome abbia. Lo ha chiesto la community, per una mod di spade
  laser.
- **Chi si ferma, si ferma.** Visto da fuori, un giocatore continuava per mezzo secondo a camminare sul posto, o restava nella posa del
  salto.
- **Zucca, anguria e fetta di anguria hanno un'icona loro.** Nelle caselle le prime due erano un quadrato a righe arancioni e uno a
  righe verdi, e la fetta era minuscola. I blocchi piazzati sono quelli di prima.
- **Le mani non passano più attraverso il corpo.** Quando un personaggio passa da un gesto all'altro (il piccone alzato, l'arco teso, la
  scivolata) il braccio prendeva la strada più corta, spesso attraverso la pancia. Ora la mano gira attorno al corpo. Vale per tutti
  i personaggi e per quelli delle mod.
- **Gli abitanti dei villaggi non si spengono più.** In un mondo con molte botteghe il gioco poteva spegnerli tutti ("villagers
  switched off" in chat), perché cercavano posto per troppi edifici nello stesso istante. Ora ne cercano uno alla volta, senza
  scatti.
- **Un mondo può avere il doppio dei file.** Il sandbox con molti add-on arrivava al limite di 8192 fra modelli, texture e suoni, e
  restava fuori il codice delle mod sul computer di chi gioca: niente nozze, niente porta di casa. Ora sono 16384.
- **`/evento`: gli eventi nuovi, dal vivo.** Per gli admin: apre un elenco con un pulsante per ogni incontro con Pepe e Bruno, per il
  finale e per le mosse degli alleati; con un nome (`/evento inferno`, `/evento piega 2`) ci va subito, da qualunque mondo, e l'evento
  comincia da sé. Nella Soglia, per il primo minuto, nessun colpo butta giù chi guarda.
- **Pepe e Bruno in ogni mondo della storia, con un numero che cresce sempre.** Dodici incontri nuovi: Inferno, Backrooms, Wasteland,
  valle dei due eserciti, arena, parkour, isole del cielo, landa, cimitero, pista, stanze di prova e Secca. Alcuni si vedono dalla
  strada, altri vanno cercati. Il numero della bomba conta gli incontri fatti, in qualunque ordine; vale anche per il laboratorio e
  per la cripta. `/prove` e il diario dicono quali hai visto e quanti ne mancano. Le case del quartiere delle Backrooms con la luce
  accesa si riconoscono dalla strada: hanno le finestre illuminate.
- **Parkour: le corde che salvano Pepe e Bruno si vedono.** Il tiro aggancia due corde al braccio di una gru, sul bordo
  dell'atterraggio della prima corda: ognuno dei due afferra la sua con tutte e due le mani, ci dondola e si lascia andare sul pad.
  La gru compare anche nei mondi già iniziati.
- **Cimitero: i morti che tornano a dormire si riscavano la fossa.** Uno dopo l'altro si inginocchiano, scavano con le mani, si
  sdraiano nella buca e si tirano addosso la terra. Mentre Pepe e Bruno parlano, l'inquadratura li tiene tutti e due.
- **Pista: il kart con la bomba va dalla parte giusta.** Esce dalla piazzola di muso, gira le ruote davanti prima di curvare e segue
  la traiettoria che quelle ruote gli danno. Resta contromano: è l'idea di Pepe.
- **Stanze di prova: la finestrella sopra la stanza 06 è di un blocco solo.** Ci passa un portale, non chi gioca. Si restringe anche
  nei mondi già iniziati.
- **Chi si allontana da un discorso riha i suoi clic.** A qualche passo da chi parlava, la frase restava aperta e il tasto sinistro
  non faceva più niente: niente portale blu. Ora il riquadro si chiude, e il discorso riprende quando si torna vicino. In più
  giocatori, va avanti con chi è rimasto.
- **Secca: dal faro si può scappare.** Il fascio si agganciava al primo tocco e girava più in fretta della nave: chi non era già
  dietro un relitto affondava in quindici secondi. Ora insegue solo chi ci resta dentro, gira più piano e dopo un morso perde la
  nave per un po'; dai cerchi rossi si esce virando. Un cerchio azzurro segna il riparo più vicino, da dove si spara alle catene.
- **Secca: anche l'abbordaggio e il buio si capiscono.** A piedi, un cerchio azzurro segna il prossimo riparo e una scritta avvisa
  quando la luce arriva; chi cade riprende accanto alla vecchia nave, non sul suo ponte da cui non si usciva; sulle assi del faro uno
  scrollone fa inciampare, non rifare tutta la salita. Nel buio lo schermo dice quando far urlare Vela, quando sparare e quando
  scansarsi, e una carica dà un morso solo, un po' più leggero.
- **Secca: il faro cerca, non sa dove sei.** Gira da solo fra i relitti e si volta quando sente: vele spiegate, cannonate, scatti. Più
  rumore si fa, più in fretta arriva. Al terzo rumore dallo stesso posto morde lì. Una barra «Rumore» e una scritta dicono che cosa
  ha capito: «Non sa dove sei», «Ha sentito qualcosa», «Ti vede!». Un morso zittisce i cannoni
  per cinque secondi: correre e sparare non conviene.
- **Secca: l'abbordaggio lo fai tu.** Spezzate le catene, il mostro è stordito: accosta piano alla coda, nel cerchio azzurro, e lancia i
  rampini col clic sinistro. La telecamera mostra il dorso e il faro da raggiungere, e in alto c'è sempre l'obiettivo con i metri.
- **La Morsalto scatta.** In battaglia, **Spazio**: di traverso con A o D, indietro con S, altrimenti avanti. I motori migliori la
  ricaricano prima.
- **La Lanterna colpisce anche mentre affonda.** Presa al cuore batte la coda sulla nave: via dal cerchio rosso. Poi si perde nella
  nebbia e torna da un'altra parte, con ombre false di sé che l'urlo di Vela scioglie.
- **Nave e mostro più definiti.** La Lanterna è rifatta con pezzi di navi vere, e tutte e due hanno assi, chiodi e venature nitidi anche
  da vicino. Per i mod: un modello può chiedere trame a pixel (`docs/MODDING.it.md`).
- **Bordi smussati.** Nuovo pulsante in fondo al pannello Video, acceso sui computer e spento su Android; vale dal prossimo avvio.
- **Nella Secca si va davvero in nave, e con Vela.** Nina non parte se non si è a bordo. La Morsalto si alza, Vela urla, il cielo si
  squarcia e la nave ci entra; fra un mondo e l'altro c'è un tratto di buio e scintille che corrono intorno; poi un secondo varco, e la
  nave esce nella nebbia. Chi resta a terra la vede sparire. Un clic salta l'arrivo.
- **La Morsalto viene a prenderti.** `/morsalto` squarcia il cielo: la nave esce dal varco, si affianca a chi l'ha chiamata e lancia una
  corda, all'aperto o fra le foglie:
  clic destro per salire, e di nuovo per scendere. Si può salire e scendere in più d'uno.
- **La statuina della Morsalto si usa anche guardando il cielo.** Prima funzionava solo con un clic destro su un blocco vicino, e in aria
  non succedeva nulla. Alla fine dell'incontro con Vela un avviso dice ora come si usa. Dove non c'è cielo, come nelle Backrooms, un
  avviso dice che la nave arriva solo all'aperto: prima restava incastrata nel soffitto.
- **La Morsalto attracca.** Al timone, **F**: scende sul terreno che ha sotto, si ferma e lancia la corda; ancora **F** e riparte. Da
  attraccata il timone non la muove. Anche con `/morsalto attracca` e `/morsalto disattracca`.
- **La Morsalto ha un solo posto di guida, a poppa.** Il timone sta sempre sul cassero, sopra la cabina: nel sandbox, in viaggio e
  nella Secca. Due scale, una per lato della porta, uniscono ponte e cassero; si salgono camminando, anche in volo e in virata. A ogni
  livello dei suoi pezzi il posto di chi guida e le scale restano liberi. I fiocchi sono legati ai loro cavi, con le scotte a bordo.
- **Scendere stando in piedi su una nave non è più una caduta.** Dopo una discesa di oltre venti blocchi, anche solo per attraccare, il
  primo gradino uccideva. Saltare sul ponte da un'altezza fa male come prima.
- Per chi fa mod: `core.craft.mount` monta anche un veicolo su un altro. Resta solido e segue chi lo porta senza scostarsi.
- **Pepe si presenta una volta sola.** Prima contava solo un incontro visto fino in fondo: chi andava via a metà si risentiva «Io sono
  Pepe, detto Miccia» nel mondo dopo, e nel sandbox lo diceva sempre. Ora basta averlo sentito una volta, in qualunque mondo.
- **Bruno si ripara e tossisce come si deve.** Quando si accuccia le mani stanno sulla testa, e sbircia; quando tossisce il pugno
  segue la bocca, senza passare dal collo. `/evento valle` comincia anche se davanti c'è la buca di una granata.
- **Un finale per chi li trova tutti.** Dopo l'ultima battaglia e le nozze, Pepe e Bruno arrivano nel sandbox con la prova numero
  cento. Quello che ne esce resta lì, sospeso sopra il prato. Poi ogni tanto si rifanno vivi, e il numero va avanti.
- **Una casa che non è fatta di cubi.** Alla fine di quel finale Bruno ti dà il suo congegno. Tenuto in mano, il tasto destro apre una
  porta su un soggiorno iperrealistico, con la luce vera della finestra; accanto alla porta una leva porta la sera. Nel motore: un
  modello può portare con sé la propria luce, già calcolata, con due stati fra cui sfumare (`docs/MODDING.it.md`), e le texture di un
  modello possono essere JPEG.
- **Nella casa c'è un oggetto per ogni mondo**: la stufa accesa, la motosega appoggiata alla legna, la partita di scacchi rossi contro
  blu, il veliero, il cristallo con la sua balestra e gli altri. Nessuno è spiegato: l'elenco è in `games/casa/README.it.md`. La sera la
  stufa illumina l'angolo del divano.
- **La casa ha una porta vera.** Dal prato è una porta come le altre, con telaio, anta e maniglia: compare chiusa, ferma chi ci va
  contro, e si apre sui cardini solo quando la stanza è tutta caricata. Prima si vedevano il vortice verde, il nero e i blocchi di
  sostegno. Le pareti del vano, che dal prato andavano verso la stanza e dalla stanza verso il prato, non ci sono più. Per i mod: i
  portali fra stanze possono essere piatti (`core.room_portal_set`, ultimo argomento) e `core.portal_ready` dice quando il mondo di là
  è pronto da guardare.
- **La porta della casa resta aperta alle spalle di chi passa.** Tornando sul prato era di nuovo chiusa e si riapriva, e la prima volta
  che si entrava si vedeva per un attimo il vortice verde. Ora si spalanca, fin quasi di fianco al telaio.
- **Il gioco non si inchioda più mentre si leggono i modelli di un mondo.** Dietro la porta della casa scendeva a 4 fotogrammi al
  secondo, con fotogrammi singoli fino a 240 ms. Ora la lettura e la decompressione delle texture le fa un thread a parte, che lascia il
  passo al gioco, e alla scheda se ne manda un po' per fotogramma: il più lungo dura circa 16 ms, e la porta non si apre più tardi di
  prima. Vale per tutti i mondi.
- **Uno specchio mostra quello che c'è oltre i portali.** In quello della casa, nel vano della porta il prato non c'era. Mostra al
  massimo due aperture; le altre sembrano chiuse.
- **Uno specchio funziona anche visto attraverso un portale.** Dal prato, quello della casa era una lastra grigia. E uno fuori dallo
  schermo non viene più disegnato.
- **La porta della casa funziona anche messa una seconda volta.** Spostata altrove, a volte non si apriva mai, e in casa non c'era più la
  porta per uscire. Valeva per ogni portale fra stanze chiuso e rimesso con lo stesso nome.
- **Pepe e Bruno recitano i loro gesti.** Le bombe si lanciano con un braccio, guardando il bersaglio: prima era il gesto del tiro alla
  fune, rivolto a chi ascolta. Si inginocchiano alla miccia, porgono il bracciale, accendono la torta, guardano il congegno mentre si
  scalda, e da terra si rialzano invece di trovarsi in piedi. Per andarsene corrono, ed entrano nello squarcio uno alla volta. Vale per
  tutti gli incontri, il laboratorio, la cripta e le nozze. Sono otto clip nuove, `bom_*`, di `tools/make_famiglia_clips.py`.
- **Passando vicino a molti portali, un mod non si spegne più da solo.** Trenta secondi dopo aver perso di vista una stanza il gioco la
  chiudeva senza avvisare, e un suo disegno poteva finire al mod di un'altra: nell'arena Pepe e Bruno restavano muti e al buio.
- **Una creatura si gira, non scatta.** Prima passava da un verso all'altro in un fotogramma; ora mezzo giro dura un terzo di secondo.
  Vale anche per gli invitati alle nozze, dove Vela e Dado non ballano più dentro una sedia.
- **Nella landa, chi arriva dopo che hai rotto un barile non ne prende più il posto.** Pepe poteva avere il bordo dorato del bersaglio e
  la barra «BARREL» in cima allo schermo.
- **Chi scende da un blocco non si aggrappa più al muro per un attimo**, e una creatura che passa sopra un baule non va più avanti e
  indietro sul posto.
- **Un portale fra stanze tiene il suo posto per tre secondi dopo che l'ultimo giocatore vicino se n'è andato.** Quando se ne
  attraversava uno, le due stanze toglievano tutti i loro portali e li rimettevano.
- **Un mod che sta in due mondi, visto attraverso un portale, disegna i modelli giusti.** Prendeva i numeri del mondo in cui si è.
- **Il server si chiude senza cadere.** Con più mondi aperti, fermarlo poteva farlo cadere a metà, e i mondi non ancora chiusi
  perdevano ciò che era cambiato dall'ultimo salvataggio: usavano la memoria comune (`core.shared_storage_*`) del primo, già chiuso.
- **Da dietro una porta piatta non si passa più.** Chi si appoggiava al retro finiva dall'altra parte.
- **Una porta tolta non lascia più un buco.** Un portale temporaneo verso un altro mondo, una volta chiuso, poteva restare disegnato
  dov'era.
- **Cimitero: si combatte solo con le armi di quel mondo.** Pala, La Promessa e falce fanno combo e danno, il guanto colpisce
  come prima. Con qualsiasi altro oggetto in mano non parte nessun colpo né luce, e l'arco non si tende: lo dice un avviso.
  Per i mod: `archery:pre_draw`, che si può annullare.
- **Il laboratorio dell'ingegnere è rifatto da capo.** Cinque luoghi: l'ingresso con sette serrature, l'officina con sette
  prove, lo studio con il nastro, la sala della macchina e la galleria a nord. In officina si ripara **Dado**, il vecchio
  robot assistente, che poi combatte accanto ai giocatori: può essere smontato, e si rimette in piedi riportandogli la
  testa e tenendo premuto il tasto destro per tre secondi. **L'Ospite** ha quattro parti (la gabbia, il crollo, il buio, la
  macchina) e si ferisce solo il nocciolo dorato; chi cade riparte dalla parte in cui era. Poi si fugge in kart su una
  strada che crolla. Con le chiavi del cimitero, della wasteland e del faro si torna per l'ultimo atto. In una partita
  salvata il terreno del laboratorio viene rifatto, tenendo borsa e missioni.
- **`core.render.blocks`**: un mod disegna un corpo fino a 28 x 28 x 28 blocchi, con le texture e la luce del mondo, grande e
  girato come vuole; costruito fuori dal thread dei fotogrammi. `tools/soglia.sh` mostra a che serve: un mondo nero con il
  corpo a quattro dimensioni dell'ultimo nemico, `/entita` da `1` a `6`.
- **La battaglia dei sette mondi paralleli** (`games/soglia`). Dall'anello della Soglia sette portali portano ad
  altrettanti mondi, ognuno con una fetta dell'ultimo nemico e una tacca. Tolta la tacca il mondo si chiude: il suo colpo
  passa agli altri, che si fanno più duri, e chi ci combatteva viene ad aiutare. Chi non ha da sparare colpisce la sua
  eco, una copia piccola che cammina nell'arena, con qualsiasi arma, o lancia i frammenti che lascia. `/battaglia` (admin). Più corpi di
  `core.render.blocks` con numeri vicini ora si vedono tutti: prima ogni coppia diventava uno solo.
- **La Cripta della battaglia** (`/battaglia 2`). Pepe e Bruno sono
  lì, la polvere nera che cade dai solchi si porta alla pentola e diventa la bomba che apre il guscio, in tre atti: le rovine,
  la lava che sale, le stanze di prova appese dove Bruno entra e la accende. `/battaglia 2 3` parte dal terzo.
  A nocciolo scoperto, altri tre mucchi fanno la bomba grande di Pepe: Bruno la fa cadere fra due porte, sempre più veloce, mentre i due
  litigano su chi accende la miccia, e l'ultima porta si apre nel nocciolo.
- **Il laboratorio della battaglia** (`/battaglia 5`). La stanza gira con la gabbia, un quarto alla volta, e una parete diventa
  il pavimento: su ogni lato c'è un freno da tirare. Poi Dado tiene ferma la gabbia e una piastra lancia dentro, davanti al
  nocciolo. Oppure si lancia Dado (tasto destro): è un dado, rimbalza da una parete all'altra, e ogni volta che gli si gira la stanza sotto ricade sul nocciolo più grande. È truccato. Per i mod: `core.view_roll(gradi, true)` inclina la vista in prima persona.
- **La valle della battaglia** (`/battaglia 6`). Rossi e blu insieme contro la legione e contro la mano, che cala come un pugno
  di blocchi: farla cadere sulle cariche, portare i colpi dei rossi al carro dei blu, salirle sulle nocche mentre Basoalth la
  tiene giù. A nocciolo scoperto, la tregua: si tiene lo sguardo su tre segni, rossi e blu sparano insieme, e Basoalth scaglia nel nocciolo un pezzo di montagna coi soldati sopra.
- **La Secca della battaglia** (`/battaglia 1`). Sulla Morsalto riparata, con Vela a prua: quattro fari che sparano raggi
  sul mare e si abbattono a bordate, navi nemiche che combattono e si affondano, si speronano o si trascinano con l'arpione, poi di prua nel varco che il suo urlo tiene fermo.
  A nocciolo scoperto, tenendogli la prua contro, Vela riempie i polmoni, apre il mare con un urlo, e le navi affondate risalgono tutto attorno, sparano insieme e lo speronano.
- **Le isole della battaglia** (`/battaglia 7`). In aria, con ali e correnti: parafulmini su isole che poi crollano, nubi cariche in
  groppa alla Manta, un tuffo sulla crepa nel palmo. A nocciolo scoperto, l'occhio del ciclone: sei nubi cariche in cerchio, arriva il
  branco, il vento scaglia le isole crollate, e si chiude in picchiata col fulmine addosso.
- **Il cimitero e la wasteland della battaglia** (`/battaglia 3`, `/battaglia 4`): i due lati dello stesso muro. Nel cimitero, in terza
  persona, la combo lancia in aria i pezzi del muro e Lisandra li falcia; nella wasteland il muro gira in mezzo a una strada ad anello, e
  dal buggy gli si strappano le piastre con l'arpione, con le copie di Tobia lanciate negli ingranaggi. Un colpo buono da una parte apre
  un punto debole dall'altra. Lisandra combatte anche da sola, fra cripte, cappelle e tombe; e quando il nocciolo si scopre, se la si difende mentre si concentra, chiama i morti: quaranta si alzano dalle tombe e gli si lanciano contro. Nella wasteland si rimandano indietro le bombe
  del muro (destro, quando il cerchio si chiude) e si arpionano le carcasse per lanciargliele. Quando il nocciolo si scopre si può arpionare Tobia e lanciarlo dentro: si moltiplica, fa moltissimi danni e torna sul suo camion.
- **La fine, e le nozze.** Dalla leva del laboratorio si passa all'ultima battaglia, in una partita normale. Le anime rimesse in ordine nel
  cimitero e nella wasteland si contano insieme (`mods/pact`): la Morte, sull'anello, dice quante ne mancano, e alla fine decidono la sorte
  degli sposi; ne bastano 21 delle 31 che ci sono oggi. La Morsalto della battaglia è quella potenziata dal giocatore, e il finale la
  rimette a nuovo. Dopo i titoli di coda, le nozze nella sandbox (`mods/wedding`, `/nozze`): il valzer
  degli sposi, gli invitati che ballano e, se è stato battuto o perdonato, l'orco Tarantolone.
- **Le schegge degli altri mondi** (`games/soglia`, `/battaglia scheggia 1`-`8`): fra un atto e l'altro della battaglia il taglio scivola e per
  mezzo minuto si gioca in un pezzo di un altro mondo, con la sua telecamera e le sue regole: parkour, kart, sparatutto, piattaforme, arena,
  tower defense, landa, backrooms. Chi la supera rallenta il nemico. Per i mod: `core.body_parkour`, il parkour a un giocatore solo.
- **Il più alto e la fine** (`games/soglia`): l'ultima tacca si combatte sull'anello, contro la copia più alta dell'ingegnere, che ha le armi e
  l'aspetto di chi la combatte: ognuno, sul proprio schermo, vede sé stesso. Rotta la sua guardia si cade in uno dei mondi chiusi, e chi ci ha combattuto gli toglie un attrezzo. A mani vuote tocca a chi gioca: ogni volta che resta stordito, con lo sguardo si piega attorno a lui un lato dell'anello, e ogni piega gli toglie una dimensione. Lui per ripicca chiama altri nemici, entrano anche gli alleati, e si va avanti finché tutto si chiude in un punto. Poi il velo, la leva e gli sposi. `/battaglia 9`.
- **Il ventre** (`games/soglia`): chiusi i sette mondi la soglia inghiotte chi c'è sopra. Cinque stanze al buio, dove si segue l'urlo di Vela e
  non le voci, e i ricordi della copia più alta dell'ingegnere. `/battaglia 8`.
- **Nel cimitero della battaglia si colpisce solo con armi e attrezzi**, compresi quelli dei mod. Per i mod: `core.item_counts_as` dice che un
  oggetto è un'arma o un attrezzo quando i suoi numeri non lo dicono; chi si consuma con l'uso (zappa, cesoie) ora conta come attrezzo.
- **Per i mod: `core.render.player` e `core.render.as_player`**: disegnano il giocatore, con la sua specie, i colori e i vestiti, in una scena o
  al posto di una creatura, anche allungato.
- **La giacca trovata sulla vecchia nave** ora è un camice da scienziato bruciato sull'orlo.
- **`core.view_free(on, lift, rest)`**: dove torna la telecamera attorno a chi guida, in gradi da dietro: ciò attorno a cui si gira resta
  in vista.
- **Cavalcare qualcosa con le ali**: `core.body_glide` e `core.body_balloon` insieme, e si vola dove si guarda, anche in salita.
- **La Secca, il mare di nebbia della Lanterna.** Con l'add-on `morsalto`: si chiama la nave, si sale e si parla con Nina, a
  prua; parte chi è a bordo. Lì Vela affronta la sentinella che le ha preso la famiglia, in tre parti: la luce, l'abbordaggio,
  il buio. Dal finale si esce con la lente del faro, la chiave che mancava per l'ultimo atto del laboratorio; Vela riporta a
  casa chi glielo chiede. `/secca 1`, `2`, `3`, `fine` o `capo` (admin) partono da lì.
- **La Morsalto in sei parti**, ognuna a tre livelli: i pezzi migliorati con Ferro a bordo valgono nel sandbox e in battaglia.
- **Dado guida lo scontro con l'Ospite.** In ogni fase dice a ciascun giocatore una cosa alla volta, guardando che cosa ha
  in mano e che cosa ha già fatto; la barra delle missioni la tiene scritta e un segno azzurro sta sul punto da
  raggiungere. Fatto a pezzi, spiega prima di tutto come ripararlo. Si ripara anche con la corda in mano, un colpo non
  ferma più la mano, e appena riparato non lo tocca niente per 12 secondi. Le valvole sul fondo ora si chiudono.
- **Missione secondaria nel laboratorio: il braccio di Dado.** Riparato Dado, gli si parla con il tasto destro: gli manca il
  braccio da saldatore. Tre pezzi, ognuno con un attrezzo dell'officina: la cella dietro una rete (portali), il mirino sulla
  schiena dello Spazzino, che scappa (gelo), la canna murata nello studio. Lo si monta a mano, lo si prova contro quattro
  scarti, e da lì Dado spara: agli scarti, alle sfere che gli arrivano addosso e al nocciolo dell'Ospite quando è aperto.
- **Pepe e Bruno in laboratorio.** Sullo scaffale alto dello studio, dove si sale con la corda, c'è un pulsante con scritto
  di non premerlo. Disturba la quarta dimensione: le luci saltano, l'aria si strappa, e il portale di Bruno si apre da solo
  proprio lì, con loro due dentro e più sorpresi di chi guarda. Pepe ha la bomba numero sessantadue, Bruno dice che qui no,
  ma la miccia è già accesa: Pepe la lancia contro il muro, e dentro c'è la canna. `/laboratorio arma` parte dalla
  missione, `/laboratorio armato` la dà per finita.
- **Il portone del laboratorio** è di ferro arrugginito, con i denti che mordono uno nell'altro. Con la settima chiave si
  apre a scatti, a metà si blocca, trema, e poi cede di colpo con un botto. `/laboratorio portone` lo fa rivedere.
- **La torcia fa un cono di luce**: si vede il fascio nell'aria, con il pulviscolo, e dove arriva illumina davvero muri,
  oggetti e creature. Per i mod: `core.light_beam` e l'effetto `"cone"`.
- **La fuga in kart.** Battuto l'Ospite scatta l'allarme: il laboratorio sta per subire una variazione di fase nella quarta
  dimensione, e bisogna andarsene. Fuori, intorno alla strada, il cielo si apre su altri universi: un pianeta tagliato a
  metà con gli strati in vista, pezzi di mondi alla deriva, e altri kart che corrono la stessa strada accanto e a testa in
  giù: li guida chi guarda, con il suo kart e il suo aspetto. Per i mod: `core.sky_cosmos` e `core.render.own_body`.
- **Le battute non finiscono più sotto le barre.** Il gioco tiene il conto di quante barre ci sono sopra gli oggetti
  (salute, armatura, nitro, fame, esperienza, fiato) e le scritte si spostano appena sopra l'ultima; nitro e armatura
  non si coprono più a vicenda. Per i mod: `core.hud.above` e `core.hud.bar`.
- **L'Ospite, ultima parte:** agganciandolo si vede la corda vera, arancione, con il rampino piantato, e i bracci della
  macchina lo tengono con cavi di ferro. I pezzi dei tentacoli ora seguono la curva anche in diagonale.
- **Dopo la lava il pavimento torna per un motivo.** Dado manda su la piattaforma di riserva: la lava scende, i lastroni
  salgono fumando dal pozzo e si agganciano, e chi era caduto là sotto sale con loro.
- **Una bobina per il rampino, nell'ultima parte dell'Ospite.** Ai tre bracci spenti della macchina ci sono bobine ancora
  buone: ci si passa sopra e una si monta sul rampino, dove si vede. Solo così la corda, agganciata, gli manda una scossa dopo
  l'altra; ognuna lo rende un po' più solido, finché un braccio in più riesce ad afferrarlo. Una per ogni giocatore.
- **Corda: si risale più di tre volte più in fretta** (Maiusc, da 3 a 10 metri al secondo), ovunque ci sia una corda.
- **Laboratorio, dopo la prima prova.** Gli attrezzi si vedono in mano. Con un attrezzo in mano il tasto destro preme ciò
  che si ha davanti, e i comandi dell'attrezzo sono scritti sullo schermo. La trave della corda brilla e la torcia
  illumina il tasto giusto. Al posto dei vetri ci sono reti: fermano il corpo e non i portali. I due generatori
  dell'Ospite si staccano a mano entrando dal portale, o con una sua sfera. Entrando nella sala scatta l'allarme e
  l'Ospite esce dalla breccia attaccando. Nello studio c'è la postazione dell'ingegnere: consolle, megaschermo,
  registratore a nastro. I sette piedistalli davanti al portale non ci sono più, neanche nelle partite salvate.
- **Un portale, un corpo o un modello dietro un vetro si vede attraverso il vetro**: prima gli era disegnato sopra.
- **Veicoli e corpi non vibrano più.** Tutto ciò che è mosso da un'altra macchina (gli altri giocatori, alla guida o a
  piedi, le creature, il carrozzone di Tobia nell'inseguimento, le bare e il gigante della pesa) va in modo uniforme fra
  un messaggio del server e il successivo. Con due giocatori su un solo PC, l'irregolarità del buggy dell'altro è scesa
  dal 35-44% al 2-3%.
- **Chi è trascinato sta disteso e si dimena**, chiunque sia: alcuni nuotavano nell'aria e altri venivano trascinati in
  piedi.
- **Corde e arpioni sono di chi li spara.** La corda che traina il carrozzone di Tobia la vedono tutti; quella legata al
  Divoratore di strade parte dal buggy di chi ha sparato, e solo lui ne vede la barra; la torretta si vede anche sui
  buggy degli altri.
- **Dopo il Divoratore di strade, e dopo il traino di Tobia, si torna tutti alla chiesetta**, anche chi è a piedi: prima
  un amico restava nel canyon.
- **Storia**: Tobia è contento di sposarsi, ed è stato inghiottito dal Divoratore di strade mentre tornava: lo dicono le
  sue battute prima dell'inseguimento e davanti al velo. Lisandra ha firmato il patto perché non morissero entrambi.
- **Il Gran Premio è più cattivo**: i tricicli hanno un rampino e per due secondi si fanno tirare da chi è davanti, anche dal
  giocatore, rallentandolo (una sterzata secca o il nitro spezzano la corda); dal bordo gli abitanti lanciano bombe, con il
  cerchio rosso dove cadono. L'arpione su chi è davanti ora fa da fionda, e su una bomba la rispedisce a chi segue. Uno dei tre
  sperona, uno aggancia, uno perde olio. C'è una scorciatoia fra i rottami, e tre coppe: bronzo, argento e oro. Chi va
  sulla sabbia rallenta, e chi passa il muro di gomme viene rimesso in pista e resta fermo per penalità; **N** rimette in pista chi si è incastrato. Le ruote dei tricicli girano. In una partita salvata il terreno della wasteland viene rifatto, tenendo borsa e missioni.
- **Per le mod**: sulla macchina di un giocatore `core.mob_pos` dà il posto in cui la creatura è disegnata, che si muove a
  ogni fotogramma; `core.player_body` dà il numero con cui gli altri conoscono il corpo di un giocatore, per
  `core.body_spot`.

## 0.25.0-alpha.1 — 2026-12-26

- Il protocollo è ancora 139, ma vanno aggiornati sia client che server: i mondi disegnano con funzioni che ha solo il
  client di questa versione. I mondi si leggono come sono. I due mondi degli sposi hanno luoghi nuovi: in una partita
  salvata il terreno di quei due si rifà la prima volta che la si apre, tenendo borsa e missioni (il file vecchio resta
  accanto, `.old`).
- **La wasteland di Tobia ha il secondo atto.**
  - **La pesa dei camion**, dove si conosce Tobia: un signore elegante in cerca di una ruota di scorta, che i predoni
    colpiscono per diventare di più. Ogni colpo fa due o tre copie, che se la prendono con te e anche coi predoni; un
    predone ha il lanciafiamme; e alla fine tutte si arrampicano in un gigante di oltre sei metri.
  - **L'inseguimento comincia per un motivo**: gli parli, non vuole averci a che fare, sale sul suo mezzo e parte.
  - **Il Divoratore di strade**, un verme di camion lungo quasi duecento metri, da combattere in buggy in tre parti con
    Tobia come alleato, che non smette mai di scherzare sul proprio dono.
  - **L'arpione sta su una torretta** sul tetto del buggy: si mira col mouse, spara sempre e trascina i nemici.
  - **Il Gran Premio dei Moltiplicati**, una missione secondaria su un vecchio autodromo. Predoni con catene, giratubi e
    piedi di porco; le moto incatenate e il casello sono rifatti.
- **Il cimitero di Lisandra è completo.** Il Celebrante ha la barra della vita e capovolge la chiesa con te dentro;
  Lisandra combatte per conto suo al tuo fianco; portali attraverso cui si vede portano al borgo e alla cattedrale; la
  Morte entra ed esce da una porta oscura; le lettere si possono consegnare e a Lisandra, una volta calma, si può
  riparlare; la terra smossa ha una lanterna sopra. Lì volano solo il proprietario del server e gli admin.
- **Le conversazioni della storia sono di tutti.** In multiplayer chi è vicino a chi parla vede le stesse battute e le
  stesse risposte, e quello che ne viene, un oggetto o un passo della storia, va a tutti loro. Anche nelle scene degli
  add-on (Pepe e Bruno, Vela).
- **Segni sulle teste**: `!` per chi ha una missione nuova, `?` dove una prosegue, nei mondi degli sposi e nei villaggi.
- **Lingue**: ogni battuta dei due mondi è in inglese e in portoghese brasiliano.
- **Grafica**: nuvole sette volte più leggere, e una versione leggera per i PC deboli (Opzioni > Video > Nuvole); i
  modelli tengono la loro forma all'ombra e al tramonto; vetri rotti e panche sono disegnati nell'ordine giusto; si
  vedono le facce che le mod mettono alle creature.
- **Scacchi**: pezzi di metallo, argento contro acciaio scuro, dal menu del tavolo, e una lanterna accanto al tavolo
  della piazza.
- **Per le mod**: `core.hud.tr`, `core.view_free`, `core.view_roll`, `core.mob_hand`, `core.body_turn`,
  `core.stream_ahead`, `core.no_fall` ([docs/API.md](docs/API.md)).
- **Non ancora provati**: i due mondi su un telefono, e in più giocatori il saluto alla pesa, il Celebrante e il borgo.

## 0.24.0-alpha.5 — 2026-12-24

- Il protocollo è 139 (la 0.24.0-alpha.4 aveva 138). Aggiornare sia client che server: i mondi nuovi disegnano con
  funzioni che ha solo il client di questa versione. I mondi si leggono come sono.
- **Due mondi nuovi, quelli degli sposi maledetti**, ognuno col suo cancello sulla piazza:
  - **Il cimitero di Lisandra.** Si arriva in una cripta, e oltre la porta la telecamera sale dietro le spalle: un
    gioco d'azione in terza persona, con la visuale che gira col mouse, l'aggancio del nemico, schivate, doppio salto,
    scatto e serie di colpi che cambiano col tasto tenuto, a terra e in aria. Una pala, una spada, un guanto demoniaco
    e una falce, ognuno con colpi suoi; anime perse da riportare in pace; Lisandra da combattere e non uccidere; un
    borgo fermo alle 11:07; e il Celebrante nella sua cattedrale.
  - **La wasteland di Tobia.** Una strada sotto una tempesta di sabbia: predoni, un meccanico, i passeggeri dispersi di
    una carovana, un buggy con l'arpione e l'inseguimento a Tobia.
  - Dodici nemici tutti loro, con corpi, mosse e punti deboli propri. Ogni colpo pesante si vede prima che cada, e chi
    è battuto non torna. Le missioni restano sullo schermo; J apre l'elenco. Il secondo atto della wasteland non c'è
    ancora.
- **L'Orco Tarantolone e Borgo Campana**, nella sandbox. Un orco che balla e butta giù gli alberi che tocca: lo si
  combatte, con gli attacchi disegnati a terra prima che arrivino, o lo si batte nel ballo (G), tre manche a schermo
  diviso con tre canzoni. Lì i tasti 1 e 2 regolano il ritardo del suono. Borgo Campana è un paese in rovina che può
  averti come sindaco: cantieri da ricostruire, un problema all'alba, fiducia, tasse e coprifuoco. `/borgo` dice dov'è.
- **Il gioco trova le impostazioni video migliori per il PC.** Una prova di 10-20 secondi parte da sola al primo avvio,
  e Opzioni > Video > "Prova questo PC" la rifà quando si vuole, anche durante una partita. Prova al massimo cinque
  livelli, mostra il migliore che tiene 60 FPS e chiede prima di cambiare ciò che avevi scelto.
- **Oggetti**: ognuno ha la sua icona, e un blocco fatto di scatole si tiene in mano e cade con la sua forma, non più
  come un cubo.
- **Animazioni**: le braccia non attraversano più il corpo nel lavoro, nel sonno e in una dozzina di altre mosse, e le
  persone tengono gli attrezzi dal verso giusto.
- **Corretti**: un cancello che poteva restare chiuso per sempre mentre il suo mondo si avviava; i corpi disegnati neri
  accanto a un altro mondo; i suoni chiesti prima che arrivassero i file di un mondo, che restavano muti.
- **Android**: l'APK è di nuovo nella pagina della release (la 0.24.0-alpha.4 non l'aveva), con i pulsanti touch che si
  cambiano in Opzioni > Pulsanti touch. I mondi nuovi non sono ancora stati provati su un telefono.

## 0.24.0-alpha.4 — 2026-12-21

- **Windows: Gioca avvia di nuovo i mondi.** Il menù cercava `cnp_server` accanto a sé, ma il pacchetto Windows
  contiene `cnp_server.exe`, quindi ogni mondo si fermava su "nessun cnp_server accanto a questo programma". Il
  protocollo è il 138 (la 0.24.0-alpha.3 aveva il 137).
- **Camere di prova: portali che tagliano.** I portali, quelli della pistola e quelli fissi, sono piatti sul muro: un
  corpo o un cubo che li attraversa è tagliato sulla faccia e il resto esce dall'altra parte, e attraverso ci vedi te
  stesso. Un cubo si può prendere e tenere attraverso un portale, o spingerlo dentro per farlo uscire dall'altro. Il
  cubo, la pistola, le braccia e le porte sono rifatti.
- **Android: pulsanti touch su misura.** Il catalogo e la terza persona hanno un pulsante sulla destra. Opzioni >
  Pulsanti touch cambia di ogni pulsante l'azione, la forma, la dimensione e l'opacità, e ha due posti liberi per
  aggiungerne.

## 0.24.0-alpha.3 — 2026-12-20

- Il protocollo resta il 137, ma aggiornate sia client sia server: i mondi disegnano con funzioni che ha solo il
  client di questa versione. I mondi si leggono come sono.
- **Il launcher scarica da solo gli add-on** quando parte, e i più nuovi quando escono: la volpe, la lucertola, i
  personaggi della storia e le loro scene, caricati in ogni mondo. Non gli esempi, che prende ancora il pulsante della
  pagina Mod. Ognuno si spegne dalla pagina Mod, o tutti togliendo la loro cartella da Percorsi.
- **L'Ospite rifatto**, con uno scheletro nuovo: tentacoli di cinque pezzi invece di tre, ognuno dei quattordici
  occhi su un osso suo, il corpo che respira e si gonfia. Gli occhi si guardano intorno e sbattono le palpebre;
  chiusi lasciano un'orbita viola. Tutte le animazioni sono nuove: fermo fluttua con un'onda che scende lungo ogni
  tentacolo; quando si muove nuota come un calamaro, piegato in avanti, e in corsa (l'ultima fase) i tentacoli gli
  filano dietro, la bocca aperta e gli occhi stretti; il laser si carica tremando sempre di più, con l'occhio grande
  che si gonfia, e al colpo dà un contraccolpo; l'evocazione lo vede chiudersi a palla a occhi chiusi e poi
  spalancarsi come un fiore; quando lo colpisci sussulta, e la morte dura di più: si contorce, gli occhi si
  spengono uno alla volta, si accascia. **Tutti i suoi occhi seguono chi lo guarda**, anche quelli sui fianchi e
  dietro, che si sforzano di girarsi; il corpo si volta verso di te lentamente, così l'occhio grande, ora con la
  pupilla a fessura, ti segue prima di lui. I colori sono nuovi: viola scuro, illuminato dall'alto e cupo sotto, con vene,
  ventose e una linea lungo ogni tentacolo che brillano, così si vede anche al buio del laboratorio. **L'orbe** che
  sputa è rifatto in cubi: un guscio viola incrinato su un cuore bianco incandescente, due anelli di schegge che
  girano, un bagliore e una scia di luce e scintille; quando colpisce un muro o qualcuno **esplode in uno splash**:
  un lampo, un'onda, scintille, una nebbia viola e gocce che schizzano e ricadono. Lancio e splash hanno un suono
  loro. **Il suo arrivo** è una scena: le luci del laboratorio tremolano e muoiono, il bordo della breccia si accende
  facendo il giro, crepe di luce la attraversano e si squarcia su un vortice di vuoto con un cuore che pulsa (uno
  shader nuovo del motore, `core.render.fx("breach", ...)`), mentre fulmini saltano sull'anello e scintille vengono
  risucchiate dentro; dal centro un punto si gonfia girando su se stesso, e al lampo l'Ospite irrompe, si spalanca,
  apre gli occhi uno dopo l'altro e ruggisce, con un'onda d'urto sul pavimento e le luci che tornano; poi la breccia
  si richiude in un punto. Ha un suono suo, dal rombo che sale al boato.

- **Il risveglio** non apre più una pagina appena entri: il personaggio dice una battuta, come entrando negli altri
  mondi, e accanto a dove ti svegli fluttua un punto di domanda d'oro a cubetti; passandoci dentro si legge la
  pagina intera, quante volte vuoi.
- **La porticina del giardino** sulla piazza non perde più mezza siepe: la porta della pista, a ogni avvio, toglieva
  gli alberi cresciuti fino a otto blocchi intorno e si portava via anche le foglie della siepe; ora toglie solo
  quelli sulla porta stessa.
- **Il gioco a piattaforme**: una creatura nuova, la **sputatrice**, una pianta in tre tubi dell'1-1 e dell'1-2 che ogni
  tanto sale e sputa due semi al giocatore più vicino (è un colpo; solo il fuoco la spegne; resta giù finché stai
  accanto al tubo), con un suono suo. Germoglio, riccio, ronzone e la fornace del castello sono rifatti in cubi, da
  disegni fatti con Gemini, e ora sono animati: un passo dondolante, una corsetta, le ali che battono, un passo
  pesante; la sputatrice mastica. `tools/creature_cubes.py` fa creature così, che un mod muove intere: senza ossa,
  o su ossa loro con una clip in loop.
- **Il gioco a piattaforme**: chi si buttava nel buco in movimento atterrava fuori dalla corsia del livello e ci restava
  per tutta la partita, camminando storto dopo ogni caduta fino a cadere dalla passerella verso la telecamera; ora
  viene messo in corsia appena esce dal cielo. Dopo il palo la camminata verso la porta del castello non resta più
  appesa al bordo della base: le gira intorno ed entra nel livello successivo.
- **Attraverso un portale si vede chi sta dall'altra parte**: giocatori, mostri, personaggi e oggetti entro 24
  blocchi dalla bocca lontana, in un altro mondo o su un altro server come nello stesso mondo lontano. Prima un
  portale verso un altro mondo non mostrava nessuno, a meno che la sua bocca fosse vicino allo spawn di quel mondo.
- **L'ingresso e l'uscita della pista** stanno in un portale vero: cordoli bianchi e rossi, uno striscione a scacchi
  con due fari, una piazzola a scacchi davanti. La cornice a scacchi dell'uscita, cancellata dalla pavimentazione del
  paddock, finalmente si vede.
- **Il portale cittadino dell'arpg** è uno squarcio nell'aria a entrambi i capi: una crepa di luce che si apre in un
  ovale con un tunnel di stelle dietro, un'onda d'urto quando si apre, e si richiude quando torni.
- **I suoni dell'arpg**: colpi, frecce, le magie dello stregone, il grido e il salto del guerriero, pozioni, oro e
  oggetti raccolti o che cadono (uno unico o di un set suona come una campanella), un nuovo livello, una missione
  consegnata, il portale cittadino, le trappole. Con la visuale dall'alto i suoni si sentono dal personaggio e non
  dalla telecamera lontana: prima le voci e i colpi delle creature erano muti. Tenere premuto il tasto per camminare
  non fa più muovere le braccia come chi scava.
- **Facce che cambiano**: il robot, l'umano, la donna, l'uomo talpa e l'uomo rana sbattono le palpebre, guardano di
  lato, dormono, muovono la bocca quando scrivono in chat, sorridono con `:)` e mostrano un colpo, una lunga caduta, uno
  scontro e la poca salute (il robot non guarda di lato). Può farlo anche la specie di un add-on (la volpe e la lucertola lo fanno).
- **Suoni per ogni corpo**: ognuno ha i suoi passi su terra, pietra e legno, un grido quando è colpito, uno quando
  muore e un verso, per una riga in chat o il nuovo `/call`. Ora senti i passi, i colpi e la morte dei giocatori
  vicini, non solo i tuoi. La talpa e il rospo del villaggio hanno voce e passi propri.
- **Creature e persone a cubi**: quarantacinque abitanti, nemici e boss rifatti a piccoli cubi, a tutto tondo, e da loro
  anche le statuine e gli idoli dell'arpg. Il gigante Basoalth dell'assalto ti insegue piegato in avanti, artigliando,
  con gomiti e ginocchia; il macellaio tiene la mannaia in mano.
- **Attrezzi**: quelli di legno, rame, ferro, oro e diamante si muovono per l'attrezzo che sono, non come un piccone.
- **Terreno**: i biomi sono larghi circa cinquecento blocchi invece di duecento, e ci sono i massicci: nelle vette e,
  meno, nella tundra e nel deserto il terreno sale con creste e selle fino allo spazio che il mondo ha. L'"Altezza" del
  nuovo mondo nella schermata iniziale (`--world-top`) ora conta: a 256 le montagne arrivano intorno a 200, a 64
  restano colline con la cima arrotondata. La piazza sta in mezzo alla pianura. In un mondo fatto prima il terreno già
  esplorato resta com'era, e quello nuovo lo raggiunge con un gradino.
- **Mondo**: gli alberi stanno lontani dai portali della piazza, quelli dei mondi vecchi vengono tolti lì attorno, e un
  tronco mostra il taglio da sotto. Un oggetto o un blocco lasciato cadere da molto in alto si posa sul terreno invece
  di finirci sepolto sotto. In volo o messo molto in alto in un mondo alto si riesce di nuovo a scendere: si restava
  fermi a y 96 sotto le nuvole, o in aria dopo un teletrasporto, ad aspettare un terreno che non arrivava mai.
- **Il meteo attraverso i portali**: la pioggia, il temporale o la neve del mondo dietro un portale si vedono
  attraverso di esso, ogni mondo con il suo cielo: dalla pista si vede piovere nel sandbox, con il cielo grigio
  nell'apertura, e la pioggia si sente attraverso il portale.
- **Mod**: `core.mob_ride` porta un lavoratore su qualunque cosa di una mod (perdeva le ultime cifre di un id grande).
  `core.render.eye()` dice a un pass dove sta l'occhio, dove guarda e se il giocatore è nel mondo disegnato o ci
  guarda dentro da un portale; `core.render.time()` è un orologio con cui animarlo. Un mondo visto da un portale ora
  riceve quello che dice il suo server (`core:net_message`), senza tick, e il suo codice viene caricato prima che
  qualcuno ci entri: quello che disegna nell'apertura si vede anche in un mondo mai visitato.
  `core.play_sound("core:face_<espressione>", x, y, z)` fa fare una faccia al corpo più vicino a un punto.
  `core.render.slice` taglia un modello dove attraversa uno squarcio nel cielo, e `rooms` nel manifest di una mod può
  dire in quali stanze portare la mod di un giocatore, non solo `all`.
- **A metà di un portale**, un personaggio, una creatura o una nave è tagliato sull'apertura e il resto esce
  dall'altra parte, come già succedeva ai corpi fatti di scatole; verso un altro mondo è solo tagliato.
- **Luce**: un modello grande, come una nave, con il centro dentro un blocco non è più disegnato nero.
- **Gli add-on della storia** (in un [repository](https://github.com/giacomo986/CubesAndPortals-addons) a parte): il primo incontro
  con Pepe e Bruno, con risposte da scegliere (in italiano), che arrivano e se ne vanno da squarci aperti nell'aria; personaggi con facce che cambiano; un equipaggio che
  passeggia sulla Morsalto e sulla zattera, con Vela al timone.

## 0.24.0-alpha.1 — 2026-12-13

- Gioca solo con server di questa versione (protocollo 137): aggiorna entrambi. I mondi si leggono come sono.
- **Una trama** ([docs/STORY.it.md](docs/STORY.it.md)): sei l'ingegnere la cui macchina incompleta ha spezzato il mondo
  nei mondi a tema per tenere fuori un'entità che divora i mondi, e ti ha tolto la memoria. La prima
  volta nel sandbox una pagina ti risveglia; ogni chiave restituisce un ricordo in prima persona,
  mostrato quando la prendi e di nuovo con `/journal`; ogni mondo a tema ha una frase la prima volta
  che ci entri; i titoli di coda del laboratorio dicono che il suo boss era solo una sentinella. Per
  ora le pagine sono solo in italiano.
- **Mod**: `core.mob_undying(id, on)` impedisce a una creatura di perdere l'ultimo punto, e
  `core.mob_blows(id)` conta ogni colpo che ha preso da qualunque fonte, non solo dalla mano di un giocatore.
- **Veicoli**: chi vi sta appoggiato non ci passa più attraverso, e chi salta su uno in movimento ci
  ricade sopra. `core.craft.blocks` ne fa uno di blocchi veri, su cui si cammina mentre si muove
  (protocollo 137; solo cubi interi, e ancora non ci si costruisce sopra). Il ponte di uno inclinato di
  lato sta dove lo si vede, anche sotto i piedi. Chi sta fermo su un veicolo in movimento è fermo per
  tutti, cammina solo se cammina davvero e non scivola più sul ponte.
- **Luce**: ciò che sta a cielo aperto vicino a qualcosa costruito in alto (una nave, le proprie mani)
  non è più nero finché non si ricarica il mondo. L'ombra di ciò che si muove non trema più, soprattutto
  sul ponte di una nave.
- **Personaggi**: umano, uomo talpa e uomo rana sono rifatti a cubetti, e c'è una **donna** (coda,
  capelli lunghi o caschetto). Le macchie della rana ora sono sulla pelle; il suo primo stile è un
  cappello da pescatore. I venti pezzi di armatura sono rifatti a cubi e su misura di chi li
  porta, ogni materiale col suo aspetto; l'elmo nasconde capelli e cappelli. Anche accessori,
  jetpack e i due zaini sono a cubi, appoggiati al collo e alla schiena di ciascuno; la fiamma del
  jetpack è spenta quando non si vola. A cubi anche i diciotto pezzi che si indossano in `games/arpg`, di
  nuovo col bordo d'oro sugli unici e verde sui set. Un pezzo messo da
  una mod si adatta anche alla specie di un add-on, e sotto i gambali non si vede più la pelle al ginocchio
  piegato. Le facce di due pezzi non sono più sullo stesso piano, e non sfarfallano. Gli add-on possono aggiungere quante specie vogliono
  (251, protocollo 137), e la pagina Personaggio scorre anche all'indietro.
- **Statuine**: nel catalogo creativo (cerca "statuette") c'è una statuina a cubi di ogni nemico e di ogni abitante dei
  villaggi; un clic destro a terra fa comparire lì quella creatura (`mods/statuettes`, anche
  nell'Inferno). In `games/arpg` `/arpg idols` dà le stesse per i suoi nemici e la gente della città, nella sacca
  sotto la borsa. I bauli delle zone e il deposito della città sono rifatti a cubi.

## 0.23.0-alpha.1 — 2026-12-11

- **Una progressione nuova** ([docs/PROGRESSION.md](docs/PROGRESSION.it.md), con tutti i numeri):
  - **Il rame è un tier** tra pietra e ferro: attrezzi (livello 1, durata 190) e armatura (10 punti).
  - **L'oro** scava come il ferro (livello 2, era 0) e dura il doppio; incantato prende sempre il
    livello pagato e ha il doppio della probabilità di un secondo incantamento.
  - **L'ossidiana** si forma dove l'acqua arriva sulla lava ferma, e si fa anche con un secchio di
    lava e uno d'acqua sul tavolo (due, i secchi tornano); solo un attrezzo di diamante la riprende;
    la ricetta con otto pietre e un carbone non c'è più. L'acqua sulla lava che scorre, e la lava
    versata accanto all'acqua, fanno pietra, con un sibilo.
  - **I mostri crescono** ogni 300 nodi dallo spawn (vita fino a 1,8 volte, colpi più fitti, più
    esperienza); facile e difficile cambiano anche la loro vita. Il corridore colpisce per 4.
  - **Esperienza**: rame, ferro e oro ne danno quando si scavano; il tavolo da incantamento ha un
    pulsante **Ripara** che spende livelli.
  - **Il jetpack brucia carburante**: secchi di lava (90 s) e taniche (240 s), presi da soli dalla
    borsa, con una barra e gli avvisi; in creativa il volo resta libero.
  - **Il petrolio** (`mods/oil`): pozzi rari nelle pianure e nel deserto, pompe con i tubi di
    trivellazione (anche per lava e acqua), condotte, cisterne, raffinerie che fanno carburante e
    bitume, e l'asfalto. Pompa, cisterna e raffineria sono ancora cubi, con le loro texture. Un
    pozzo è un giacimento di qualche migliaio di secchi appena sopra il bedrock, che la pompa svuota
    fino all'ultima cella, il greggio prima della lava di una grotta; una condotta prende la forma
    del percorso, allungandosi solo verso le condotte, pompe, cisterne e raffinerie accanto; il
    trivellatore passa il catrame sotto la pozza.
  - **Biocarburante**: la raffineria prende anche i raccolti (grano, angurie, zucche) e, senza
    greggio dentro, fa una tanica verde di biocarburante con sedici grano (64 grano, 4 taniche).
    Jetpack, fornace e macchine la bruciano come una tanica di carburante.
  - **Il kart del sandbox consuma carburante**: un serbatoio di 600 s, riempito dallo zaino una
    tanica (carburante o biocarburante) alla volta, 300 s l'una, bruciato solo mentre si muove;
    a secco si scende.
  - **Taniche vuote**, bianche, due con quattro piastre di ferro: la raffineria le riempie (due per
    secchio di greggio, una per il biocarburante) e chi brucia una tanica restituisce quella vuota.
  - **La raffineria versa in una cisterna**: con una cisterna accanto il carburante o biocarburante
    finisce lì come liquido, ambra o verde dietro il vetro, e una tanica vuota cliccata sulla
    cisterna si riempie; il greggio lo prende da un'altra cisterna accanto.
  - **Icone del petrolio**: pompa, raffineria, cisterna, asfalto e catrame si vedono nello zaino
    come cubi visti dall'alto (tools/make_oil_icons.py), non più come la loro faccia piatta; il
    condotto come un tratto con le flange.
  - **Le cisterne** sono vetro in un telaio d'acciaio e mostrano il livello, in ottavi, del colore
    del liquido (la lava luminosa); le cisterne che si toccano faccia a faccia sono una cisterna sola di
    qualunque forma fino a 512 blocchi, riempita dal basso uno strato alla volta, a livello su ogni
    strato; tengono anche il latte; una cisterna non si mette dove unirebbe due
    liquidi. Un blocco si appoggia a pompa, cisterna o raffineria come a ogni blocco (prima la apriva).
  - Le parti trasparenti dei modelli dei blocchi (vetro, l'acqua di una cisterna) si disegnano dopo
    tutte le parti solide e dalla cella più lontana alla più vicina, solo dal davanti: l'acqua non
    tremola più muovendo la visuale e una cisterna piena non si vede più attraverso una parziale sopra.
  - Il mare è blu fino all'orizzonte: il fondale visto attraverso l'acqua era ombreggiato solo entro
    32 celle dalla visuale, così i chunk vicini erano blu e quelli lontani chiari come la terra
    asciutta. Oltre quel cubo una mappa della superficie dell'acqua, di 256 colonne, dà la profondità,
    e oltre i chunk caricati, dove il fondale non c'è ancora, il cielo visto attraverso il mare si
    disegna come un fondale profondo.
  - Le fiammelle delle torce tremolano: la fiamma e il suo nucleo si allungano, si stringono e
    ondeggiano, ogni torcia a un punto suo della clip (anche la torcia di cinabro accesa). Entro 24
    celle: oltre, le celle con una clip, di torcia o di fuoco, si disegnano ferme e sessanta per
    chiamata, come i modelli fermi.
  - **Componenti delle macchine** (`mods/parts`): lamiere di ferro e di rame, ingranaggi di ferro,
    una serpentina di rame, una valvola e un manometro; pompa, tubo di trivellazione, condotta,
    cisterna, raffineria e jetpack sono fatti di questi.
  - **I doni dei mondi**: il primo livello di difficoltà 4 o più di ogni mondo dà, oltre alla cassa,
    qualcosa di suo (binari alimentati, secchi di lava, un elmo di diamante, pozioni, una porta
    tascabile, uno zaino, taniche di carburante).
  - **Economia**: assedi e scorte non pagano più rubini che la cassa non ha; i lavoratori pagano gli
    attrezzi quanto valgono i loro materiali e smettono di comprarli con le casse piene; torce 32 a
    rubino; l'artigiano ripara a rubini; il tower defense dà tutto solo alla prima partita ogni 20
    minuti; le isole del cielo vogliono 9 ferro per 3 cristalli.
  - **Obiettivi**: 25, con attrezzi di rame, armatura di ferro, ossidiana e carburante.
  - Non ancora giocato a mano: controllato da script e con il caricamento di ogni mondo.
- **Icone e modelli in mano** per tutto quello che si tiene: i tavoli da gioco (carte, scacchi, carte
  francesi, scala quaranta), letto, porta, fiori e funghi, alberelli, canna da zucchero, cartelli,
  binari e scambi, i fili, le porte logiche e i chip dei circuiti e dei tubi, le minimappe, il cibo
  del fast food, il kart, lo specchio, la stalattite e i pezzi del petrolio; texture vere per pompa,
  cisterna, raffineria, asfalto, lampade dei circuiti, porta tascabile, banco, bancarella, scaffale
  dei trofei e i blocchi delle paludi. Prima erano cubi di un colore o il nome scritto.
- **Nomi senza doppioni**: cinque tavoli diversi si chiamavano tutti "Tavolo". Ora sono tavolo da
  carte, da lavoro, degli incantesimi, da carte francesi e da scala quaranta; nomi propri anche per
  macchina fotografica e telecamera, le cornici, le lampade, i blocchi compatti ("Blocco di
  carbone"), le piastre, i chip, la neve, i frammenti, gli altari e il resto dei 61 oggetti che avevano il
  nome di un altro. Un mod dà un nome suo a un oggetto con una riga di `assets/lang` che ha per
  chiave l'id intero.
- **Una torcia dalla mano sinistra**: con le torce nella mano sinistra, un clic destro su un
  blocco che nient'altro prende (nessun blocco nella mano destra, niente da aprire o usare) ci
  mette una torcia, sul pavimento, su un muro o sul soffitto.
- **Mod**: `core.worn_item(player, "offhand")` dice cosa c'è nella mano sinistra, e
  `core.worn_take(player, square, count)` prende da un quadrato indossato o dalla mano sinistra,
  dove `core.take_item` non arriva mai.
- **/oilwell** (admin): dove è il pozzo di petrolio più vicino, calcolato dal seme anche dove
  nessuno è ancora stato, con distanza e direzione; `/oilwell tp` ti porta accanto alla pozza.
- **Protocollo 136**: un mondo può avere fino a 4096 modelli (erano 1024); con i modelli in mano il
  sandbox ne ha 1141, e un client 135 non entra in un mondo che ne ha più di 1024.

- **Il testo delle mod cresce con l'interfaccia**: contatori, barre, pannelli e suggerimenti che
  disegnano i mondi (gli sparatutto, l'arcade, il platform, la pista, l'action RPG, i tavoli da
  carte e gli altri) crescono con Opzioni > Video > dimensione dell'interfaccia, 1,5x su un
  telefono, dove erano piccoli. Per chi fa mod: `core.hud.zoom(x, y, k)`.
- **Titolo**: il menu lascia al nome del gioco il suo spazio in alto; sul telefono il nome era
  nascosto.
- **Pista dei kart**: su un kart parcheggiato si sale con il clic destro in qualsiasi punto, non
  solo sul retro (il quarto che sta nella sua cella): il mirino trova un blocco la cui forma entra
  nelle celle intorno.
- **Android**: agli scacchi e ai tavoli da carte un pulsante al posto del menù fa il clic destro,
  così il loro menù si apre anche sul telefono (non si poteva).
- **Android**: in kart il joystick spinto fino al bordo non accende più il turbo: il turbo ha il
  suo pulsante, un fulmine a sinistra di giù. Il pulsante del volo c'è solo dove si può volare;
  in kart o su un carrello è l'uscita (F), disegnata come una porta. In kart il pulsante del
  fuoco è disegnato come il powerup che usa, e il ritorno all'ultimo checkpoint (R) ha un pulsante.
- **Android**: i contatori dei mondi nell'angolo in alto a destra restano lontani dai pulsanti
  chat, menu e borsa.
- **Android**: salto, giù, fuoco e volo stanno più in alto e lasciano l'angolo in basso a destra
  ai testi dei mondi (la riga delle munizioni dello sparatutto ci finiva sotto).
- **Arena (yafps)**: una motosega, in borsa fin dall'inizio: abbatte in un colpo il demone che hai
  davanti (il Guardiano lo ferisce soltanto), e un demone abbattuto così lascia proiettili,
  cartucce e celle dove cade. Tre usi, uno torna ogni 20 secondi (la barra sotto la sua riga, SEGA
  nella riga delle munizioni).
- **Arena (yafps)**: raccogliere un'arma che è già in borsa dà solo le sue munizioni, non una
  seconda copia; le copie accumulate prima vengono tolte all'ingresso.
- **Arena (yafps)**: le armi hanno una borsa loro. Entrando, la borsa che porti (quella della
  sandbox) resta da parte, intatta, e le armi sono nelle prime caselle anche se è piena; uscendo,
  le armi restano nell'arena e la tua borsa è come l'avevi lasciata. Una chiave vinta lì esce con
  te. Per chi fa mod: `core.own_bag(mod)`.
- **Fronte e assalto**: lo stesso, le loro armi in una borsa loro; il fronte dà le sue sei armi
  ogni volta che si entra in battaglia, non solo la prima volta da quando il server è partito.
- **Arena (yafps)**: i gazer ti inseguono in volo: trovano la strada per aria, attorno ai muri,
  su per i pozzi e attraverso le porte a qualunque altezza, volano alla loro quota e ondeggiano su
  e giù mentre sparano, dove prima restavano fermi in un angolo sempre alla stessa altezza. Per
  chi fa mod: una creatura registrata con `hover` lo fa da sé.
- **Arena (yafps)**: se ti avvicini troppo a un ghoul, un imp o un gazer ti colpisce (il calcio del
  fucile, un artiglio, un morso) invece di arretrare per sparare. Per chi fa mod:
  `core.mob_close(name, damage, reach)`; un modello con entrambe le clip suona "attack" per il
  colpo e "shoot" per lo sparo.
- **Arena (yafps)**: un demone nuovo dalla terza ondata, l'harrower: alto e ossuto, con un
  lanciatore lungo ogni avambraccio i cui dardi ti inseguono (corrigli di traverso, o mettici un
  muro in mezzo) e un pugno che colpisce più forte di tutti. Per chi fa mod:
  `core.mob_homing(name, turn, speed)`.
- **Arena (yafps)**: il Guardiano è rifatto con l'acciaio: pistoni nelle gambe, placche su
  ginocchia e stinchi, e a ogni passo un clangore di metallo e il sibilo di un servo. Ogni quindici
  secondi circa (più spesso quando è a metà vita) si ferma, la rastrelliera di missili sulla
  schiena gli si alza sopra la testa con un allarme, e otto missili partono uno dopo l'altro e ti
  inseguono: corri, mettiti dietro un pilastro o abbattili a colpi. Per chi fa mod:
  `core.mob_pose(id, clip, seconds)`, e l'evento `yafps_game:guardian_now` porta dritti al
  Guardiano; nell'arena `/boss` (admin) fa lo stesso a mano.
- **Arena (yafps)**: un demone che spara non resta più bloccato a saltare contro un gradino:
  vederti dalla cima del salto lo faceva fermare lì e ricadere (l'harrower alla piattaforma del
  portale dell'hub).
- Il conto dei giocatori nella riga di debug conta i giocatori, non anche le creature e le cose in
  vista.
- **Carte**: spider al tavolo francese, accanto al solitario: 104 carte in dieci colonne, si scende
  di qualunque seme, una sequenza dello stesso seme si sposta insieme e lascia il tavolo dal re
  all'asso (vola intera al suo posto in alto); a un seme, due o quattro. Trascina, clicca e clicca, o doppio clic per mandare una
  sequenza dove sta meglio; il tavolo gioca da solo quando non siede nessuno.
- **Portali**: un corpo spinto da un colpo (il colpo di un demone, una cassa, una spinta che si
  somma alla sua velocità) per un secondo non passa più da un'apertura verso un altro mondo:
  nell'arena i colpi dei demoni rimandavano il giocatore fuori dalla porta da cui era entrato.
- **Gamma** in Opzioni > Video, da 1.0 a 2.5: piega la luce, schiarisce le ombre e lascia quasi
  uguale ciò che è già illuminato (la luminosità, accanto, è un minimo che appiattisce). 1.5 sul
  telefono, anche su uno che ha già le sue opzioni.
- **L'arena e l'Inferno non sono più neri** dove non arriva una lampada: ognuno ha una sua luce di
  fondo (fredda nell'arena, rossa nell'Inferno), e l'arena ha più pannelli: bassi lungo le pareti
  dell'hub, una fascia attorno alle colonne all'altezza degli occhi, lungo le passerelle della
  fonderia e attorno al reattore. Per chi fa mod: `core.world_glow(r, g, b)`, la luce minima di
  un mondo. I nuovi pannelli si costruiscono con un'arena nuova; una già fatta tiene le sue pareti.
- **Android**: lo schermo resta acceso mentre il gioco è aperto. Il telefono lo abbassava dopo un
  minuto senza tocchi, e il tocco che lo risvegliava se lo prendeva il telefono: "Play va toccato
  due volte".
- **Carte**: le carte del solitario non volano più da dove le aveva lasciate la partita prima
  (ogni partita ha i suoi numeri di carta, come in spider).
- **Arena (yafps)**: un simbolo di infinito dopo PISTOL: non si scarica mai, e la "B" sotto è della
  mitragliatrice.
- **Le backrooms, le camere, il laboratorio e la città dell'arpg** hanno una loro luce di fondo
  come l'arena e l'Inferno (core.world_glow): fioco dove non arriva una lampada, non nero.

## 0.22.0-alpha.1 — 2026-12-08

- **Android (novità)**: il gioco gira sui telefoni Android, un APK arm64 per Android 8 e
  successivi (`cubes-and-portals-0.22.0-alpha.1-android-arm64.apk` nella pagina della release; è
  firmato con una chiave di prova, quindi il telefono chiede di consentire l'installazione da questa
  fonte). Porta con sé il proprio server dei mondi: il giocatore singolo funziona senza rete e ci si
  può collegare ad altri server. Comandi touch: un joystick a sinistra, trascinare a destra per
  guardare, toccare per usare, tenere premuto per scavare; pulsanti per saltare, scendere, volare,
  la borsa, il menu, la chat e lo sparo (tenuto premuto, e trascinato per mirare). La tastiera
  sullo schermo compare per i nomi dei mondi e la chat. Il primo mondo in cui si entra misura la
  grafica del telefono e sceglie un'impostazione; tutto si può cambiare in Opzioni. L'APK pesa
  55 MB; il primo avvio copia ~500 MB di dati del gioco. Dettagli e limiti: docs/ANDROID.it.md.
- **Testo e pannelli nitidi a bassa risoluzione**: quando il mondo è disegnato a una risoluzione
  più bassa, HUD, menu e testo ora sono disegnati a quella della finestra, non ingranditi.
- **Corretto**: la barra di avanzamento all'avvio di un mondo andava avanti e indietro; ora cresce
  soltanto.
- **Fornace**: una fusione lasciata a metà quando il server si è fermato viene completata quando
  riparte; l'orologio della fornace segue il tempo reale.
- **Windows**: tornare alla schermata del titolo non chiede più di nuovo la password; il launcher e
  il controllo aggiornamenti non fanno più lampeggiare una console quando scaricano.
- **Flatpak**: l'app id ora è `io.github.giacomo986.CubesAndPortals`. Un Flatpak installato prima va
  reinstallato; i suoi mondi restano in `~/.var/app/io.github.giacomoperin.CubesAndPortals` e si
  possono copiare.
- **Per chi fa mod**: `core.get_block` risponde nil dove la colonna non è in memoria, invece di aria;
  `core.node_solid(nil)` è vero e `core.node_name(nil)` è vuoto. Tutte le mod incluse sono state
  riviste: ciò che non si conosce non viene scavato, bruciato, spinto, allagato né dimenticato
  (cartelli, telecamere e chip in una colonna lontana restano).
- **Primo avvio**: le righe di debug (F3) partono nascoste per chi gioca la prima volta.
- **Assalto**: suoni suoi -- una roccaforte presa, i piloni e lo scudo, le sfere di Basoalth, la sua
  crescita, i passi e il ruggito, il crollo della sala, la via di casa, il negozio e le teleferiche.
- **Niente caricamenti nel gioco**: entrando in un mondo il titolo resta ("Ingresso ...") finché il
  terreno attorno allo spawn non è arrivato e disegnato. `/tp`, `/go` e l'invio in un'altra stanza
  caricano prima la destinazione e partono dopo un conto alla rovescia (3, 2, 1, di più finché sta
  ancora arrivando, 12 s al massimo), e intanto si gioca. Il punto in cui si torna dopo la morte è
  sempre caricato.
- **Cielo**: lontano dal centro del mondo (qualche migliaio di nodi) le nuvole non si spezzano più
  in riquadri.
- **In alto**: sopra il tetto del mondo (un `/tp` a y 100, in volo) il terreno sotto arriva e si
  vede ancora; prima c'era solo cielo.
- **Lontano**: a un milione di nodi dal centro i bordi dei blocchi sono di nuovo dritti e le ombre
  lisce; prima andavano a zigzag e a scalini. Un'apertura vicino allo spawn su una così lontana
  mostra la stessa immagine di una su una vicina. Anche camminata, creature, kart, macchine, casse,
  un'apertura vista in un'apertura e quello che piazzano i mod sono esatti lì: ogni posizione è un
  double, da entrambe le parti e in rete (protocollo 135: client e server più vecchi non si
  collegano).
  A cento milioni di nodi il mondo non sparisce più a tratti girando la visuale (dietro si vedeva
  il cielo), le nuvole restano morbide, `/tp` prende coordinate così lontane esatte, e i blocchi si
  scavano e piazzano fino a un miliardo di nodi (si fermavano a 16,7 milioni).
- **Spawn**: in un mondo con colline e senza piazza lo spawn era sotto terra, e chi moriva
  rinasceva dentro una collina; ora sta sulla superficie sopra.
- **Lontano, il resto**: oltre un milione di nodi un blocco piazzato da un mod con dei giocatori
  vicini arrivava loro nella cella sbagliata, e così `core.watch_cell`; ora è giusto a ogni
  distanza. A cento milioni il punto dove un giocatore aveva lasciato, il suo letto,
  `core.player_place` di un mod, gli oggetti a terra, le creature che un mod crea o sposta, una
  sporgenza a cui appendersi, un nastro o un binario, un posto su una macchina in moto, il fantasma
  di un progetto, il testo 3D, `core.view_cut` e le trombe d'aria sbagliavano fino a 8 nodi: ora
  sono esatti.

Sale il MINOR: il server parla il protocollo 135, quindi client e server precedenti a questa
versione non possono collegarsi.

## 0.21.0-alpha.9 — 2026-12-07

- **Tavoli da carte**: scala quaranta su un tavolo suo, e un tavolo francese con burraco, canasta,
  machiavelli, hold'em, blackjack, cuori e solitario (klondike); i bot occupano i posti vuoti, le
  regole sono nel menu di ogni gioco. Le carte si trascinano in mano e sul tavolo, la rotella
  avvicina il panno, il tasto centrale tenuto ci si sporge sopra; ognuno sceglie nelle Opzioni del
  tavolo come le carte si alzano e volano. Un tavolo di ciascun tipo è sulla piazza, ed entrambi si
  fabbricano.
- **Pista**: la pista dell'Inferno corre in entrambe le stanze: posizioni, minimappa, tabellone,
  potenziamenti e podio concordano dalle due parti, anche i bot ci guidano, e chi è ancora
  nell'Inferno alla fine viene riportato per il podio.
- **Motore del kart**: un due tempi registrato a cinque giri, sfumati con la velocità, più piano;
  l'avvio è 11 dB più basso.
- **Opzioni > Video**: il contorno del blocco si può nascondere (anche F9).
- **Launcher**: la pagina Mod prende il repository degli add-on con un clic.
- **Corretto**: un pacchetto locale poteva portarsi chiavi lasciate da un server avviato nelle mod
  di un gioco.

Il server parla il protocollo 134, come quello di alpha.8.

## 0.21.0-alpha.8 — 2026-12-04

Dalla segnalazione di un giocatore su Discord:

- **Corretto**: un carrello che saliva o scendeva di un blocco sui binari si fermava lì con la
  visuale bloccata; il server continuava a riportarlo indietro.
- **I binari** curvano mentre salgono: una curva proprio ai piedi o in cima a una salita non fa più
  deragliare il carrello, e le ferrovie a chiocciola funzionano. Si posano come sempre, la forma la
  prendono da soli. Una curva già posata la prende quando si posa o si rompe un binario accanto.
- **Il fuoco** resta sulla faccia su cui è stato acceso, guizza e brucia più piano: un'asse dura
  circa due minuti.

Il server parla il protocollo 134, come quello di alpha.7; per le curve servono questa versione sia
del gioco sia del server.

## 0.21.0-alpha.7 — 2026-12-04

Da un commento di un giocatore su YouTube, e correzioni prima del video:

- **Fuoco**: l'acciarino (un solo oggetto con l'accendino: ferro e selce, o carbone; 64 usi) accende
  il fuoco sulla faccia di un blocco. Il fuoco brucia legno, foglie, lana e piante, sale sugli alberi
  e brucia le case, si spegne con l'acqua o quando non ha più niente da bruciare, e incendia
  giocatori, animali e zombie. Si allarga al massimo dodici passi da dove è stato acceso, così una
  foresta non brucia tutta; `/rule fire_spread off` lo tiene dove è stato acceso. Il **secchio di
  lava** si riempie e si versa come quello d'acqua.
- **Specchi** (un vetro e un lingotto di ferro, ne fanno due): appesi a un muro mostrano la stanza e
  te, anche in prima persona; specchi affiancati sono un vetro solo.
- **Torcia di cinabro**: una vera torcia rossa, in piedi, a muro e in mano. Una torcia sopra la
  polvere di cinabro non si accende e spegne più di continuo.
- **Chat**: scrivendo `/` compaiono i comandi che corrispondono, con cosa fanno; `/help PAROLA` ne
  cerca uno.
- **Opzioni**: la musica ha un volume suo, accanto a quello del gioco.
- **Pista**: una gara finisce un minuto dopo il primo arrivato; i bot arrivati proseguono piano
  invece di fermarsi di traverso; chi gira da solo dopo una gara non ha il podio; vicino alla linea
  Spazio torna a saltare durante la gara.
- **Corretti**: sepolti dalla sabbia non sempre si riusciva a scavare fuori e la vista tremava; le
  lettere accentate in chat; l'impalcatura non si rompeva; il carrello si fermava sui binari che
  salgono più di quattro blocchi; neve e pioggia salivano con te quando saltavi; il server rallentava
  mentre generava terreno nuovo per un giocatore.
- **Tolto**: Ctrl e un clic non spostano più l'estremità di un portale.

Il server parla il protocollo 134; i client dell'alpha.6 entrano ancora, senza l'aiuto dei comandi.

## 0.21.0-alpha.6 — 2026-12-02

I pacchetti della 0.21.0-alpha.5 non sono mai stati pubblicati: la build per macOS non riusciva.
Questa alpha la contiene tutta, e in più:

- **Corretto**: il pacchetto per macOS si costruisce di nuovo (lo fermava un avviso negli header di Luau).

- **Strumenti**: `tools/film.sh`, un mondo per girare video: ora e meteo fermi, niente fame, `/mark` e
  `/shot` tengono i posti della telecamera fra le stanze; [docs/VIDEO.it.md](docs/VIDEO.it.md) la scaletta
  di un video del gioco. `/look` e `/lookat` puntano la vista con esattezza, `tools/film.sh --server`
  tiene acceso il server fra un client e l'altro, e `--played` del client fa sembrare giocata una corsa a
  script, per filmarla.

## 0.21.0-alpha.5 — 2026-12-02

- **Gli scaffali dei trofei** si fabbricano (tre assi sotto un lingotto d'oro) e si mettono dove
  vuoi; un clic destro sceglie quale dei tuoi trofei mostra ognuno. La stanza non posa più da sola
  due file di piedistalli indistruttibili: quelli già posati ora sono scaffali, si rompono come legno.
- **La stanza personale** parte come una piattaforma di legno 16x16 aperta, sospesa nel vuoto,
  con la porta per uscire: sta a te costruirci sopra e allargarla; non è più un mondo intero come
  il sandbox. Una stanza creata prima resta com'era.
- **Pista**: il giro non parte più passando sotto la linea di partenza. Sulla linea, Spazio apre un
  menu: giri in solitaria (messo sulla linea, un conto alla rovescia da tre), una gara di tre giri
  contro cinque bot piloti, o una gara con i giocatori in attesa su quella linea quando sono tutti
  pronti. Tutti su una griglia a caso, posizione e giro sullo schermo e l'ordine d'arrivo alla
  fine. I bot guidano kart con la fisica dei giocatori, loop, pareti e portale compresi, ognuno
  con i suoi colori, prendono le scatole e usano quello che trovano (e vengono colpiti dai tuoi),
  tengono ognuno la sua corsia, e corrono anche sulla pista dell'Inferno, attraverso le due
  stanze; anche una gara tra giocatori passa dall'Inferno. Spazio sulla linea non fa più saltare.
- **Pista**: due kart che si toccano si spingono via a metà del colpo ciascuno, bot compresi, e in
  un loop, su una parete o in curva sopraelevata solo lungo la strada; un bot spinto fuori
  traiettoria ci riprova poco dopo. Loop e pareti hanno un retro con spessore: i kart che girano
  non si vedono più attraverso. Passando sulla linea di partenza senza un giro in corso compare
  di premere Spazio; allontanarsi molto dalla pista è tornare ai box: fuori dalla gara, o il giro
  in solitaria si ferma.
- **Pista**: due power-up nuovi -- il guscio blu alato vola sopra la pista verso chi è in testa ed
  esplode su di lui e su chi gli è vicino, e il proiettile trasforma il kart in un proiettile che vola da solo
  lungo la pista per qualche secondo, attraverso tutto. Il fulmine cade dal cielo e lascia elettricità statica sui
  kart che ha rallentato. Una gara finisce quando la finisci tu -- TRAGUARDO, posto e tempo sullo schermo, il cronometro
  fermo, poi la classifica della gara -- i bot ancora in corsa dietro di te; i bot partono in avanti (indietreggiavano dalla griglia) e fanno un loop anche piano.
- **Pista**: una sesta pista cronometrata, la pista del portale: due corsie con un ramo che esce
  dal lato sud (una collina, un tornante, un salto al ritorno) e un portale sulla corsia di
  sinistra che lo salta.
- **Pista**: un podio accanto alla linea di partenza di ogni pista. A gara finita i primi tre ci
  salgono, ognuno con il proprio kart parcheggiato davanti, il vincitore alza una coppa d'oro sopra
  la testa e gli altri salutano, e la telecamera lo inquadra per qualche secondo.
  Ognuno com'è, la sua specie nei suoi colori, il suo kart con i pezzi del garage.
- **Pista**: in gara una minimappa a destra dello schermo: il circuito e dove sono tutti -- tu in
  bianco, i bot in arancione, gli altri giocatori in blu.
- **Pista**: il podio sta dove la telecamera dalla strada lo vede, all'aperto: uno costruito dietro
  un pendio o sotto un loop si sposta, e accanto a una partenza in trincea (quella dell'Inferno)
  gli si scava una nicchia nella roccia. Quello del ring non perde più i gradini quando il server
  riparte. Scendere dal kart durante la premiazione ti ridà la tua visuale.
- **Pista**: "a una linea di partenza premi Spazio" compare per qualche secondo dopo essere saliti
  sul kart e poi solo vicino a una linea, non più in tutto il paddock. Sul kart si sale, e il
  bancone del fast food si usa, anche con del cibo in mano: il clic veniva preso per mangiare.
- **Pista**: un kart che passa dal portale non riparte più a volte da fermo dall'altra parte.
- **Pista**: la pista dei loop finalmente si può girare: il suo traguardo intermedio sul loop alto
  a sinistra stava dove nessun kart lo attraversa a testa in giù.
- **Pista**: nell'Inferno il kart fantasma ha il suo pilota, e vinta la chiave corre col ritmo del
  record. Il giro dell'ingegnere per la chiave è di 24 s (era 32).
- **Pista**: ci sono anche le barre della fame e dell'esperienza, come nell'Inferno in cui la pista
  passa, e guidare un kart non costa cibo. Un fast food nella piazzola, con il drive-through:
  a piedi il bancone dà hamburger, panini, patatine e bibite; in kart si ordina al cartellone
  del menù e si ritira allo sportello.
- **Pista**: il motore del kart si accende con il suo rumore quando sali, e accelerando diventa
  più acuto invece che più forte; le gomme stridono quando il kart sgomma.
- **Corretto**: il primo passaggio in un altro mondo scattava per circa un terzo di secondo.
- **Corretto**: un kart che usciva da un portale inciampava: le ruote ripartivano ferme e lo
  frenavano.
- **Corretto**: su una macchina lenta un kart che passava a tutta velocità veniva rifiutato alla
  cornice dell'Inferno.
- **Corretto**: un kart incastrato contro un muro tra i mostri veniva tirato indietro a ogni colpo.
- **Camere**: la camera di prova 18, con l'imbuto e il pannello inclinato. Nell'imbuto ti muovi
  con i tasti del cammino e torni al centro quando ti fermi; Ctrl ti fa uscire. La camera 18 può
  capitare in un sito della sopravvivenza.
- **Lande**: l'aiutante ha un nome antico e guarisce abbastanza in fretta da vederlo; il balzo del
  guerriero è un salto vero con le sue mosse, e il colpo arriva dove atterra; quello che lasciano
  le creature cade dove si può raccogliere; i muri tra la telecamera e te si diradano.
- **Isole del cielo**: le aste della Manta sono difese da raffiche; l'aliante della tempesta ha la
  sua ala; gli alianti curvano largo e si inclinano in curva.
- **La base** ha i suoni: armi, cancelli, oggetti, ondate, le voci dei demoni. **Backrooms**: le
  piscine hanno il loro suono d'acqua.
- **Sandbox**: metà degli alberi sul terreno generato da ora in poi.
- **Più veloce**: le piante si disegnano molte alla volta (un bosco vicino alla piazza da 50 a
  circa 600 fps), e le viste dalle aperture della piazza costano meno (da 169 a 230 fps
  nell'angolo peggiore).
- **Corretto**: la vita massima di un mondo (le lande) non ti segue più negli altri mondi.
- **Passaporto**: la posta per un server amico aspetta finché quel server dice di averla.
- **Add-on**: hanno un repository loro (CubesAndPortals-addons), portano le loro immagini e i loro
  pezzi di kart, e le skin dei giocatori si vedono in ogni mondo e attraverso una bocca. Il
  launcher ha una pagina Percorsi per altre cartelle di mod, può collegare una cartella invece di
  copiarla, e di due copie di una mod ne carica una e dice quale.
- **Tasti**: ogni testo che nomina un tasto mostra quello impostato in Opzioni > Controlli.
- **Staff**: `/lab` e `/vlab` sono comandi da admin; tutti i comandi sono in
  [docs/COMMANDS.it.md](docs/COMMANDS.it.md).
- **Mod**: `core.view_cut`, `core.sound_loop_gain`, `core.sound_loop_pitch` (protocollo 132), il `"kart"`
  di `core.craft.make`, `core.craft.place` e `core.ecs.wear`, `{key:NOME}` in qualsiasi testo,
  `track_game:kart_part`, le immagini di una mod accanto al suo `init.luau`
  ([docs/API.md](docs/API.md), [docs/MODDING.it.md](docs/MODDING.it.md)).
- **Modding**: quello che una mod ha conservato con `core.storage_set` si legge già mentre si carica, e una
  chiave scritta in quel momento viene salvata (prima l'archivio si leggeva solo dopo le mod).
- **Strumenti**: `tools/typecheck.sh` controlla di nuovo: da un aggiornamento di Luau non
  controllava niente e diceva "0 type errors"; ora si ferma se è il checker stesso a fallire, e i
  27 errori che ha trovato sono corretti.
- **Strumenti**: `tools/track.sh --lap NOME[:GIRI[:bots]]` fa da solo i giri di una pista, o una
  gara contro i bot.

## 0.21.0-alpha.4 — 2026-11-28

- **Backrooms**: il quartiere infinito, un quarto livello sopra le piscine: strade e case tutte
  uguali, vuote, illuminate dai lampioni; ci si arriva da scale, buchi e portali, anche nelle
  backrooms profonde (serve un mondo delle backrooms nuovo: ora sono alte 96). Nella festa,
  pagliacci che ti vengono incontro solo quando non li guardi, e palloncini veri. Uno smiler spegne
  le luci della stanza in cui si trova.
- **Backrooms**: la scaletta di una piscina sta nell'acqua, senza un buco d'aria lungo il bordo.
- **Corretto**: il pesce cotto si può mangiare. Un fungo marrone, un favo e una canna da zucchero
  sono un piccolo boccone ciascuno.
- **Corretto**: i blocchi cambiati da un mondo potevano non essere disegnati finché non ti
  allontanavi e tornavi (il gel su un pavimento, l'isola di un portale nascosto).
- **Corretto**: i blocchi che un mondo mette mentre giochi (un ponte di luce, il posto di un portale
  nascosto) potevano non arrivare sullo schermo mentre il server li aveva: stavi in piedi sul nulla,
  o restavi incastrato in un ponte.
- **Inferno**: il guardiano del cuore ha una barra della vita in alto, e ogni tanto lancia una palla
  di fuoco che cade vicino a te e manda un muro di fuoco lungo il pavimento: saltalo.
- **Pista**: il kart fantasma è girato giusto, ha un pilota e si inclina come il kart vero.
- **Tower defense**: le torrette hanno icone e si tengono in mano in piccolo; `/go defense` porta sul
  campo.
- **Camere di prova**: le gocce di gel cadono più lente.
- **Staff**: `/go [ROOM]` elenca le stanze o ti porta allo spawn di una, `/tp X Y Z|X Z|NAME`
  ti sposta nella stanza in cui sei; ogni mondo ha un comando admin di scorciatoie di prova
  (`/chamber`, `/labphase`, `/track`, `/arpg`...), elencate in [docs/COMMANDS.it.md](docs/COMMANDS.it.md).
- **Corretto**: i blocchi che un mod rimette (il tunnel della fuga dell'assalto dopo un nuovo
  tentativo) potevano restare disegnati rotti su un client mentre il server li aveva interi: una
  modifica di blocco sorpassava il chunk in cui stava.
- **Corretto**: uscire da un mondo mentre il fantasma maledetto ti teneva ti lasciava, al ritorno,
  camminato da lui senza poterti liberare.

## 0.21.0-alpha.3 — 2026-11-24

- **Tower defense**: un mondo nuovo dietro un portone sulla piazza, da soli o insieme. Mostri
  degli altri mondi escono da una fenditura e camminano verso un cristallo; cinque torrette
  costruite a un banco con quello che hai minato (frecce, braciere, gelo, fulmine, portale),
  potenziabili fino al livello 3, barricate che i mostri aggirano, e un boss ogni cinque ondate.
  Le torrette si girano verso i bersagli e i loro colpi si vedono: frecce, fuoco, gelo, fulmini,
  portali. Ognuna mira al mostro più vicino, più lontano, più avanzato, più indietro, più forte o
  più debole, come si sceglie nel suo pannello.
  Ogni ondata respinta dà materiali da tenere; `/defense` mostra i record.
- **Il mondo delle nuvole**: un mondo nuovo dietro un portone sulla piazza: isole senza fine
  sopra un mare di nuvole, ponti, cristalli del cielo, **uomini gufo** nei villaggi (camminano,
  planano tra le isole, scambiano e indicano la strada) e **correnti ascensionali** che vagano
  lentamente e ti riportano su da una caduta. In fondo alla strada del cielo la **Manta delle
  Nuvole**, un boss per uno o per più giocatori, con la sua salute sullo schermo: le sue raffiche
  si vedono volare, i parafulmini la abbattono, gli uomini gufo arrivano ad aiutare, la si combatte
  sull'isola centrale, poi i ponti crollano e la si finisce in volo. Dà il **deltaplano della
  tempesta**, che i venti della tempesta continuano a sollevare, e funziona in ogni mondo.
- **Motore**: `core.cloud_sea(base, top)`, le nuvole del cielo disegnate una seconda volta più in
  basso, per un mondo di isole.
- **Backrooms**: due livelli nuovi, a distretti al posto dei vecchi: l'hotel (moquette rossa,
  corridoi di porte chiuse) e la festa (muri rosa, coriandoli, palloncini, torte). E le
  **backrooms profonde**, un mondo a sé dietro una porta rosa vicino all'entrata: più livelli
  nuovi, e portali che ogni dieci minuti portano altrove.
- **Trofei**: venti, per i mondi in cui vai, le sette chiavi e cinque portali nascosti nelle
  terre. Le coppe stanno su una bacheca nella tua stanza personale; `/page trophies` li elenca, con
  un indizio e la direzione dallo spawn di ogni portale nascosto.
- **Cinque portali nascosti** nel sandbox, dove il terreno del seme ha posto: un vecchio pozzo con
  una corda, un arco sul punto più alto che si apre solo d'inverno, una cornice sul fondo di un lago profondo, una porta nel
  fianco di una collina e un cerchio di pietre che si apre solo di notte. Ognuno porta a un'isola
  nel cielo o a una grotta di cristalli, con un diamante e cinque rubini per chi arriva per primo.
- Attraversare il portale del gioco a piattaforme o dello sparatutto da sala giochi conta come
  essere andati in quel mondo.
- **Fantasmi personali**: il giro migliore di ogni giocatore su una pista resta anche come
  fantasma. `/ghost mine` corre contro il tuo, `/ghost NOME` contro quello di un amico, `/ghost
  record` contro il record della pista, `/ghost off` contro nessuno; `/laps` elenca il giro migliore
  di tutti sulla pista, non solo i cinque della bacheca.
- **Più piste di pezzi in un mondo**: ogni linea di partenza messa è una pista a sé, con un
  proprietario; solo lui ne toglie le linee, e un giocatore ne può avere otto. Prima una nuova linea
  di partenza toglieva la pista di prima, chiunque l'avesse costruita.
- **Minimappa**: mappa, bussola e un lingotto d'oro; ovunque nella borsa, tiene in alto a destra
  una piccola mappa del terreno attorno, com'è costruito, con portali e villaggi. Due potenziamenti:
  la minimappa cercatrice (quattro lapislazzuli) segna i portali nascosti entro 128 blocchi, la
  minimappa profonda (un diamante e due rubini) mostra diamanti, rubini e oro sottoterra.
- Per chi scrive mod: `core.map_cell(x, z)` sulla macchina del giocatore, la cima di una colonna e
  il suo colore.
- **Portali scorciatoia in pista**: `/pieces` dà uno strumento portale; due click su una strada
  mettono una coppia di portali di traverso, e un kart che entra nel primo esce dal secondo.
- Per gli admin: `/trophies sites`, `/trophies go ID [place] [NOME]`, `/trophies home [NOME]`.
- Per gli admin: lo storico dei blocchi cambiati (`/inspect`, `/rollback`) si tiene solo con
  `--block-history`; senza, non si annota niente.
- Per gli admin: `--map-tiles CARTELLA` disegna un file del mondo visto dall'alto, in tile PNG e
  un `index.html` che mostra le coordinate del blocco sotto il puntatore. A server spento, o su una
  copia fatta con `/backup`.

## 0.21.0-alpha.2 — 2026-11-22

Gioca con la 0.21.0-alpha.1 (protocollo 131) e ne tiene i mondi.

- **Dimensione dell'interfaccia** in Opzioni > Video: auto, piccola, normale o grande. La barra,
  la borsa, la salute, la chat, gli avvisi e ogni pannello crescono o si rimpiccioliscono; auto
  sceglie in base a quanto è grande davvero lo schermo.
- **I pannelli stanno nello schermo**: uno troppo alto (quello del robot) viene disegnato più
  piccolo invece di uscirne.
- **ESC chiude** i pannelli del robot, del laboratorio, del portale e del territorio; quello del
  tavolo degli incantesimi non si rompe più.
- **I primi obiettivi si possono fare**: Legno conta il tronco di ogni albero, ogni tronco dà
  assi, e le assi di ogni legno diventano assi normali, così piccone di legno, barca e letto si
  fanno dal primo albero. I suggerimenti dicono le ricette vere, e **J** apre la lista di tutti
  gli obiettivi.
- Per chi scrive mod: `core.hud.scale()`, il fattore della dimensione dell'interfaccia.

## 0.21.0-alpha.1 — 2026-11-22

**Non gioca con la 0.20.0-alpha.1** (protocollo 131): il colore della luce attraverso un blocco,
le parole che Tab completa nella chat, le schede di un baule e i vestiti di una creatura sono
nuovi in rete.

- **Il vetro colorato colora la luce delle lampade che lo attraversa**: una torcia o una lampada
  dietro un vetro rosso illumina il pavimento di rosso. La luce del giorno passa ancora bianca.
- **Scrivendo c'è il cursore**: la chat, i campi dei pannelli dei mod, quelli della schermata
  iniziale e la ricerca del baule si muovono con Sinistra, Destra, Home, Fine e Canc. Nella chat
  **Tab completa** un comando dopo una `/`, o il nome di un giocatore; Tab di nuovo passa agli
  altri che ci stanno.
- **Le scritte dei cartelli sfumano con la distanza** invece di sparire di colpo.
- **La prima ora**: gli obiettivi ora fanno da guida -- un tronco, un piccone di legno, attraverso
  un cancello e ritorno, una chiave, un letto, poi il resto -- e il prossimo si vede in piccolo a
  sinistra con il suo suggerimento (`/goals hide`, `/goals show`).
- **Le commissioni sono disegnate sulla mappa**: la strada di una consegna verso l'altro
  villaggio, il posto di un'esplorazione e la strada per tornare dal sindaco.
- **Ossa e carne servono a qualcosa**: due ossa fanno sei farine d'ossa, che fanno crescere subito
  un raccolto di uno stadio; il contadino compra la farina d'ossa, il pescatore la carne per esca.
- **Circuiti**: fili, fili isolati e cavi vanno anche su pareti e soffitti, e girano gli angoli;
  le **porte di bus** (AND, OR, XOR, NOT) lavorano sui sedici canali di un cavo; il **banco dei
  chip** salva un circuito costruito, con i suoi pin d'ingresso e d'uscita, come un chip che lo fa
  funzionare dovunque lo si metta.
- **Due nuove camere di prova**: la 16, un **ponte di luce** steso attraverso i portali sopra un
  pozzo; la 17, i **gel** versati attraverso i portali -- il blu ti lancia oltre un muro,
  l'arancione ti fa correre oltre un vuoto. Le camere di un sito della sopravvivenza ora sono una
  fila tutta sua, scelta per la sua difficoltà e in parte specchiata, che resta dopo un riavvio.
- **Le carte come oggetti**: chi vince una mano a un tavolo da gioco tiene una delle sue carte.
  Ognuna delle quaranta ha la sua figura, si tiene in mano e si posa, e il museo del villaggio le
  vuole tutte per i suoi piedistalli (il settebello paga di più). Un posto dietro un muro non viene
  più offerto, e il ventaglio di carte sta sopra i pugni.
- **I suoni in loop si sentono attraverso portali e finestre**, facendo il giro, come gli altri
  suoni; un mod che si rompe si porta via i suoi loop. **Nuovi loop**: la lava che brontola, il
  motore di un kart guidato (più forte quanto più va veloce), il bruciatore della mongolfiera e una
  musica tranquilla a seconda della terra (pianura, deserto, freddo, mare; `--no-mod music` per
  farne a meno).
- **Da dove arriva un colpo**: quando sei ferito il bordo dello schermo si arrossa per un attimo, di
  più dalla parte da cui è venuto il colpo o la freccia, e tutto intorno, più tenue, per una caduta o
  una bruciatura.
- **Il fantasma maledetto** (`mods/ghost`): una nuova creatura del buio, di notte e nelle grotte,
  rara. Da lontano solo un luccichio; se ti raggiunge si impossessa di te, ti porta verso il dirupo più
  vicino o verso altri mostri e butta a terra le cose della tua borsa, finché cinque colpi, tuoi o
  degli altri mostri, non lo spezzano. Fluttua, allunga gli artigli, stringe e muore su uno scheletro
  tutto suo.
- **Kart**: una scatola oggetti dà a chi è in testa ciò che difende il vantaggio e all'ultimo ciò
  che fa recuperare, e l'HUD mostra la tua posizione. Un **fantasma** guida accanto a te il giro
  record della pista (sulla pista dell'Inferno, quello dell'ingegnere). I kart **si urtano** e si
  separano.
- Per chi scrive mod: `core.node_glass(id, opacity, tint)` lascia passare la luce del colore del
  blocco; `core.player_launch(..., add)` aggiunge alla velocità invece di impostarla, e muove anche
  un kart; `core:hurt {player, damage}` dice che il colpo di una creatura o una freccia ha
  raggiunto un giocatore; `core.render.model(..., alpha, tint, clip, time)` disegna un modello trasparente, tinto e in posa
  da una sua clip;
  `maps:route` accetta `~R;` prima dei punti per un arrivo raggiunto entro R.
- **Il prop hunt non c'è più** nel gong dell'arena, che ora avvia solo la sfida.
- **I kart sono monoposto**, e i potenziamenti valgono solo sulla pista dove si usano: il fulmine,
  l'inchiostro, il bersaglio di un guscio a ricerca e il tocco di una stella raggiungono solo chi
  corre su quella pista.
- **Arpg**: figure dipinte nell'inventario in cinque rarità; una cintura di tre pozioni accanto
  ai globi; i mercanti ricomprano le ultime dodici cose vendute; otto materiali da creature,
  oggetti e bauli; quattordici missioni in quattro catene, con un segno sopra chi le dà; il
  Macellaio e il Custode rifatti; armi, scudi e pezzi d'armatura nuovi per ogni specie; i bauli e
  il deposito della città ora sono modelli; l'uscita della cripta è un corridoio sigillato con una
  stanza tutta sua, e le sue scale sono a mezzi gradini.
  Un **aiutante** per i guerrieri, assunto dal guardiano del cancello: ti segue, combatte con
  l'arma che gli dai, indossa otto pezzi di equipaggiamento, beve le tue pozioni di vita e il
  guardiano lo rialza quando cade. **Trappole** nascoste nella maggior parte delle zone dopo la
  prima (fuoco, scossa, spuntoni, gelo, gas, o un'orda). La creatura sotto il puntatore ha un
  **contorno**, quella che stai combattendo in oro; il conteggio di una missione di uccisione si
  aggiorna a ogni colpo mortale e le sue creature tornano se ne restano troppo poche; la tana del
  Macellaio si chiude con un muro di luce rossa finché è vivo; chi salta nei piani bassi della
  cripta torna in cima alle scale.
- **Il catalogo creativo ha le schede** per tipo di oggetto, e una casella di ricerca.
- **Correzioni**: un meteorite non cade più sul pavimento di una grotta accanto a un giocatore;
  una commissione si prende dalla bacheca del villaggio; un sentiero che finisce su un ponte ha il
  suo cartello; le formiche del giardino camminano affiancate e nessun insetto esce dalla
  porticina; la cava di un robot aiutante scende a spirale oltre i 24 strati (fino a 96) dal lato
  della base libero da costruzioni dei giocatori; F8 non segna più il fondo dei laghi; una fornace
  vecchia rimette a posto le righe sbagliate; le porte si aprono con il filo isolato acceso e con
  una porta logica accesa rivolta verso di loro; un mondo senza file non fa più crescere senza fine
  il suo file temporaneo.
- Per chi scrive mod: `core.is_liquid(id)`; `core.keep_loaded` tiene al massimo 256 colonne per
  tutti i mod di un server insieme; `core.mob_wear(id, slot, model, tint)` veste una creatura;
  `core.container_tabs` dà le schede a un contenitore; `core.item_kind(name)`; `core.outline(id,
  r, g, b, px, a)` disegna un contorno intorno a una creatura e `core.cursor_creature()` dice
  quale è sotto il puntatore.
- **Librerie aggiornate**: raylib 6.2, Luau 0.748, Flecs 4.2.0, Jolt 5.7.0, SQLite 3.54.1.

## 0.20.0-alpha.1 — 2026-11-20

**Non gioca con la 0.19.0-alpha.1** (protocollo 127): in una stanza di un server di più stanze,
dopo la prima, si entra solo con un biglietto firmato per quella stanza, che un client più vecchio
non chiede.

- **Niente più lampi verdi nel cielo del fronte**: l'estremo lontano di una finestra (la mappa della
  galleria sopra il campo) non si disegna, e la sua apertura non si ripete più -- in cielo, a ogni
  cambio dei portali del mondo -- né quella della finestra stessa, nel pavimento della galleria, in
  continuazione.
- **Nelle stanze si entra solo dai loro portali**: entrando direttamente, una stanza dopo la prima
  del server si può solo guardare; un biglietto per una stanza non fa più entrare in un'altra dello
  stesso server. `cnp_join_probe --room NOME` entra direttamente in una stanza, per i test.
- **Appena entrati**, le creature, i binari e le cose in mano vicino a voi si leggono prima del
  resto dei modelli del mondo, e un binario o un altro blocco con un modello non ancora letto si
  vede come le sue scatole invece di non vedersi affatto.
- **Una stanza che parte a server acceso** non ferma più le altre: stavano ferme fino a tre
  secondi mentre si caricava una stanza dell'inferno, ora al più un quarto di secondo circa.
- **I cancelli di un mondo survival** lasciano liberi i portali vicino a cui non c'è nessuno, così
  anche lì i portali tra stanze costruiti a mano hanno bocche da prendere in prestito.
- **Il colpo del prop hunt trova sempre chi si nasconde**: non trovava nessuno quando il corpo di
  chi si nascondeva aveva un id già usato (chi è entrato dopo che un altro era uscito). Per chi
  scrive mod: il `target` di `core:hit` è l'id che prendono tutte le altre chiamate, come lo dà
  `core.spawn_mob`, e non più un numero che `core.body_player` non sapeva leggere.
- **Chi si nasconde nel prop hunt è colpito dove è il suo blocco**: niente più colpi che vanno a
  segno nell'aria vuota sopra o che mancano il suo bordo basso, e chi è travestito da lastra, scala
  o recinto è disegnato con quella forma, non come un cubo intero.
- **Gli oggetti a terra si salvano con il mondo**: dopo un riavvio sono dove erano, anche quelli
  consumati, incantati e colorati, con il resto dei loro cinque minuti ancora da passare.
- **Un kart parcheggiato tiene la vernice e i pezzi del suo ultimo pilota** per tutti, anche dopo un
  riavvio, e ingombra quanto è grande, non un blocco solo.
- **Scacchi**: un avversario che se ne va a metà (esce, si allontana, passa da un portale) è
  aspettato 60 secondi; poi la partita è di chi è rimasto, e la scacchiera è libera per un'altra.
- **I suoni in loop girano senza buchi**: pioggia, motori, ambienti non si fermano più per un frame
  a ogni giro (più di un quinto di secondo su una macchina lenta).
- **Un giocatore che il codice di un mondo manda in un'altra stanza** (`core.room_send`) non fa più
  andare in crash il client all'arrivo.
- Per chi scrive mod: `core.cell_look(x, y, z, tinta, pezzi)`, sul client, veste il modello con cui
  è disegnato il blocco di una cella, come `core.ui_model` fa con un'anteprima.
- **La documentazione è anche in portoghese**: `docs/`, le guide dei mondi, `contrib/` e questo
  changelog, accanto a inglese e italiano; `docs/API.md`, generato, è in inglese.
- **Per i test**: il client temporizzato sa fare clic sinistro (`--click-at x,y,z[,s]`,
  `--left-at t[,s]`) e registrare quello che suona (`--record-audio FILE.wav`, su un'uscita che
  nessuno sente con `tools/null_sink.sh`); `tools/audio_check.py` dice quando c'era suono e quanto
  forte.
  `--left-at t,s,x,y` mette il puntatore lì per la pressione (frazioni dello schermo: dall'alto,
  come nell'arpg, il clic va dove sta), e `--left-at` si può dare più volte; una camminata guidata
  dal codice del mondo (`core.walk`, il tasto tenuto dell'arpg) ora cammina anche in una corsa
  temporizzata.
- **Il fronte e l'assalto condividono armi, granate, bot e mezzi**: un solo file che caricano
  tutti e due (`battle.luau`, quello di front_game; quello dell'assalto è un link), così una
  correzione all'uno è una correzione all'altro. Due correzioni che aveva solo l'assalto arrivano
  anche al fronte: un carro armato incastrato sul bordo di un cratere viene sollevato fuori dopo un
  momento, e i soldati su un mezzo si muovono con lui nello stesso tick invece che un tick dopo. Un
  file di un mod ora può essere un link a quello di un altro mod: si impacchetta, e arriva ai
  giocatori, col nome che ha nel mod.

- **L'officina**: `/workshop` porta un giocatore in una stanza piatta tutta sua dove i pezzi dei
  livelli (le zone) si fanno senza coordinate: una bacchetta sceglie il volume con due angoli,
  disegnato sullo schermo, e un pannello gli dà un nome, dice a cosa serve, lo salva, ne posa un
  livello per provarlo (e torna indietro) e lo propone. Lì i blocchi messi giù non si consumano e
  quelli scavati non danno niente; lo zaino è lo stesso in tutte le stanze, quindi niente
  catalogo. Un server vuole il modello `[room workshop-*]` nel suo file delle stanze; i mondi del
  menu del titolo e `tools/track.sh` lo scrivono. Anche il menu di ogni cornice di portale ha
  "la mia officina".
- **Il proprietario può entrare nella stanza o nell'officina di un giocatore** per nome: il server
  leggeva il nome del giocatore dopo aver chiesto se poteva entrare, quindi `--owner` era
  rifiutato come un estraneo.
- `--no-plaza`: una stanza senza piazza e senza nient'altro della survival (le officine lo hanno).
- **Chambers fatte nelle officine**: l'officina ha i blocchi delle chambers, messi giù con un
  pennello da una tavolozza (niente zaino: `/workshop blocks`), e uno nuovo, il fondo di un pozzo.
  Un livello chambers fatto di zone funziona per regola -- ogni pulsante, pulsante a tempo,
  bersaglio e torretta comanda la porta più vicina, le prese fanno cadere i cubi, le pedane lanciano
  sul bersaglio più vicino, un piedistallo dà la pistola. Le quindici camere restano; il livello di
  un sito survival è fatto con le zone approvate quando ce ne sono, e l'ultima stanza ha un pulsante
  per altre camere, più difficili a ogni livello superato.
- Per le mod: `zones:watch` / `zones:block` dicono a un mondo dove sono stati posati i suoi blocchi.
- **L'arpg fatto nelle officine**: l'officina ha anche i blocchi dell'arpg, e le terre di un sito
  survival si posano con le zone arpg approvate quando ce ne sono -- branchi dove stanno i
  segnaposto `mob`, il signore all'`exit`, forzieri a `loot`, cose da rompere a `trigger`.
  `/zone try` ora posa un livello col pavimento a quello del giocatore.
- **Le backrooms fatte nelle officine**: i loro blocchi nell'officina, e il livello di un sito
  survival nuovo fatto con le zone backrooms approvate -- si entra allo `start`, la radio porta
  all'`exit`.
- **Il parkour fatto nelle officine**: i suoi blocchi nell'officina, e il percorso di un sito
  survival nuovo fatto con le zone parkour approvate -- i suoi cuscinetti i posti dove una caduta
  riporta, l'`exit` la cima.
- **L'Inferno fatto nelle officine**: i suoi blocchi nell'officina, e la fortezza di un sito
  survival nuovo fatta con le zone inferno approvate -- i bracieri da accendere, il cancello, il
  guardiano all'`exit`.
- **Il fronte e l'assalto fatti nelle officine**: il campo del fronte tra le basi si rifà a ogni
  round con le zone fronte approvate (i loro segnaposto `key` sono i punti), e le valli davanti alle
  prime tre roccaforti dell'assalto con le zone assalto approvate. Per le mod: `zones:scatter` posa
  zone affiancate su un campo spianato.
- **Zone proposte**: `/zone propose` le chiede agli admin, che vengono avvisati, e `/page zones`
  elenca quelle in attesa con mostra, approva e rifiuta; `/zone show` posa una zona da sola per
  guardarla.
- Per le mod: `core.room_send` avvia una stanza del file delle stanze che è giù (o una fatta dal
  suo modello) invece di rispondere 0; `zones:do` esegue una riga di `/zone` come detta da un
  giocatore.

- **L'handler di un mod che emette un suo evento** e poi cambia un campo di testo dell'evento che
  sta gestendo non fa più cadere il server né restituisce testo da memoria già liberata (fermava
  il server del fronte in un build di debug).
- **`cnp_netshape` su Windows**: il relay che rende un collegamento lento e con perdite si compila
  e gira anche lì; il build Windows si fermava su di lui.
- **Per gli sviluppatori**: una trentina di warning del compilatore in più sul codice del motore,
  un build di debug che controlla ogni indice dei container, e un server che libera la memoria dei
  suoi mod quando si ferma -- ogni gioco lasciava decine di megabyte a LeakSanitizer. Come si
  compila con AddressSanitizer: [docs/BUILDING.it.md](docs/BUILDING.it.md#warning-e-sanitizer).

## 0.19.0-alpha.1 — 2026-11-19

**Non gioca con i server 0.18** (protocollo 126): il codice dei mondi può essere in `api = 2`, che un
client 0.18 non sa eseguire. I mondi si leggono così come sono.

**API dei mod 2.** Una chiamata che risponde sì o no (`core.loaded`, `core.node_solid`,
`core.has_perm` e altre 139) dà `true` o `false` a un mod che dice `api = 2`; uno che dice
`api = 1`, o niente, continua a ricevere 1 o 0. Tutti i mod del gioco sono sulla 2. Come portarne
uno: [docs/MODDING.it.md](docs/MODDING.it.md#api-cioè-per-quale-motore-è-scritto-il-mod).

- **Un mod spento da un errore viene detto in chat** agli admin di quel mondo (il permesso `logs`),
  con l'errore, invece che solo nel log del server.
- **Le backrooms**: entrare in un livello non portava da nessuna parte -- il gestore del livello si
  fermava su una variabile usata sopra la riga che la dichiara. Ora ci porta, e dal livello 5 in
  poi le luci tornano a spegnersi come dovevano.
- **Inferno ha di nuovo i suoi robot aiutanti**: da quando sono arrivati i progetti (0.10) il mod
  degli aiutanti ne aveva bisogno, e il mondo di inferno non li aveva, quindi lasciava fuori gli
  aiutanti senza dire niente.
- **Barche, carrelli, commercio e pacchi** non si fermano più su un giocatore uscito in quello
  stesso momento: quello che sarebbe caduto ai suoi piedi non cade, invece di far fallire tutto il
  gestore.
- **I punti di conquista del fronte**: le bandiere e il palo si mettevano una volta, all'inizio,
  anche su terreno non ancora caricato, e mai più -- `core.loaded` risponde 0 o 1, e in Luau 0 è
  vero. Ora aspettano il terreno.
- **Il fronte e l'assalto** ignorano un messaggio di mira da un client che non sia di sei numeri;
  ne bastava uno per fermare il gioco a tutti.
- **La zuppa di funghi** vuole i due funghi marroni e quello rosso che ha sempre elencato; si
  faceva con un solo fungo marrone.
- **Per chi scrive mod**: `docs/api.d.luau` si carica di nuovo in un editor (una descrizione era
  uscita dal suo commento) e ora dichiara `core.ecs`, `craft`, `net`, `render`, `hud`,
  `register_abm` e `register_lbm`, tutto il `MapgenStage` e i payload degli eventi tipati. Ogni mod
  del gioco passa il controllo dei tipi pulito -- tutti in `--!strict` ora, anche i giochi grandi --
  e `tools/typecheck.sh` controlla i vostri allo stesso modo:
  [docs/MODDING.it.md](docs/MODDING.it.md#controllare-i-tipi-toolstypechecksh).
- **Per chi scrive mod**: `require("@self/x")`, il "dentro di me" di Luau -- da un `init.luau`
  accanto, da `a.luau` in `a/`. Scrivetelo in un `init.luau` al posto di `./x`, che si carica
  ancora ma che un editor ora legge come la cartella sopra.
- **Due test nuovi**: `mods_smoke` avvia la sandbox e ogni gioco e fallisce su un mod che non si è
  caricato o è stato spento; `api_types` fallisce quando una parte di `core` scritta a mano non ha
  un tipo. Un terzo, `mods_play`, fa entrare in ogni mondo un giocatore senza finestra che scrive,
  rompe blocchi e cammina; un quarto, `mod_notice`, controlla che l'avviso di un mod spento arrivi
  all'owner e a nessun altro.
- **Per chi scrive mod**: `.luaurc` e `.vscode/settings.json` impostano per il repository un editor
  con il Luau Language Server -- strict, e `core` tipizzato da `docs/api.d.luau`.
- **Ogni push viene controllato** (`.github/workflows/check.yml`): la build con i warning come
  errori, i test che non chiedono uno schermo, i tipi di ogni mod e le traduzioni.
- **Stanze demo nel laboratorio dei portali**, idee da Portal Explorer di optozorax fatte con
  semplici coppie: una stanza che porta in se stessa (`/lab room`), tre e cinque stanze attorno a
  un angolo (`loop3`, `loop5`), una cabina più grande dentro (`booth`).
- **Una porta vista attraverso un portale mostra cosa c'è oltre**, non il cielo dietro la stanza:
  le aperture disegnate a ogni frame sono ora quelle che coprono più schermo, contando quelle viste
  attraverso un'altra, invece delle più vicine in vista diretta (`/lab loop3x`).

## 0.18.0-alpha.1 — 2026-11-18

**Non gioca con i server 0.17** (protocollo 125). I mondi si leggono così come sono; un mondo del
gioco a piattaforme già salvato tiene i blocchi vecchi finché non lo si riavvia con `--fresh`.

- **Tubi per oggetti** (mod `pipes`): reti che smistano, immagazzinano e vanno a prendere, regolate
  con dei chip (estrattore, ricevitore, troppopieno, terminatore, annunciatore, magazziniere...). Un
  tubo di richiesta apre un pannello con una ricerca per chiedere alla rete tutto ciò che ha o sa
  fare, e un tavolo da lavoro e una fornace automatici fabbricano e cuociono a catena. Tre
  dimostrazioni funzionanti a est dello spawn; la guida è [docs/PIPES.it.md](docs/PIPES.it.md).
- **I cartelli** hanno la scritta sulle loro assi nel mondo, in piedi o appesi, in otto direzioni.
- **La tua stanza**: `/myroom` sceglie chi può entrare (una lista nera o una lista bianca) e se gli
  altri possono guardare dentro dalla cornice; `/myroom leave` riporta allo spawn.
- **Il gioco a piattaforme**: un livello nel castello con la lava e un boss, un palo da cui
  scivolare fino al castello, mattoni che si rompono, il fuoco con un'aura, un power-up per ogni
  giocatore.
- **Lo sparatutto arcade**: un hangar e un decollo, otto power-up, una fortezza volante, un secondo
  livello di dieci ondate e una portaerei alla fine; più piloti possono giocare insieme.
- **Armi in prima persona** per ogni specie, e **l'uomo volpe**, una nuova specie aggiuntiva.
- **Português**: tradotti anche i tubi e `/myroom`.

## 0.17.0-alpha.1 — 2026-11-14

**Non gioca con i server 0.16** (protocollo 124). I mondi si leggono così come sono; una borsa
salvata prima ha la mano sinistra vuota.

- **Torce** con un vero modello in mano, e si mettono su pavimenti, muri e soffitti. Una torcia, o
  qualsiasi blocco che fa luce, tenuta in una delle due mani illumina intorno come farebbe posata --
  gira gli angoli, non passa i muri -- e la vedono tutti.
- **La mano sinistra**: una seconda cosa da tenere, scambiata con H, sulla figura della borsa e
  accanto alla hotbar, vista da tutti.
- **Opzioni > Comandi**: ogni tasto tranne ESC si sposta, su un altro tasto o sul tasto centrale e
  su quelli laterali del mouse. I mod ci aggiungono tasti propri (`core.register_key`).
- **Português**: il gioco e un README in portoghese brasiliano.
- **Due giochi nuovi** dietro portoni sulla piazza: un platform visto di lato, con power-up, tubi e
  una stanza bonus, e uno sparatutto da sala giochi su un caccia visto dall'alto.
- **Stanze**: portali fra le stanze di un server costruiti dal menù di una cornice, stanze avviate
  e fermate da un file, una stanza propria per ogni giocatore, difficoltà e regole in ogni stanza.
- **Cornici dei portali** con un colore, che possono scalare o essere una finestra, e che sono di
  chi le ha costruite.
- **Zone**: pezzi di livello salvati dal mondo, e livelli fatti di questi pezzi.
- **L'uomo lucertola**, una specie add-on, e le specie add-on tenute per nome su ogni server.
- La medaglia oscilla dal suo spillo; il jetpack vola alla grandezza del corpo; guidando in prima
  persona si vedono solo le braccia del pilota.

## 0.16.0-alpha.1 — 2026-11-10

**Non gioca con i server 0.15** (protocollo 123). I mondi si leggono così come sono; le lampade nelle
colonne salvate prima di questa versione prendono il loro colore quando vengono riaccese.

- **Città e autostrade**: i mondi nuovi hanno città collegate da autostrade, paesi attorno e villaggi
  sparsi nella natura, con un cartello dove si incrociano due sentieri. Ogni mondo sceglie la sua
  profondità e la sua altezza.
- **Luce colorata**: ogni lampada illumina del suo colore.
- **Circuiti** (mod `circuits`): filo di lega che porta la corrente senza perderla, filo isolato in
  sedici colori, cavi da sedici segnali, montanti, sedici porte logiche e lampade colorate, tutti
  compatibili col cinabro.
- **Il corridore** (`mobs:runner`): un mostro notturno raro che scatta, si arrampica sui muri e ti salta addosso da 7
  blocchi. Anche gli zombie si arrampicano, fino a 6 blocchi, e chi si arrampica si aggrappa a un
  bordo quando cade e si tira su.
- I mostri uccisi si disfano in rosso. In prima persona l'arco mira al mirino.
- **Umano, talpa e rana rifatti**, con cappelli, medaglia e gli altri accessori fatti su misura per
  ogni corpo; un cubo con due portali sostituisce la stella su berretto, cilindro e medaglia.
- **La risoluzione** funziona in ogni modalità, schermo intero compreso, senza ridimensionare la
  finestra: il gioco viene scalato per riempirla.
- Le creature del giardino parlano molto meno spesso. La fornace completa le fusioni maturate mentre
  eri lontano. La finestra fluttuante mantiene la sua dimensione.
- Per gli admin: `/mute` blocca anche gli scambi, l'ingresso in una partita, l'aggiunta di proprietari
  a un territorio e la cassetta delle lettere. Di due copie di una borsa resta quella che si è mossa
  di più, l'altra va in `/oldbags`.

## 0.15.0-alpha.2 — 2026-11-08

- **Opzioni video** (Opzioni, poi Video): finestra, senza bordi o schermo intero, risoluzione, VSync,
  limite FPS, distanza visiva, campo visivo, ombre, luce, dettaglio dei portali, luminosità per il
  buio e un cielo in tempesta semplice: via i vortici del mondo finale per i PC che non li reggono.
- **Una coccinella da cavalcare**: sellata nel giardino ti porta come un pony, con la sua camminata e
  la sua corsa. Cavalcata fuori dalla porticina cresce alla tua misura, addomesticata: aspetta sellata
  dove scendi e resta dopo un riavvio.
- Il kart del finale: F per scendere.
- **Ogni oggetto ha la sua icona e qualcosa da tenere in mano**: le armi di fronte, assalto e arena hanno l'icona invece del nome nella casella; armature, coloranti, frammenti e il resto si tengono in mano come sono, non come un cubo.
- Per gli admin: `/story` mostra o assegna chiavi e finale di un giocatore; `/time` ora funziona in ogni mondo, non solo nel sandbox.

## 0.15.0-alpha.1 — 2026-11-08

**Non gioca con i server 0.14** (protocollo 120). I mondi si leggono così come sono, ma un mondo del
fronte già salvato tiene i vecchi muri attorno alle porte nuove: cancella `front.world` per farli
ricostruire.

- **Il fronte**: il lanciarazzi ha un vetrino trasparente e, tenuto per 1,2 s su un veicolo nemico,
  aggancia (LOCKING, LOCKED) e il razzo lo insegue. Le porte verso le basi sono incassate nel muro, 2
  per 3, e ci si vede attraverso come si deve. Sotto il pavimento di vetro della tribuna c'è tutto il
  campo in miniatura, 1:32, con la battaglia sopra; dal campo non la vede nessuno. Ogni base ha una pista
  d'atterraggio.
- **Portali che scalano**: un'apertura grande come una porta su una minuscola rimpicciolisce chi passa,
  creature e casse comprese; e **aperture che si muovono**, portate in giro o girate in ogni verso,
  attraversate rispetto a come vanno. Per i mod: `core.portal_scale`, `core.body_scale`, `core.body_size`,
  `core.portal_move`, e `core.portal_window` per una vista a senso unico che nulla attraversa.
- **Un giardino visto enorme**, da una porticina vicino allo spawn: formiche in fila, coccinelle e
  farfalle alla loro vera taglia, con le loro voci.
- **Il kart**: una variante drago per ognuno dei cinque pezzi del garage, un garage che vale in tutte le
  stanze e montato anche nell'Inferno, scatole oggetto nell'Inferno e, dopo il finale, il kart va
  ovunque nel sandbox. La camera esce dolcemente dai giri della morte.
- **Impalcature** di pali e assi: i robot le montano e le smontano, i giocatori ci si arrampicano.
- **Una quarta specie**, il cavaliere, nei dati ma per ora spenta.
- **Ombre su corpi e modelli**, e nuvole che stanno ferme quando si è piccoli.
- **Cose minori**: le pozioni durano dopo un'uscita e un riavvio; nell'arpg i tasti tenuti ripetono
  l'abilità e la cripta ha i suoi suoni; suoni per i power-up e la torcia; le rotaie posate da un mod
  prendono la loro forma; un pezzo di pista ripreso restituisce il terreno; le eclissi si disegnano su
  ogni macchina; il mazzo illustrato è completo; `/mute` non si fa ingannare da maiuscole, punteggiatura
  e virgolette; traduzioni allineate.

## 0.14.0-alpha.1 — 2026-11-05

- **Api**: nidi selvatici tra i fiori dei prati e arnie di assi si riempiono di miele (una fiasca
  prende una bottiglia, cibo) e di favi, aiutano a crescere i campi vicini e pungono chi li deruba
  senza fumo. Api allevate: un affumicatore le calma (uno sbuffo di fumo che tutti vedono), un
  retino cattura la regina di un nido selvatico, e un'arnia artificiale la accoglie con telaini per
  riempirsi prima, un'imbottitura di lana per l'inverno e un infusore che fa miele luminoso, ardente
  o di cristallo da ciò che ha attorno; una pressa lo lavora in cera, lampade di miele, cera ardente
  per la fornace, ametista e ogni tanto un diamante.
- **Il cielo**: piogge di meteore di notte, che ogni tanto lasciano un meteorite in un cratere;
  l'aurora sul freddo d'inverno; una rara eclissi che fa uscire di giorno le creature della notte
  (`/sky`).
- **In volo**: un deltaplano (tenuto in mano, si apre quando scendi da un'altura; ci stai appeso
  prono alla barra) e una mongolfiera (salta per salire col bruciatore che ruggisce, accovacciati
  per scendere, fin sopra le nuvole). Salire su un pony mentre voli col jetpack non fa più volare
  il pony.
- **Telecamere e schermi**: una telecamera appoggiata a terra, a una parete o al soffitto si vede
  dal vivo su ogni schermo collegato; tasto destro sullo schermo per prendere i comandi e girarla
  con W A S D, la sua testa che gira per tutti. Una telecamera che vede qualcuno dà energia al
  cinabro accanto.
- **Una macchina fotografica**: tieni il tasto destro per guardare nel mirino, clic sinistro per
  scattare; la foto è un'istantanea che tutti vedono com'era, tenuta in un album (`/album`) e
  appesa in cornici.
- **Il museo del villaggio**: il curatore prende il primo di ogni pesce, minerale, gemma e reperto,
  e le foto di luoghi rari, e le paga in rubini; la bacheca del villaggio tiene un giornale di cosa
  vi hanno fatto i giocatori.
- **Un passaporto** coi timbri dei server amici, e lettere e pacchi mandati tra loro.
- **Dopo il finale**: chi ha battuto l'Ospite trova nel sandbox gli strumenti dei mondi -- una
  pistola a fune, una pistola dei portali e un kart -- in forma ridotta.
- Una casa più grande dentro (porte tascabili su sale proprie), una caccia agli oggetti attorno al
  gong dell'arena, pistoni disegnati da pistoni che spingono da due a cinque celle, la polvere di
  cinabro disegnata unita dove porta, la pioggia che si sente.
- Il cibo si mangia anche con un clic destro nel vuoto.
- Per i mod: `require` (un mod in più file), `core.sound_loop`, `core.body_block`,
  `core.body_glide`, `core.body_balloon`, `core.body_rope`, `core.render.camera`/`screen`/
  `camera_read`/`photo`, `core.render.fx` "streak", "aurora" e "smoke", `core.sky_eclipse`,
  `core.fed_send` con `core:arrived` e `core:fed_message`.
- **Protocollo 116**: non gioca con server o client 0.13.

## 0.13.0-alpha.1 — 2026-11-04

- Andare a cavallo è cavalcare, non camminare travestiti da pony: va dove guardi e A e D lo fanno
  girare, ci mette un momento a partire e a fermarsi, indietreggia piano, sale un blocco al passo
  senza rallentare e ne salta due, non si arrampica sulle scale e non vola. Guarda dove va e gira
  col suo passo invece di ruotare col mouse, per te e per chi lo guarda; in un mondo giocato da
  soli lo vedi anche dalla sella. Per i mod: `core.body_mount`.
- F1 nasconde le mani, la hotbar, il mirino e quello che i mod disegnano sullo schermo.
- Volando alti sopra le nuvole non si resta più bloccati a mezz'aria senza potersi muovere.
- Una porta chiusa addosso mentre sei sulla soglia non ti trattiene più: ne esci camminando.
- I mattoni delle torri in rovina sono un muro di mattoni, non un mattone disegnato sul nero.
- Le pozze delle paludi sono chiuse su ogni lato, e nessun albero ci cresce dentro.
- **Protocollo 115**: non gioca con server o client 0.12.

## 0.12.0-alpha.1 — 2026-11-03

- Quanto è difficile il sandbox: pacifico, facile, normale o difficile. Si sceglie quando si crea il
  mondo ("Mostri" nella pagina del mondo nuovo), nella pagina Modifica di un mondo salvato, o in
  partita (`/difficulty`, `/peaceful`, o il nuovo pulsante **Mondo** del menu di pausa); resta dopo i
  riavvii. Pacifico non fa uscire mostri e manda via quelli in giro, e quello che lasciano solo i
  mostri si trova ancora: lo spawner di un dungeon, ora quieto, lascia ogni tanto quello che
  lascerebbero le sue creature (ossa, carne, polvere da sparo, frecce); l'altare del profondo dà
  cuore e frammenti senza svegliare il guardiano; i villaggi non hanno assedi. Facile dimezza il
  colpo di una creatura, quante ne escono e la fame; difficile aggiunge metà a ciascuno. Server:
  `--difficulty`, `--peaceful`.
- Le regole del mondo (`/rule`, la pagina Mondo): tenere la borsa alla morte in un mondo survival,
  il sole che si muove, il meteo che cambia da solo, la fame. La pagina Mondo imposta anche meteo,
  ora e stagione per un admin.
- Obiettivi: 21 cose da fare nel sandbox, dal primo legno e una notte nel letto a un villaggio, una
  reliquia, il cuore del guardiano e la chiave di ogni mondo, annunciate con un rintocco quando le
  raggiungi ed elencate con suggerimenti in `/page goals`.
- Temporali: il fulmine illumina la terra, anche di notte, con un lampo e un guizzo; sotto un
  temporale le creature del buio escono e non bruciano.
- Accovacciato non cadi più da un bordo: ti fermi e scivoli lungo il bordo.
- Creature: colpite e mirate su tutto il loro modello (un guardiano alla testa); giocatori e creature
  si spingono di lato; una che ti insegue al sole cerca prima l'ombra, se ce n'è.
- La mappa mostra la terra com'è costruita -- alberi, case, strade, acqua -- dove l'hai vista, e
  ridipinge quello che è vicino quando cambia; reliquie e villaggi ci sono segnati, come i portali.
- Pedane a pressione (accese sotto un giocatore o una creatura) e trappole a punte (su finché c'è
  corrente, un colpo due volte al secondo) per i circuiti di cinabro; anche una pedana apre le porte.
- Pony, sull'erba di giorno: clic destro su uno con una sella (tre cuoio e un lingotto di ferro) per
  cavalcarlo -- più veloce, al galoppo con lo scatto, salto più alto -- e Ctrl (o clic destro sul
  terreno) per scendere.
  Stai a cavalcioni, piedi nelle staffe e mani sulle redini, sollevandoti col suo passo; le sue zampe
  camminano e galoppano sotto di te, anche in prima persona.
- Sella, torba e stufato di funghi hanno modelli propri in mano e figure nella borsa.
- Due terre rare nelle pianure: paludi di fango, pozze, canne e salici sopra la torba (un
  combustibile), e boschi di funghi giganti sul micelio con funghi luminosi sotto i cappelli (una
  luce); due funghi marroni e uno rosso fanno uno stufato.
- Bancarelle: riforniscine una, fissa prezzo e lotto, e gli altri giocatori comprano anche quando
  non ci sei; l'incasso aspetta nella cassa.
- La traduzione italiana copre anche i messaggi delle mod (villaggi, meteo, pietre di viaggio,
  progetti, le prove dei mondi), e quella inglese i mondi scritti in italiano.
- Per le mod: `core.difficulty`, `core.set_difficulty`, `core.peaceful`, `core.set_peaceful`,
  `core.rule`, `core.set_rule`, `core.day_cycle`, `core.set_day_cycle`, `core.mob_leave`,
  `core.sky_flash`; `core.overcast` su un server scurisce il giorno che leggono le creature.
- **Protocollo 114**: non gioca con server o client 113.
- Il cubo delle camere di prova ora è una scatola vera: cade, scivola, si ribalta sugli spigoli,
  rotola e rimbalza, e resta com'è atterrato; lanciato o colpito si gira mentre vola, e
  attraversando un portale continua a girare. I cubi si urtano e si impilano; ci si sale sopra, e
  uno lanciato contro di te ti spinge indietro. Camera di prova 14, i gradini: due pareti troppo
  alte da scalare, un cubo portato ai piedi di ognuna è la via per salire. Camera di prova 15, tre
  cubi: una parete mezzo blocco più alta, che si raggiunge solo da due cubi impilati, e quelli solo
  salendo su un terzo. Per le mod: `core.mob_tumble(id)`, un worker reso corpo rigido (Jolt), disegnato com'è girato su
  ogni client.
- Cadendo in un portale a pavimento e uscendo da uno a parete non vieni più portato un blocco
  troppo avanti: esci dentro l'apertura della parete, dove l'immagine ti mostrava, fin dove un
  corpo ci sta.
- Un blocco che una mod mette e gira subito, dove il mondo non è ancora caricato, mantiene la
  rotazione: le porte delle camere di prova a volte stavano di traverso, e i pezzi di pista
  potevano uscire non girati.
- Il vetro si vede di nuovo dove mancava: nelle camere di prova non veniva disegnato affatto,
  né direttamente né attraverso un portale, perché il disegno perdeva lo shader quando cambiava
  la miscelazione.
- Tra due portali a pavimento o a soffitto mantieni la direzione in cui andavi: segue il portale
  solo l'inclinazione (guardi in giù entrando, in su uscendo), e l'orizzonte inclinato torna in
  piano con un'animazione.
- Un portale nel soffitto ti prende quando ci arriva la testa, non i piedi: saltandoci o volandoci
  dentro, la vista non entra più prima nel soffitto. (Le pareti andavano già con la testa, i
  pavimenti con i piedi, che ci arrivano per primi.)
- `tools/portallab.sh`: una scena per controllare i portali a occhio -- vetro attraverso
  un'apertura in parete e una nel pavimento, un'apertura nel soffitto in cui saltare.
- Uscendo da un portale la vista non viene più girata: guardi dove il passaggio porta il tuo
  sguardo, e viene raddrizzato solo l'orizzonte inclinato, con un'animazione morbida tra un
  quarto e poco più di mezzo secondo. (La telecamera del kart si livella ancora.)
- Camere di prova: un cubo portato in mano attraverso il campo dissolvente non resta più in mano;
  si disintegra lì, elettrificato (consumato con i bordi che bruciano di blu, scintille), e gli
  altri lo vedono disintegrarsi dov'era. Il tubo del distributore di cubi non sfarfalla più visto
  da sotto.
- **Portali fra server costruiti nel mondo**: un anello d'oro di `portal:server_frame` (otto
  cornici di portale attorno a un rubino). Il clic destro di un admin apre il suo menù: il nome, i
  server amici per cui è disponibile e i portali che quelli offrono a questo server, un clic per
  collegarsi. L'altro server accetta il collegamento quando il suo portale è offerto a sua volta;
  prima entrambi controllano di sentirsi, di parlare un protocollo in comune e che i fori abbiano
  la stessa misura. I server amici lo condividono come `portals` (attivo per i nuovi amici; un
  amico vecchio va aggiunto di nuovo). Un collegamento fatto dura anche con uno dei due server, o
  entrambi, spenti, e cade solo quando un admin lo lascia da una delle due parti o cambia la
  chiave di firma di un server. Tre caselle nel menù fanno a meno di un controllo ciascuna (l'altro
  server online, un protocollo in comune, fori della stessa misura), ognuna con il suo avviso.
- `/friend add` con un nome già presente sostituisce quell'amico: un server la cui chiave è
  cambiata si aggiunge di nuovo con lo stesso nome.
- Camere di prova 11-13: la lunga caduta (in un portale sul fondo di un pozzo, fuori da uno nel
  pavimento verso l'alto, su una sporgenza), tre torrette sentinella dal disprezzo facile (si
  abbattono con un cubo lanciato o prendendole da dietro) e un campo dissolvente che chiude i tuoi
  portali e dissolve quello che porti. Zone di trigger aprono porte e portali e svegliano le
  torrette.
- Parkour: il pad di rimbalzo mira il lancio sull'approdo, da dovunque lo tocchi.
- Action RPG: si arriva in una sala con la telecamera normale, e la vista dall'alto parte dalla sua
  porta; le vie di casa e di ritorno guardano la telecamera. Armature, elmi, guanti, stivali e
  cinture calzano all'umano, all'uomo-talpa e all'uomo-rana.
- I binari salgono e scendono un gradino da soli, dai binari accanto.
- Assalto: un carro armato costa 220 (era 350), e uno bloccato in una buca viene sollevato fuori.
- Il sindaco di un villaggio in un mondo con la piazza dice cosa pensa il villaggio degli archi.
- Il testo del launcher è più compatto: caratteri più piccoli, due colonne, più cose in una schermata.

## 0.11.0-alpha.1 — 2026-11-01

Protocollo 113: non gioca con server o client 0.10 (il launcher scarica la versione che un server
vuole). Legge i mondi della 0.10.

- **Il launcher** (`cnp_launcher`), ora quello che ogni pacchetto apre, con l'aspetto della
  schermata del titolo:
  - **Versioni**: quella del pacchetto e altre scaricate dalla pagina delle release, una accanto
    all'altra; una è la predefinita che Gioca avvia. Un download parte solo se il
    `release.manifest` firmato della release lo elenca e dimensione e hash corrispondono; una
    versione si toglie con un secondo clic che dice quanti mondi ha creato.
  - **Mondi**: si giocano dall'elenco; uno di un'altra serie chiede prima, e una versione più
    nuova copia il mondo in `backups/` prima di aprirlo.
  - **Mod**: ovunque o per mondo, quelle del gioco (sola lettura) e le tue; cosa serve a
    ciascuna, cosa chiede, accese e spente, tolte, e aggiunte trascinando una cartella o un
    `.cnpmod` sulla finestra.
  - **Seguire un server**: un server segnato "needs version X" (o che rifiuta questa versione)
    rimanda il gioco al launcher, che avvia X, scaricandola se serve, su quel server.
  - Il gioco da solo c'è ancora: `cnp_client`, oppure `AppRun game` / `flatpak run ... game`.
- Le tue mod: `~/.cubes-and-portals/mods` (Windows `%APPDATA%\cubes-and-portals\mods`) si carica
  nella sandbox di ogni mondo; la cartella `mods/` e il `mods.conf` (`off = a, b`) di un mondo
  aggiungono mod e le spengono lì. Server: `--user-mods DIR`, `--no-mod NOME`.
- I piedistalli mostrano cosa contengono, sospeso e rotante sopra di loro (`core.show_item`): la
  pistola delle camere, i frammenti delle rovine, la prossima chiave dell'altare.
- `/giveup`: abbandona la prova di un mondo; muori e torni nella sandbox fuori dal suo portale.
- I comandi della chat sono in inglese (`/journal`, `/giveup`, `/town`, `/pieces`, `/vehicle`), e
  ogni comando è in `docs/COMMANDS.it.md`.
- Lo stato di un server dice quali protocolli parla.
- Parkour, la corda: il server sa dove si aggancia e quando viene lasciata, e la discesa
  dell'oscillazione non è più una caduta. Prima ogni oscillazione toglieva salute, qualcuna
  uccideva, e la rinascita lasciava la corda agganciata: il corpo scattava di nuovo su di essa a
  metà oscillazione.
- Parkour: corpo e visuale girano attorno a un angolo interno nella corsa sul muro, il salto
  d'angolo può venire prima dell'angolo, e le strisce di pericolo continuano da un blocco all'altro.

## 0.10.0-alpha.2 — 2026-11-01

Protocollo 111, come la 0.10.0-alpha.1: gioca con i suoi server e client e ne legge i mondi
(i loro smeraldi si caricano come rubini).

- `/time [day|noon|dusk|night|midnight|dawn|HH:MM]` (admin), `/kill [nome]` (sé stessi per tutti,
  un altro per un moderatore) e `/creative on|off`: modalità creativa, volo senza jetpack,
  nessun danno, scavo veloce; libera in un mondo tuo, da admin su un server. Funziona anche nel
  mondo `--quick`, e lì alchemy torna a caricarsi.
- Lo smeraldo ora è il rubino, ovunque: minerale, gemma, blocco, la moneta dei villaggi, pietre
  di viaggio, cippi di confine, bottini. Cremisi, per non confonderlo col cinabro. I mondi salvati
  prima caricano i loro smeraldi come rubini.
- Il Flatpak si aggiorna: installato una volta dal repository
  (`flatpak install --user https://giacomo986.github.io/CubesAndPortals/cubes-and-portals.flatpakref`),
  `flatpak update` porta ogni versione nuova. Il repository è firmato e sta su GitHub Pages;
  il `.flatpak` delle release si installa ancora, ma da file non si aggiorna.
- Le release delle alpha e delle beta escono segnate come pre-release.
- La documentazione e questo changelog sono in inglese, ognuno con il suo gemello italiano
  accanto (`<nome>.it.md`).
- La lista dei mondi salvati nel menù del titolo segna quelli creati da una versione precedente:
  un bordo ambra e la versione che li ha creati, o "versione vecchia" per uno di prima che i mondi
  la registrassero (il nuovo file `version` del mondo, scritto una volta quando nasce).
- Parkour: una corsa sul muro fermata da un muro di traverso (un angolo interno) gira su quel muro
  con un salto entro 0,4 s (`core.parkour`). Il percorso del parkour ha due stazioni in più prima
  della torre: due travi per la corda in fila, e una corsa sul muro attorno a un angolo interno;
  poi due travi ad angolo, tre a S e tre a U.
- L'Inferno: i suoi bottini servono (lingotti d'oro, resistenza al fuoco all'alambicco, polvere di
  tizzone per un accendino e lanterne di brace, blocchi di quarzo e comparatori); campi di basalto,
  foreste di funghi e deserti di cenere; bauli lungo le fortezze; le palle di fuoco accendono fuochi
  brevi (nuovo evento `core:burst`); suoni e cenere nell'aria; e una cornice accesa nell'Inferno vi
  porta la via di ritorno, con la gemella costruita otto volte più lontano nel mondo di sopra.
- L'Inferno da un sito sopravvivenza è un livello del sito, separato dall'Inferno aperto: una
  fortezza di bracieri secondo d (gallerie, un ponte sulla lava, una galleria di spettri, colonne
  di basalto, un braciere sotto la lava, il buio), il guardiano nella sua sala, e una via di ritorno
  alla partenza. Il cuore della piazza è sempre d 1. In un livello una cornice di ossidiana non
  porta da nessuna parte e i bauli danno meno.
- Liquidi: le superfici oscillano (l'onda ombreggiata dalla sua pendenza, la lava più lenta), e
  ogni loro faccia ondeggia un poco di lato, anche le colonne piene; un angolo contro un blocco
  resta fermo, così il liquido aderisce al blocco senza fessure né sovrapposizioni. La
  lava è un poco trasparente: ciò che sta sotto sfuma nel suo colore con la profondità, quasi
  sparito a otto nodi, e lontano dall'occhio è opaca. L'opacità di un liquido ora limita l'alpha
  della sua texture (le immagini delle lave erano opache qualunque cosa dicesse la mod); le lave
  sono a 130.
- `tools/track.sh --fresh` fa del giocatore il proprietario: il catalogo creativo (C) è aperto.
- Angurie e zucche si coltivano: una fetta è un seme d'anguria, una zucca quattro semi di zucca;
  seminato sulla terra arata, un gambo cresce in quattro stadi come il grano e, cresciuto, mette
  un frutto in una cella libera accanto, uno alla volta.

## 0.10.0-alpha.1 — 2026-10-31

Protocollo 111 (110 i binari, 111 fino a 24 bocche per stanza): non gioca con i server della
0.9 né i loro client con i suoi. Legge i mondi della 0.9.0-alpha.4; un mondo nuovo può essere
sandbox o survival.

- Modalità **survival** (menu nuovo mondo, `--survival`): niente piazza, spawn casuale su terra,
  i mondi a tema dietro portali sparsi con difficoltà 1-10 che cresce con la distanza, un livello
  per ogni portale (parkour e backrooms generati; arena, inferno, fronte e assalto scalati), uscita
  nascosta che si apre a livello finito, cassa di ricompensa al ritorno, chiavi solo da difficoltà
  4, laboratorio in un punto casuale. Dicerie e indicazioni (a pagamento dal sindaco) sui portali
  vicini. Niente catalogo creativo e borsa in una tomba alla morte. Nuove API `core.seed`,
  `core.plaza`, `core.bag_to_container`, evento `core:died`; `/perm PERMESSO nobody`.
- Il catalogo (C) chiede il permesso `creative` (moderatore in su; nel mondo proprio il proprietario).
- I carrelli sui binari: curve, salite e discese, binari alimentati dal cinabro (stazioni da
  spenti), scambi. I binari si percorrono nei due sensi e le curve si vedono curve; le ruote
  fanno rumore sui giunti.
- Le pietre del viaggio: una per villaggio accanto al pozzo, fabbricabili per i territori;
  pagando uno smeraldo ogni 200 nodi si apre un portale vero verso una pietra toccata, per
  cinque minuti.
- Il pannello creativo mostra di nuovo zaino, jetpack e armpack: un contenitore portato rifiutava
  tutto ciò che si porta sulla schiena, anche nelle caselle del catalogo.
- Sentieri fra i villaggi rifatti: una rete (ogni villaggio ai vicini), curve morbide, fondo per
  terreno (arenaria, ciottoli, ghiaia, terra battuta) con bordi irregolari, cartelli alle uscite,
  pietre miliari con lanterna ogni 100 blocchi. I mondi già esplorati tengono i sentieri vecchi.
- Carovane da villaggi non ancora visitati, con i prodotti della loro terra, lungo i sentieri; il
  mercante indica la strada a voce e la segna sulla mappa. `/village incoming`.
- Eventi dei villaggi: carovane mercante e mulo fra i villaggi (si compra o si scorta), assedi
  notturni rari con preavviso e ricompensa, festa del raccolto a fine estate con bancarelle, musica
  e fuochi d'artificio (nuovo `mods/fireworks`). Annunci con la campana e sulla bacheca;
  `/village` per gli admin. `farm:season` porta anche i giorni rimasti.
- Il tavolo degli scacchi gioca anche a dama italiana e a mulino; il gong dell'arena avvia sfide PvP
  di tre minuti con punteggio e classifica. Nuova API `core.body_player`.
- Modelli in mano e icone per tutti gli oggetti e i blocchi nuovi che non li avevano (le sedie
  nell'inventario non sono più quadrati di assi).
- Decorazioni: vetro colorato e lastre nei sedici colori, muretti, piastrelle smaltate, a scacchi
  e di pietra, sedie (ci si siede, e il corpo non gira con la telecamera) e tavoli per ogni legno,
  tappeti, lanterne in ferro e vetro. Dal carrello si scende anche con F.
  `core.player_clip` accetta una direzione in cui il corpo resta girato.
- Le ferrovie rifatte in Blender: traversine e rotaie vere, curve ad arco, salite su terrapieno,
  binari alimentati che si accendono, scambi con leva; un vero carrello da miniera; il giocatore ci
  sale scavalcando il bordo e viaggia seduto; in prima persona si vedono il carrello e le mani sui
  bordi, e il carrello resta nella direzione dei binari quando si gira la visuale. Un giocatore ora vede anche su di sé la posa e ciò che
  indossa per una mod del server (messaggio OwnPose).
- I progetti: copiare una costruzione, tracciarla come fantasma, farla costruire a mano, dal
  costruttore del villaggio o da un robot. Nuove API: `core.held_id`, `core.held_set_id`, `id` in
  `core.give_item`, `core.ghost_cell`, `core.ghost_clear`, `core.node_colour`.
- Le commissioni dei villaggi: sei tipi, una bacheca accanto al pozzo, pagate dalla tesoreria,
  uno sconto dal mercante dopo cinque.
- L'allevamento: pecore tinte (lana colorata), latte (formaggio e torta; il secchio resta), mangiatoie che fanno da stalla, l'ordine
  "Bada agli animali" per il robot. Nuove API: `core.mob_kind`, `mob_love`, `mob_keep`,
  `mob_shear_now`, `mob_become`, `mob_voice`; `core:used_mob` anche sugli animali.
- La pesca per acqua: persici, carpe, trote, merluzzi, anguille, tonni e un raro pesce rosso;
  tutti si cuociono e il pescatore-rana li compra.
- L'alchimia: un alambicco, le fiasche e cinque pozioni (vista notturna, rapidità, pelle di
  pietra, guarigione, fretta, respirare sott'acqua). Si annega: quindici secondi d'aria
  sott'acqua, poi si perde salute. Nuove API: `core.night_sight`, e una fonte per
  `core.player_factors`, così gli effetti di mod diverse si sommano.
- Le Cavità sotto la roccia madre: caverne luminose, lava, cristalli, lurker e un guardiano.
  Il mondo ora tiene blocchi fino a y -64.
- Un chunk sotto il giocatore arriva solo dopo quello sopra: niente più caverne viste dall'alto
  attraverso il terreno non ancora arrivato.
- Strutture rare con un enigma: templi nel deserto, relitti, rovine sommerse.
- La bussola che punta a casa e la mappa che si riempie esplorando.
- I portali non hanno più un massimo per mondo: il server tiene attivi i 32 più vicini ai
  giocatori. Le cornici di portale non finiscono più a 16.
- La barca dondola sull'onda. Barca e carrello hanno un'icona.
- I mattoni di pietra si fanno con la pietra liscia: la ricetta vecchia era quella dei mattoni.

- Il sandbox ha il meteo: pioggia, neve nella tundra e sulle vette, temporali con fulmini e
  tuono. La pioggia innaffia i campi.
- Le stagioni: foglie che cambiano colore, campi fermi d'inverno senza lampade, neve
  ovunque d'inverno. I mercanti raddoppiano il cibo d'inverno e la legna d'autunno.
- Le barche: cinque assi, tasto destro sull'acqua per salire, su una riva per scendere. Vanno
  al doppio del nuoto, sterzano con A e D, scansano le creature, rimbalzano fra loro e si
  sentono i remi.

## 0.9.0-alpha.4 — 2026-10-27

Protocollo 109, come la 0.9.0-alpha.2: gioca con i suoi server e legge i suoi mondi. La
0.9.0-alpha.3 non è uscita: il pacchetto macOS non si costruiva.

- Chi tiene un server ha un'amministrazione completa: ruoli, ban, kick, mute, lista d'accesso,
  console, RCON, riavvii programmati, manutenzione, messaggio del giorno, regole da accettare,
  rollback dei blocchi, backup e webhook. Il manuale è [docs/ADMIN.md](docs/ADMIN.it.md).
- I server amici condividono ban, presenza, chat e lo zaino: chi passa da un portale verso un
  amico porta con sé lo stesso zaino.
- La lista Multiplayer mostra giocatori, versione e messaggio del giorno di ogni server.
- Il titolo avvisa quando su GitHub c'è un'alpha più nuova.
- Il README è anche in inglese.

## 0.9.0-alpha.2 — 2026-10-26

Protocollo 109, come la 0.9.0-alpha.1: gioca con i suoi server e legge i suoi mondi.

- Il gioco parla italiano e inglese: Options, Language sceglie la lingua (all'inizio quella del
  sistema). Una lingua nuova è un file in `assets/lang/`.
- In Multiplayer l'account è del server: si sceglie il server, poi nome e password per quello.
- Nella fuga dell'assalto i bot a bordo sparano alle trappole al momento giusto.
- La piazza dello spawn è silenziosa: niente più lampada che lampeggia né fari che si
  accendono a turno.
- I pacchetti non contengono più modelli di terzi, e si costruiscono da un clone del
  repository; il codice è pubblico, con licenza MIT, e i sorgenti Blender dei modelli sono in
  `assets/blender/`.

## 0.9.0-alpha.1 — 2026-10-25

Protocollo 109: non gioca con i server della 0.8.0-alpha.1. Legge i suoi mondi.

- In rete, nei mondi con tanti soldati (l'assalto, il fronte), soldati e giocatori non saltano più
  da un punto all'altro: i corpi viaggiano in pacchetti piccoli, così un pacchetto perso ne ferma
  pochi e per un attimo; chi esce dalla vista sparisce subito invece di restare fermo; se ne vedono
  fino a 96.
- Il server scrive nel log quando non sta al passo, e perché.

## 0.8.0-alpha.1 — 2026-10-25

Protocollo 108: non gioca con i server della 0.7.0-alpha.5. Legge i suoi mondi.

- Nuovo mondo, **l'assalto**, da giocare insieme contro Basoalth (dalla piazza del sandbox, a
  90.5 21 76.5): quattro fortezze da prendere una dopo l'altra, crediti e negozio, alleati che
  escono dalle caserme, costruttori che riparano, mettono scale sulle mura e nidi di sacchi, bot
  che fanno saltare il cancello della fortezza; la sala del nucleo con i piloni; Basoalth che
  diventa un gigante, il pavimento che crolla e la fuga in jeep in un tunnel di lava con curve,
  salite e discese, valvole, massi e serbatoi da colpire per rallentarlo.
- La valle dell'assalto: cielo rosso con nuvole a vortici che girano, tornado che risucchiano e
  scagliano via, una catena di vulcani con colate di lava, un fiume di lava con un ponte e isolotti.
- Chi muore torna con tutte le armi e le munizioni piene.
- Sui mezzi: i gradini hanno rampe più lunghe e si salgono senza fermarsi (in tutti i mondi);
  da passeggero si spara con la propria arma e 1-9 la sceglie; seduti si sta seduti con l'arma,
  alla torretta con le mani sull'arma, girati dove si guarda.
- Mezzi e obiettivi non spariscono più quando ci sono molti soldati in giro.
- Dietro il vetro si vede quello che c'è (prima i corpi ci passavano davanti); le nuvole non sono
  più a puntini.
- Kart: derapata con Ctrl, segni delle gomme sulla strada, fiamme del nitro, e un garage per farsi
  il proprio kart.
- Rovine: una città, tre zone, classi e oggetti con proprietà; barili, casse e urne da rompere;
  incantesimi e colpi con effetti nuovi.
- Parkour: la corda va dove sta il mirino, anche in terza persona.
- Borsa e creativo con caselle più piccole e la barra sotto; un baule catalogo.
- Il mazzo illustrato delle carte ha nuove carte di denari, coppe e spade.
- I passi si sentono meno.

## 0.7.0-alpha.5 — 2026-10-18

Protocollo 100: non gioca con i server della 0.7.0-alpha.4. Legge i suoi mondi.

- Si entra nel fronte da una tribuna sul crinale, a metà fra le basi e in alto sul campo, con una
  vetrata da cui si guarda la battaglia. Due portali, uno rosso e uno blu, portano nel bunker
  della base: da quello che si attraversa si sceglie la squadra. Dal bunker si torna in tribuna.
- La battaglia dei bot parte anche se c'è solo chi guarda dalla tribuna.
- I mezzi sono solidi: due mezzi si urtano invece di passarsi attraverso, chi è a piedi non entra
  nello scafo, ci sale sopra e viene portato.
- Chi guida vede il mezzo muoversi subito, senza aspettare il server: il client lo simula e lo
  allinea a quello del server.
- I soldati alle armi fisse (contraerea, mitragliatrice, mortaio) guardano dove punta l'arma.
- Corretto un crash del server quando due mezzi nascevano nello stesso istante.
- Il mazzo illustrato delle carte ha anche il 2, il 3 e il 4 di denari.

## 0.7.0-alpha.4 — 2026-10-18

Protocollo 99, come la 0.7.0-alpha.3: gioca con i suoi server e legge i suoi mondi.

- Al fronte si mira: col destro l'arma sale al centro della vista, i colpi vanno dove si guarda
  e si cammina piano. Nuovo fucile da cecchino con cannocchiale. Dal fianco i colpi si allargano.
  Le armi si vedono impugnate, puntate, sparate e ricaricate anche da fuori.
- In terza persona i colpi vanno dove sta il mirino, anche se c'è un soldato o un mezzo davanti;
  passando dalla prima alla terza persona e viceversa il mirino resta sullo stesso punto.
- I soldati bot sono più alla portata: vedono solo davanti a sé, aspettano un attimo prima di
  sparare, sparano a raffiche meno precise e fanno meno danno. Combattono in quattro modi
  (sentinella col cecchino, assaltatore con la mitragliatrice, prudente che si ripara, anticarro
  col lanciarazzi), tengono la loro arma finché ha colpi e la si vede nelle loro mani.
- I bot usano i mezzi: guidano jeep e carro, pilotano elicottero, aereo e bombardiere, prendono
  nidi, mortai, obici e contraerea, e salgono sui mezzi guidati dai compagni, anche dai giocatori.
- Nuovi mezzi: il bombardiere (una fila di sei bombe, con il punto d'impatto segnato, e una
  torretta sul dorso) e la contraerea, che aggancia elicotteri e aerei e lancia missili che li
  inseguono.
- Sui mezzi: F fa salire sul posto libero più vicino (da dietro la jeep si sale dietro) e 1-9
  cambiano posto senza cambiare l'arma in mano. I vetri dei mezzi sono trasparenti.
- I pannelli di vetro sono trasparenti.
- Il fronte sarà il premio di chi batte l'Ospite nel laboratorio; per ora resta aperto a tutti.

## 0.7.0-alpha.3 — 2026-10-18

Protocollo 99: non gioca con i server della 0.7.0-alpha.2.

- Nuovo mondo, il fronte: un campo di battaglia fra una base rossa e una blu, con tre punti da
  conquistare (fattoria, villaggio, bunker sulla collina) e 150 ticket per squadra. Si entra
  dalla porta-bunker fra i sacchi di sabbia sulla piazza. Bot soldato riempiono le squadre fino
  a 8.
- Al fronte: fucile e mitragliatrice automatici, pistola, granate e lanciarazzi. Le esplosioni
  scavano il terreno e fanno crollare quello che resta sospeso.
- Mezzi: jeep a quattro posti con mitragliatrice, carri armati che salgono i gradini e sfondano
  i muri, elicotteri con razzi, aerei con mitragliatrici e bombe, nidi di mitragliatrice,
  mortai e obici che tirano dove punta il mirino. Si sale e si scende con F, 1-9 cambiano posto,
  il mouse mira e governa quello che vola. Un mezzo distrutto brucia, perde i pezzi e sprofonda.
- Seduti su un mezzo il corpo resta solidale con lui; alla guida della jeep le mani stanno sul
  volante, e in prima persona si vedono solo le braccia.
- Carte: le carte giocate, prese, pescate e distribuite volano sul tavolo una alla volta;
  il cursore su una carta giocata la solleva e dice chi l'ha giocata.
- Corretto: dopo essere scesi da un mezzo o morti dentro, il server poteva smettere di
  accettare i movimenti (granate che non partivano, colpi che non arrivavano).

## 0.7.0-alpha.2 — 2026-10-17

Protocollo 97: non gioca con i server della 0.7.0-alpha.1.

- Multiplayer: gli altri giocatori e le creature si muovono fluidi, non più a scatti, scivolando
  da una posizione ricevuta alla successiva.
- Multiplayer: chi vola è visto volare (non più camminare quando vola rasoterra).
- Volo: il corpo si inclina nella direzione in cui vola e plana quando si lascia andare.
- Pista: icone per il jetpack e gli attrezzi del cronometro.
- Carte: seme di bastoni, dorso e asso di denari illustrati.

## 0.7.0-alpha.1 — 2026-10-17

Protocollo 96: non gioca con i server della 0.6.0-alpha.2.

- Personaggio (Character): oltre al robot, umano, uomo talpa e uomo rana, ognuno con tre stili
  (capelli corti, lunghi, barba; lampada da minatore, occhialoni, occhialini; macchie, corona,
  ninfea), i tre colori e gli accessori di prima. Stesso scheletro e clip del robot, braccia
  proprie in prima persona. Gli accessori sono rifatti su misura per ogni specie (la rana porta il
  cappellino all'indietro); un accessorio in testa prende il posto di lampada, corona o ninfea.
- Kart: zaino, armature e oggetto in mano stanno sul pilota, non più sul kart (il jetpack finiva
  sulla testa e in prima persona copriva la vista).
- Kart: si scende con F, non più col tasto destro, che faceva scendere per sbaglio.
- Personaggi scolpiti in Blender: umano, talpa e rana sono superfici continue e levigate (non più
  primitive incollate) che si piegano a gomiti e ginocchia; i capelli coprono la nuca. Medaglia e
  capi della sciarpa oscillano solo in avanti, senza entrare nel petto.
- Attrezzi: piccone, ascia, pala, spada e zappa in legno, pietra, ferro, oro e diamante, ognuno
  con la sua forma; si consumano con l'uso.
- Zaino a braccia: uno zaino di metallo con due braccia snodate, un attrezzo in ogni pinza; scava
  col migliore fra mano e braccia e somma le spade.
- Villaggi: ogni lavoratore prende dai bauli l'attrezzo migliore del suo mestiere, l'artigiano fa
  attrezzi di ferro, e si comprano in ferro e diamante.
- Editor delle piste: B (o il pulsante "pick from afar") sceglie da lontano; al posto della hotbar
  una griglia con tutti i pezzi, clic per provarne uno, W per tenerlo. A/D non si bloccano più
  togliendo curve sopraelevate e muri, che prima restavano piazzati.
- Pezzi di pista: si piazzano anche nel terreno, che viene tolto (e 3 blocchi sopra la strada);
  li ferma solo un altro pezzo.
- Jetpack: il suono è molto più basso e sale appena mentre ci si muove.
- ARPG: la stanza d'arrivo è sicura, le creature restano fuori; W A S D interrompono la camminata
  col clic.

## 0.6.0-alpha.2 — 2026-10-14

Gioca con i server della 0.6.0-alpha.1 (protocollo 93); i mondi salvati si leggono.

- Pista: casse dei potenziamenti dopo ogni traguardo, come nei giochi di kart: turbo, triplo
  turbo, banana, guscio, guscio a ricerca, inchiostro, stella, fulmine. Se ne tengono due.
- Editor delle piste (in /pezzi): clic destro su un pezzo propone quelli che si attaccano alla
  fine aperta, Undo toglie l'ultimo, Close circuit chiude il circuito da solo, prima in piano.
  I pezzi in mano e per terra si vedono in miniatura.
- Pista: lo strumento delle casse, il pannello creativo e il jetpack per volarci sopra.
- Pista: giri della morte alti il doppio; il kart non inciampa più uscendo dai giri.
- Luce contro il buio: F8 mostra dove escono le creature, i robot le illuminano, un'ancora li
  tiene al lavoro.
- Aiutanti: una cava con la sua scala per uscire, e Close sul pannello del programma.
- Portali: tra stanze dello stesso server niente biglietto, e un biglietto scaduto si rinnova
  invece di essere rifiutato.

## 0.6.0-alpha.1 — 2026-10-12

Non gioca con i server della 0.5 (protocollo 93); i mondi salvati si leggono ancora.

- Il robot si personalizza: Robot, nel menù iniziale o in pausa, sceglie colore primario,
  secondario e accento (16 colori) e un accessorio in testa (cappellino, cilindro, cuffie) e uno
  al collo (sciarpa, papillon, medaglia), con il robot che gira accanto. Gli altri giocatori lo
  vedono, anche quando si cambia a partita in corso.
- Luce nuova: buio vero, luce morbida, lampade che illuminano le facce rivolte verso di loro,
  sole e luna con le ombre. La luce di prima resta nelle opzioni (Light: classic), e le ombre
  si possono abbassare o spegnere.
- Schermo intero: F11 o nelle opzioni.
- Carte: al tavolo il robot si siede e tiene le carte in mano.

## 0.5.0-alpha.1 — 2026-10-11

Non gioca con i server della 0.4 (protocollo 91); i mondi salvati si leggono ancora, e le zone
già generate tengono il terreno di prima.

- Mondo: oceani, mari, spiagge, fiumi, laghi in quota e gole, con ponti dove i sentieri li
  attraversano; sotto terra miniere abbandonate e cripte.
- Le uscite dei mondi sono sigillate in rosso finché non si vince quel mondo; gli archi sulla
  piazza portano all'uscita di ogni mondo.
- L'Inferno carica i mod di gioco del sandbox: quello che si porta in borsa vale anche lì; fame,
  esperienza e chiavi sono le stesse in tutte le stanze.
- Pista: una nuova pista con tre giri della morte, la telecamera che segue il kart nei giri, e
  niente lampo verde attraversando l'Inferno.
- Pista dell'Inferno: tolta una cornice di ossidiana in più nel portale di uscita; scendendo e
  risalendo sul kart nell'Inferno si torna sulla pista disegnati giusti, e la vista scelta resta.
- Scacchi: otto varianti. Parkour: sempre di corsa, e ci si aggrappa ai bordi.
- Un mondo nuovo parte in circa 25 secondi (erano 80), con una barra sul titolo.

## 0.4.0-alpha.1 — 2026-10-10

La prima alpha consegnata.

- Pacchetti: Linux (tarball, AppImage, Flatpak), Windows (zip), macOS (`.dmg`, mai provato su un Mac).
- La versione è scritta nell'angolo in basso a destra del menù: va indicata quando si segnala un bug.
- Su Windows: niente stack dump in caso di crash, e tornando al menù va rimessa la password.
