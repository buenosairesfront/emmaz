-- EMMA Z
-- U-MA: la cara de una mujer que dice y canta tus palabras.
--
-- Igual que Hablon (misma voz, mismo engine, mismas grabaciones), con:
--   * una cara que mueve la boca según las letras de la palabra que suena
--   * los faders aparecen con un fundido al mover E2/E3 y se van solos
--   * AUTO POEM (en el menú): recita poesía inventada sin parar
--
-- Las palabras están en lib/palabras.lua. La voz (Piper "daniela", de
-- Argentina) se genera en la Mac con tools/generar.sh: la norns solo toca
-- las grabaciones y las transforma.
--
-- SING: cada nota MIDI canta la palabra afinada en esa nota. La vocal final
--   se sostiene mientras la tecla está apretada; al soltar, la última
--   consonante. Acordes: las notas que llegan juntas cantan la misma palabra.
-- POEM: lee versos (gramática de J. L. Bixen) de corrido, como alguien que
--   lee en voz alta: K2 tocado lee uno, PLAY lee uno tras otro. Por MIDI, cada
--   nota canta la palabra siguiente del verso.
-- SPEAK: la palabra tal cual la dice la voz (la nota la acelera o la frena).
--
-- Controles (los de la familia Chordex):
--   E1: palabra                  K3 + E1: preset
--   E2: elige fader              K3 + E2: tempo
--   E3: ajusta fader             K3 + E3: palabra (RANDOM/FIXED/POEM)
--   K2 tocado: dice (o canta, en SING) una palabra.
--   K2 mantenido: PLAY / STOP: dice o canta sin parar, a tempo (con POEM,
--       poesía infinita). La melodía sale de cada palabra dentro de la escala.
--       Sync automático: si llega MIDI clock, sigue al MIDI (start y stop
--       arrancan y frenan); si deja de llegar, vuelve al tempo de la norns.
--   AUTO POEM (menú, "auto poem on/off"): inventa versos y los dice uno tras
--       otro, a su ritmo. Un toque de K2 lo frena. El hall quedó en el menú.
--   K3 tocado: palabra RANDOM -> FIXED -> POEM
--   K3 mantenido (sin girar nada): SING / SPEAK
--   K1 mantenido: retener on/off
--   faders: garganta, velocidad de pronunciación, coro, robot, roto, brillo, eco, reverb

engine.name = "Hablon"

local musicutil = require "musicutil"
local ext = include("lib/chordex_ext")
local IDX = include("lib/indice")
local W = IDX.palabras
local NIV = IDX.niveles
local SR = IDX.sr
local poema = include("lib/poema")
local FRASES = include("lib/frases")   -- versos dichos de corrido (tools/frases.py)
local BUF_FRASES = 10
local POR_TXT = {}
for i, e in ipairs(W) do POR_TXT[e.txt] = i end
-- idiomas: cada uno trae sus palabras, versos y audio (tools/generar.py <idioma>)
local IDIOMAS = {"es", "de", "ja"}
local IDIOMA_NAMES = {"spanish", "german", "japanese"}
local idioma = "es"
local GLIFOS = nil          -- japonés: cada palabra es una imagen (de J. L. Bixen)
local bocas_cache = {}
local glifo_cache = {}
local cargar_idioma
-- al arrancar, después de la presentación: elegir el idioma
local eligiendo, sel_idioma, sel_press = true, 1, {}
local SEL_NAMES = {"ESPAÑOL", "DEUTSCH", "日本語"}

local note_names = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}
local VOICE_MODES = {"SING", "SPEAK"}
local WORD_MODES = {"RANDOM", "FIXED", "POEM"}
local PASO_DIV = {0.25, 0.5, 0.75, 1, 1.5, 2, 4}
local PASO_NAMES = {"1/16", "1/8", "1/8.", "1/4", "1/4.", "1/2", "1"}
local SCALE_NAMES = {}
for i = 1, #musicutil.SCALES do SCALE_NAMES[i] = musicutil.SCALES[i].name end
local ECO_DIV = {0.25, 0.5, 0.75, 1, 1.5, 2}
local ECO_NAMES = {"1/16", "1/8", "1/8.", "1/4", "1/4.", "1/2"}

-- ============================================================
-- presets: g garganta (-1..1), v vibrato, gl glide, ai aire, co coro,
-- ro robot, cr roto, b brillo, e eco, a ataque, h hall, m modo (1 canto)
-- ============================================================
local PRESETS = {
  {n = "NATURAL", g = 0,     v = 0.25, gl = 0,    ai = 0,    co = 0,    ro = 0,    cr = 0,    b = 0.9,  e = 0,    a = 0.02, h = 0.12},
  {n = "SINGER",  g = 0,     v = 0.5,  gl = 0.12, ai = 0.15, co = 0.1,  ro = 0,    cr = 0,    b = 0.85, e = 0.18, a = 0.08, h = 0.35},
  {n = "CHILD",   g = 0.75,  v = 0.3,  gl = 0.05, ai = 0.1,  co = 0,    ro = 0,    cr = 0,    b = 0.9,  e = 0,    a = 0.02, h = 0.15},
  {n = "GIANT",   g = -0.8,  v = 0.15, gl = 0.1,  ai = 0.05, co = 0.15, ro = 0,    cr = 0,    b = 0.6,  e = 0.1,  a = 0.05, h = 0.4},
  {n = "ROBOT",   g = -0.15, v = 0,    gl = 0,    ai = 0,    co = 0,    ro = 0.75, cr = 0.25, b = 0.8,  e = 0.12, a = 0.01, h = 0.1},
  {n = "CHOIR",   g = 0.1,   v = 0.45, gl = 0.08, ai = 0.25, co = 0.85, ro = 0,    cr = 0,    b = 0.75, e = 0.1,  a = 0.25, h = 0.6},
  {n = "RADIO",   g = 0.15,  v = 0.2,  gl = 0,    ai = 0,    co = 0,    ro = 0.1,  cr = 0.55, b = 0.5,  e = 0.05, a = 0.01, h = 0.05},
  {n = "GHOST",   g = 0.35,  v = 0.6,  gl = 0.3,  ai = 0.7,  co = 0.5,  ro = 0,    cr = 0,    b = 0.55, e = 0.45, a = 0.4,  h = 0.8},
}

-- faders (E2 elige, E3 ajusta)
local P = {
  {id = "garganta", name = "THROAT",  min = -1, max = 1, step = 0.02},
  {id = "speed",    name = "SPEED",   min = 0.4, max = 2.5, step = 0.02},
  {id = "coro",     name = "CHORUS",  min = 0,  max = 1, step = 0.02},
  {id = "robot",    name = "ROBOT",   min = 0,  max = 1, step = 0.02},
  {id = "roto",     name = "CRUSH",   min = 0,  max = 1, step = 0.02},
  {id = "brillo",   name = "BRIGHT",  min = 0,  max = 1, step = 0.02},
  {id = "eco",      name = "ECHO",    min = 0,  max = 1, step = 0.02},
  {id = "space",    name = "REVERB",  min = 0,  max = 1, step = 0.02},
}
local focus_index = 1

local loading = false
local hold_on = false
local midi_in
local next_id = 0
local held = {}          -- nota -> voz
local retenidas = {}     -- voces retenidas con K1
local voces = {}         -- id -> voz (para dibujar)
local last_target = nil
local last_on_t = 0
local last_word = nil
local cur = 1            -- palabra elegida con E1
local shown = 1          -- la que se muestra
-- modo POEM: el verso que se está cantando
local verso, vpos = {}, 1     -- índices de palabras, la siguiente a cantar
local verso_flash = 0

local function nuevo_verso()
  verso = {}
  for _, t in ipairs(poema.verso()) do
    if POR_TXT[t] then verso[#verso + 1] = POR_TXT[t] end
  end
  vpos = 1
  verso_flash = 12
end

-- animación
local PULSE = 24
local pulse = {}
local fader_flash, preset_flash, mode_flash, hold_flash, wmode_flash = 0, 0, 0, 0, 0
local k3_held, k3_turned, k3_press, k3_long = false, false, nil, false
local K3_LONG = 0.5
local k2_press, k2_long = nil, false
local K2_LONG = 0.6
local flash = 0
local last_t = nil

local function pv(id) return params:get(id) end
-- panel de faders: aparece con fundido al tocar E2/E3 y se va solo
local panel_kind, panel_in, panel_last = "fader", nil, nil
local PANEL_IN, PANEL_HOLD, PANEL_OUT = 0.2, 1.3, 0.8
local function panel_alpha(now)
  if not panel_last then return 0 end
  local a = math.min(1, (now - panel_in) / PANEL_IN)
  local t = now - panel_last - PANEL_HOLD
  if t > 0 then a = math.min(a, 1 - t / PANEL_OUT) end
  return math.max(0, a)
end
local function panel_show(kind)
  local now = util.time()
  if panel_alpha(now) <= 0 then
    panel_in = now
  elseif panel_kind ~= kind or (now - panel_last) > PANEL_HOLD then
    -- ya se estaba yendo: vuelve a subir desde donde estaba
    panel_in = now - PANEL_IN * panel_alpha(now)
  end
  panel_last = now
  panel_kind = kind
end
local function bump(name) pulse[name] = PULSE end
local function pl(name) return (pulse[name] or 0) / PULSE end
local function canto() return pv("vmode") == 1 end

-- ============================================================
-- sonido
-- ============================================================

local function beat_seconds() return clock.get_beat_sec() end

local function elegir_palabra()
  local now = util.time()
  -- notas que llegan juntas (acorde) cantan la misma palabra
  if last_word and now - last_on_t < 0.04 and next(held) ~= nil then return last_word end
  local m = pv("wmode")
  local w
  if m == 2 then
    w = cur
  elseif m == 3 then
    if vpos > #verso then nuevo_verso() end
    w = verso[vpos]
    vpos = vpos + 1
  else
    w = math.random(1, #W)
  end
  return w
end

-- la nota y la garganta eligen cuál de las 9 afinaciones leer y a qué
-- velocidad: leer más rápido sube la altura y la garganta (más chica)
local function lectura(target)
  local want = target - pv("garganta") * 6
  local best = 1
  for i, l in ipairs(NIV) do
    if math.abs(l - want) < math.abs(NIV[best] - want) then best = i end
  end
  return best, 2 ^ ((target - NIV[best]) / 12)
end

local function target_of(n) return n + 12 * pv("oct") + pv("tono") end

local function suena(n, vel, forzada)
  local w = forzada or elegir_palabra()
  last_word, last_on_t = w, util.time()
  shown = w
  next_id = next_id % 100000 + 1
  local id = next_id
  local e = W[w]
  local target = target_of(n)
  local from = (pv("glide") > 0.001 and last_target) or target
  local amp = util.linlin(0, 1, 1, vel / 127, pv("velsens"))
  local pan = 0
  if next(held) ~= nil then pan = (math.random() - 0.5) * 0.5 end
  local spd = pv("speed")
  local gran = math.abs(spd - 1) > 0.01
  local v = {id = id, w = w, t0 = util.time(), rel = nil, spd = gran and spd or nil}
  engine.vib(canto() and pv("vib") or 0)
  if canto() then
    local lv, r = lectura(target)
    local r0 = 2 ^ ((from - NIV[lv]) / 12)
    v.lv, v.r = lv, r
    if e.le[lv] - e.ls > 2 then
      engine.canto(id, lv, e.st, e.ls, e.le[lv], e.ts, e.en, r, r0, amp, pan)
      v.kind = "canto"
    else
      engine.lee(id, lv, e.st, e.en, r, r0, amp, pan)
      v.kind = "lee"; v.a, v.b = e.st, e.en
    end
  else
    -- habla: C4 = la voz tal cual; la garganta la acelera o la frena
    local r = 2 ^ ((target - 60) / 12 + pv("garganta") * 0.5)
    local r0 = 2 ^ ((from - 60) / 12 + pv("garganta") * 0.5)
    engine.lee(id, 0, e.hs, e.he, r, r0, amp, pan)
    v.kind = "habla"; v.r = r; v.a, v.b = e.hs, e.he
  end
  last_target = target
  voces[id] = v
  flash = 1
  ext.chord(target, vel)
  return v
end

local function suelta(v)
  if not v then return end
  engine.suelta(v.id)
  if not v.rel then v.rel = util.time() end
end

local function on_note_on(n, vel)
  if held[n] then suelta(held[n]) end
  if pv("poly") == 2 then
    for k, v in pairs(held) do suelta(v); held[k] = nil end
    for _, v in ipairs(retenidas) do suelta(v) end
    retenidas = {}
  end
  held[n] = suena(n, vel)
end

local function on_note_off(n)
  local v = held[n]
  held[n] = nil
  if not v then return end
  if hold_on then
    table.insert(retenidas, v)
  else
    suelta(v)
  end
  if next(held) == nil and not hold_on then ext.release() end
end

local function set_hold(on)
  hold_on = on
  hold_flash = PULSE
  if not on then
    for _, v in ipairs(retenidas) do suelta(v) end
    retenidas = {}
    ext.release()
  end
end

-- ============================================================
-- PLAY: la voz sola, a tempo
-- ============================================================
local playing = false
local play_clock = nil
local auto_v = nil
local resto = 0
local paso_flash = 0
local fuente_previa = nil

-- la nota de cada palabra: siempre la misma, dentro de la escala
local function nota_de(w)
  local t = W[w].txt
  local h = 0
  for i = 1, #t do h = (h * 31 + t:byte(i)) % 9973 end
  local sc = musicutil.generate_scale(pv("root"), SCALE_NAMES[pv("scale")], 2)
  local rango = util.clamp(pv("range"), 1, #sc)
  return sc[h % rango + 1]
end

-- canto sostenido: la palabra se queda y su vocal pasa por varias notas de la
-- escala (cerca de la primera, para que la voz no se deforme) y vuelve
local function notas_melisma(n1, k)
  local sc = musicutil.generate_scale(pv("root") - 12, SCALE_NAMES[pv("scale")], 4)
  local i0 = 1
  for i, x in ipairs(sc) do if math.abs(x - n1) < math.abs(sc[i0] - n1) then i0 = i end end
  local ns, i = {n1}, i0
  for j = 2, k do
    local ni, intentos = i, 0
    repeat
      local paso = ({-2, -1, -1, 1, 1, 2})[math.random(6)]
      if j == k then paso = (i > i0) and -1 or ((i < i0) and 1 or ({-1, 1})[math.random(2)]) end
      ni = util.clamp(i + paso, 1, #sc)
      intentos = intentos + 1
    until (ni ~= i and math.abs(sc[ni] - n1) <= 4) or intentos > 10
    i = ni
    ns[j] = sc[i]
  end
  return ns
end

local function dur_nota_cantada()
  return PASO_DIV[pv("snota")] * clock.get_beat_sec()
end

-- canta la palabra w sostenida en k notas (se llama dentro de un clock)
local function canta_sostenida(w, k, vel)
  local n1 = nota_de(w)
  local v = suena(n1, vel or 100, w)
  local d = dur_nota_cantada()
  if v.kind == "canto" and k > 1 then
    local ns = notas_melisma(n1, k)
    for j = 2, k do
      clock.sleep(d)
      local t = target_of(ns[j])
      engine.afina(v.id, 2 ^ ((t - NIV[v.lv]) / 12))
      last_target = t
      paso_flash = 1
    end
  else
    clock.sleep(d * (k - 1))
  end
  clock.sleep(d * pv("gate"))
  suelta(v)
  return v
end

local function paso(div)
  div = div or PASO_DIV[pv("pdiv")]
  local fin_verso = pv("wmode") == 3 and #verso > 0 and vpos > #verso
  if fin_verso and resto < pv("pausa") then
    resto = resto + 1
    return
  end
  resto = 0
  if auto_v and pv("poly") == 2 then suelta(auto_v) end
  local w = elegir_palabra()
  local n = canto() and nota_de(w) or 60
  local v = suena(n, 100, w)
  auto_v = v
  paso_flash = 1
  ext.pulse()
  local largo = div * clock.get_beat_sec() * pv("gate")
  clock.run(function()
    clock.sleep(largo)
    suelta(v)
  end)
end

local auto_on = false
local auto_clock = nil
local auto_flash = 0
local set_auto
local lee_verso, frase_siguiente, bolsa
local leyendo = false

-- K2 tocado: dice una palabra
local function di_palabra()
  if pv("wmode") == 3 and #FRASES > 0 then
    if not leyendo then clock.run(function() lee_verso(frase_siguiente()) end) end
    return
  end
  local w = elegir_palabra()
  if canto() then
    clock.run(function() canta_sostenida(w, pv("melisma")) end)
    return
  end
  local n = 60
  local v = suena(n, 100, w)
  local e = W[w]
  local dur = (e.ts - e.st) / SR / (v.r or 1)
  clock.run(function()
    clock.sleep(math.max(0.35, dur))
    suelta(v)
  end)
end

local function set_play(on)
  if on == playing then return end
  if on and auto_on then set_auto(false) end
  playing = on
  if play_clock then clock.cancel(play_clock); play_clock = nil end
  if on then
    resto = 0
    play_clock = clock.run(function()
      while true do
        if pv("wmode") == 3 and #FRASES > 0 then
          -- POEM: lee verso tras verso, cada uno arranca en un pulso
          clock.sync(1)
          lee_verso(frase_siguiente())
          clock.sleep(clock.get_beat_sec() * 0.5 * pv("pausa"))
        elseif not canto() and (pv("wmode") == 1 or pv("wmode") == 2) then
          -- RANDOM y FIXED hablando: una palabra cada 2 pulsos
          clock.sync(2)
          paso(2)
        elseif canto() and pv("wmode") == 1 then
          -- RANDOM cantando: una palabra cada 4 pulsos
          clock.sync(4)
          ext.pulse()
          canta_sostenida(elegir_palabra(), pv("melisma"))
        elseif canto() then
          -- SING: cada palabra se sostiene en varias notas
          clock.sync(PASO_DIV[pv("snota")])
          ext.pulse()
          canta_sostenida(elegir_palabra(), pv("melisma"))
        else
          clock.sync(PASO_DIV[pv("pdiv")])
          paso()
        end
      end
    end)
  else
    if auto_v then suelta(auto_v); auto_v = nil end
  end
end

-- ============================================================
-- AUTO POEM: versos inventados, uno tras otro, sin grilla
-- ============================================================
-- palabras de enlace (artículos, preposiciones): menos pausa después
local ENLACE_ES, ENLACE = {}, nil
for _, t in ipairs{"el", "la", "los", "las", "un", "una", "unos", "unas", "de", "del",
  "y", "como", "en", "con", "sin", "bajo", "sobre", "entre", "contra", "hacia",
  "desde", "tras"} do ENLACE_ES[t] = true end
ENLACE = ENLACE_ES
-- artículos, "como", "del" e "y": van pegados a la palabra que sigue, sin acento propio
local ARTICULO_ES = {el = true, la = true, los = true, las = true,
  como = true, del = true, y = true}
local ARTICULO = ARTICULO_ES

-- la entonación de una frase: arranca un poco arriba, va bajando y la
-- última palabra cae (afirmación); en SING, la última vuelve a la tónica
-- en SING la última palabra del verso vuelve a la tónica; hablando, la voz
-- va tal cual la grabó (sin cambiarle altura ni velocidad: se entiende mejor)
local function nota_frase(w, i, n)
  if canto() then
    if i == n then return pv("root") end
    return nota_de(w)
  end
  return 60
end

-- una palabra del verso dicho de corrido: un tramo de frases.wav
local function di_tramo(w, a, b, vel, fin)
  next_id = next_id % 100000 + 1
  local id = next_id
  local amp = util.linlin(0, 1, 1, vel / 127, pv("velsens"))
  local r = 2 ^ (pv("garganta") * 0.5)
  local spd = pv("speed")
  local gran = math.abs(spd - 1) > 0.01
  -- fin: hasta dónde suena el audio (un artículo sigue de largo en su palabra)
  engine.vib(0)
  engine.lee(id, BUF_FRASES, a, fin or b, r, r, amp, 0)
  local v = {id = id, w = w, t0 = util.time(), kind = "habla", r = r, a = a, b = b,
    spd = gran and spd or nil}
  voces[id] = v
  shown, last_word = w, w
  flash = 1
  ext.chord(60, vel)
  return v
end

-- los versos del banco salen en orden mezclado, sin repetir hasta agotarlos
bolsa = {}
frase_siguiente = function()
  if #bolsa == 0 then
    for i = 1, #FRASES do bolsa[i] = i end
    for i = #bolsa, 2, -1 do
      local j = math.random(i)
      bolsa[i], bolsa[j] = bolsa[j], bolsa[i]
    end
  end
  return FRASES[table.remove(bolsa)]
end

-- el verso entero de corrido, en una sola toma, como lo leyó la voz:
-- la boca y el subtítulo siguen a cada palabra mientras suena
lee_verso = function(f)
  leyendo = true
  verso = {}
  for i, t in ipairs(f.w) do verso[i] = POR_TXT[t] or 1 end
  vpos, verso_flash = 1, 12
  next_id = next_id % 100000 + 1
  local id = next_id
  local amp = util.linlin(0, 1, 1, 104 / 127, pv("velsens"))
  local r = 2 ^ (pv("garganta") * 0.5)
  local spd = pv("speed")
  local gran = math.abs(spd - 1) > 0.01
  local rate = gran and spd or r
  local n = #f.w
  engine.vib(0)
  engine.lee(id, BUF_FRASES, f.c[1], f.c[n + 1], r, r, amp, 0)
  ext.pulse()
  local t0 = util.time()
  for i = 1, n do
    local a, b = f.c[i], f.c[i + 1]
    local v = {id = id, w = verso[i], t0 = t0 + (a - f.c[1]) / SR / rate, kind = "habla",
      r = r, a = a, b = b, spd = gran and spd or nil}
    voces[id] = v
    shown, last_word, auto_v = verso[i], verso[i], v
    vpos = i + 1
    flash = 1
    ext.chord(60, 104)
    clock.sleep(math.max(0, v.t0 + (b - a) / SR / rate - util.time()))
  end
  leyendo = false
end

local function auto_loop()
  local n_versos = 0
  while true do
    local hablado = pv("avoz") == 1 or not canto()
    if hablado and #FRASES > 0 then
      -- el verso leído de corrido: la entonación y el ritmo son los de la voz
      lee_verso(frase_siguiente())
    else
      -- cantado: palabra por palabra, la última vuelve a la tónica
      nuevo_verso()
      while vpos <= #verso do
        local w = verso[vpos]
        local i, n = vpos, #verso
        vpos = vpos + 1
        local enlace = ENLACE[W[w].txt] and i < n
        local art = ARTICULO[W[w].txt] and i < n
        local pace = pv("apace")
        if auto_v then suelta(auto_v) end
        -- el artículo cantado: más suave, corto y pegado a lo que sigue
        local v = suena(nota_frase(w, i, n), art and 70 or (enlace and 88 or 104), w)
        auto_v = v
        ext.pulse()
        local e = W[w]
        local rate = v.spd or v.r or 1
        if v.kind == "canto" then
          local cabeza = (e.ls - e.st) / SR / rate
          local cola = (e.en - e.ts) / SR / rate
          clock.sleep(cabeza + (art and 0 or (0.12 + math.random() * 0.25) * pace))
          suelta(v)
          clock.sleep(cola * (art and 0.6 or 0.8) + (art and 0 or (enlace and 0.4 or 1)) * pv("agap") * pace)
        else
          clock.sleep((v.b - v.a) / SR / rate)
          suelta(v)
          clock.sleep((art and 0 or (enlace and 0.4 or 1)) * pv("agap") * pace)
        end
      end
    end
    n_versos = n_versos + 1
    if n_versos % pv("astanza") == 0 then
      clock.sleep(2.2 * pv("apace"))
    else
      clock.sleep((0.45 + math.random() * 0.4) * pv("apace"))
    end
  end
end

set_auto = function(on)
  if on == auto_on then return end
  if on then set_play(false) end
  auto_on = on
  auto_flash = PULSE * 2
  if auto_clock then clock.cancel(auto_clock); auto_clock = nil end
  if auto_v then suelta(auto_v); auto_v = nil end
  if on then auto_clock = clock.run(auto_loop) end
end

-- sync automático: si entra clock MIDI, el reloj pasa a MIDI; si deja de
-- llegar (1,5 s), vuelve al interno
local midi_sync, midi_clock_t = false, 0
local function midi_sync_on(on)
  if on == midi_sync then return end
  midi_sync = on
  params:set("clock_source", on and 2 or 1)
end

local function midi_event(data)
  local msg = midi.to_msg(data)
  if msg.type == "clock" then
    midi_clock_t = util.time()
    if not midi_sync then midi_sync_on(true) end
    return
  end
  local ch = pv("midi_channel")
  if msg.ch and ch ~= 0 and msg.ch ~= ch then return end
  if msg.type == "note_on" and msg.vel > 0 then
    on_note_on(msg.note, msg.vel)
  elseif msg.type == "note_off" or (msg.type == "note_on" and msg.vel == 0) then
    on_note_off(msg.note)
  end
end

-- ============================================================
-- parámetros (se guardan solos en data/hablon/estado.pset)
-- ============================================================

local STATE_FILE

local function load_preset()
  local p = PRESETS[pv("preset")]
  params:set("garganta", p.g); params:set("vib", p.v); params:set("glide", p.gl)
  params:set("aire", p.ai); params:set("coro", p.co); params:set("robot", p.ro)
  params:set("roto", p.cr); params:set("brillo", p.b); params:set("eco", p.e)
  params:set("atk", p.a)   -- la reverb ya no la pone el preset: es una opción del menú
end

local eco_sent = 0
local function update_eco_time()
  local t = util.clamp(beat_seconds() * ECO_DIV[pv("ecot_div")], 0.02, 2)
  if math.abs(t - eco_sent) > 0.005 then eco_sent = t; engine.ecot(t) end
end

local function ctl(id, name, mn, mx, def, unit, fn)
  params:add_control(id, name, controlspec.new(mn, mx, "lin", 0, def, unit or ""))
  params:set_action(id, fn)
end

local function add_params()
  local d = PRESETS[1]
  params:add_separator("hablon", "EMMA Z")
  params:add_number("midi_channel", "MIDI channel (0=all)", 0, 16, 1)
  local pn = {}
  for i, p in ipairs(PRESETS) do pn[i] = p.n end
  params:add_option("preset", "preset", pn, 1)
  params:set_action("preset", function() if not loading then load_preset() end end)
  params:add_option("idioma", "language", IDIOMA_NAMES, 1)
  params:set_action("idioma", function(v)
    if not loading and IDIOMAS[v] ~= idioma then cargar_idioma(IDIOMAS[v]) end
  end)
  params:add_option("vmode", "voice", VOICE_MODES, 1)
  params:add_option("wmode", "word", WORD_MODES, 1)
  params:set_action("wmode", function(v) if v == 3 and not loading then nuevo_verso() end end)
  params:add_number("word", "word number", 1, #W, 1)
  params:set_action("word", function(v) cur = v; shown = v end)
  params:add_option("poly", "voices", {"poly", "mono"}, 1)
  params:add_number("oct", "octave", -2, 2, 0)
  params:add_number("tono", "transpose", -12, 12, 0)
  params:add_control("velsens", "velocity", controlspec.new(0, 1, "lin", 0, 0.6, ""))

  params:add_separator("hablon_play", "PLAY (K2 hold)")
  params:add_option("pdiv", "step (speak)", PASO_NAMES, 2)
  params:add_number("melisma", "sing: notes per word", 1, 8, 3)
  params:add_option("snota", "sing: note length", PASO_NAMES, 4)
  params:add_control("gate", "gate", controlspec.new(0.1, 1, "lin", 0, 0.85, ""))
  params:add_number("pausa", "rest between verses", 0, 8, 2)
  params:add_number("root", "root note", 40, 72, 57, function(p) return musicutil.note_num_to_name(p:get(), true) end)
  local sci = 1
  for i, n in ipairs(SCALE_NAMES) do if n == "Minor Pentatonic" then sci = i end end
  params:add_option("scale", "scale", SCALE_NAMES, sci)
  params:add_number("range", "melody range (notes)", 1, 12, 7)

  params:add_separator("hablon_auto", "AUTO POEM")
  params:add_trigger("auto_t", "auto poem on/off")
  params:set_action("auto_t", function() set_auto(not auto_on) end)
  params:add_option("avoz", "voice", {"spoken phrase", "as K3 (sing/speak)"}, 1)
  params:add_control("apace", "pace (slower >)", controlspec.new(0.5, 2.5, "lin", 0, 1, "x"))
  params:add_number("astanza", "verses per stanza", 2, 8, 4)
  params:add_control("agap", "gap between words", controlspec.new(0, 1.5, "lin", 0.01, 0.35, "s"))

  params:add_separator("hablon_voz", "VOICE")
  ctl("garganta", "throat (formant)", -1, 1, d.g, "", function() end)
  params:add_control("speed", "speed (pronunciation)", controlspec.new(0.4, 2.5, "exp", 0, 1, "x"))
  params:set_action("speed", function(v) engine.speed(v) end)
  ctl("vib", "vibrato", 0, 1, d.v, "", function(v) end)   -- se manda en cada nota (solo al cantar)
  ctl("glide", "glide", 0, 1, d.gl, "s", function(v) engine.glide(v * 0.6) end)
  ctl("aire", "breath", 0, 1, d.ai, "", function(v) engine.aire(v) end)
  ctl("atk", "attack", 0, 1, d.a, "", function(v) engine.atk(0.003 + v * v * 0.8) end)
  -- glide y breath siguen los presets pero no se muestran
  params:hide("glide")
  params:hide("aire")
  params:hide("vib")
  params:hide("atk")
  params:add_option("cortar", "speak: cut on release", {"no", "yes"}, 1)
  params:set_action("cortar", function(v) engine.cortar(v - 1) end)

  params:add_separator("hablon_fx", "FX")
  ctl("coro", "chorus", 0, 1, d.co, "", function(v) engine.coro(v) end)
  ctl("robot", "robot", 0, 1, d.ro, "", function(v) engine.robot(v) end)
  ctl("roto", "crush", 0, 1, d.cr, "", function(v) engine.roto(v) end)
  ctl("brillo", "bright", 0, 1, d.b, "", function(v) engine.brillo(v) end)
  ctl("reso", "resonance", 0, 1, 0.1, "", function(v) engine.reso(v) end)
  ctl("eco", "echo", 0, 1, d.e, "", function(v) engine.eco(v) end)
  ctl("ecofb", "echo feedback", 0, 0.9, 0.35, "", function(v) engine.ecofb(v) end)
  params:add_option("ecot_div", "echo time", ECO_NAMES, 3)
  params:set_action("ecot_div", function() eco_sent = 0; update_eco_time() end)
  -- reverb: apagada de entrada; se prende en el menú
  -- reverb: en 0 de entrada (también es un fader)
  ctl("space", "reverb", 0, 1, 0, "", function(v) engine.hall(v) end)
  ctl("gain", "volume", 0, 1.5, 1.0, "", function(v) engine.gain(v) end)
end

-- ============================================================
-- init / controles
-- ============================================================

local screen_metro
local splash_start = nil
local SPLASH_IN, SPLASH_HOLD, SPLASH_FADE = 0.4, 2.0, 0.6
local uma_intro = include("lib/uma_splash_particles")
local uma_sound = include("lib/uma_splash")

-- cambia de idioma: palabras, versos, gramática y audio (el motor libera el
-- audio anterior y carga el nuevo: no hace falta reiniciar nada)
cargar_idioma = function(l)
  set_auto(false)
  set_play(false)
  engine.todo_suelta()
  voces, held, retenidas = {}, {}, {}
  idioma = l
  local base = norns.state.path .. (l == "es" and "lib/" or ("lib/" .. l .. "/"))
  IDX = dofile(base .. "indice.lua")
  W, NIV, SR = IDX.palabras, IDX.niveles, IDX.sr
  poema = dofile(base .. "poema.lua")
  FRASES = util.file_exists(base .. "frases.lua") and dofile(base .. "frases.lua") or {}
  GLIFOS = util.file_exists(base .. "glifos.lua") and dofile(base .. "glifos.lua") or nil
  ENLACE = poema.ENLACE or ENLACE_ES
  ARTICULO = poema.ARTICULO or ARTICULO_ES
  POR_TXT = {}
  for i, e in ipairs(W) do POR_TXT[e.txt] = i end
  bocas_cache, glifo_cache, bolsa = {}, {}, {}
  verso, vpos = {}, 1
  last_word, last_target = nil, nil
  local pw = params:lookup_param("word")
  pw.max = #W
  if pv("word") > #W then params:set("word", 1) end
  cur = util.clamp(pv("word"), 1, #W)
  shown = cur
  engine.cargar(norns.state.path .. (l == "es" and "audio" or ("audio/" .. l)))
  if pv("wmode") == 3 then nuevo_verso() end
end

local function skip_splash()
  if splash_start and util.time() - splash_start < uma_intro.DUR then uma_sound.sound_off() end
  splash_start = nil
end

function init()
  midi_in = {}
  for i = 1, #midi.vports do
    midi_in[i] = midi.connect(i)
    midi_in[i].event = midi_event
  end

  fuente_previa = params:get("clock_source")
  add_params()
  ext.add_params()
  STATE_FILE = norns.state.data .. "estado_v2.pset"
  local fresh = not util.file_exists(STATE_FILE)
  loading = true
  if not fresh then params:read(STATE_FILE) end
  params:bang()
  loading = false
  cargar_idioma(IDIOMAS[pv("idioma")])
  sel_idioma, eligiendo = pv("idioma"), true
  update_eco_time()

  uma_sound.sound_on(norns.state.path .. "lib/uma_particles.wav")
  splash_start = util.time()
  screen_metro = metro.init(function() redraw() end, 1 / 30, -1)
  screen_metro:start()
  if fresh then params:set("clock_tempo", 50) end
  clock.transport.start = function() if midi_sync then set_play(true) end end
  clock.transport.stop = function() if midi_sync then set_play(false) end end
  clock.run(function()
    while true do
      clock.sleep(0.5)
      if midi_sync and util.time() - midi_clock_t > 1.5 then midi_sync_on(false) end
    end
  end)
  ext.init{
    rings = {"garganta", "vib", "coro", "space"},
    env = function() return 0.003 + pv("atk") ^ 2 * 0.8, 0.1, 1, 0.2 end,
    beat = beat_seconds, on = on_note_on, off = on_note_off,
    level = function() return flash end,
  }
end

function cleanup()
  set_auto(false)
  set_play(false)
  ext.cleanup()
  if fuente_previa then params:set("clock_source", fuente_previa) end
  if STATE_FILE then params:write(STATE_FILE, "hablon") end
end

local toque_t = -100   -- último toque de perilla o tecla (los comandos se muestran)

local function nudge(p, d)
  params:set(p.id, util.clamp(pv(p.id) + d * p.step, p.min, p.max))
end

function enc(n, d)
  toque_t = util.time()
  if splash_start or not params.lookup["preset"] then return end
  if eligiendo then
    sel_idioma = util.clamp(sel_idioma + (d > 0 and 1 or -1), 1, #IDIOMAS)
    return
  end
  local dir = d > 0 and 1 or -1
  if n == 1 then
    if k3_held then
      k3_turned = true
      params:set("preset", util.clamp(pv("preset") + dir, 1, #PRESETS))
      preset_flash = PULSE * 2
    else
      params:set("word", (pv("word") - 1 + dir) % #W + 1)
      bump("word")
    end
  elseif n == 2 then
    if k3_held then
      k3_turned = true
      if not midi_sync then
        params:set("clock_tempo", util.clamp(params:get("clock_tempo") + d, 20, 300))
      end
      panel_show("tempo")
    else
      focus_index = ((focus_index - 1 + dir) % #P) + 1
      bump(P[focus_index].id)
      panel_show("fader")
    end
  elseif n == 3 then
    if k3_held then
      k3_turned = true
      params:set("wmode", util.clamp(pv("wmode") + dir, 1, #WORD_MODES))
      wmode_flash = PULSE * 2
    else
      nudge(P[focus_index], d)
      panel_show("fader")
      bump(P[focus_index].id)
    end
  end
end

-- pantalla de idioma: K2 o K3 (al soltar) confirma; una tecla que se apretó
-- antes de que apareciera (la que salteó la presentación) no cuenta
local function key_idioma(n, z)
  if n == 1 then return end
  if z == 1 then sel_press[n] = true return end
  if not sel_press[n] then return end
  sel_press = {}
  eligiendo = false
  k3_held, k2_press = false, nil
  if sel_idioma ~= pv("idioma") then params:set("idioma", sel_idioma) end
end

function key(n, z)
  toque_t = util.time()
  if not params.lookup["preset"] then return end
  if eligiendo and not splash_start then return key_idioma(n, z) end
  if n == 1 then
    if z == 1 then
      if splash_start then skip_splash() end
      set_hold(not hold_on)
    end
  elseif n == 2 then
    if splash_start then if z == 0 then skip_splash() end return end
    if z == 1 then
      k2_long = false
      local press = util.time()
      k2_press = press
      clock.run(function()
        clock.sleep(K2_LONG)
        if k2_press == press then
          k2_long = true
          set_play(not playing)
        end
      end)
    else
      k2_press = nil
      if not k2_long then
        if auto_on then set_auto(false) else di_palabra() end
      end
    end
  elseif n == 3 then
    if splash_start then
      if z == 1 then skip_splash() end
      return
    end
    k3_held = (z == 1)
    if z == 1 then
      k3_turned = false
      local press = util.time()
      k3_press = press
      k3_long = false
      clock.run(function()
        clock.sleep(K3_LONG)
        if k3_held and not k3_turned and k3_press == press then
          -- K3 mantenido: SING / SPEAK
          k3_long = true
          params:set("vmode", 3 - pv("vmode"))
          mode_flash = PULSE * 2
        end
      end)
    elseif not k3_turned and not k3_long and not splash_start then
      -- K3 tocado: RANDOM -> FIXED -> POEM
      params:set("wmode", pv("wmode") % #WORD_MODES + 1)
      wmode_flash = PULSE * 2
    end
  end
end

-- ============================================================
-- dibujo
-- ============================================================

local CX = 64

-- por dónde va cada voz dentro de su palabra (0..1), como en el engine
local function cabezal(v, now)
  local e = W[v.w]
  local x = (now - v.t0) * (v.spd or v.r or 1) * SR
  if v.kind == "canto" then
    local head, loop = e.ls - e.st, e.le[v.lv] - e.ls
    local pos
    if v.rel then
      local tr = (v.rel - v.t0) * (v.spd or v.r) * SR
      local tb = math.max(tr, head)
      if x >= tb then
        pos = e.ts + (x - tb)
      elseif x >= head then
        pos = e.ls + (x - head) % loop
      else
        pos = e.st + x
      end
    elseif x >= head then
      pos = e.ls + (x - head) % loop
    else
      pos = e.st + x
    end
    -- mapeado a la palabra hablada: cabeza+loop -> cabeza, cola -> cola
    if pos >= e.ts then
      return 1 - (e.en - pos) / (e.en - e.st) * 0.5, pos >= e.en
    end
    return util.clamp((math.min(pos, e.ls) - e.st) / (e.en - e.st), 0, 1), false, pos >= e.ls
  end
  local p = (x) / (v.b - v.a)
  return util.clamp(p, 0, 1), p >= 1
end


-- ============================================================
-- la cara
-- ============================================================

-- forma de la boca de cada letra: o apertura (0..1), w ancho (0.4..1.2),
-- p peso en el tiempo de la palabra, d dientes a la vista
local VISEMA = {
  a = {o = 1.0,  w = 1.0,  p = 2},
  e = {o = 0.6,  w = 1.12, p = 2, d = true},
  i = {o = 0.32, w = 1.2,  p = 2, d = true},
  o = {o = 0.8,  w = 0.58, p = 2},
  u = {o = 0.42, w = 0.42, p = 2},
  m = {o = 0,    w = 0.9,  p = 1}, b = {o = 0, w = 0.9, p = 1}, p = {o = 0, w = 0.9, p = 1},
  f = {o = 0.12, w = 1.0,  p = 1, d = true}, v = {o = 0.12, w = 1.0, p = 1, d = true},
  s = {o = 0.2,  w = 1.1,  p = 1, d = true}, z = {o = 0.2, w = 1.1, p = 1, d = true},
  c = {o = 0.25, w = 1.0,  p = 1, d = true},
  r = {o = 0.3,  w = 0.9,  p = 1}, l = {o = 0.35, w = 0.95, p = 1},
  n = {o = 0.28, w = 0.95, p = 1}, ["ñ"] = {o = 0.3, w = 1.0, p = 1},
  d = {o = 0.3,  w = 0.95, p = 1, d = true}, t = {o = 0.28, w = 0.95, p = 1, d = true},
  g = {o = 0.4,  w = 0.85, p = 1}, j = {o = 0.4, w = 0.85, p = 1},
  k = {o = 0.35, w = 0.85, p = 1}, q = {o = 0.35, w = 0.8, p = 1},
  y = {o = 0.3,  w = 1.1,  p = 1, d = true}, x = {o = 0.3, w = 1.0, p = 1},
}
local SIN_ACENTO = {["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u",
  ["ä"] = "e", ["ö"] = "o", ["Ä"] = "e", ["Ö"] = "o", ["Ü"] = "u", ["ß"] = "s"}
local VOCALES = {a = true, e = true, i = true, o = true, u = true}
local REPOSO = {o = 0, w = 0.85, p = 1}

-- la palabra como una fila de bocas, con su lugar en el tiempo (0..1)
local function bocas(w)
  if bocas_cache[w] then return bocas_cache[w] end
  local t = (W[w].rom or W[w].txt):lower()
  local ls = {}
  for ch in t:gmatch("[%z\1-\127\194-\244][\128-\191]*") do ls[#ls + 1] = SIN_ACENTO[ch] or ch end
  local seq, total, ult = {}, 0, REPOSO
  for i, ch in ipairs(ls) do
    local mudo = ch == "h"
      or (ch == "u" and (ls[i - 1] == "q" or (ls[i - 1] == "g" and (ls[i + 1] == "e" or ls[i + 1] == "i"))))
    local v = VISEMA[ch]
    if v and not mudo then
      seq[#seq + 1] = {v = v, t0 = total}
      total = total + v.p
      if VOCALES[ch] then ult = v end
    end
  end
  for _, s in ipairs(seq) do s.t0 = s.t0 / math.max(total, 1) end
  local r = {seq = seq, vocal = ult}
  bocas_cache[w] = r
  return r
end

local boca = {o = 0, w = 0.85, d = 0}
local boca_lv = 0
local function boca_objetivo(now)
  -- la voz más nueva que siga sonando
  local v, best = nil, -1
  for _, x in pairs(voces) do
    if x.t0 > best then
      local _, done = cabezal(x, now)
      if not done then v, best = x, x.t0 end
    end
  end
  if not v then return REPOSO, 0 end
  local p, done, enloop = cabezal(v, now)
  local b = bocas(v.w)
  if enloop and not v.rel then
    -- la vocal sostenida, con el vibrato
    local f = b.vocal
    return {o = f.o * (0.88 + 0.08 * math.sin(now * 2 * math.pi * 5.5)), w = f.w, d = f.d}, 1
  end
  local seq = b.seq
  if #seq == 0 then return REPOSO, 0 end
  local k = 1
  for i = 1, #seq do if seq[i].t0 <= p then k = i end end
  local a, nx = seq[k].v, (seq[k + 1] and seq[k + 1].v) or REPOSO
  local t1 = seq[k + 1] and seq[k + 1].t0 or 1
  local fr = util.clamp((p - seq[k].t0) / math.max(0.001, t1 - seq[k].t0), 0, 1)
  -- la boca ya va yendo a la letra siguiente en la última parte
  local m = fr > 0.6 and (fr - 0.6) / 0.4 or 0
  m = m * m * (3 - 2 * m)
  local sil = W[v.w].sil
  local amp = (sil[util.clamp(math.floor(p * #sil) + 1, 1, #sil)] or 0) / 15
  local o = a.o + (nx.o - a.o) * m
  if a.o > 0 then o = o * util.clamp(0.35 + amp, 0, 1) end
  return {o = o, w = a.w + (nx.w - a.w) * m, d = (m < 0.5 and a.d or nx.d)}, amp
end

-- parpadeo y mirada
local parpado_t, parpado_prox = 0, 3
local mirada, mirada_obj, mirada_prox = 0, 0, 2

local FX, FY = 64, 29     -- centro de la cara
local EYE_DX, EYE_Y = 7, 28
local MY = 43             -- boca

local function lv(l, a) return math.max(0, math.floor(l * a + 0.5)) end

local function draw_pelo(now, a)
  local s = math.sin(now * 0.9) * 0.8
  screen.level(lv(9, a))
  -- coronilla
  screen.move(46, 31); screen.curve(43, 2, 85, 2, 82, 31); screen.stroke()
  -- flequillo partido
  screen.move(62, 7); screen.curve(55, 10, 49, 16, 47, 27); screen.stroke()
  screen.move(62, 7); screen.curve(70, 11, 77, 17, 81, 25); screen.stroke()
  screen.move(66, 7); screen.curve(71, 13, 77, 20, 79, 31); screen.stroke()
  -- el pelo largo que cae a los costados
  screen.level(lv(8, a))
  for i = 0, 2 do
    local o = i * 3.2
    screen.move(46 - i, 13 + i * 3)
    screen.curve(39 - o, 24 + i * 2, 44 - o + s, 40, 36 - o * 0.8 + s * 1.5, 58 - i * 2)
    screen.stroke()
    screen.move(82 + i, 13 + i * 3)
    screen.curve(89 + o, 24 + i * 2, 84 + o + s, 40, 92 + o * 0.8 + s * 1.5, 58 - i * 2)
    screen.stroke()
  end
end

local function draw_contorno(a)
  screen.level(lv(10, a))
  screen.move(47, 26); screen.curve(46, 43, 55, 52, 64, 52); screen.stroke()
  screen.move(81, 26); screen.curve(82, 43, 73, 52, 64, 52); screen.stroke()
  -- cuello
  screen.level(lv(8, a))
  screen.move(58, 50); screen.line(57, 57); screen.stroke()
  screen.move(70, 50); screen.line(71, 57); screen.stroke()
  -- nariz
  screen.level(lv(8, a))
  screen.move(65, 30); screen.curve(64, 33, 62, 35, 63, 37); screen.stroke()
  screen.move(61, 37); screen.curve(63, 38.5, 65, 38.5, 67, 37); screen.stroke()
end

local function draw_ojos(now, a, ceja)
  local cerrado = now - parpado_t < 0.13
  for side = -1, 1, 2 do
    local ex = FX + side * EYE_DX
    local ey = EYE_Y
    -- ceja
    screen.level(lv(9, a))
    screen.move(ex - 4, ey - 5 - ceja); screen.curve(ex - 2, ey - 7 - ceja, ex + 2, ey - 7 - ceja, ex + 4.5, ey - 5.5 - ceja * 0.6)
    screen.stroke()
    if cerrado then
      screen.level(lv(13, a))
      screen.move(ex - 4, ey); screen.curve(ex - 2, ey + 1.5, ex + 2, ey + 1.5, ex + 4, ey); screen.stroke()
    else
      -- párpado de arriba, pestañas y párpado de abajo
      screen.level(lv(14, a))
      screen.move(ex - 4, ey); screen.curve(ex - 2, ey - 3, ex + 2, ey - 3, ex + 4, ey); screen.stroke()
      local px = ex + side * 4
      screen.move(px, ey); screen.line(px + side * 1.5, ey - 2); screen.stroke()
      screen.level(lv(8, a))
      screen.move(ex - 3, ey + 1); screen.curve(ex - 1, ey + 2, ex + 1, ey + 2, ex + 3, ey + 1); screen.stroke()
      -- iris
      screen.level(lv(15, a))
      screen.circle(ex + mirada, ey - 0.5, 1.6); screen.fill()
    end
  end
end

local function draw_boca(a, brillo)
  local hw = 4 + 4 * boca.w
  local o = boca.o * 6
  local x0, x1 = FX - hw, FX + hw
  local sonrisa = (1 - boca.o) * 1.2
  local y = MY - sonrisa * 0.3
  -- labio de arriba (relleno) con el arco de cupido
  screen.level(lv(10 + brillo * 3, a))
  screen.move(x0, y - sonrisa)
  screen.curve(FX - hw * 0.55, y - 2 - o * 0.25, FX - 1.6, y - 2.6 - o * 0.25, FX, y - 1.7 - o * 0.25)
  screen.curve(FX + 1.6, y - 2.6 - o * 0.25, FX + hw * 0.55, y - 2 - o * 0.25, x1, y - sonrisa)
  screen.curve(FX + hw * 0.4, y - o * 0.3 + 0.6, FX - hw * 0.4, y - o * 0.3 + 0.6, x0, y - sonrisa)
  screen.fill()
  -- labio de abajo
  screen.move(x0, y - sonrisa)
  screen.curve(FX - hw * 0.4, y + o * 0.7 + 0.4, FX + hw * 0.4, y + o * 0.7 + 0.4, x1, y - sonrisa)
  screen.curve(FX + hw * 0.5, y + 2.8 + o, FX - hw * 0.5, y + 2.8 + o, x0, y - sonrisa)
  screen.fill()
  if o < 0.8 then
    -- boca cerrada: la línea entre los labios
    screen.level(0)
    screen.move(x0 + 1, y - sonrisa * 0.6); screen.curve(FX - 2, y + 0.4, FX + 2, y + 0.4, x1 - 1, y - sonrisa * 0.6)
    screen.stroke()
  elseif boca.d then
    -- dientes de arriba
    screen.level(lv(12, a))
    local dw = math.floor(hw * 0.55)
    screen.rect(FX - dw, math.floor(y - o * 0.3 + 1), dw * 2, 1)
    screen.fill()
  end
end

-- la escena de la foto (tools/escena.py -> lib/escena/): ella a la izquierda,
-- el cuerpo quieto y la cabeza, que se mueve de a ratos; la cabeza tiene un
-- cuadro por mandíbula (0..5) y ancho de boca (1 redonda, 2 normal, 3 ancha)
local PIVOTE_X, PIVOTE_Y = 30, 50                            -- la cabeza gira sobre el cuello
local esc = nil
local cabeza = {a = 0, x = 0, y = 0, oa = 0, ox = 0, oy = 0, prox = 3}

local function escena_cargar()
  esc = {cabeza = {}, fundido = {}}
  local base = norns.state.path .. "lib/escena/"
  esc.cuerpo = screen.load_png(base .. "cuerpo.png")
  for j = 0, 5 do
    esc.cabeza[j] = {}
    for w = 1, 3 do
      esc.cabeza[j][w] = {}
      for g = 1, 5 do
        esc.cabeza[j][w][g] = screen.load_png(base .. "cabeza_" .. j .. "_" .. w .. "_" .. g .. ".png")
      end
    end
  end
  esc.ojos = {}
  for g = 1, 5 do
    esc.ojos[g] = {}
    for f = 1, 2 do esc.ojos[g][f] = screen.load_png(base .. "ojos_" .. g .. "_" .. f .. ".png") end
  end
  for k = 1, 3 do esc.fundido[k] = screen.load_png(base .. "fundido_" .. k .. ".png") end
end

local function mover_cabeza(now, dt)
  if now > cabeza.prox then
    if math.random() < 0.3 then
      cabeza.oa, cabeza.ox, cabeza.oy = 0, 0, 0
    else
      cabeza.oa = (math.random() * 2 - 1) * 0.055
      cabeza.ox = (math.random() * 2 - 1) * 1.3
      cabeza.oy = (math.random() * 2 - 1) * 0.7
    end
    cabeza.prox = now + 2.5 + math.random() * 5
  end
  local k = math.min(1, dt * 2.2)
  cabeza.a = cabeza.a + (cabeza.oa - cabeza.a) * k
  cabeza.x = cabeza.x + (cabeza.ox - cabeza.x) * k
  cabeza.y = cabeza.y + (cabeza.oy - cabeza.y) * k
end

local function draw_foto(now, a, dt)
  if not esc then escena_cargar() end
  if a < 1 then
    local k = util.clamp(math.floor(a * 4), 1, 3)
    screen.display_image(esc.fundido[k], 0, 0)
    return
  end
  mover_cabeza(now, dt)
  screen.display_image(esc.cuerpo, 0, 0)
  -- la mandíbula y el ancho de la boca según la letra que suena
  local j = util.clamp(math.floor(boca.o * 5 + 0.5), 0, 5)
  local w = boca.w < 0.7 and 1 or (boca.w < 1.05 and 2 or 3)
  -- al hablar la cabeza acompaña un poco (cabeceo con cada palabra).
  -- La inclinación viene ya hecha en la imagen (5 giros) y el corrimiento es
  -- de píxeles enteros: la norns nunca reescala la cara, así no pierde nitidez
  local ang = cabeza.a + flash * 0.012
  local g = util.clamp(math.floor(ang / 0.025 + 0.5), -2, 2) + 3
  local ox = math.floor(cabeza.x + 0.5)
  local oy = math.floor(cabeza.y + flash * 0.6 + 0.5)
  screen.save()
  screen.translate(ox, oy)
  screen.display_image(esc.cabeza[j][w][g], 0, 0)
  -- parpadeo: el párpado de la foto baja (medio, cerrado, medio)
  local tp = now - parpado_t
  local fp = tp < 0.04 and 1 or (tp < 0.10 and 2 or (tp < 0.15 and 1 or nil))
  if fp then screen.display_image(esc.ojos[g][fp], 0, 0) end
  screen.restore()
end

local function draw_cara(now, a, dt)
  -- la boca sigue a la letra que suena
  local obj, amp = boca_objetivo(now)
  local k = math.min(1, dt * 22)
  boca.o = boca.o + (obj.o - boca.o) * k
  boca.w = boca.w + (obj.w - boca.w) * k
  boca.d = obj.d
  boca_lv = boca_lv + (amp - boca_lv) * k
  -- parpadeo y mirada
  if now - parpado_t > parpado_prox then
    parpado_t = now
    parpado_prox = 2 + math.random() * 4
  end
  if now > mirada_prox then
    mirada_obj = math.random(-1, 1)
    mirada_prox = now + 1 + math.random() * 3
  end
  mirada = mirada + (mirada_obj - mirada) * math.min(1, dt * 12)
  -- las cejas suben un poco con las notas agudas y al empezar cada palabra
  local ceja = flash * 1.2
  if canto() and last_target then ceja = ceja + util.clamp((last_target - 60) / 12, -1, 1.5) end

  screen.aa(0)
  screen.line_width(1)
  draw_foto(now, a, dt)
end

-- ============================================================
-- textos alrededor
-- ============================================================

-- sus palabras, a la derecha de ella: la palabra sola, o el verso en renglones
-- con la actual brillando
local TX0, TX1 = 66, 127                -- la columna de texto
local TCX = (TX0 + TX1) / 2

-- japonés: la palabra como imagen (tools/glifos.py), con un solo
-- screen.poke; 2 = trazo pleno, 1 = medio tono. grande: la de 22 px
local function glifo(txt, l, grande)
  local g = GLIFOS and GLIFOS[txt]
  if not g then return nil end
  local gw, gh, d = g.w, g.h or 12, g.d
  if grande then gw, gh, d = g.W2, g.H2, g.D2 end
  local key = txt .. "|" .. l .. "|" .. (grande and "g" or "c")
  local s = glifo_cache[key]
  if not s then
    -- medio tono: en el verso (16 px) y si quedaría en un gris bajo (rayan el
    -- OLED) va al nivel del trazo: más grueso pero entero y legible
    local medio = math.floor(l * 0.45 + 0.5)
    if medio < 5 or not grande then medio = l end   -- en el verso, trazo pleno
    local px = {[48] = string.char(0), [49] = string.char(medio), [50] = string.char(l)}
    local t = {}
    for i = 1, gw * gh do t[i] = px[d:byte(i)] or px[48] end
    s = table.concat(t)
    glifo_cache[key] = s
  end
  return s, gw, gh
end

local function draw_glifos()
  local poema_on = (auto_on or pv("wmode") == 3) and #verso > 0
  local ancho = TX1 - TX0
  if poema_on then
    local actual = vpos - 1
    local ren, fila, x, pos = {}, 1, 0, {}
    for i, w in ipairs(verso) do
      local g = GLIFOS[W[w].txt]
      local tw = g and g.w or 0
      if x > 0 and x + tw > ancho then fila = fila + 1; x = 0 end
      pos[i] = {f = fila, x = x}
      ren[fila] = (ren[fila] or 0) + (x > 0 and 2 or 0) + tw
      x = x + tw + 2
    end
    local ALTO = 18
    local y0 = math.max(9, math.floor(33 - fila * ALTO / 2))   -- debajo del rótulo POEM
    for i, w in ipairs(verso) do
      local p = pos[i]
      local l = i == actual and 15 or (i < actual and 7 or 9)
      if verso_flash > 0 and i ~= actual then l = math.max(4, 9 - verso_flash // 2) end
      local s, gw, gh = glifo(W[w].txt, l, false)
      local y = y0 + (p.f - 1) * ALTO
      if s and y >= 0 and y + gh <= 64 then
        screen.poke(math.floor(TCX - ren[p.f] / 2 + p.x), y, gw, gh, s)
      end
    end
  else
    local e = W[shown]
    local g = GLIFOS[e.txt]
    if not g then return end
    local s, gw, gh = glifo(e.txt, 11 + math.floor(4 * flash + 0.5), true)
    screen.poke(math.floor(TCX - gw / 2), math.floor(32 - gh / 2), gw, gh, s)
  end
end

local function draw_subtitulo()
  if GLIFOS then return draw_glifos() end
  local poema_on = (auto_on or pv("wmode") == 3) and #verso > 0
  screen.font_face(7)
  if poema_on then
    -- scientifica 11 (mapa de bits): nítida en el OLED, con acentos y eñe
    screen.font_face(37)
    screen.font_size(11)
    local actual = vpos - 1
    local ancho = TX1 - TX0
    -- armar los renglones
    local ren, fila, x = {}, 1, 0
    local pos = {}
    for i, w in ipairs(verso) do
      local tw = screen.text_extents(W[w].txt)
      if x > 0 and x + tw > ancho then fila = fila + 1; x = 0 end
      pos[i] = {f = fila, x = x, w = tw}
      ren[fila] = (ren[fila] or 0) + (x > 0 and 4 or 0) + tw
      x = x + tw + 4
    end
    local ALTO = 12
    local nf = fila
    local y0 = math.floor(32 - nf * ALTO / 2 + 8)
    if nf > 5 then
      -- más renglones que pantalla: se corre para que se vea el actual
      local fa = pos[util.clamp(actual, 1, #verso)].f
      y0 = 8 - util.clamp(fa - 3, 0, nf - 5) * ALTO + 2
    end
    for i, w in ipairs(verso) do
      local p = pos[i]
      local l = i == actual and 15 or (i < actual and 7 or 9)
      if verso_flash > 0 and i ~= actual then l = math.max(4, 9 - verso_flash // 2) end
      local y = y0 + (p.f - 1) * ALTO
      if y > 2 and y < 66 then
        local cx = TCX - ren[p.f] / 2
        screen.level(l)
        screen.move(cx + p.x, y)
        screen.text(W[w].txt)
      end
    end
  else
    local e = W[shown]
    local tam = 14
    screen.font_size(tam)
    while tam > 8 and screen.text_extents(e.txt) > TX1 - TX0 do
      tam = tam - 1
      screen.font_size(tam)
    end
    local w = screen.text_extents(e.txt)
    screen.level(11 + math.floor(4 * flash + 0.5))
    screen.move(TCX - w / 2, 32 + tam / 3)
    screen.text(e.txt)
  end
end

local INFO_QUEDA = 2.5
-- en draw_info: nivel, posición y texto con un recuadro negro detrás
-- (para que se lea sobre la biblioteca)
local tx_l, tx_x, tx_y = 15, 0, 0
local function L(fa, l) tx_l = lv(l, fa); screen.level(tx_l) end
local function M(x, y) tx_x, tx_y = x, y; screen.move(x, y) end
local function caja(x, w)
  screen.level(0)
  screen.rect(x - 1, tx_y - 7, w + 2, 9)
  screen.fill()
  screen.level(tx_l)
  screen.move(tx_x, tx_y)
end
local function T(s) caja(tx_x, screen.text_extents(s)); screen.text(s) end
local function TR(s) local w = screen.text_extents(s); caja(tx_x - w, w); screen.text_right(s) end

local function draw_info(now)
  -- los comandos aparecen al tocar algo y se van solos
  local e = now - toque_t
  local fa = e < 0.15 and e / 0.15 or (e < INFO_QUEDA and 1 or 1 - (e - INFO_QUEDA) / 0.8)
  if fa <= 0 then return end
  screen.font_face(1)
  screen.font_size(8)
  -- en la columna de sus palabras (no tapan la cara): modo de palabra, preset, auto
  L(fa, wmode_flash > 0 and 15 or 6)
  M(TX0, 7)
  T(WORD_MODES[pv("wmode")])
  -- el preset (K3 + E1) y SING/SPEAK (K3 mantenido) solo al cambiarlos
  if preset_flash > 0 then
    L(fa, 15)
    M(127, 7)
    TR(PRESETS[pv("preset")].n)
  elseif mode_flash > 0 then
    L(fa, 15)
    M(127, 7)
    TR(VOICE_MODES[pv("vmode")])
  end
  if auto_on or auto_flash > 0 then
    L(fa, auto_on and (auto_flash > 0 and 15 or 10 + math.floor(3 * math.sin(now * 3))) or 5)
    M(127, 52)
    TR(auto_on and "AUTO POEM" or "auto off")
  end
  if hold_on then
    local hx, hy = 124, 42
    L(fa, 12)
    screen.move(hx, hy - 3); screen.line(hx + 3, hy); screen.line(hx, hy + 3); screen.line(hx - 3, hy)
    screen.close(); screen.fill()
  end
end

local function valor_txt(p)
  local v = pv(p.id)
  if p.id == "speed" then return string.format("x%.2f", v) end
  if p.min < 0 then return string.format("%+d", math.floor(v * 6 + 0.5 * (v >= 0 and 1 or -1))) end
  return string.format("%02d", math.floor(v * 99 + 0.5))
end

-- el panel de los faders, a la derecha, con fundido
local function draw_panel(now)
  local a = panel_alpha(now)
  if a <= 0 then return end
  screen.font_face(1)
  screen.font_size(8)
  screen.level(0)
  screen.rect(90, 19, 38, 34)
  screen.fill()
  if panel_kind == "tempo" then
    screen.level(lv(15, a))
    screen.move(127, 28); screen.text_right(midi_sync and "MIDI" or "TEMPO")
    screen.move(127, 38); screen.text_right(string.format("%d", math.floor(clock.get_tempo() + 0.5)))
    return
  end
  local p = P[focus_index]
  screen.level(lv(15, a))
  screen.move(127, 28); screen.text_right(p.name)
  screen.move(127, 38); screen.text_right(valor_txt(p))
  for i, q in ipairs(P) do
    local x = 94 + (i - 1) * 3
    local v = (pv(q.id) - q.min) / (q.max - q.min)
    local h = math.max(1, math.floor(v * 10 + 0.5))
    local foc = i == focus_index
    screen.level(lv(foc and 15 or 7, a))
    screen.rect(x, 52 - h, foc and 2 or 1, h)
    screen.fill()
  end
end

-- ---- presentación: EMMA Z en bloques, con la boca que habla ----
local LETRAS = {
  {"#####", "#....", "#....", "####.", "#....", "#....", "#####"},
  {"#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"},
  {"#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"},
  {".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"},
  {".....", ".....", ".....", ".....", ".....", ".....", "....."},
  {"#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"},
}

local function draw_splash(alpha)
  screen.clear()
  local t = util.time()
  local S, x0, y0 = 3, 9, 14
  screen.level(math.floor(15 * alpha))
  for li, L in ipairs(LETRAS) do
    local lx = x0 + (li - 1) * 19
    local dy = math.floor(1.5 * math.max(0, math.sin(t * 9 - li * 0.9)) + 0.5)
    for r = 1, 7 do
      local row = L[r]
      for c = 1, 5 do
        if row:sub(c, c) == "#" then screen.rect(lx + (c - 1) * S, y0 + (r - 1) * S - dy, S, S) end
      end
    end
  end
  screen.fill()
  for i = 0, 31 do
    local x = 17 + i * 3
    local h = math.floor(math.abs(math.sin(i * 0.7 + t * 5) * math.sin(i * 0.23 - t * 2)) * 6 * alpha + 0.5)
    screen.level(math.floor(9 * alpha))
    screen.rect(x, 48 - h, 1, h * 2 + 1)
  end
  screen.fill()
  screen.update()
end

-- la pantalla de idioma: los tres nombres, el elegido brillante y con flechas
local sel_glifos = nil
local function draw_idiomas(now)
  screen.clear()
  screen.font_face(1)
  screen.font_size(8)
  screen.level(6)
  screen.move(64, 9)
  screen.text_center("LANGUAGE")
  for i, nombre in ipairs(SEL_NAMES) do
    local y = 10 + i * 16
    local on = i == sel_idioma
    local l = on and 15 or 5
    local ancho
    if i == 3 then
      -- japonés: la imagen de 日本語 (la fuente de norns no tiene esas letras)
      sel_glifos = sel_glifos or dofile(norns.state.path .. "lib/ja/glifos.lua")
      local g = sel_glifos["日本語"]
      ancho = g.w
      local t = {}
      for k = 1, g.w * g.h do t[k] = g.d:byte(k) == 48 and "\0" or string.char(l) end
      screen.poke(64 - g.w // 2, y - 12, g.w, g.h, table.concat(t))
    else
      screen.font_face(7)
      screen.font_size(12)
      ancho = screen.text_extents(nombre)
      screen.level(l)
      screen.move(64 - ancho / 2, y)
      screen.text(nombre)
    end
    if on then
      local dx = math.floor(1.5 * math.sin(now * 6) + 0.5)
      screen.level(15)
      screen.font_face(1)
      screen.font_size(8)
      screen.move(64 - ancho / 2 - 9 + dx, y - 3)
      screen.text(">")
      screen.move(64 + ancho / 2 + 5 - dx, y - 3)
      screen.text("<")
    end
  end
  screen.update()
end

local function tick(dt)
  for k, v in pairs(pulse) do pulse[k] = math.max(0, v - 1) end
  preset_flash = math.max(0, preset_flash - 1)
  mode_flash = math.max(0, mode_flash - 1)
  wmode_flash = math.max(0, wmode_flash - 1)
  hold_flash = math.max(0, hold_flash - 1)
  auto_flash = math.max(0, auto_flash - 1)
  verso_flash = math.max(0, verso_flash - 1)
  paso_flash = math.max(0, paso_flash - dt * 4)
  flash = math.max(0, flash - dt * 3)
end

local eco_timer = 0
local cara_t0 = nil
function redraw()
  local now = util.time()
  if splash_start then
    if pv("wmode") == 3 and #verso == 0 then nuevo_verso() end
    local e = now - splash_start
    if e < uma_intro.DUR then
      uma_intro.render(e)
      screen.update()
      return
    end
    e = e - uma_intro.DUR
    local t1 = SPLASH_IN
    local t2 = t1 + SPLASH_HOLD
    local t3 = t2 + SPLASH_FADE
    if e < t1 then draw_splash(e / SPLASH_IN) return
    elseif e < t2 then draw_splash(1) return
    elseif e < t3 then draw_splash(1 - (e - t2) / SPLASH_FADE) return
    else splash_start = nil end
  end
  if eligiendo then return draw_idiomas(now) end
  local dt = last_t and math.min(0.2, now - last_t) or 1 / 30
  last_t = now
  tick(dt)
  eco_timer = eco_timer + dt
  if eco_timer > 1 then eco_timer = 0; update_eco_time() end
  -- voces que ya terminaron
  for id, v in pairs(voces) do
    local _, done = cabezal(v, now)
    if done or now - v.t0 > 30 then voces[id] = nil end
  end
  -- la cara aparece con un fundido después de la presentación
  cara_t0 = cara_t0 or now
  local a = math.min(1, (now - cara_t0) / 0.8)

  screen.clear()
  draw_cara(now, a, dt)
  draw_subtitulo()
  draw_info(now)
  draw_panel(now)
  screen.update()
end
