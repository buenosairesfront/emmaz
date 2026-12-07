// Engine_Hablon.sc
// Hablon (U-MA): una voz humana de IA que dice y canta palabras.
//
// Las palabras vienen grabadas (las genera tools/generar.py en la Mac con la
// voz de IA Piper "daniela"): no hay síntesis de voz en la norns, solo se
// tocan y se transforman.
//
// Buffers: 10 = frases.wav (versos enteros, si existe)
// Buffers: 0 = habla (cada palabra tal cual), 1..9 = canto afinado en 9
// notas (E3 .. E5 cada 3 semitonos). En el canto cada palabra tiene:
//   st cabeza -> ls ... le loop de la vocal (se sostiene mientras la tecla
//   está apretada) -> ts cola (la última consonante) -> en fin
//
// Voces:
//   \hab_canto  cabeza, vocal en loop mientras gate, al soltar la cola
//   \hab_lee    lee de a hasta b (habla, o palabras sin vocal)
// FX (\hab_fx): coro -> robot -> roto -> brillo -> eco -> hall -> limitador
//
// Comandos:
//   cargar  dir                         carga habla.wav y canto_NN.wav
//   canto   id buf st ls le ts en rate rate0 vel pan
//   lee     id buf a b rate rate0 vel pan
//   suelta  id                          (en lee: corta si "cortar" > 0)
//   afina   id rate                     la voz que suena pasa a otra nota (desliza)
//   todo_suelta
//   atk vib glide aire cortar  (voz)    coro robot roto brillo reso eco
//   ecot ecofb hall gain       (fx)
//   speed                      velocidad de pronunciación (0.4..2.5); si no
//                              es 1 se usan las versiones granulares:
//   \hab_canto_g  igual que \hab_canto pero en granos sincronizados con la
//                 nota (PSOLA): el tiempo avanza a "speed" sin cambiar altura
//   \hab_lee_g    habla en granos (la entonación natural, otro tempo)

Engine_Hablon : CroneEngine {

  var bufs, voces, bus, fx, vg;
  var p_atk = 0.005, p_vib = 0.2, p_glide = 0, p_aire = 0, p_cortar = 0, p_speed = 1;

  *new { arg context, doneCallback; ^super.new(context, doneCallback); }

  alloc {
    var s = context.server;
    bufs = Array.newClear(11);
    voces = Dictionary.new;
    bus = Bus.audio(s, 2);
    vg = Group.head(context.xg);

    SynthDef(\hab_canto, {
      arg out = 0, buf = 0, st = 0, ls = 0, le = 1, ts = 0, en = 1,
          rate = 1, rate0 = 1, glide = 0, gate = 1, vel = 0.8, pan = 0,
          atk = 0.005, vib = 0.2, aire = 0;
      var bsr = BufSampleRate.ir(buf);
      var gl = EnvGen.kr(Env([0, 0, 1], [0, glide.max(0.001)], [0, -3]));
      var vibEnv = EnvGen.kr(Env([0, 0, 1], [0.22, 0.35], [0, 2]));
      var vibr = 2 ** (SinOsc.kr(5.4 + LFNoise1.kr(0.7, 0.4)) * vib * 0.7 * vibEnv / 12);
      var r = rate0 * ((Lag.kr(rate, 0.09) / rate0) ** gl) * vibr;   // afina: la nota se mueve deslizando
      var t = Sweep.ar(0, r * bsr);
      var headLen = ls - st;
      var loopLen = (le - ls).max(2);
      var inLoop = t >= headLen;
      var posA = Select.ar(inLoop, [st + t, ls + ((t - headLen) % loopLen)]);
      var released = K2A.ar(gate <= 0);
      var tRel = Latch.ar(t, released);
      var tb = tRel.max(headLen);
      var tailX = t - tb;
      var tailOn = released * (tailX >= 0);
      var posT = ts + tailX.max(0);
      var xf = (tailX / (0.018 * bsr)).clip(0, 1) * tailOn;
      var sig = (BufRd.ar(1, buf, posA, 0, 4) * (1 - xf)) + (BufRd.ar(1, buf, posT, 0, 4) * xf);
      var amp = Amplitude.ar(sig, 0.004, 0.06);
      // aire: soplido que sigue a la voz
      sig = sig + (BPF.ar(WhiteNoise.ar, 3200, 1.4) * amp * aire * 1.6);
      sig = sig * EnvGen.kr(Env([0, 1], [atk])) * vel;
      FreeSelf.kr(A2K.kr(tailOn * (posT >= en)));
      Out.ar(out, Pan2.ar(sig, pan));
    }).add;

    SynthDef(\hab_lee, {
      arg out = 0, buf = 0, a = 0, b = 1, rate = 1, rate0 = 1, glide = 0,
          gate = 1, cortar = 0, vel = 0.8, pan = 0, atk = 0.005, vib = 0.2, aire = 0;
      var bsr = BufSampleRate.ir(buf);
      var gl = EnvGen.kr(Env([0, 0, 1], [0, glide.max(0.001)], [0, -3]));
      var vibEnv = EnvGen.kr(Env([0, 0, 1], [0.22, 0.35], [0, 2]));
      var vibr = 2 ** (SinOsc.kr(5.4) * vib * 0.7 * vibEnv / 12);
      var r = rate0 * ((Lag.kr(rate, 0.09) / rate0) ** gl) * vibr;   // afina: la nota se mueve deslizando
      var pos = a + Sweep.ar(0, r * bsr);
      var sig = BufRd.ar(1, buf, pos.min(b), 0, 4);
      var amp = Amplitude.ar(sig, 0.004, 0.06);
      var g = Select.kr(cortar > 0, [1, gate]);
      // se apaga suave en los últimos 20 ms antes de b (sin corte seco)
      var fin = ((b - pos) / (0.02 * bsr)).clip(0, 1);
      sig = sig + (BPF.ar(WhiteNoise.ar, 3200, 1.4) * amp * aire * 1.6);
      sig = sig * EnvGen.kr(Env.asr(atk, 1, 0.08), g, doneAction: 2) * vel * fin;
      FreeSelf.kr(A2K.kr(pos >= b));
      Out.ar(out, Pan2.ar(sig, pan));
    }).add;

    SynthDef(\hab_canto_g, {
      arg out = 0, buf = 0, st = 0, ls = 0, le = 1, ts = 0, en = 1, lvhz = 220,
          rate = 1, rate0 = 1, glide = 0, gate = 1, vel = 0.8, pan = 0,
          atk = 0.005, vib = 0.2, aire = 0, speed = 1;
      var bsr = BufSampleRate.ir(buf);
      var frames = BufFrames.ir(buf);
      var per = bsr / lvhz;
      var gl = EnvGen.kr(Env([0, 0, 1], [0, glide.max(0.001)], [0, -3]));
      var vibEnv = EnvGen.kr(Env([0, 0, 1], [0.22, 0.35], [0, 2]));
      var vibr = 2 ** (SinOsc.kr(5.4 + LFNoise1.kr(0.7, 0.4)) * vib * 0.7 * vibEnv / 12);
      var r = rate0 * ((Lag.kr(rate, 0.09) / rate0) ** gl) * vibr;   // afina: la nota se mueve deslizando
      var hz = lvhz * r;
      var trig = Impulse.ar(hz);
      var t = Sweep.ar(0, speed * bsr);
      var headLen = ls - st;
      var loopLen = (le - ls).max(2);
      var posA = Select.ar(t >= headLen, [st + t, ls + ((t - headLen) % loopLen)]);
      var released = K2A.ar(gate <= 0);
      var tRel = Latch.ar(t, released);
      var tb = tRel.max(headLen);
      var tailX = t - tb;
      var tailOn = released * (tailX >= 0);
      var posT = ts + tailX.max(0);
      var xf = (tailX / (0.018 * bsr)).clip(0, 1) * tailOn;
      // cada grano arranca en la misma fase del período (todos suman en fase)
      var snap = { |p| ((p / per).round * per) / frames };
      var gd = 2 / hz;
      var sig = (GrainBuf.ar(1, trig, gd, buf, r, snap.(posA), 2) * (1 - xf))
        + (GrainBuf.ar(1, trig, gd, buf, r, snap.(posT), 2) * xf);
      var amp = Amplitude.ar(sig, 0.004, 0.06);
      sig = sig + (BPF.ar(WhiteNoise.ar, 3200, 1.4) * amp * aire * 1.6);
      sig = sig * EnvGen.kr(Env([0, 1], [atk])) * vel;
      FreeSelf.kr(A2K.kr(tailOn * (posT >= en)));
      Out.ar(out, Pan2.ar(sig, pan));
    }).add;

    SynthDef(\hab_lee_g, {
      arg out = 0, buf = 0, a = 0, b = 1, rate = 1, rate0 = 1, glide = 0,
          gate = 1, cortar = 0, vel = 0.8, pan = 0, atk = 0.005, vib = 0.2, aire = 0, speed = 1;
      var bsr = BufSampleRate.ir(buf);
      var frames = BufFrames.ir(buf);
      var gl = EnvGen.kr(Env([0, 0, 1], [0, glide.max(0.001)], [0, -3]));
      var vibEnv = EnvGen.kr(Env([0, 0, 1], [0.22, 0.35], [0, 2]));
      var vibr = 2 ** (SinOsc.kr(5.4) * vib * 0.7 * vibEnv / 12);
      var r = rate0 * ((Lag.kr(rate, 0.09) / rate0) ** gl) * vibr;   // afina: la nota se mueve deslizando
      var pos = a + Sweep.ar(0, speed * bsr);
      // granos de 45 ms, 4 superpuestos, con un poco de desorden para que
      // no zumben
      var trig = Impulse.ar(88 + LFNoise1.kr(30, 10));
      // ningún grano lee más allá de b: antes, al final del verso los granos
      // quedaban repitiendo el mismo punto (que ya traía el comienzo del
      // verso siguiente) y la voz se cortaba de golpe = "contracción"
      var tope = b - ((0.045 * r + 0.003) * bsr);
      var sig = GrainBuf.ar(1, trig, 0.045, buf, r,
        (pos.min(tope) + LFNoise1.ar(40, 0.002 * bsr)) / frames, 2) * 0.62;
      var amp = Amplitude.ar(sig, 0.004, 0.06);
      var g = Select.kr(cortar > 0, [1, gate]);
      // y se apaga suave en los últimos 30 ms antes del tope
      var fin = ((tope - pos) / (0.03 * bsr)).clip(0, 1).lag(0.01);
      sig = sig + (BPF.ar(WhiteNoise.ar, 3200, 1.4) * amp * aire * 1.6);
      sig = sig * EnvGen.kr(Env.asr(atk, 1, 0.08), g, doneAction: 2) * vel * fin;
      FreeSelf.kr(A2K.kr(pos >= (b + (0.03 * bsr))));
      Out.ar(out, Pan2.ar(sig, pan));
    }).add;

    SynthDef(\hab_fx, {
      arg in = 0, out = 0, coro = 0, robot = 0, roto = 0, brillo = 0.85, reso = 0.1,
          eco = 0, ecot = 0.45, ecofb = 0.35, hall = 0.15, gain = 1, ancho = 0.7;
      var sig = In.ar(in, 2);
      var mono = Mix(sig) * 0.5;
      var ch, rb, crushed, fb, e, wet, cut, lado;
      // coro: tres copias que se corren un poco en tiempo y afinación
      ch = Array.fill(3, { |i|
        DelayC.ar(mono, 0.06, 0.012 + (i * 0.009) + SinOsc.kr(0.23 + (i * 0.17), i * 2, 0.0035))
      });
      ch = [ch[0] + (ch[2] * 0.6), ch[1] + (ch[2] * 0.6)] * 0.6;
      sig = sig + (ch * coro * 1.2);
      // robot: peine metálico + un poco de modulación en anillo
      rb = CombC.ar(sig, 0.03, 1 / 95, 0.08) + (sig * SinOsc.ar(47, 0, 0.6));
      sig = XFade2.ar(sig, rb * 0.8, robot * 2 - 1);
      // roto: baja la frecuencia de muestreo y los bits
      crushed = Latch.ar(sig, Impulse.ar(LinExp.kr(roto, 0, 1, 22000, 2500)));
      crushed = (crushed * (2 ** LinLin.kr(roto, 0, 1, 12, 3))).round / (2 ** LinLin.kr(roto, 0, 1, 12, 3));
      sig = XFade2.ar(sig, crushed, (roto.sqrt * 2) - 1);
      // brillo: pasa bajos resonante
      cut = LinExp.kr(brillo, 0, 1, 250, 18000).lag(0.05);
      sig = RLPF.ar(sig, cut, LinLin.kr(reso, 0, 1, 1, 0.2));
      // eco de cinta
      fb = LocalIn.ar(2);
      e = DelayC.ar(sig + (fb * ecofb), 2, ecot.lag(0.3) + SinOsc.kr(0.4, 0, 0.0015));
      e = LPF.ar(HPF.ar(e, 180), 4500);
      LocalOut.ar(e.reverse);
      sig = sig + (e * eco);
      // hall
      wet = FreeVerb2.ar(sig[0], sig[1], 1, 0.88, 0.55);
      sig = (sig * (1 - (hall * 0.5))) + (wet * hall * 1.3);
      // ancho: la voz salía igual en L y R (al centro). Con un cable TRS a
      // una entrada mono balanceada la consola resta L - R y la voz se
      // cancelaba (quedaba bajísima y con ruido; la reverb "la salvaba").
      // Se suma una copia difusa (allpass) en +L / -R: en estéreo la voz sigue
      // al centro con un poco de aire, en mono (L + R) no cambia nada, y en
      // L - R queda la voz entera.
      lado = Mix(sig) * 0.5;
      [0.0047, 0.0071, 0.0113, 0.0167].do({ |d| lado = AllpassN.ar(lado, 0.02, d, 0.09) });
      sig = sig + ([lado, lado.neg] * ancho);
      sig = Limiter.ar(LeakDC.ar(sig) * gain, 0.95);
      Out.ar(out, sig);
    }).add;

    s.sync;
    fx = Synth.after(vg, \hab_fx, [\in, bus, \out, context.out_b]);

    this.addCommand(\cargar, "s", { |msg|
      var dir = msg[1].asString;
      bufs.do({ |b| if(b.notNil, { b.free }) });
      bufs[0] = Buffer.read(s, dir ++ "/habla.wav");
      9.do({ |i|
        bufs[i + 1] = Buffer.read(s, dir ++ "/canto_" ++ (52 + (i * 3)) ++ ".wav");
      });
      // 10 = versos dichos de corrido (Hablon 2, AUTO POEM)
      if(File.exists(dir ++ "/frases.wav"), {
        bufs[10] = Buffer.read(s, dir ++ "/frases.wav");
      });
    });

    this.addCommand(\canto, "iiiiiiiffff", { |msg|
      var id = msg[1], b = bufs[msg[2]];
      if(b.notNil, {
        this.libera(id);
        voces[id] = Synth(if((p_speed - 1).abs > 0.01, \hab_canto_g, \hab_canto), [
          \out, bus, \buf, b, \st, msg[3], \ls, msg[4], \le, msg[5], \ts, msg[6], \en, msg[7],
          \rate, msg[8], \rate0, msg[9], \vel, msg[10], \pan, msg[11],
          \lvhz, (52 + ((msg[2] - 1) * 3)).midicps, \speed, p_speed,
          \glide, p_glide, \atk, p_atk, \vib, p_vib, \aire, p_aire], vg);
        this.vigila(id, voces[id]);
      });
    });

    this.addCommand(\lee, "iiiiffff", { |msg|
      var id = msg[1], b = bufs[msg[2]];
      if(b.notNil, {
        this.libera(id);
        voces[id] = Synth(if((p_speed - 1).abs > 0.01, \hab_lee_g, \hab_lee), [
          \out, bus, \buf, b, \a, msg[3], \b, msg[4],
          \rate, msg[5], \rate0, msg[6], \vel, msg[7], \pan, msg[8],
          \glide, p_glide, \atk, p_atk, \vib, p_vib, \aire, p_aire, \cortar, p_cortar,
          \speed, p_speed], vg);
        this.vigila(id, voces[id]);
      });
    });

    // la palabra que suena pasa a otra nota (canto sostenido con varias notas)
    this.addCommand(\afina, "if", { |msg|
      var v = voces[msg[1]];
      if(v.notNil, { v.set(\rate, msg[2]) });
    });

    this.addCommand(\suelta, "i", { |msg|
      var v = voces[msg[1]];
      if(v.notNil, { v.set(\gate, 0) });
    });
    this.addCommand(\todo_suelta, "", { voces.do({ |v| v.set(\gate, 0) }) });

    this.addCommand(\atk, "f", { |msg| p_atk = msg[1] });
    this.addCommand(\vib, "f", { |msg| p_vib = msg[1]; vg.set(\vib, p_vib) });
    this.addCommand(\glide, "f", { |msg| p_glide = msg[1] });
    this.addCommand(\aire, "f", { |msg| p_aire = msg[1]; vg.set(\aire, p_aire) });
    this.addCommand(\cortar, "f", { |msg| p_cortar = msg[1] });
    this.addCommand(\speed, "f", { |msg| p_speed = msg[1] });
    [\coro, \robot, \roto, \brillo, \reso, \eco, \ecot, \ecofb, \hall, \gain, \ancho].do({ |k|
      this.addCommand(k, "f", { |msg| fx.set(k, msg[1]) });
    });
  }

  // una voz que ya sonaba con el mismo id se apaga rápido
  libera { |id|
    var v = voces[id];
    if(v.notNil, { v.set(\gate, 0); voces.removeAt(id) });
  }

  vigila { |id, syn|
    syn.onFree({ if(voces[id] === syn, { voces.removeAt(id) }) });
  }

  free {
    voces.do({ |v| v.free });
    fx.free;
    vg.free;
    bus.free;
    bufs.do({ |b| if(b.notNil, { b.free }) });
  }
}
