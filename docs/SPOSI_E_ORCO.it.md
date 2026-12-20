# I mondi degli sposi e l'orco che balla

Proposta del 20 dicembre 2026, da approvare. Allarga la sezione "Tobia e Lisandra" di
[STORY.it.md](STORY.it.md) e aggiunge un boss al sandbox. Le immagini in `docs/img/sposi/` sono
concept fatti con Gemini e un mockup dell'HUD disegnato sopra: indicano un'atmosfera e delle
regole, non sono asset del gioco.

## L'idea che lega i due mondi: regole speculari

Le maledizioni degli sposi sono speculari, e così le regole dei loro mondi:

| | Mondo di Lisandra (cimitero) | Mondo di Tobia (wasteland) |
|---|---|---|
| Maledizione | non può smettere di portare la morte | non può morire |
| Regola per il giocatore | **colpisci sempre**: se ti fermi, la falce ha fame | **non colpire mai Tobia**: ogni colpo lo moltiplica |
| Genere | hack & slash a combo, stile Devil May Cry | combattimento su veicoli, inseguimenti, trappole |
| Si vince | con lo stile | con l'ingegno (arpione, corde, trappole) |
| Moneta | lumini (le candele delle tombe) | taniche di carburante e rottami |
| Il personaggio | non si combatte: si libera | non si colpisce: si cattura |

Ogni mondo custodisce la chiave dell'altro. Il **velo di Lisandra** è sepolto nella cripta
allagata del cimitero, e serve a calmare Tobia; la **fede nuziale di Lisandra** ce l'ha Tobia al
collo, e serve a liberare lei. L'ordine viene da sé: la cripta (velo), poi la fine della wasteland
(fede), poi la fine del cimitero. Gli sposi si ritrovano nella battaglia finale, dove la
maledizione si scioglie.

---

## 1. Il Cimitero di Lisandra (hack & slash)

![Il cimitero di Lisandra](img/sposi/sposi_1_cimitero_hud.png)

Una notte che non finisce, nebbia bassa viola, una cattedrale in rovina con il rosone acceso,
cripte e mausolei come dungeon. Si entra da un portale-cancello di ferro battuto.

### Controlli e combattimento

- **Sinistro**: combo leggera (fino a 4 colpi). **Destro**: colpo pesante. **Tieni Destro**:
  lancio in aria del nemico, poi si salta e la combo continua in volo.
- **Shift**: schivata con un attimo di invulnerabilità; una schivata all'ultimo istante rallenta
  il tempo per mezzo secondo ("schivata perfetta").
- **Tab**: aggancia il nemico più vicino; la telecamera si stringe in terza persona.
- Il salto annulla l'ultimo colpo di una combo: si può legare una combo all'altra.
- Le armi si cambiano al volo con la rotella, e cambiarle a metà combo dà più stile.

### Lo stile (il "Rintocco")

- Un indicatore in alto a destra con sette gradi: **D Dolente, C Crudele, B Barbaro, A Atroce,
  S Spietato, SS Sacrilego, SSS Santo Macabro**.
- Sale con colpi **diversi** fra loro; ripetere sempre lo stesso colpo vale sempre meno.
- Scende col tempo, e di due gradi se ti colpiscono.
- Moltiplica i **lumini** che lasciano i nemici, e decide il voto a fine missione (tempo, danni
  presi, stile, lumini).

### La regola del mondo: la fame della falce

La maledizione di Lisandra pesa su tutto il cimitero. Una barra viola si riempie quando **non stai
colpendo nessuno**; piena, i morti abbattuti con poco stile (sotto B) si **rialzano** come spettri.
I nemici finiti con stile alto restano giù. Così il mondo spinge a stare sempre all'attacco, che è
lo spirito di un hack & slash.

### La Veglia

Cinque tacche che si caricano combattendo. Piene, si attiva la **Veglia**: per 15 secondi il
giocatore diventa spettrale, più veloce, cura sé stesso con ogni colpo e attraversa gli spettri.

### Struttura

- **Missioni** di 10-15 minuti: un percorso fra le tombe con **arene sigillate** (catene spettrali
  chiudono i cancelli finché l'ondata non è finita), segreti, un mini boss.
- Missioni: il viale dei cipressi, l'ossario, la cripta allagata (dove si trova il velo), il
  campanile, la cattedrale.
- **Il Becchino**: il negozio del mondo. Si spendono lumini per nuove mosse (affondo, ruota di
  lame, colpo dall'alto), per la vita massima e per tacche di Veglia.
- **Armi** del mondo: spada (quella del gioco), guanti da pugile di pietra tombale, una catena
  con il turibolo. La falce di Lisandra è il premio finale.
- **Il finale del mondo**: Lisandra non si combatte. Nell'ultima missione la si raggiunge mentre i
  suoi non morti la difendono; serve la **fede** portata dalla wasteland e il suo **nome**, che si
  ricostruisce leggendo gli epitaffi lungo le missioni (un piccolo enigma). Lei si calma, la
  maledizione si incrina, e lascia la chiave e il ricordo.

### Nemici

Scheletri (base, lanciabili in aria), scheletri con scudo (si rompono col pesante), spettri che
attraversano i muri (si colpiscono solo durante la Veglia o con la luce del turibolo), gargoyle
che si staccano dalla cattedrale, la Sposa di pietra (mini boss: una statua che si muove solo
quando non la guardi).

---

## 2. La Wasteland di Tobia (proposta per lo sposo)

![La wasteland di Tobia](img/sposi/sposi_2_wasteland_hud.png)

Nella trama è già una wasteland post-apocalittica. Per il genere propongo tre strade; consiglio la
prima.

1. **Combattimento su veicoli (consigliata).** Inseguimenti, assalti alle carovane, fortini da
   prendere, come Mad Max. Usa quello che il gioco ha già: la fisica dei kart e dei veicoli, i bot
   del fronte, il carburante della mod `oil`. Fa da contrasto al cimitero: là si combatte a piedi e
   da vicino, qui a cento all'ora e da lontano.
2. **Combattimento di un'arena di macchine** (tipo Twisted Metal): arene chiuse, armi montate,
   power up. Più semplice da fare, ma più piccolo come mondo.
3. **Sopravvivenza ed esfiltrazione**: si entra, si raccoglie quello che si può, si scappa prima che
   finisca il carburante. Buona tensione, ma meno spettacolare.

### Le regole (strada 1)

- **Il veicolo**: un buggy che parte dal kart, con quattro posti per i pezzi: motore, corazza,
  arma, attrezzo. Arma e attrezzo sono il cuore del mondo.
- **Il carburante è la vita del mondo.** Ogni viaggio lo consuma; si trova assaltando carovane,
  nei fortini, nelle stazioni di servizio sepolte. A secco, si va a piedi e i predoni ti trovano.
- **Rottami**: la moneta del mondo. Servono per i pezzi del veicolo dal **Meccanico** (un vecchio
  che vive in un aereo cappottato).
- **I Moltiplicati**: i predoni sono una setta che venera Tobia, l'uomo che non muore. Si possono
  battere normalmente, ma **neutralizzarli** (trascinati, legati, intrappolati) vale il doppio dei
  rottami ed è l'unico modo per far parlare un capo.

### La regola del mondo: non colpire Tobia

- Tobia non muore (c'è già: `core.mob_undying`). Ogni colpo che prende lascia a terra una
  **copia morente** che striscia, afferra e colpisce per qualche secondo.
- In alto a sinistra la **Risata di Tobia**: una tacca per ogni copia viva. A cinque tacche la
  risata diventa così forte che le copie **smettono di morire** e una di loro diventa una
  sentinella da battere: è il modo di perdere, o di complicarsi molto la vita.
- Tobia si batte **senza colpirlo**: arpione e catena del buggy, una rete, la gru calamita dei
  fortini, buche coperte, gabbie, spingerlo in una crepa. Sono gli stessi attrezzi che servono coi
  predoni, quindi il giocatore impara lungo tutto il mondo quello che userà col boss.

### Struttura

- **Mappa aperta** con strade, canyon, una tempesta di sabbia che si sposta e chiude le strade.
- **Fortini** da prendere (ogni fortino: ruba le taniche, lega il capo, apri il cancello); un
  fortino preso diventa un rifugio con carburante e un portale per tornare.
- **Carovane** da assaltare e **corse** fra predoni (la pista dei kart nel deserto).
- **Il finale del mondo**: un lungo inseguimento dietro al camion-altare dove Tobia si fa portare
  in processione. Lo si aggancia con tre arpioni e lo si trascina fino alla chiesetta dove si
  doveva sposare; lì gli si mostra il **velo** di Lisandra preso nella cripta. Smette di ridere per
  la prima volta, e consegna la **fede** (che serve nel cimitero) e la chiave del mondo.

---

## 3. Boss del sandbox: l'Orco Tarantolone

![L'orco che balla](img/sposi/sposi_3_orco_hud.png)

Un orco enorme (una decina di blocchi) che non riesce a smettere di ballare. Ha ballato sopra un
villaggio fino a raderlo al suolo, e porta in testa la campana della chiesa come un cappello. Lo
si trova sulle rovine, al crepuscolo, mentre balla ancora.

Nella trama può essere una vittima della frattura: la musica della macchina rimasta incastrata in
lui. Battuto, smette di ballare, e chiede scusa.

### Dove si trova

- Un villaggio speciale del sandbox, **uno per mondo**, generato come gli altri da `mods/villages`
  ma già in rovina: case bruciate, il pozzo rotto, il campanile senza campana. Lo si trova
  esplorando, e lo si sente prima di vederlo (tamburi, i rintocchi della campana).
- Consigliato dalla fase 2 della progressione (ferro); la vita si alza con il numero di giocatori.

### Come si combatte: a tempo di musica

- L'orco attacca **sul ritmo** della sua musica. In basso una traccia di battute: i pallini
  arrivano al cerchio, e il quarto tempo di ogni battuta (il pallino giallo) è il colpo forte.
- **Schivare a tempo** ("contrattempo") carica il colpo successivo del giocatore: +50% di danni.
- **Onda d'urto**: quando batte il piede sul quarto tempo parte un anello che corre per terra; si
  salta.
- **La campana**: colpirla con una freccia o un colpo in salto lo stordisce per una battuta.
- **L'inchino**: a fine di ogni ballo si inchina al pubblico, e per qualche secondo è scoperto. È
  il momento dei colpi forti.
- **Tre fasi, tre balli**: Valzer (giri larghi e spazzate, lento), Tarantella (salti e onde
  d'urto, veloce), Break dance (gira sulla testa e rotola per la piazza, distrugge le rovine).

Battuto, l'orco si siede fra le macerie, si toglie la campana e la porge al giocatore.

---

## 4. Il sindaco del villaggio

![Il villaggio ricostruito](img/sposi/sposi_4_villaggio_hud.png)

Chi batte l'orco diventa **sindaco** del villaggio (lo chiamo per ora Borgo Campana) e ne dirige
la ricostruzione. Gran parte esiste già in `mods/villagers`: il sindaco e il costruttore con i loro
pannelli, la cassa del villaggio, i lotti, la fiducia, gli assedi, le feste, le carovane, il museo.
Quello che manca è soprattutto il **ruolo del giocatore come sindaco** e il **punto di partenza in
rovina**.

### Chi è il sindaco

- In singolo: chi lo batte. In multiplayer: tutti quelli che hanno combattuto entrano nel
  **consiglio**; il sindaco è chi ha dato il colpo finale, e può passare la fascia a un altro.
- Il sindaco decide cantieri e ordinanze; i consiglieri possono consegnare materiali e risolvere
  problemi.

### Ricostruire

- La bacheca in piazza mostra la mappa del villaggio con i **cantieri**: ogni edificio chiede
  materiali (legno, pietra, ferro, vetro...) e tempo. I materiali li porta il giocatore, o arrivano
  con le carovane una volta che il mercato è in piedi.
- A ogni casa finita torna una famiglia di abitanti; **più abitanti, più tasse** ogni alba nella
  cassa del villaggio.
- Quattro livelli: **Rovine → Borgo → Paese → Città**. Ogni livello sblocca edifici e uno spazio in
  più per le ordinanze.
- L'orco, se lo si perdona, diventa il **manovale** del villaggio (fa in un giorno i lavori
  pesanti) e l'animatore delle **feste**.

### Edifici, attività e potenziamenti

| Edificio | Cosa dà |
|---|---|
| Pozzo | acqua, la prima cosa da rifare; senza, niente fattorie |
| Fucina | riparazioni (l'artigiano c'è già) e potenziamenti di armi e armature |
| Fattoria e mulino | cibo per la fame, ingredienti per l'alchimia |
| Mercato | carovane con altri villaggi, prezzi migliori, merci di altri mondi |
| Torre di guardia | guardie del villaggio contro assedi e predoni |
| Taverna | feste con l'orco, che danno un bonus a tutto il villaggio per un giorno |
| Officina | pezzi per il kart e per il buggy della wasteland |
| Campanile | rimette la campana: chiama gli abitanti, avvisa degli assedi, apre il portale del villaggio |
| Museo | trofei e statuette (c'è già il curatore) |
| Laboratorio dei portali | potenziamenti della minimappa e un portale del villaggio verso i mondi già scoperti |

### Problemi da risolvere

La bacheca raccoglie i **problemi** del villaggio, che sono missioni brevi e cambiano nel tempo:
lupi al pascolo di notte, il pozzo torbido (c'è qualcosa sul fondo), due vicini che litigano per un
muro, un incendio, una siccità d'estate, un assedio annunciato, un mercante truffatore, l'orco che
vuole una festa. Risolverli alza la **fiducia**; lasciarli peggiorare la abbassa, e con fiducia
bassa la gente se ne va e le tasse calano.

### Ordinanze

Leggi del villaggio scelte dal sindaco, una per ogni livello raggiunto: mercato del sabato (più
carovane), lanterne in piazza (meno mostri di notte), festa del patrono (una volta a stagione,
grande bonus), coprifuoco (niente predoni, ma meno commercio), tassa leggera (più fiducia, meno
rubini).

---

## Cosa manca nel motore e nelle mod

- **Hack & slash**: telecamera stretta con aggancio, catene di attacchi con finestre di input,
  lancio in aria e attacchi in volo, il rallentamento del tempo per la schivata perfetta, un
  indicatore di stile lato client.
- **Spettri** che attraversano i blocchi (già annotato in STORY).
- **Wasteland**: attrezzi del veicolo (arpione con catena fisica, rete, calamita), bot alla guida
  in campo aperto (dai bot del fronte), una tempesta di sabbia che si muove.
- **Orco**: un boss sincronizzato con la musica: una battuta comune a server e client, gli attacchi
  messi sul tempo, la traccia delle battute nell'HUD. Un modello grande con le animazioni dei tre
  balli (Meshy + Blender, come gli altri personaggi).
- **Sindaco**: un villaggio che nasce in rovina, il giocatore come sindaco (oggi il sindaco è un
  abitante), cantieri a materiali, livelli del villaggio, la bacheca dei problemi, le ordinanze.

## Da decidere

- La strada per la wasteland (le tre sopra).
- Se il cimitero si gioca con la telecamera in terza persona del sandbox o con una sua.
- Il nome dell'orco e del villaggio.
- Un villaggio-orco per mondo o uno per giocatore.
- Se il voto di fine missione del cimitero va nella bacheca dei trofei e in classifica.
