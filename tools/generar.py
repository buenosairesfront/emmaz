"""Hablon: genera la voz de cada palabra de lib/palabras.lua (corre en la Mac).

  python tools/generar.py [es|de|ja]     (es si no se dice nada)

es: lib/palabras.lua -> audio/ y lib/indice.lua (como siempre)
de, ja: lib/<idioma>/palabras.lua -> audio/<idioma>/ y lib/<idioma>/indice.lua

Salida (en hablon/audio/ y hablon/lib/indice.lua):
  habla.wav           cada palabra tal cual la dice la voz de IA (Piper)
  canto_NN.wav        cada palabra afinada en la nota MIDI NN (WORLD), con la
                      vocal final preparada para sostenerse en loop
  lib/indice.lua      dónde empieza y termina cada palabra en esos archivos

Todas las palabras van una detrás de otra en cada archivo y en el mismo lugar
en todos los canto_NN (solo cambia el largo del loop, que depende de la nota).
"""
import json, re, sys
from pathlib import Path

import numpy as np
import pyworld as pw
import soundfile as sf
from piper import PiperVoice, SynthesisConfig
from pronuncia import texto

RAIZ = Path(__file__).resolve().parent.parent
VOCES = Path(__file__).resolve().parent / "voces"
# idioma: voz de Piper, hablante (None = única) y punto final
IDIOMAS = {
    "es": dict(voz="es_AR-daniela-high", spk=None, fin="."),
    "de": dict(voz="de_DE-kerstin-medium", spk=None, fin="."),
    "ja": dict(voz="ja_JP-hi_fi_captain-medium", spk=0, fin="。"),   # 0 = mujer
}
LANG = sys.argv[1] if len(sys.argv) > 1 and sys.argv[1] in IDIOMAS else "es"
CONF = IDIOMAS[LANG]
VOZ = VOCES / (CONF["voz"] + ".onnx")
LIB = RAIZ / "lib" if LANG == "es" else RAIZ / "lib" / LANG
AUDIO = RAIZ / "audio" if LANG == "es" else RAIZ / "audio" / LANG
# para dibujar la boca en japonés: fonemas de Piper -> letras latinas
PROSODIA = set("↑↓#,.?^$_ ")
A_LATIN = {"ɸ": "f", "ɯ": "u", "ɾ": "r", "ʔ": "", "j": "y", "ɕ": "sh", "ʑ": "j",
           "ɲ": "n", "ŋ": "n", "ɴ": "n", "ç": "h", "ʲ": "y", "ː": ""}
NIVELES = list(range(52, 77, 3))   # E3 .. E5 cada 3 semitonos (9 notas)
FP = 5.0                           # milisegundos por cuadro de WORLD
LOOP_S = 0.32                      # largo del loop de la vocal sostenida
ESTIRA_VOCAL = 1.7                 # canto: las vocales de antes de la última, más largas
REFUERZO_CONS = 2.0                # canto: consonantes sordas +3 dB (se entienden mejor)
HUECO = 0.02                       # silencio entre palabras en los archivos


def leer_palabras():
    txt = (LIB / "palabras.lua").read_text(encoding="utf-8")
    txt = re.sub(r"--[^\n]*", "", txt)
    return re.findall(r'"([^"]+)"', txt)


def recortar(x, sr):
    """saca el silencio de las puntas (con un margen chico)"""
    win = int(sr * 0.01)
    e = np.sqrt(np.convolve(x * x, np.ones(win) / win, mode="same"))
    umbral = max(e.max() * 0.02, 1e-4)
    on = np.where(e > umbral)[0]
    if len(on) == 0:
        return x
    a = max(0, on[0] - int(sr * 0.015))
    b = min(len(x), on[-1] + int(sr * 0.04))
    return x[a:b]


def fundido(x, sr, ms=6):
    n = min(len(x) // 2, int(sr * ms / 1000))
    r = np.linspace(0, 1, n)
    x = x.copy()
    x[:n] *= r
    x[-n:] *= r[::-1]
    return x


def nivelar(x, rms=0.12, pico=0.89):
    """misma sonoridad para todas las palabras"""
    r = np.sqrt(np.mean(x * x)) + 1e-9
    x = x * (rms / r)
    p = np.abs(x).max()
    return x * (pico / p) if p > pico else x


def mascara_vocal(f0, sp, ap):
    """cuadros que son vocal de verdad: periódicos y con cuerpo en los graves"""
    ener = 10 * np.log10(sp[:, 3:47].sum(axis=1) + 1e-12)
    ener = np.convolve(ener, np.ones(3) / 3, mode="same")
    aper = ap[:, 3:47].mean(axis=1)
    return (f0 > 0) & (aper < 0.25) & (ener > ener.max() - 15), ener


def punto_vocal(f0, sp, ap):
    """el cuadro de la última vocal donde se sostiene el canto"""
    voc, ener = mascara_vocal(f0, sp, ap)
    if voc.sum() < 3:
        return None
    idx = np.where(voc)[0]
    fin = idx[-1]
    ini = fin
    while ini - 1 >= 0 and voc[ini - 1]:
        ini -= 1
    # dentro de la última vocal, el cuadro más fuerte de su segunda mitad
    desde = ini + (fin - ini) // 3
    c = desde + int(np.argmax(ener[desde:fin + 1]))
    return int(np.clip(c, ini, fin)), ini


def dicción_cantada(f0, sp, ap, ini):
    """como canta alguien que se hace entender: las vocales (antes de la última,
    que se sostiene aparte) duran más y las consonantes sordas suenan más"""
    voc, ener = mascara_vocal(f0, sp, ap)
    sordas = (f0 <= 0) & (ener > ener.max() - 40)
    sp = np.where(sordas[:, None], sp * REFUERZO_CONS, sp)
    n = len(f0)
    pos, p = [], 0.0
    while p < n - 1e-6:
        pos.append(p)
        i = int(p)
        p += 1 / ESTIRA_VOCAL if (i < ini and voc[i]) else 1.0
    pos = np.array(pos)
    lo = np.floor(pos).astype(int)
    hi = np.minimum(lo + 1, n - 1)
    fr = (pos - lo)[:, None]
    sp2 = np.exp(np.log(sp[lo] + 1e-16) * (1 - fr) + np.log(sp[hi] + 1e-16) * fr)
    ap2 = ap[lo] * (1 - fr) + ap[hi] * fr
    f02 = np.where((f0[lo] > 0) & (f0[hi] > 0), f0[lo] * (1 - fr[:, 0]) + f0[hi] * fr[:, 0], f0[lo])
    nuevo = lambda k: int(np.searchsorted(pos, k))       # cuadro viejo -> nuevo
    return f02, sp2, ap2, nuevo


def preparar_canto(x, sr):
    """analiza con WORLD y arma los cuadros: cabeza + loop de la vocal + cola"""
    xd = x.astype(np.float64)
    f0, t = pw.harvest(xd, sr, frame_period=FP, f0_floor=90, f0_ceil=500)
    sp = pw.cheaptrick(xd, f0, t, sr)
    ap = pw.d4c(xd, f0, t, sr)
    pv_ = punto_vocal(f0, sp, ap)
    if pv_ is None:
        return dict(f0=f0, sp=sp, ap=ap, head=len(f0), loop=0, sonoro=f0 > 0)
    c, ini = pv_
    f0, sp, ap, nuevo = dicción_cantada(f0, sp, ap, ini)
    c = nuevo(c)
    n = len(f0)
    W = 5
    nl = int(round(LOOP_S * 1000 / FP))
    # loop: va y vuelve alrededor de la vocal (c -> c+W -> c-W -> c)
    fase = np.arange(nl) / nl
    tri = np.where(fase < 0.25, fase * 4, np.where(fase < 0.75, 2 - fase * 4, fase * 4 - 4))
    pos = np.clip(c + W * tri, 0, n - 1)
    lo = np.floor(pos).astype(int)
    hi = np.minimum(lo + 1, n - 1)
    fr = (pos - lo)[:, None]
    lsp = np.exp(np.log(sp[lo] + 1e-16) * (1 - fr) + np.log(sp[hi] + 1e-16) * fr)
    lap = ap[lo] * (1 - fr) + ap[hi] * fr
    sp2 = np.concatenate([sp[:c], lsp, sp[c:]])
    ap2 = np.concatenate([ap[:c], lap, ap[c:]])
    son = np.concatenate([f0[:c] > 0, np.ones(nl, bool), f0[c:] > 0])
    # pequeña variación natural de la afinación original (fuera del loop)
    f0s = f0.copy()
    v = f0 > 0
    var = np.ones(n)
    if v.sum() > 5:
        lf = np.log(np.where(v, f0, np.nan))
        med = np.convolve(np.nan_to_num(lf, nan=np.nanmean(lf)), np.ones(15) / 15, mode="same")
        var = np.exp(np.clip(np.nan_to_num(lf - med), -0.03, 0.03) * 0.5)
    var2 = np.concatenate([var[:c], np.ones(nl), var[c:]])
    return dict(sp=sp2, ap=ap2, head=c, loop=nl, sonoro=son, var=var2)


def sintetizar(pc, sr, midi):
    hz = 440.0 * 2 ** ((midi - 69) / 12)
    f0 = np.where(pc["sonoro"], hz * pc.get("var", 1.0), 0.0)
    y = pw.synthesize(f0, pc["sp"], pc["ap"], sr, frame_period=FP)
    spf = sr * FP / 1000.0
    s0 = int(round(pc["head"] * spf))
    s_tail = int(round((pc["head"] + pc["loop"]) * spf))
    if pc["loop"] == 0:
        return y, s0, s0, s0
    # loop de largo = cantidad entera de períodos, para que vuelva sin salto
    per = sr / hz
    k = max(1, int((s_tail - s0) / per))
    s1 = s0 + int(round(k * per))
    # fundido horneado: el final del loop se convierte en lo que hay antes de s0
    nfd = min(int(sr * 0.012), s0, s1 - s0 - 1)
    if nfd > 8:
        w = np.linspace(0, 1, nfd)
        y[s1 - nfd:s1] = y[s1 - nfd:s1] * (1 - w) + y[s0 - nfd:s0] * w
    return y, s0, s1, s_tail


# palabras que dichas solas salen acentuadas: se graban dentro de una frase
# (donde la voz no las acentúa) y se recorta sólo la primera palabra
EN_FRASE = {"la": "la casa"}


def fonemas(voz, txt):
    """los fonemas de Piper sin los signos de prosodia"""
    return [f for s in voz.phonemize(txt) for f in s if f not in PROSODIA]


def latin(voz, p):
    return "".join(A_LATIN.get(f, f) for f in fonemas(voz, p + CONF["fin"]))


def decir(voz, voz_al, p, cfg):
    if LANG != "es":
        return np.concatenate([c.audio_float_array for c in voz.synthesize(p + CONF["fin"], cfg)])
    if p not in EN_FRASE:
        return np.concatenate([c.audio_float_array for c in voz.synthesize(texto(p) + ".", cfg)])
    ch = list(voz_al.synthesize(EN_FRASE[p] + ".", cfg, include_alignments=True))[0]
    x = ch.audio_float_array
    t = 0
    for a in ch.phoneme_alignments:
        n = int(a.num_samples)
        if a.phoneme == " ":
            return x[:t + n // 3]
        t += n
    return x


def silueta(x, n=24):
    """24 alturas 0..15 de la palabra, para dibujarla en la pantalla"""
    seg = np.array_split(np.abs(x), n)
    v = np.array([np.sqrt(np.mean(a * a)) if len(a) else 0 for a in seg])
    v = v / (v.max() + 1e-9)
    return [int(round(a * 15)) for a in v]


def main():
    palabras = leer_palabras()
    print(f"{len(palabras)} palabras")
    voz = PiperVoice.load(str(VOZ))
    voz_al = PiperVoice.load(str(VOZ), include_alignments=True)
    sr = voz.config.sample_rate
    cfg = SynthesisConfig(length_scale=1.0, noise_scale=0.6, noise_w_scale=0.7, speaker_id=CONF["spk"])
    hueco = np.zeros(int(sr * HUECO))
    habla, canto = [hueco], {m: [hueco] for m in NIVELES}
    pos_h, pos_c = len(hueco), len(hueco)
    indice = []
    for i, p in enumerate(palabras):
        x = decir(voz, voz_al, p, cfg)
        x = fundido(nivelar(recortar(x, sr)), sr)
        pc = preparar_canto(x, sr)
        ent = {"txt": p, "hs": pos_h, "he": pos_h + len(x), "sil": silueta(x)}
        if LANG == "ja":
            ent["rom"] = latin(voz, p)
        habla += [x, hueco]
        pos_h += len(x) + len(hueco)
        ls = {}
        largo = None
        for m in NIVELES:
            y, s0, s1, st = sintetizar(pc, sr, m)
            y = fundido(nivelar(y), sr)
            largo = len(y)
            ls[m] = s1
            canto[m] += [y, hueco]
            ent.update(st_=pos_c, ls=pos_c + s0, ts=pos_c + st, en=pos_c + len(y))
            ent.setdefault("le", []).append(pos_c + s1)
        pos_c += largo + len(hueco)
        indice.append(ent)
        print(f"  {i + 1:3d} {p}")
    out = AUDIO
    out.mkdir(exist_ok=True)
    for f in out.glob("*.wav"):
        f.unlink()
    sf.write(out / "habla.wav", np.concatenate(habla), sr, subtype="PCM_16")
    for m in NIVELES:
        sf.write(out / f"canto_{m}.wav", np.concatenate(canto[m]), sr, subtype="PCM_16")
    # indice.lua
    L = ["-- generado por tools/generar.py: no editar a mano", "return {",
         f"  sr = {sr},", "  niveles = {" + ", ".join(map(str, NIVELES)) + "},", "  palabras = {"]
    for e in indice:
        txt = e["txt"].replace('"', '\\"')
        L.append(f'    {{ txt = "{txt}", hs = {e["hs"]}, he = {e["he"]}, st = {e["st_"]}, '
                 f'ls = {e["ls"]}, le = {{{", ".join(map(str, e["le"]))}}}, ts = {e["ts"]}, en = {e["en"]}, '
                 f'sil = {{{", ".join(map(str, e["sil"]))}}}'
                 + (f', rom = "{e["rom"]}"' if "rom" in e else "") + ' },')
    L += ["  },", "}", ""]
    (LIB / "indice.lua").write_text("\n".join(L), encoding="utf-8")
    tot = sum(f.stat().st_size for f in out.glob("*.wav")) / 1e6
    print(f"listo ({LANG}): {out.relative_to(RAIZ)}/ ({tot:.1f} MB) y {(LIB / 'indice.lua').relative_to(RAIZ)}")


if __name__ == "__main__":
    main()
