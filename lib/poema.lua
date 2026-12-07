-- poema: arma versos al azar con las palabras de Hablon (modo POEM).
-- Moldes y listas tomados de J. L. Bixen (español). Como Hablon solo tiene
-- grabadas las formas en singular de adjetivos y verbos, el sujeto y lo que
-- lleva adjetivo van siempre en singular; los plurales aparecen como objeto
-- o después de una preposición ("bebe los sueños", "bajo cincuenta pájaros").
--
-- uso: local poema = include("lib/poema")
--      poema.verso() -> { "el", "río", "tiembla", "contigo" }

local M = {}

-- sustantivo, género, plural
M.SUST = {
  { "conciencia", "f" }, { "relato", "m" }, { "puentes", "m", true },
  { "pájaros", "m", true }, { "río", "m" }, { "mar", "m" },
  { "sueños", "m", true }, { "impronta", "f" }, { "olvido", "m" },
  { "descanso", "m" }, { "pie", "m" }, { "perla", "f" }, { "espuma", "f" },
  { "acacia", "f" }, { "sedante", "m" }, { "pulsera", "f" },
  { "entorno", "m" }, { "soga", "f" }, { "dientes", "m", true },
  { "boca", "f" }, { "ojos", "m", true }, { "manos", "f", true },
  { "cuerpo", "m" }, { "aire", "m" }, { "paz", "f" }, { "armonía", "f" },
  { "sinsentido", "m" }, { "trópico", "m" }, { "camello", "m" },
  { "brea", "f" }, { "silueta", "f" }, { "sombra", "f" }, { "pasado", "m" },
  { "porvenir", "m" }, { "vuelto", "m" }, { "dinero", "m" }, { "valor", "m" },
  { "serpiente", "f" }, { "hojas", "f", true }, { "skater", "m" },
  { "madrina", "f" }, { "iglesia", "f" }, { "compasión", "f" },
  { "subsuelo", "m" }, { "dormir", "m" },
  { "griego", "m" }, { "cratilo", "m" }, { "nilo", "m" }, { "rosa", "f" },
  { "dios", "m" }, { "omnipotencia", "f" }, { "sílabas", "f", true },
  { "generaciones", "f", true }, { "herrumbre", "f" }, { "pecado", "m" },
  { "artificio", "m" }, { "candor", "m" }, { "clave", "f" },
  { "nombre", "m" }, { "puerta", "f" }, { "eco", "m" }, { "simulacro", "m" },
  { "red", "f" }, { "cabalista", "m" }, { "hechicería", "f" },
  { "articulación", "f" }, { "aprendiz", "m" }, { "rabí", "m" },
  { "encierro", "m" }, { "zalemas", "f", true }, { "horror", "m" },
  { "hijo", "m" }, { "cordura", "f" }, { "símbolo", "m" }, { "cuita", "f" },
  { "golem", "m" }, { "praga", "f" },
  -- agregadas (2026-11-27)
  { "fervor", "m" }, { "arrabales", "m", true }, { "desdicha", "f" },
  { "tango", "m" }, { "compadrito", "m" }, { "truco", "m" },
  { "guitarra", "f" }, { "serenidad", "f" }, { "mármol", "m" },
  { "inmortalidad", "f" }, { "tierra", "f" }, { "asombro", "m" },
  { "destierro", "m" }, { "luna", "f" }, { "caterva", "f" }, { "hábito", "m" },
  { "lluvia", "f" }, { "padre", "m" }, { "piano", "m" }, { "doctrina", "f" },
  { "superstición", "f" }, { "sustancia", "f" }, { "capricho", "m" },
  { "quebranto", "m" }, { "peligro", "m" }, { "jardín", "m" },
  { "estrella", "f" }, { "follaje", "m" },
  -- nombre propio: va sin artículo
  { "Damián", "m", false, true },
}

M.ADJ = {
  { "lento", "lenta" }, { "cabal", "cabal" }, { "sonoro", "sonora" },
  { "sacro", "sacra" }, { "dudoso", "dudosa" }, { "tosco", "tosca" },
  { "sonriente", "sonriente" }, { "ahuecado", "ahuecada" },
  { "oriental", "oriental" }, { "vano", "vana" }, { "vago", "vaga" },
  { "roto", "rota" }, { "dormido", "dormida" },
  { "blanco", "blanca" }, { "negro", "negra" }, { "hondo", "honda" },
  { "mudo", "muda" }, { "ciego", "ciega" }, { "desnudo", "desnuda" },
  { "antiguo", "antigua" }, { "frío", "fría" }, { "tibio", "tibia" },
  { "azul", "azul" }, { "triste", "triste" }, { "inmóvil", "inmóvil" },
  { "lejano", "lejana" }, { "vacío", "vacía" },
  { "húmedo", "húmeda" }, { "secreto", "secreta" },
  { "solo", "sola" }, { "invisible", "invisible" },
  { "tierno", "tierna" }, { "feroz", "feroz" },
  -- agregadas (2026-11-27): solo está grabada una forma, la otra es nil
  -- y el adjetivo solo acompaña sustantivos de ese género
  { "mitigado", nil }, { "temeroso", nil }, { "olvidado", nil },
  { "heroico", nil }, { "conmovedor", nil }, { "colorado", nil },
  { "salvado", nil }, { "clavado", nil },
  { nil, "fenecida" }, { nil, "bosquejada" },
}

M.VI = {
  "duerme", "canta", "cae", "arde", "tiembla", "vuelve", "respira", "calla",
  "sube", "baja", "espera", "llora", "ríe", "crece", "sangra", "flota",
  "gira", "huye", "nace", "muere", "brilla", "tarda", "pasa", "late",
  "replica",
}

M.VT = {
  "bebe", "mira", "rompe", "guarda", "nombra", "olvida", "busca", "enciende",
  "abraza", "muerde", "besa", "inventa", "escribe", "cose",
  "devora", "esconde", "persigue", "recuerda", "abre", "cierra",
  "engendra", "devana", "escalará",
}

M.ADV = { "encima", "contigo", "antes", "después", "ayer", "mañana" }

M.PREP = { "bajo", "sobre", "entre", "contra", "hacia", "sin", "con", "desde", "tras", "en" }

-- N sustantivo con artículo · A adjetivo · I verbo solo · T verbo con objeto
-- D adverbio · P preposición · lo demás va tal cual (los moldes de Bixen)
M.MOLDES = {
  { "N", "A" },
  { "N", "I" },
  { "N", "I", "D" },
  { "N", "T", "N" },
  { "P", "N", "A" },
  { "N", "de", "N" },
  { "I", "N", "A" },
  { "N", "A", "como", "N" },
  { "y", "N", "I" },
  { "D", "I", "N" },
  { "N", "I", "P", "N" },
  { "N", "A", "I" },
}

local function uno(t) return t[math.random(#t)] end

-- un adjetivo que tenga grabada la forma de ese género
local function adj(genero)
  local k = genero == "m" and 1 or 2
  for _ = 1, 50 do
    local a = uno(M.ADJ)[k]
    if a then return a end
  end
  return M.ADJ[1][k]
end

-- un sustantivo: si es sujeto o lleva adjetivo, en singular
local function sust(singular)
  for _ = 1, 50 do
    local n = uno(M.SUST)
    if not (singular and n[3]) then return n end
  end
  return M.SUST[1]
end

function M.verso()
  local molde = uno(M.MOLDES)
  local out = {}
  local genero = "m"
  local hubo_verbo = false
  for i, s in ipairs(molde) do
    local sig = molde[i + 1]
    if s == "N" then
      -- sujeto (antes de un verbo, o el que sigue a un verbo sin sujeto)
      -- o con adjetivo: singular
      local singular = sig == "A" or sig == "I" or sig == "T"
        or (hubo_verbo and molde[i - 1] ~= "T" and molde[i - 1] ~= "P")
        or i == 1
      local n = sust(singular)
      genero = n[2]
      local m = genero == "m"
      local r = math.random(100)
      if n[4] then
        -- nombre propio: sin artículo
      elseif n[3] then
        if r <= 60 then out[#out + 1] = m and "los" or "las"
        elseif r <= 82 then out[#out + 1] = m and "unos" or "unas"
        else out[#out + 1] = "cincuenta" end
      elseif out[#out] == "de" and m and r <= 75 then
        out[#out] = "del"
      elseif r <= 75 then out[#out + 1] = m and "el" or "la"
      else out[#out + 1] = m and "un" or "una" end
      out[#out + 1] = n[1]
    elseif s == "A" then
      out[#out + 1] = adj(genero)
    elseif s == "I" or s == "T" then
      out[#out + 1] = uno(s == "I" and M.VI or M.VT)
      hubo_verbo = true
    elseif s == "D" then out[#out + 1] = uno(M.ADV)
    elseif s == "P" then out[#out + 1] = uno(M.PREP)
    else out[#out + 1] = s end
  end
  return out
end

return M
