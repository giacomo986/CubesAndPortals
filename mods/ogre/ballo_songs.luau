--!strict
-- Written by tools/make_ballo_songs.py: do not edit. Each song's keys, one a note of its tune: a letter a slot,
-- "." for none; `slot` its seconds, `beat` how many slots a beat has.
return {
    ballo_valzer = { slot = 24/72, beat = 2, keys = "..........d.a...s.d...d.d.d.s.d...d.s.a.w.w..wa.saw.ssdaw.a.wassdsa.w..." },
    ballo_tarantella = { slot = 24/144, beat = 3, keys = "..................d..a..d..a..w..a.ss..s..d..d.dd..a..w..a.ss..s..d..d.aw..w.wa..w.as..a.ss..a.dw..w.wa..w.as..s..d..a..w..a..s..s..d..w.aw....." },
    ballo_break = { slot = 24/96, beat = 2, keys = "............d.d.d.dd.s.da.sd.d..d.dd.s.ddd.sasd.w.w.a.saw.as.dd.w.w.a.sadsaa.w.www.ww.awwwa.w..." },
}
