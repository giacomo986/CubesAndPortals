# La soglia e il corpo di Tetrakar

Prima tappa dello scontro finale: il corpo a quattro dimensioni in un mondo vuoto, da guardare, con gli FPS
misurati. Mondo: `games/soglia` (`tools/soglia.sh`, comando `/entita`). Il progetto intero (cinque fasi, ultima
forma, personaggi) è confermato da Giacomo il 27 dicembre 2026, che lo stesso giorno ha detto di cominciare.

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

Le dà `/entita misura`. **Android non è misurato**, né un PC lento.

## Proposte di Claude, da giudicare

* Le sagome delle dita, i colori, i solchi viola accesi, il pozzo e i pezzi di mondi attorno.
* La grandezza: 39 blocchi per lato.

## Manca, per lasciarlo alle prossime tappe

* Non è solido, non colpisce e non si ferisce. La formula è già la stessa per server e schermo, quindi un colpo
  potrà andare a segno dove si vede il cubo.
* La quinta forma, la copia più alta dell'ingegnere: sarà un modello che indossa questi tagli, non un taglio.
* Nessun altro mondo porta qui.
