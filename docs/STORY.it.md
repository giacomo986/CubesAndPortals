# La trama

*[Read in English](STORY.md) · [Leia em português](STORY.pt.md)*

La trama di Cubes and portals, i suoi personaggi e cosa c'è già nel gioco. Concordata con Giacomo
l'11 e il 12 dicembre 2026; ciò che è solo proposto lo dice.

## Premessa

Sei l'ingegnere. Studiando i portali e la quarta dimensione hai scoperto un'**entità che divora
i mondi**. Hai cominciato a costruire una macchina per fermarla. Un incidente ti ha costretto ad
accenderla incompleta: la macchina ha **spezzato il mondo** in tanti mondi, e i pezzi hanno
lasciato fuori l'entità. Ci sei rimasto coinvolto. Ti risvegli nel sandbox senza memoria, e la
ritrovi un mondo alla volta.

La frattura ha solo rimandato l'incontro. I ricordi sono ciò che serve per finire la macchina e
affrontare l'entità.

## I mondi sono pezzi

| Mondo | Cos'era |
|---|---|
| Sandbox | Dove ti risvegli |
| Camere di prova | Il tuo laboratorio di prova, i tuoi primi portali; dove hai visto l'entità la prima volta |
| Inferno | Il nucleo della macchina, rimasto scoperto |
| Arena | La tua prima difesa contro ciò che usciva dalla breccia |
| Cripta (rovine) | Qualcosa più antico di tutti, risalito quando il mondo si è spezzato |
| Backrooms | Non un mondo: lo spazio fra i pezzi, dove la macchina ha cucito male |
| Parkour | La caduta, quando il pavimento del laboratorio ha ceduto |
| Pista dei kart | Dove provavi i motori della macchina; il tempo da battere è il tuo |
| Laboratorio | La stanza dell'incidente, la breccia |

Le **sette chiavi** sono pezzi della macchina e ricordi. Ognuna aspetta dietro la prova del suo
mondo; prenderla restituisce un ricordo.

## Le sentinelle e l'entità

- I boss che il gioco ha oggi (l'Ospite nel laboratorio, il Custode nella cripta, l'ultima ondata
  dell'arena) sono le **sentinelle** dell'entità.
- L'**entità** non è ancora nel gioco. È un mutaforma della quarta dimensione, visto come la
  sezione 3D di un corpo 4D che cambia continuamente senza muoversi, e si combatte attraverso più
  mondi, uno dopo l'altro.

## Multiplayer

Gli altri giocatori sono **copie dell'ingegnere**, spezzate insieme al mondo. La pagina del
risveglio lo dice: "Se incontri qualcuno con il tuo stesso sguardo, non è un sogno."

## Il finale

Battuta l'entità, la macchina completa **ricompone il mondo**. Tutti i mondi divisi restano
raggiungibili: ciò che è stato costruito e vinto resta, e il sandbox continua dopo i titoli di coda.

## Come è raccontata

Per ora testo: pagine, avvisi, i commenti dell'ingegnere stesso. Brevi scene animate più avanti.

Già nel gioco (`mods/keys`, 11 dicembre 2026):

- **Il risveglio**: la prima volta che un giocatore è nel sandbox, una battuta ("e io chi sono?"); la pagina
  intera la mostra un punto di domanda d'oro che fluttua accanto allo spawn, a chi ci passa dentro.
- **I ricordi**: la pagina di ogni chiave è un ricordo in prima persona, mostrato quando la chiave
  si prende e riletto con `/journal`; con tutte e sette, l'ultimo ricordo racconta l'incidente.
- **I primi passi**: una frase in prima persona la prima volta che un giocatore entra in ogni mondo
  a tema ("Queste mura le ho alzate io. Non ricordo quando.").
- **I titoli di coda del laboratorio**: la sentinella cade, qualcosa oltre i mondi ha sentito il
  colpo, la macchina non è finita.
- La pista dice "il mio vecchio tempo", le backrooms "la mia torcia".

Le pagine lunghe sono solo in italiano: una pagina è impaginata sul server, che non conosce la
lingua del giocatore. La soluzione è che il client mandi la sua lingua quando entra, e un
`core.tr(player, testo)` per le mod.

## Personaggi

### Capitana Vela Morsalto

Una piratessa su una nave volante, la **Morsalto**, che porta il nome della famiglia che ha perso.
Una sentinella (non ancora costruita) le ha strappato la famiglia e l'ha lasciata in fin di vita;
una delle copie spezzate dell'ingegnere l'ha salvata, e lei si sente in debito. Attraversa i mondi
combattendo la sua guerra personale.

- **Primo incontro**, nelle backrooms: un sibilo lontano cresce fino a diventare il suo urlo, che
  assottiglia il tessuto fra i mondi; in uno stanzone di Level 0, alto abbastanza per una nave, uno
  squarcio si apre in fondo e la Morsalto ne esce navigando sotto il soffitto. Lei scende con una
  cima e ti scambia per la copia che l'ha salvata: "Tu! Ti devo la vita." Non eri tu, e lei non lo sa. Quel dubbio attraversa tutta la trama. Il debito lo
  paga subito: ti afferra, urla di nuovo e ti ritrovi all'uscita, davanti al portale di casa
  ("Siamo pari. Quella è la tua porta.").
- **"Eri più alto"** (un filo aperto): nel primo incontro le scappa "...Eri più alto, però. O
  forse no." Lì nessuno risponde. Torna più avanti: la copia che l'ha salvata era un'altra frattura
  dell'ingegnere, e quella differenza è il primo indizio.
- **Il suo ruolo**: ti porta dove i portali non arrivano (pezzi staccati, isole fra i mondi) ed è
  la chiave di quei percorsi; conosce le sentinelle e ha mappato i loro nidi, quindi indica dove
  sono i pezzi della macchina; scopre che la copia che l'ha salvata è morta (o sei tu, da un'altra
  frattura) e resta lo stesso; la sua sentinella è un boss da affrontare insieme, dopo il quale il
  debito è saldato e lei sceglie di venire allo scontro finale.
- **Costruiti come prototipi** (dicembre 2026, `vela` e `morsalto` fra gli add-on): lei e la sua nave volante,
  chiamate con un comando. A bordo tiene il timone e si sposta se lo prende un giocatore; gli altri
  personaggi della storia possono venire con lei. Il primo incontro nelle backrooms è costruito (`incontro_vela`).

### Tobia e Lisandra, gli sposi maledetti

La frattura li ha colpiti durante il matrimonio e li ha gettati in mondi diversi. Si cercano sotto
una maledizione, e le maledizioni sono speculari: lui non può morire, lei non può smettere di
portare la morte.

- **Tobia** è immortale. Ogni colpo lascia a terra una sua copia morente, che si muove e può agire
  (colpire, afferrare, strisciare) per qualche secondo prima di morire, e più viene colpito più
  ride come un pazzo. Si batte senza colpirlo (spinto, legato, intrappolato), perché ogni colpo lo
  moltiplica.
- **Lisandra** è una strega con la falce, circondata da non morti e spettri.
- **I loro mondi**: quello di Lisandra è un **cimitero**, quello di Tobia una **wasteland
  post-apocalittica**. Si incontrano in uno dei mondi della battaglia finale, e lì la maledizione
  si scioglie.
- Proposte, non ancora approvate:
  - Il cimitero: una notte che non finisce, nebbia bassa, cripte e mausolei come dungeon, i suoi
    non morti come creature del mondo, spettri che attraversano i muri; Lisandra non si combatte
    ma si libera (ritrovando la sua fede nuziale, dicendo il suo nome).
  - La wasteland: deserto, fortini di rottami, inseguimenti su veicoli armati, il carburante come
    risorsa scarsa (le taniche della mod oil); Tobia guida una banda di predoni che venera l'uomo
    che non muore.

### Pepe "Miccia" e Bruno

Due amici ragazzini che girano fra i mondi. **Pepe**, piccolo, è appassionato di esplosivi e cerca
di creare l'esplosivo più forte del mondo, fallendo ogni volta. **Bruno**, grande e tontolone, lo
aiuta e gli dice sempre "Ti farai male, Pepe." "Questa volta no!"

- **Il primo incontro** (fatto il 14 dicembre 2026, `incontro` fra gli add-on): nella sandbox, venti
  secondi dopo la pagina del risveglio, annunciati dal botto, una volta per giocatore. Escono da uno squarcio aperto nell'aria, nel fumo di una bomba, e arrivano discutendo di una bomba
  appena fallita in mano a Pepe, si accorgono del giocatore e parlano; Pepe vuole rimettere insieme
  il mondo con un botto più grosso e non dice perché ci tiene tanto; se ne vanno da uno squarcio che
  Bruno apre con il congegno al polso pochi passi più in là, e che si richiude dietro di loro. `/incontro` lo rifà; le battute sono in `incontro/scene.luau`.
- Li si incontra più volte, ogni volta con una nuova bomba fallita: fuliggine che li annerisce, un
  cratere minuscolo, un fiore, una bomba che rimbalza via, una che esplode al contrario e risucchia
  i blocchi.
- **L'equivoco**: stavano provando una bomba il giorno della frattura, e Pepe è convinto di essere
  stato lui a spezzare il mondo. Si chiarisce quando l'ingegnere ritrova la memoria.
- **Il loro ruolo**: chiedono ingredienti strani da altri mondi (zolfo dell'inferno, cristalli delle
  isole, greggio), e così spingono a esplorare; ogni fallimento lascia qualcosa di utile (una
  bomba fumogena, una carica che scava); alla fine l'unica bomba che funziona, al momento giusto
  (un passaggio sigillato, il guscio di una sentinella, la battaglia finale). E Bruno aveva un po'
  ragione: Pepe ci lascia le sopracciglia.

## Motore e strumenti

- **Per Tobia** (fatto il 12 dicembre 2026): `core.mob_undying(id, on)`, una creatura che non
  perde mai l'ultimo punto, e `core.mob_blows(id)`, ogni colpo che ha preso da qualunque fonte. La
  copia morente è della mod: una creatura con il suo modello, qualche secondo di azione, poi
  `core.mob_hurt` la uccide e parte la sua animazione di morte.
- **L'entità** (proposta): sezioni di una forma 4D (un tesseratto, un 24-celle) che ruota nella
  quarta dimensione, ogni sezione un modello fatto prima da uno script di Blender e cambiato
  fotogramma per fotogramma; le sue fasi in stanze diverse, spostando i giocatori fra l'una e
  l'altra; la voce da ElevenLabs o dal generatore di suoni locale. Mancano nel motore: cambiare
  modello a ogni fotogramma senza costo, una barra del boss che segue il giocatore fra le stanze.
- **Scene animate** (proposta): nel motore, nello stile del gioco. Le telecamere che volano e
  rallentano ci sono (`core.focus_view`, le viste isometrica e laterale); mancano un percorso della
  telecamera fra più punti, l'HUD nascosto con le bande nere, e un file di scena (inquadrature,
  testo, suoni) che una mod riproduce. Un video pre-renderizzato vorrebbe un lettore video nel
  client: una dipendenza nuova, non ne vale la pena in questo stile.
- **La nave di Vela**: un corpo di molti blocchi che si muove, sulla fisica dei veicoli.
- **Gli spettri di Lisandra**: creature che attraversano i blocchi, probabilmente nuove per il motore.
- **I predoni della wasteland**: bot alla guida di veicoli in campo aperto (i bot del fronte, adattati).
- Modelli e voci per ogni personaggio.

## Ancora da decidere

- L'entità: la sua forma, le sue fasi, quali mondi attraversa lo scontro finale.
- La sentinella di Vela.
- Chi era la copia più alta, e quando torna l'"eri più alto" di Vela.
- Il cimitero e la wasteland nel dettaglio (le proposte qui sopra).
