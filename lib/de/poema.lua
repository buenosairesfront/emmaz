-- poema (alemán): arma versos al azar para el modo POEM de EMMA Z.
-- Listas y moldes tomados de J. L. Bixen (lib/idiomas/de.lua). Gramática
-- armada por reglas, sin revisión de un hablante nativo.
--
-- uso: local poema = dofile(".../lib/de/poema.lua")
--      poema.verso() -> { "der", "Mond", "schläft", "langsam" }

local M = {}

-- { Wort, Genus }
M.SUST = {
  { "Meer", "n" }, { "Fluss", "m" }, { "Wind", "m" }, { "Feuer", "n" },
  { "Himmel", "m" }, { "Spiegel", "m" }, { "Vogel", "m" }, { "Baum", "m" },
  { "Rauch", "m" }, { "Winter", "m" }, { "Körper", "m" }, { "Knochen", "m" },
  { "Garten", "m" }, { "Staub", "m" }, { "Zug", "m" }, { "Auge", "n" },
  { "Faden", "m" }, { "Echo", "n" }, { "Glas", "n" }, { "Mond", "m" },
  { "Nacht", "f" }, { "Schatten", "m" }, { "Stein", "m" }, { "Regen", "m" },
  { "Salz", "n" }, { "Haus", "n" }, { "Mund", "m" }, { "Hand", "f" },
  { "Stimme", "f" }, { "Blut", "n" }, { "Asche", "f" }, { "Blume", "f" },
  { "Wolke", "f" }, { "Fenster", "n" }, { "Stadt", "f" }, { "Wurzel", "f" },
  { "Schaum", "m" }, { "Nebel", "m" }, { "Insel", "f" }, { "Wort", "n" },
  { "Wunde", "f" }, { "Stern", "m" }, { "Erde", "f" }, { "Tür", "f" },
  { "Traum", "m" }, { "Perle", "f" }, { "Schlange", "f" }, { "Kirche", "f" },
  { "Brücke", "f" }, { "Angst", "f" }, { "Stille", "f" }, { "Sonne", "f" },
  { "Schlaf", "m" }, { "Luft", "f" }, { "Zeit", "f" },
}

-- nur prädikativ ("der Mond ist still"): ohne Endungen
M.ADJ = {
  "still", "langsam", "weiß", "schwarz", "tief", "stumm", "blind", "nackt",
  "alt", "kalt", "wild", "blau", "traurig", "bitter", "fern", "leer",
  "geheim", "ewig", "grün", "zart", "müde", "allein", "unsichtbar",
  "zerbrochen",
}

M.VI = {
  "schläft", "singt", "fällt", "brennt", "zittert", "atmet", "schweigt",
  "steigt", "wartet", "weint", "lacht", "wächst", "blutet", "schwebt",
  "flieht", "stirbt", "leuchtet", "vergeht",
}

M.VT = {
  "trinkt", "sieht", "bricht", "hütet", "nennt", "vergisst", "sucht",
  "umarmt", "beißt", "küsst", "erfindet", "löscht", "schreibt",
  "verschlingt", "versteckt", "öffnet", "ruft",
}

M.ADV = { "weit", "nie", "immer", "noch", "kaum", "draußen", "spät", "hier", "jetzt", "leise" }

-- alle mit Dativ
M.PREP = { "unter", "über", "in", "auf", "hinter", "neben", "mit", "vor" }

local ART = {
  nom = { m = { "der", "ein" }, f = { "die", "eine" }, n = { "das", "ein" } },
  akk = { m = { "den", "einen" }, f = { "die", "eine" }, n = { "das", "ein" } },
  dat = { m = { "dem", "einem" }, f = { "der", "einer" }, n = { "dem", "einem" } },
}
M.ARTIKEL = { "der", "die", "das", "den", "dem", "ein", "eine", "einen", "einem", "einer", "vom" }
M.NEXO = { "ist", "von", "und", "wie" }

-- N Nominativ · Na Akkusativ · Nd Dativ (los moldes de Bixen)
M.MOLDES = {
  { "N", "I" },
  { "N", "ist", "A" },
  { "N", "I", "D" },
  { "N", "T", "Na" },
  { "N", "I", "P", "Nd" },
  { "N", "von", "Nd" },
  { "D", "I", "N" },
  { "und", "N", "I" },
  { "N", "I", "wie", "N" },
  { "N", "ist", "A", "wie", "N" },
}

-- para el canto de AUTO POEM: palabras de enlace (menos pausa después)
-- y artículos (pegados a la palabra que sigue)
M.ENLACE, M.ARTICULO = {}, {}
for _, t in ipairs(M.ARTIKEL) do M.ENLACE[t] = true; M.ARTICULO[t] = true end
for _, t in ipairs(M.PREP) do M.ENLACE[t] = true end
for _, t in ipairs(M.NEXO) do M.ENLACE[t] = true end

local function uno(t) return t[math.random(#t)] end

-- todas las palabras que hay que grabar (en orden, sin repetir)
function M.todas()
  local out, visto = {}, {}
  local function add(w) if not visto[w] then visto[w] = true; out[#out + 1] = w end end
  for _, n in ipairs(M.SUST) do add(n[1]) end
  for _, l in ipairs{ M.ADJ, M.VI, M.VT, M.ADV, M.PREP, M.ARTIKEL, M.NEXO } do
    for _, w in ipairs(l) do add(w) end
  end
  return out
end

function M.verso()
  local molde = uno(M.MOLDES)
  local out, usados = {}, {}
  for _, s in ipairs(molde) do
    if s == "N" or s == "Na" or s == "Nd" then
      local n
      repeat n = uno(M.SUST) until not usados[n[1]]
      usados[n[1]] = true
      local caso = s == "Na" and "akk" or (s == "Nd" and "dat" or "nom")
      local art = ART[caso][n[2]][math.random(100) <= 75 and 1 or 2]
      if out[#out] == "von" and art == "dem" then
        out[#out] = "vom"
      else
        out[#out + 1] = art
      end
      out[#out + 1] = n[1]
    elseif s == "A" then out[#out + 1] = uno(M.ADJ)
    elseif s == "I" then out[#out + 1] = uno(M.VI)
    elseif s == "T" then out[#out + 1] = uno(M.VT)
    elseif s == "D" then out[#out + 1] = uno(M.ADV)
    elseif s == "P" then out[#out + 1] = uno(M.PREP)
    else out[#out + 1] = s end
  end
  return out
end

return M
