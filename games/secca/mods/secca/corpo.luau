--!strict
-- Written by tools/make_lanterna.py: the models that each piece of the Lantern is; the big ones are more than one.
local made: { [string]: { string } } = {
    corpo = { "corpo", "corpo_a", "corpo_b", "corpo_c", "corpo_d" },
    mandibola = { "mandibola", "mandibola_a" },
    coda = { "coda" },
    pinna_l = { "pinna_l" },
    pinna_r = { "pinna_r" },
    braccio = { "braccio" },
    faro = { "faro" },
    lume = { "lume" },
    catena = { "catena" },
    nocciolo = { "nocciolo" },
}
return made
