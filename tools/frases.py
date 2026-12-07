"""Hablon 2: banco de versos dichos de corrido (corre en la Mac).

  python tools/frases.py [es|de|ja]

Arma versos con la misma gramática de lib/poema.lua, y la voz (Piper daniela)
dice cada uno entero, como una frase: así sale la entonación y la cadencia de
una frase real. Con las alineaciones de Piper se sabe dónde empieza cada
palabra, para que la norns pueda dejar pausas entre ellas y mover la boca.

Salida: audio/frases.wav y lib/frases.lua
"""
import subprocess, sys
from pathlib import Path

import numpy as np
import soundfile as sf
from piper import PiperVoice, SynthesisConfig
from pronuncia import texto_verso

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generar import nivelar, fundido, leer_palabras, fonemas, LANG, CONF, VOZ, LIB, AUDIO, RAIZ  # noqa: E402

POEMA = "lib/poema.lua" if LANG == "es" else f"lib/{LANG}/poema.lua"
CUANTOS = 320
HUECO = 0.02


def versos(n):
    lua = ('package.path = "lib/?.lua;" .. package.path\n'
           'local p = dofile("' + POEMA + '")\n'
           'math.randomseed(2611)\n'
           f'for i = 1, {n * 3} do print(table.concat(p.verso(), "|")) end\n')
    out = subprocess.run(["lua", "-"], input=lua, capture_output=True, text=True,
                         cwd=RAIZ, check=True).stdout
    vistos, r = set(), []
    for l in out.splitlines():
        if l and l not in vistos:
            vistos.add(l)
            r.append(l.split("|"))
        if len(r) == n:
            break
    return r


def main():
    conocidas = set(leer_palabras())
    voz = PiperVoice.load(str(VOZ), include_alignments=True)
    sr = voz.config.sample_rate
    cfg = SynthesisConfig(length_scale=1.12, noise_scale=0.55, noise_w_scale=0.6, speaker_id=CONF["spk"])
    hueco = np.zeros(int(sr * HUECO))
    partes, pos, L = [hueco], len(hueco), []
    for vs in versos(CUANTOS):
        if any(w not in conocidas for w in vs):
            continue
        if LANG == "es":
            txt = texto_verso(voz, vs)
        elif LANG == "ja":
            txt = "".join(vs) + CONF["fin"]
        else:
            txt = " ".join(vs) + CONF["fin"]
        chunks = list(voz.synthesize(txt, cfg, include_alignments=True))
        if len(chunks) != 1 or not chunks[0].phoneme_alignments:
            continue
        x = chunks[0].audio_float_array.astype(np.float64)
        al = chunks[0].phoneme_alignments
        # dónde empieza cada palabra: en el medio de cada espacio (en japonés
        # no hay espacios: se cuentan los fonemas de cada palabra dicha sola)
        t, cortes = 0, []
        ini = fin = None
        if LANG == "ja":
            cuenta = [len(fonemas(voz, w + CONF["fin"])) for w in vs]
            limites, acc = set(), 0
            for c in cuenta[:-1]:
                acc += c
                limites.add(acc)
            k = 0
        for a in al:
            n = int(a.num_samples)
            if a.phoneme == "^":
                ini = t + n
            elif a.phoneme == "$":
                fin = t
            elif LANG == "ja":
                if a.phoneme not in "↑↓#,.?_ ":
                    if k in limites:
                        cortes.append(t)
                    k += 1
            elif a.phoneme == " ":
                cortes.append(t + n // 2)
            t += n
        if LANG == "ja" and k != sum(cuenta):
            cortes = []          # leyó distinto que palabra por palabra: no se usa
        if len(cortes) != len(vs) - 1:
            print("  (salteo)", " ".join(vs))
            continue
        a0 = max(0, (ini or 0) - 256)
        b0 = min(len(x), (fin or len(x)) + 512)
        y = fundido(nivelar(x[a0:b0]), sr)
        marcas = [0] + [c - a0 for c in cortes] + [len(y)]
        L.append((vs, [pos + m for m in marcas]))
        partes += [y, hueco]
        pos += len(y) + len(hueco)
        print(f"  {len(L):3d} {' '.join(vs)}")
    sf.write(AUDIO / "frases.wav", np.concatenate(partes), sr, subtype="PCM_16")
    out = ["-- generado por tools/frases.py: no editar a mano",
           "-- cada verso: w = palabras, c = dónde empieza cada una (y el final), en muestras",
           "return {"]
    for vs, m in L:
        ws = ", ".join('"' + w + '"' for w in vs)
        out.append(f"  {{ w = {{{ws}}}, c = {{{', '.join(map(str, m))}}} }},")
    out += ["}", ""]
    (LIB / "frases.lua").write_text("\n".join(out), encoding="utf-8")
    mb = (AUDIO / "frases.wav").stat().st_size / 1e6
    print(f"listo: {len(L)} versos, audio/frases.wav ({mb:.1f} MB)")


if __name__ == "__main__":
    main()
