--!strict
-- Where Pepe has tried a bomb: every place there is so far, the easy ones
-- first, which is also the order he hints at them in. `page` is the diary's
-- line once it is found (its number goes before it), `hint` what is said, at
-- the end of any other meeting, to whoever has not found it yet. The first
-- meeting (the add-on `incontro`, in the sandbox) needs no hint: they come.
export type Place = { key: string, page: string, addon: boolean?, hint: { who: string, look: string, say: string }? }

local PLACES: { Place } = {
    { key = "sandbox", addon = true, page = "Sull'erba, il primo giorno. ...Quasi." },
    { key = "inferno", page = "Su un ponte dell'Inferno. È partita da sola: lì era già tutto acceso.",
        hint = { who = "pepe", look = "happy", say = "La prossima la provo dove brucia già tutto. Su un ponte di mattoni, così risparmio i fiammiferi!" } },
    { key = "laboratorio", page = "Nel laboratorio, contro un muro. Doveva incollarlo.",
        hint = { who = "bruno", look = "plain", say = "Ogni tanto il congegno si apre da solo. Succede quando qualcuno preme un pulsante che non deve." } },
    { key = "soglia", page = "In una cripta, sotto un cielo nero. Con la polvere nera ha funzionato.",
        hint = { who = "pepe", look = "happy", say = "Un giorno mi serve polvere nera, tanta. La migliore sta in una cripta, sotto un cielo tutto nero!" } },
    { key = "backrooms", page = "In una casa con la luce accesa. Era una torta, ed era buona.",
        hint = { who = "pepe", look = "plain", say = "La prossima la provo in una casa. Una con la luce accesa, in mezzo a mille spente." } },
    { key = "wasteland", page = "A un distributore, nel deserto. Colla nera, e ne è uscita troppa.",
        hint = { who = "pepe", look = "happy", say = "La prossima la provo dove si fa il pieno! C'è un distributore, lungo una strada nel deserto." } },
    { key = "front", page = "In un pozzo, tra due eserciti. Sono venuti fuori i fiori.",
        hint = { who = "bruno", look = "sad", say = "C'è una valle dove si sparano da sempre. Pepe vuole andare proprio in mezzo, al pozzo." } },
    { key = "arena", page = "Da un ripostiglio, tra i mostri. Tirava invece di spingere.",
        hint = { who = "pepe", look = "happy", say = "So di un ripostiglio tranquillo. È all'ingresso di un posto pieno di corna!" } },
    { key = "parkour", page = "Cadendo, e cadendo ancora. È scoppiata due volte.",
        hint = { who = "bruno", look = "plain", say = "Tra le piattaforme c'è un vuoto che non finisce mai. Pepe vuole misurarlo. Se passi, porta una corda." } },
    { key = "skies", page = "Giù da un'isola senza ponti. Il vento l'ha riportata su.",
        hint = { who = "pepe", look = "happy", say = "Voglio un'isola senza ponti! Una dove si arriva solo planando." } },
    { key = "arpg", page = "In una botte. Polvere bagnata, e nemmeno il botto.",
        hint = { who = "pepe", look = "happy", say = "Mi serve un laboratorio piccolo, di legno, coi cerchi di ferro. Sulla landa ne ho visto uno, vicino a certe tombe!" } },
    { key = "cimitero", page = "Sotto terra, al cimitero. Silenziosa: l'hanno sentita solo i morti.",
        hint = { who = "bruno", look = "plain", say = "Pepe vuole un posto silenzioso. Terra smossa, nessuna lanterna, e gente che dorme." } },
    { key = "pista", page = "Su un kart, al contrario. Doveva tornare a prima.",
        hint = { who = "pepe", look = "happy", say = "Se fai il giro della pista al contrario, torni a prima! Lo provo, e poi ti dico." } },
    { key = "chambers", page = "In una stanza senza porta. Mi è tornata alle spalle.",
        hint = { who = "bruno", look = "plain", say = "C'è una stanza senza porta, dietro una fessura in alto. Ci si entra solo con un portale." } },
    { key = "secca", page = "Nella nebbia, fuori bordo. Galleggia.",
        hint = { who = "bruno", look = "sad", say = "Dove c'è solo nebbia, le voci mentono tutte. Se senti la mia, vieni a poppa." } },
}
return PLACES
