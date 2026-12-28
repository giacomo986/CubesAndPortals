--!strict
-- When everything happens at the wedding, for both halves: seconds from when it begins.
local S = {}
S.WALK, S.THERE = 22, 34                    -- the bride down the aisle, from when to when
S.BOMB, S.BURST = 72, 74.6                  -- Pepe's, thrown and gone off
S.DANCE = 77                                -- till the lines of the end
S.TURN = 95                                 -- what becomes of them begins
S.LEAVE, S.GONE = 116, 126                  -- whoever goes, walks off from there and is gone by then
S.SOUNDS = { { 0.2, "campana" }, { S.WALK, "campana" }, { 65, "campana" }, { 67.5, "campana" }, { 70, "campana" }, { S.BURST, "botto" }, { S.BURST + 1.1, "botto" }, { S.BURST + 2, "botto" }, { S.BURST + 3.3, "botto" }, { 88, "campana" } } :: { { any } }
function S.ends(fate: string): number return if fate == "stay" then 128 else 134 end

type Line = { t: number, who: string, say: string }
local ALL: { Line } = {
    { t = 2, who = "dado", say = "Dado: «Ho contato gli invitati. Ci sono tutti. Tobia è venuto uno. Ho ricontrollato.»" },
    { t = 8, who = "tobia", say = "Tobia: «Uno solo, sì. Per le nozze mi sembrava più elegante.»" },
    { t = 13.5, who = "bruno", say = "Bruno: «Pepe. Che cos'hai in tasca?»" },
    { t = 17.5, who = "pepe", say = "Pepe: «Niente. Una cosa piccola. Per dopo.»" },
    { t = 24, who = "vela", say = "Vela: «È bianco. Era pronto da una vita, quell'abito.»" },
    { t = 36, who = "lisandra", say = "Lisandra: «La sarta mi ha chiesto se stavolta lo pago. Le ho detto: stavolta sì.»" },
    { t = 42.5, who = "morte", say = "La Morte: «Di solito mi chiamano alla fine. Agli inizi non so mai dove mettere le mani.»" },
    { t = 49.5, who = "morte", say = "La Morte: «Conoscete la domanda. Rispondete voi, che io la risposta la so sempre.»" },
    { t = 56, who = "lisandra", say = "Lisandra: «Sì. Lo voglio.»" },
    { t = 60, who = "tobia", say = "Tobia: «Sì. Una volta sola, ma detta bene.»" },
    { t = 65.5, who = "morte", say = "La Morte: «Nessuno ha obiezioni. Di solito le ho io.»" },
    { t = 71, who = "pepe", say = "Pepe: «Adesso, Bruno! ADESSO!»" },
    { t = 77.5, who = "pepe", say = "Pepe: «Ha funzionato. Bruno... HA FUNZIONATO!»" },
    { t = 83, who = "bruno", say = "Bruno: «Non ti sei fatto male, Pepe.»" },
    { t = 88.5, who = "vela", say = "Vela: «La giacca l'ho messa in prima fila. Gli sarebbe piaciuto. E poi da lassù vedeva meglio.»" },
}
local STAY: { Line } = {
    { t = 96, who = "morte", say = "La Morte: «La sabbia è tornata su. Vuol dire che ho sbagliato strada.»" },
    { t = 102.5, who = "tobia", say = "Tobia: «Lisandra. Senti qui. Batte. Uno per volta.»" },
    { t = 108.5, who = "lisandra", say = "Lisandra: «Anche il mio. Fa un rumore terribile. Non farlo smettere.»" },
    { t = 115, who = "morte", say = "La Morte: «Ci si rivede. Con comodo.»" },
    { t = 121, who = "dado", say = "Dado: «Invitati: uno in meno. Per una volta è una buona notizia.»" },
}
local GO: { Line } = {
    { t = 96, who = "morte", say = "La Morte: «È scesa tutta.»" },
    { t = 101, who = "lisandra", say = "Lisandra: «Lo so. Una festa intera è più di quanto ci avessero promesso.»" },
    { t = 107.5, who = "tobia", say = "Tobia: «Stavolta partiamo insieme. E sono perfino in orario.»" },
    { t = 113.5, who = "lisandra", say = "Lisandra: «Grazie della strada. Era lunga, da soli.»" },
    { t = 127.5, who = "", say = "Sotto l'arco restano una falce, un velo e una fede." },
}
-- What is being said, and since how long.
function S.says(t: number, fate: string): (Line?, number)
    local now: Line? = nil
    for _, list in { ALL, if fate == "stay" then STAY else GO } do
        for _, l in list do if t >= l.t then now = l end end
    end
    if now and t < now.t + 6 then return now, t - now.t end
    return nil, 0
end
-- While one waits for somebody to come, and after, by whoever is still there.
S.WAITING = {
    "Vela: «Siediti dove vuoi. Quella con la giacca no: è occupata.»",
    "Tobia: «Sono in anticipo. Non mi era mai successo, è una sensazione orribile.»",
    "Dado: «Quarantadue petali fuori posto. Li ho lasciati. Mi dicono che è così che si fa.»",
}
S.AFTER = {
    "Lisandra: «La falce pesava. Me ne sono accorta solo quando l'ho posata.»",
    "Tobia: «Stamattina mi sono tagliato con la carta. Uno solo. Che giornata.»",
    "Lisandra: «Il tempo passa. L'hai sentito? Passa!»",
    "Tobia: «Mi sono svegliato, e lei c'era. Domani riprovo, per sicurezza.»",
}
S.LEFT = "Una falce, un velo, una fede. L'erba qui cresce più dritta."
return S
