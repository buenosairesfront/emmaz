-- poema (japonés): arma versos al azar para el modo POEM de EMMA Z.
-- Listas y moldes tomados de J. L. Bixen (lib/idiomas/ja.lua). Gramática
-- armada por reglas, sin revisión de un hablante nativo. Las partículas
-- (は, が, を...) son palabras aparte (Piper ya dice は como "wa").
--
-- uso: local poema = dofile(".../lib/ja/poema.lua")
--      poema.verso() -> { "古い", "月", "は", "眠る" }

local M = {}

M.SUST = {
  "月", "川", "海", "風", "火", "空", "鏡", "鳥", "木",
  "心", "煙", "冬", "体", "名前", "骨", "庭", "目", "糸",
  "夜", "影", "石", "雨", "塩", "家", "口", "手", "声",
  "血", "灰", "花", "雲", "窓", "町", "記憶", "根", "霧",
  "鍵", "島", "言葉", "傷", "星", "扉", "夢", "真珠",
  "蛇", "葉", "眠り", "橋", "沈黙", "太陽", "時",
}

M.ADJ = {
  "遅い", "白い", "黒い", "深い", "古い", "冷たい", "青い",
  "悲しい", "苦い", "遠い", "甘い", "若い", "暗い", "長い",
  "短い", "寂しい",
}

M.VI = {
  "眠る", "歌う", "落ちる", "燃える", "震える", "帰る",
  "黙る", "昇る", "待つ", "泣く", "笑う", "育つ", "浮かぶ",
  "回る", "逃げる", "死ぬ", "光る", "消える",
}

M.VT = {
  "飲む", "見る", "壊す", "守る", "呼ぶ", "忘れる", "探す",
  "抱く", "噛む", "書く", "隠す", "開ける", "思い出す",
  "食べる",
}

M.ADV = { "遠く", "ゆっくり", "いつも", "まだ", "静かに", "今", "ここで" }

M.PART = { "は", "が", "を", "の", "に", "で", "と" }

M.MOLDES = {
  { "N", "は", "I" },
  { "A", "N" },
  { "N", "が", "I" },
  { "N", "は", "N", "を", "T" },
  { "N", "の", "N" },
  { "A", "N", "は", "I" },
  { "N", "は", "D", "I" },
  { "N", "は", "A" },
  { "N", "と", "N" },
  { "N", "は", "N", "に", "I" },
}

-- para el canto de AUTO POEM: la partícula va pegada a la palabra de antes,
-- así que la pausa larga va después de la partícula y no antes
M.ENLACE, M.ARTICULO = {}, {}
for _, n in ipairs(M.SUST) do M.ENLACE[n] = true end
for _, n in ipairs(M.ADJ) do M.ENLACE[n] = true end

local function uno(t) return t[math.random(#t)] end

function M.todas()
  local out, visto = {}, {}
  for _, l in ipairs{ M.SUST, M.ADJ, M.VI, M.VT, M.ADV, M.PART } do
    for _, w in ipairs(l) do
      if not visto[w] then visto[w] = true; out[#out + 1] = w end
    end
  end
  return out
end

function M.verso()
  local molde = uno(M.MOLDES)
  local out, usados = {}, {}
  for _, s in ipairs(molde) do
    if s == "N" then
      local n
      repeat n = uno(M.SUST) until not usados[n]
      usados[n] = true
      out[#out + 1] = n
    elseif s == "A" then out[#out + 1] = uno(M.ADJ)
    elseif s == "I" then out[#out + 1] = uno(M.VI)
    elseif s == "T" then out[#out + 1] = uno(M.VT)
    elseif s == "D" then out[#out + 1] = uno(M.ADV)
    else out[#out + 1] = s end
  end
  return out
end

return M
