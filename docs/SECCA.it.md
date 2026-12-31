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
  Il 31 dicembre Giacomo l'ha provata: il faro lo puntava e non se ne liberava più. Ora il fascio insegue solo chi ci resta
  mezzo secondo, gira a 0,2 radianti al secondo (erano 0,42) e dopo un morso perde la nave per tre secondi; il rosso avvisa
  1,6 secondi prima (erano 1,35) ed è largo 7 (era 8,5). Un cerchio azzurro segna l'ombra più vicina.
  Lo stesso giorno sono state rigiocate anche la seconda e la terza parte, da un pilota automatico maldestro:

  | Parte | Che cosa non andava | Adesso |
  | --- | --- | --- |
  | L'abbordaggio | Chi cadeva al terzo punto di ripresa si ritrovava sul ponte della vecchia nave, da cui non si esce | Si riprende di fianco alla nave (`L.ASIDE` in `layout.luau`) |
  | L'abbordaggio | In cima, uno scrollone buttava giù e la salita era da rifare | Sulle assi intorno al faro si inciampa soltanto |
  | L'abbordaggio | Non si capiva dove andare né quando fermarsi | Cerchio azzurro sul prossimo riparo; «Arriva la luce!» e «Al riparo» |
  | Il buio | Una carica mordeva due volte, col corpo dopo la testa | Un morso solo, da 4 (era 5), poi la Lanterna si scansa per 1,2 secondi |
  | Il buio | Non si capiva quando urlare e quando sparare | «Clic destro: Vela urla!», «Il cuore! Clic sinistro: fuoco!», «Scansati!», «Ti sente» |

  Prove: chi aspetta all'ombra sale in 53 secondi senza un colpo; chi corre dritto in 28, con tre. Nel buio chi urla e
  spara vince in 62 secondi senza un colpo; chi non fa niente di quello che c'è scritto ne prende quattro in un minuto.

### Seconda revisione (31 dicembre 2026)

Chiesta da Giacomo dopo averla giocata: l'abbordaggio non si capiva, il faro puntava sempre chi gioca, nave e mostro erano poco
definiti; in più uno scatto per schivare e un mostro che fa danno anche mentre affonda.

* **Il faro cerca a orecchio.** Gira da solo fra i relitti, a 0,36 radianti al secondo. Si volta solo se sente, tanto più in
  fretta quanto più forte è il rumore: vele oltre 10,8 m/s, una bordata, uno scatto. Finché il rumore dura, il punto che
  ascolta si sposta con la nave; quando tace resta dov'era. Fruga lì intorno per circa sei secondi, poi torna a cercare a
  caso. Insegue solo se vede la nave. Con la luce addosso i cannoni non prendono le catene.
  Un morso butta a terra il cannoniere: per cinque secondi non si spara. Al terzo rumore dallo stesso posto in nove secondi
  morde lì. Barra «Rumore» con la tacca, e una scritta: «Non sa dove sei», «Ha sentito qualcosa», «Ti vede!».
* **L'abbordaggio lo fa chi gioca.** Spezzate le catene il faro pende e il mostro è stordito: si accosta alla coda, piano, nel cerchio
  azzurro sotto la colonna di luce, e col clic sinistro si lanciano i rampini. La nave si affianca, poi la telecamera vola sul dorso
  fino al faro (un clic la salta). La Morsalto resta ormeggiata alla coda. In alto c'è sempre l'obiettivo, con i metri.
* **Lo scatto.** Spazio: di traverso con A o D, indietro con S, altrimenti avanti. Si ricarica in 3,5 / 3 / 2,5 secondi secondo i
  motori. Fa rumore.
* **Affonda, ma colpisce ancora.** Colpita al cuore, la Lanterna finisce la corsa e poi batte la coda nel cerchio rosso, 1,8
  secondi dopo: 4 danni e una spinta. Al quinto cuore batte due volte.
* **Torna da un'altra parte.** Sparisce nella nebbia e ricompare a 92-166 gradi da dov'era, con una, due, tre ombre false. Una
  passa sempre davanti alla prua. L'urlo di Vela le scioglie.
* **Modelli.** Il mostro è rifatto con pezzi di navi (fasciami verniciati, oblò accesi, ancore, reti, denti sulle gengive); nave
  e mostro hanno assi, chiodi e venature. Le trame a pixel ora restano nitide da vicino: basta chiedere nel glTF
  `magFilter` 9728 e `minFilter` 9987.

Prove, col pilota automatico:

| Parte | Chi gioca bene | Chi gioca male |
| --- | --- | --- |
| Le catene | Si nasconde, due colpi e via: 174 s, 12 danni, mai affondato | Spara sempre, senza nascondersi: 47-60 s, 12-27 danni, affondato in due prove su tre |
| L'abbordaggio | 26 s, 0 danni | 22 s, 9 danni |
| Il dorso | 64 s, 3 danni | Non provato |
| Il buio | 69 s, 0 danni | Senza mai scattare: 88 s, 28 danni, affondato una volta |

Si hanno venti punti di vita, che tornano piano. Sparare sempre (due prove a vele piene, una a mezza vela) resta
la via più veloce per le catene, ma si rischia di affondare.

`/secca abbordo` comincia con le catene già spezzate.

## Il viaggio

I portali non raggiungono la Secca, la Morsalto sì. Deciso da Giacomo il 31 dicembre 2026: ci si va solo a bordo, e la
strada la apre l'urlo di Vela. Nel sandbox (add-on `morsalto` e `vela`) si parla con Nina, la vedetta, a prua: parte chi
è sul ponte. Se Vela non è a bordo esce dalla cabina; senza il suo add-on Nina non parte.

| Momento | Che cosa si vede | Dove sta |
| --- | --- | --- |
| La partenza | La nave si alza e si gira dove il cielo è libero; Vela si mette davanti al timone, parla guardando la camera, si acciglia e urla. Chi le copre il viso, giocatori ed equipaggio, viene spostato | `morsalto/viaggio.luau`, `vista.luau` |
| Il primo varco | Si apre 44 blocchi davanti a prua; la nave ci entra ed è tagliata dove passa. Lo vede anche chi resta a terra | `vista.luau`, `core.render.slice` |
| Fra i due mondi | Buio, scintille e strappi di luce che corrono, pezzi dei mondi alla deriva. Dura finché la Secca non è arrivata sul computer di chi gioca (3-12 secondi) | `passaggio.luau`, uguale nell'add-on e in `games/secca` |
| L'arrivo | Un secondo varco, la nave esce nella nebbia, il titolo, poi si è sul ponte. Un clic lo salta | `games/secca/mods/secca/arrivo.luau` |

Il mondo cambia (`core.room_send`) mentre si è nel buio, che è uguale da tutte e due le parti: per questo non si vede il
salto. Prima di partire il corpo torna, invisibile, ai piedi della corda, così al ritorno non ci si ritrova in aria. Se
la Secca non si apre si torna lì e Nina lo dice. Al ritorno ci pensa Vela, con la risposta "Riportami a casa.", prima
della battaglia e dopo il finale; riporta solo chi glielo chiede, nel punto d'arrivo del sandbox. Per ora parte
chiunque abbia la nave, senza aver fatto prima altro. Battute di Nina e di Vela sono proposte di Claude, da giudicare.
Si prova con `tools/secca.sh --viaggio`.

### La corda e l'attracco

Chiesti da Giacomo il 31 dicembre 2026. `/morsalto` (o la statuina: clic destro, anche verso il cielo) fa arrivare la nave in
10-12 secondi accanto a chi la chiama; il codice è in `morsalto/corda.luau`.

* **Da dove arriva.** Dal 31 dicembre esce da un varco nel cielo, davanti a chi la chiama e a una sessantina di blocchi: si squarcia, lei ne
  esce già in corsa, si richiude. Quello che è ancora di là non si vede (`comes_out` in `morsalto/init.luau`). Vale anche dove non può
  lanciare la corda.
* **Dove scende la corda.** All'aperto o fra le foglie, mai attraverso un tetto o un tronco; al massimo un blocco più in alto
  di chi chiama, con posto tutto intorno. Prima davanti e a 3,6 blocchi, poi sempre più in là, fino a 15. Bartolo dice da
  che parte è. Dove il cielo non c'è proprio (Backrooms) la nave non parte e un avviso lo dice: prima restava incastrata nel soffitto.
* **Salire e scendere.** Clic destro. Dal ponte solo guardando verso la corda, altrimenti un clic su Nina calerebbe a terra.
* **Attraccare.** Al timone, F: si ferma, scende sul terreno e lancia la corda. Da attraccata il timone non la muove. Ancora F:
  ritira la corda e sale di 7 blocchi. Lo stesso con `/morsalto attracca` e `disattracca`. Il tasto F è una scelta di
  Claude: R riporta al punto di partenza del mondo.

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
* Trame, assi, chiodi e file glTF di nave e mostro li fa `tools/cubes.py`, usato da tutti e due i generatori. Servono numpy e PIL.
  La nave è una sola, uguale nella Secca e nell'add-on: timone sul cassero, a poppa, e due scale. Dopo averla rigenerata si copiano i
  `morsalto_*` nell'add-on e si lancia `tools/share_models.py`.
* Quello che ferma e regge chi cammina sulla nave dell'add-on (scale, murate, cabina, alberi) sono scatole montate sullo scafo: la
  tabella `SOLID` in `morsalto/init.luau`. Se si sposta qualcosa nel modello, si sposta anche lì; nella Secca invece in `layout.luau`.
* Dove si cammina sul dorso lo decidono `schiena.luau`, generato, e le regole in cima a `layout.luau`: il piede di un albero non
  è una salita, ci si gira attorno.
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
