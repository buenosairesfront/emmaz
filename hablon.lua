-- Hablon
-- U-MA: una voz humana (IA) que dice y canta tus palabras.
--
-- Las palabras están en lib/palabras.lua. La voz (Piper "daniela", de
-- Argentina) se genera en la Mac con tools/generar.sh: la norns solo toca
-- las grabaciones y las transforma.
--
-- SING: cada nota MIDI canta la palabra afinada en esa nota. La vocal final
--   se sostiene mientras la tecla está apretada; al soltar, la última
--   consonante. Acordes: las notas que llegan juntas cantan la misma palabra.
-- POEM: arma versos al azar (gramática de J. L. Bixen) y cada nota canta la
--   palabra siguiente del verso; al terminar, empieza otro.
-- SPEAK: la palabra tal cual la dice la voz (la nota la acelera o la frena).
--
-- Controles (los de la familia Chordex):
--   E1: palabra                  K3 + E1: preset
--   E2: elige fader              K3 + E2: hall
--   E3: ajusta fader             K3 + E3: palabra (NEXT/FIXED/RANDOM/POEM)
--   K2: PLAY / STOP: dice o canta sin parar, a tempo (con POEM, poesía
--       infinita). La melodía sale de cada palabra dentro de la escala.
--       Tempo: el de la norns, o el MIDI clock con sync = midi (start y
--       stop del MIDI también arrancan y frenan).
--   K3 mantenido (sin girar nada): SING / SPEAK
--   K1 mantenido: retener on/off
--   faders: garganta, velocidad de pronunciación, vibrato, glide, aire, coro, robot, roto, brillo,
--           eco, ataque

engine.name = "Hablon"

local musicutil = require "musicutil"
local ext = include("lib/chordex_ext")
local IDX = include("lib/indice")
local W = IDX.palabras
local NIV = IDX.niveles
local SR = IDX.sr
local poema = include("lib/poema")
local POR_TXT = {}
for i, e in ipairs(W) do POR_TXT[e.txt] = i end

local note_names = {"C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"}
local VOICE_MODES = {"SING", "SPEAK"}
local WORD_MODES = {"NEXT", "FIXED", "RANDOM", "POEM"}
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
  {id = "vib",      name = "VIBRATO", min = 0,  max = 1, step = 0.02},
  {id = "glide",    name = "GLIDE",   min = 0,  max = 1, step = 0.02},
  {id = "aire",     name = "BREATH",  min = 0,  max = 1, step = 0.02},
  {id = "coro",     name = "CHORUS",  min = 0,  max = 1, step = 0.02},
  {id = "robot",    name = "ROBOT",   min = 0,  max = 1, step = 0.02},
  {id = "roto",     name = "CRUSH",   min = 0,  max = 1, step = 0.02},
  {id = "brillo",   name = "BRIGHT",  min = 0,  max = 1, step = 0.02},
  {id = "eco",      name = "ECHO",    min = 0,  max = 1, step = 0.02},
  {id = "atk",      name = "ATTACK",  min = 0,  max = 1, step = 0.02},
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
local seq = 1            -- la siguiente en modo NEXT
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
local k3_held, k3_turned, k3_press = false, false, nil
local K3_LONG = 0.5
local flash = 0
local last_t = nil

local function pv(id) return params:get(id) end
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
  if m == 1 then
    w = seq
    seq = seq % #W + 1
  elseif m == 2 then
    w = cur
  elseif m == 4 then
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

local function paso()
  local div = PASO_DIV[pv("pdiv")]
  local fin_verso = pv("wmode") == 4 and #verso > 0 and vpos > #verso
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

local function set_play(on)
  if on == playing then return end
  playing = on
  if play_clock then clock.cancel(play_clock); play_clock = nil end
  if on then
    resto = 0
    play_clock = clock.run(function()
      while true do
        clock.sync(PASO_DIV[pv("pdiv")])
        paso()
      end
    end)
  else
    if auto_v then suelta(auto_v); auto_v = nil end
  end
end

local function midi_event(data)
  local msg = midi.to_msg(data)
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
  params:set("atk", p.a); params:set("space", p.h)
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
  params:add_separator("hablon", "HABLON")
  params:add_number("midi_channel", "MIDI channel (0=all)", 0, 16, 1)
  local pn = {}
  for i, p in ipairs(PRESETS) do pn[i] = p.n end
  params:add_option("preset", "preset", pn, 1)
  params:set_action("preset", function() if not loading then load_preset() end end)
  params:add_option("vmode", "voice", VOICE_MODES, 1)
  params:add_option("wmode", "word", WORD_MODES, 1)
  params:set_action("wmode", function(v) if v == 4 and not loading then nuevo_verso() end end)
  params:add_number("word", "word number", 1, #W, 1)
  params:set_action("word", function(v) cur = v; seq = v; shown = v end)
  params:add_option("poly", "voices", {"poly", "mono"}, 1)
  params:add_number("oct", "octave", -2, 2, 0)
  params:add_number("tono", "transpose", -12, 12, 0)
  params:add_control("velsens", "velocity", controlspec.new(0, 1, "lin", 0, 0.6, ""))

  params:add_separator("hablon_play", "PLAY (K2)")
  params:add_option("sync", "sync", {"internal", "midi"}, 1)
  params:set_action("sync", function(v) params:set("clock_source", v) end)
  params:add_option("pdiv", "step", PASO_NAMES, 2)
  params:add_control("gate", "gate", controlspec.new(0.1, 1, "lin", 0, 0.85, ""))
  params:add_number("pausa", "rest between verses", 0, 8, 2)
  params:add_number("root", "root note", 40, 72, 57, function(p) return musicutil.note_num_to_name(p:get(), true) end)
  local sci = 1
  for i, n in ipairs(SCALE_NAMES) do if n == "Minor Pentatonic" then sci = i end end
  params:add_option("scale", "scale", SCALE_NAMES, sci)
  params:add_number("range", "melody range (notes)", 1, 12, 7)

  params:add_separator("hablon_voz", "VOICE")
  ctl("garganta", "throat (formant)", -1, 1, d.g, "", function() end)
  params:add_control("speed", "speed (pronunciation)", controlspec.new(0.4, 2.5, "exp", 0, 1, "x"))
  params:set_action("speed", function(v) engine.speed(v) end)
  ctl("vib", "vibrato", 0, 1, d.v, "", function(v) engine.vib(v) end)
  ctl("glide", "glide", 0, 1, d.gl, "s", function(v) engine.glide(v * 0.6) end)
  ctl("aire", "breath", 0, 1, d.ai, "", function(v) engine.aire(v) end)
  ctl("atk", "attack", 0, 1, d.a, "", function(v) engine.atk(0.003 + v * v * 0.8) end)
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
  ctl("space", "hall", 0, 1, d.h, "", function(v) engine.hall(v) end)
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

local function skip_splash()
  if splash_start and util.time() - splash_start < uma_intro.DUR then uma_sound.sound_off() end
  splash_start = nil
end

function init()
  engine.cargar(norns.state.path .. "audio")
  midi_in = {}
  for i = 1, #midi.vports do
    midi_in[i] = midi.connect(i)
    midi_in[i].event = midi_event
  end

  fuente_previa = params:get("clock_source")
  add_params()
  ext.add_params()
  STATE_FILE = norns.state.data .. "estado.pset"
  local fresh = not util.file_exists(STATE_FILE)
  loading = true
  if not fresh then params:read(STATE_FILE) end
  params:bang()
  loading = false
  update_eco_time()

  uma_sound.sound_on(norns.state.path .. "lib/uma_particles.wav")
  splash_start = util.time()
  screen_metro = metro.init(function() redraw() end, 1 / 24, -1)
  screen_metro:start()
  if fresh then params:set("clock_tempo", 50) end
  clock.transport.start = function() if pv("sync") == 2 then set_play(true) end end
  clock.transport.stop = function() if pv("sync") == 2 then set_play(false) end end
  ext.init{
    rings = {"garganta", "vib", "coro", "space"},
    env = function() return 0.003 + pv("atk") ^ 2 * 0.8, 0.1, 1, 0.2 end,
    beat = beat_seconds, on = on_note_on, off = on_note_off,
    level = function() return flash end,
  }
end

function cleanup()
  set_play(false)
  ext.cleanup()
  if fuente_previa then params:set("clock_source", fuente_previa) end
  if STATE_FILE then params:write(STATE_FILE, "hablon") end
end

local function nudge(p, d)
  params:set(p.id, util.clamp(pv(p.id) + d * p.step, p.min, p.max))
end

function enc(n, d)
  if splash_start or not params.lookup["preset"] then return end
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
      params:set("space", util.clamp(pv("space") + d * 0.01, 0, 1))
      bump("space")
    else
      focus_index = ((focus_index - 1 + dir) % #P) + 1
      bump(P[focus_index].id)
      fader_flash = PULSE * 1.5
    end
  elseif n == 3 then
    if k3_held then
      k3_turned = true
      params:set("wmode", util.clamp(pv("wmode") + dir, 1, #WORD_MODES))
      wmode_flash = PULSE * 2
    else
      nudge(P[focus_index], d)
      fader_flash = PULSE * 1.5
      bump(P[focus_index].id)
    end
  end
end

function key(n, z)
  if not params.lookup["preset"] then return end
  if n == 1 then
    if z == 1 then
      if splash_start then skip_splash() end
      set_hold(not hold_on)
    end
  elseif n == 2 then
    if splash_start then if z == 0 then skip_splash() end return end
    if z == 1 then set_play(not playing) end
  elseif n == 3 then
    k3_held = (z == 1)
    if z == 1 and splash_start then skip_splash() end
    if z == 1 then
      k3_turned = false
      local press = util.time()
      k3_press = press
      clock.run(function()
        clock.sleep(K3_LONG)
        if k3_held and not k3_turned and k3_press == press then
          params:set("vmode", 3 - pv("vmode"))
          mode_flash = PULSE * 2
        end
      end)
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

local function draw_word(now)
  local e = W[shown]
  -- la palabra
  screen.font_face(7)
  local size = 15
  screen.font_size(size)
  local w = screen.text_extents(e.txt)
  while w > 118 and size > 9 do
    size = size - 1
    screen.font_size(size)
    w = screen.text_extents(e.txt)
  end
  local lv = 11 + math.floor(4 * flash + 0.5)
  screen.level(lv)
  screen.move(CX - w / 2, pv("wmode") == 4 and 30 or 27)
  screen.text(e.txt)

  -- la silueta de la palabra (24 barritas verticales) y los cabezales
  local played = 0
  local sost = false
  for id, v in pairs(voces) do
    local p, done, enloop = cabezal(v, now)
    if done or now - v.t0 > 30 then
      voces[id] = nil
    elseif v.w == shown then
      played = math.max(played, p)
      if enloop and not v.rel then sost = true end
    end
  end
  local x0 = CX - 24 * 2
  for i, h in ipairs(e.sil) do
    local hh = math.max(1, math.floor(h / 15 * 9 + 0.5))
    local x = x0 + (i - 1) * 4
    local on = (i - 0.5) / 24 <= played
    screen.level(on and 15 or 7)
    screen.rect(x, 42 - hh, 2, hh * 2 - 1)
    screen.fill()
  end
  if sost then
    -- la vocal sostenida: un puntito que late en el cabezal
    local x = x0 + math.floor(played * 24) * 4
    screen.level(10 + math.floor(5 * math.sin(now * 12)))
    screen.rect(x - 1, 53, 4, 2)
    screen.fill()
  end
end

-- el verso del modo POEM, arriba de la palabra: la que suena brilla
local function draw_verso()
  if pv("wmode") ~= 4 or #verso == 0 then return end
  screen.font_face(5)
  screen.font_size(8)
  local actual = vpos - 1
  local xs, x = {}, 0
  for i, w in ipairs(verso) do
    xs[i] = x
    x = x + screen.text_extents(W[w].txt) + 4
  end
  local total = x - 4
  local off
  if total <= 124 then
    off = CX - total / 2
  else
    -- verso largo: se corre para que la palabra actual quede a la vista
    local i = util.clamp(actual, 1, #verso)
    local cx = xs[i] + screen.text_extents(W[verso[i]].txt) / 2
    off = util.clamp(CX - cx, 126 - total, 2)
  end
  for i, w in ipairs(verso) do
    local lv = i == actual and 15 or (i < actual and 6 or 9)
    if verso_flash > 0 and i ~= actual then lv = math.max(3, 9 - verso_flash // 2) end
    screen.level(lv)
    screen.move(off + xs[i], 14)
    screen.text(W[w].txt)
  end
end

local function draw_top()
  screen.font_face(1)
  screen.font_size(8)
  screen.level(mode_flash > 0 and 15 or 6)
  screen.move(0, 6)
  screen.text(VOICE_MODES[pv("vmode")])
  screen.level(wmode_flash > 0 and 15 or 6)
  screen.move_rel(5, 0)
  screen.text(WORD_MODES[pv("wmode")])
  screen.level(pl("word") > 0 and 15 or 5)
  screen.move(110, 6)
  screen.text_right(string.format("%02d", shown))
  screen.level(4 + math.floor(pl("word") * 11))
  screen.move(110, 6)
  screen.text("/" .. #W)
  if hold_on then
    screen.level(12)
    screen.move(CX + 2, 1); screen.line(CX + 5, 4); screen.line(CX + 2, 7); screen.line(CX - 1, 4)
    screen.close(); screen.fill()
  end
end

local function draw_faders()
  for i, p in ipairs(P) do
    local x = 3 + (i - 1) * 3
    local focused = (focus_index == i)
    local pp = pl(p.id)
    local v = (pv(p.id) - p.min) / (p.max - p.min)
    local cy = math.floor(63 - v * 6 + 0.5)
    screen.level(focused and 15 or math.floor(6 + 9 * pp))
    screen.rect(x - (focused and 1 or 0), cy - 1, focused and 3 or 2, 2)
    screen.fill()
  end
  -- preset abajo a la derecha
  screen.font_face(1)
  screen.font_size(8)
  screen.level(preset_flash > 0 and 15 or 5)
  screen.move(127, 63)
  screen.text_right(PRESETS[pv("preset")].n)
  -- play / stop y el tempo
  local px = 38
  if playing then
    screen.level(10 + math.floor(5 * paso_flash))
    screen.move(px, 57); screen.line(px + 5, 60); screen.line(px, 63); screen.close(); screen.fill()
  else
    screen.level(6)
    screen.rect(px, 58, 5, 5); screen.fill()
  end
  screen.level(playing and 12 or 5)
  screen.move(px + 8, 63)
  screen.text(string.format("%d", math.floor(clock.get_tempo() + 0.5)) .. (pv("sync") == 2 and " MIDI" or ""))
end

local function text_box(txt, a, y)
  screen.font_face(1)
  screen.font_size(8)
  local w = screen.text_extents(txt)
  screen.level(0)
  screen.rect(CX - w / 2 - 3, y - 6, w + 6, 11)
  screen.fill()
  screen.level(math.floor(15 * a))
  screen.move(CX - w / 2, y + 2)
  screen.text(txt)
end

local function draw_overlays()
  if fader_flash > 0 then
    local p = P[focus_index]
    local v = pv(p.id)
    local txt = p.name .. " " .. (p.id == "speed" and string.format("x%.2f", v) or p.min < 0 and string.format("%+d", math.floor(v * 6 + 0.5 * (v >= 0 and 1 or -1)))
      or string.format("%02d", math.floor(v * 99 + 0.5)))
    text_box(txt, 1, 58)
  elseif k3_held and pl("space") > 0 then
    text_box("HALL " .. string.format("%02d", math.floor(pv("space") * 99 + 0.5)), 1, 58)
  end
end

-- ---- presentación: HABLON en bloques, con la boca que habla ----
local LETRAS = {
  {"#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"},
  {".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"},
  {"####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."},
  {"#....", "#....", "#....", "#....", "#....", "#....", "#####"},
  {".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."},
  {"#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"},
}

local function draw_splash(alpha)
  screen.clear()
  local t = util.time()
  local S, x0, y0 = 3, 9, 14
  screen.level(math.floor(15 * alpha))
  for li, L in ipairs(LETRAS) do
    local lx = x0 + (li - 1) * 19
    -- cada letra salta un poco, como sílabas
    local dy = math.floor(1.5 * math.max(0, math.sin(t * 9 - li * 0.9)) + 0.5)
    for r = 1, 7 do
      local row = L[r]
      for c = 1, 5 do
        if row:sub(c, c) == "#" then screen.rect(lx + (c - 1) * S, y0 + (r - 1) * S - dy, S, S) end
      end
    end
  end
  screen.fill()
  -- la onda de una voz debajo
  for i = 0, 31 do
    local x = 17 + i * 3
    local h = math.floor(math.abs(math.sin(i * 0.7 + t * 5) * math.sin(i * 0.23 - t * 2)) * 6 * alpha + 0.5)
    screen.level(math.floor(9 * alpha))
    screen.rect(x, 48 - h, 1, h * 2 + 1)
  end
  screen.fill()
  screen.update()
end

local function tick(dt)
  for k, v in pairs(pulse) do pulse[k] = math.max(0, v - 1) end
  fader_flash = math.max(0, fader_flash - 1)
  preset_flash = math.max(0, preset_flash - 1)
  mode_flash = math.max(0, mode_flash - 1)
  wmode_flash = math.max(0, wmode_flash - 1)
  hold_flash = math.max(0, hold_flash - 1)
  verso_flash = math.max(0, verso_flash - 1)
  paso_flash = math.max(0, paso_flash - dt * 4)
  flash = math.max(0, flash - dt * 3)
end

local eco_timer = 0
function redraw()
  local now = util.time()
  if splash_start then
    if pv("wmode") == 4 and #verso == 0 then nuevo_verso() end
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
  local dt = last_t and math.min(0.2, now - last_t) or 1 / 24
  last_t = now
  tick(dt)
  eco_timer = eco_timer + dt
  if eco_timer > 1 then eco_timer = 0; update_eco_time() end

  screen.clear()
  draw_top()
  draw_verso()
  draw_word(now)
  draw_faders()
  draw_overlays()
  screen.update()
end
