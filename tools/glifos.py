"""EMMA Z: las palabras japonesas como imágenes para la pantalla (corre en la Mac).

  python3 tools/glifos.py

Cada palabra de lib/ja/palabras.lua se dibuja dos veces con la Hiragino:
  16 px de alto (w, d, h)    para el verso en modo POEM
  22 px de alto (W2, D2, H2) para la palabra sola (hasta 61 px de ancho)
Salida: lib/ja/glifos.lua. Niveles: 0 apagado, 1 medio, 2 pleno.
"""
import re, subprocess, tempfile
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
FUENTE = "HiraginoSans-W4"
GRANDE = "HiraginoSans-W5"


def palabras():
    txt = re.sub(r"--[^\n]*", "", (RAIZ / "lib/ja/palabras.lua").read_text(encoding="utf-8"))
    return re.findall(r'"([^"]+)"', txt)


def cuantiza(hx, w, h):
    g = bytes.fromhex(hx)
    q = "".join("0" if v < 64 else ("1" if v < 150 else "2") for v in g)
    cols = [any(q[y * w + x] != "0" for y in range(h)) for x in range(w)]
    a = next((i for i, c in enumerate(cols) if c), 0)
    b = w - next((i for i, c in enumerate(reversed(cols)) if c), 0)
    return b - a, "".join(q[y * w + a:y * w + b] for y in range(h))


def main():
    ws = palabras() + ["日本語"]   # 日本語: para la pantalla de elegir idioma
    with tempfile.TemporaryDirectory() as t:
        lista = Path(t) / "lista.txt"
        lineas = []
        for w in ws:
            lineas.append(f"{FUENTE}\t14.5\t3\t16\t61\tc\t{w}")
            lineas.append(f"{GRANDE}\t20\t4\t22\t61\tg\t{w}")
        lista.write_text("\n".join(lineas) + "\n", encoding="utf-8")
        out = subprocess.run(["swift", str(RAIZ / "tools/glifos.swift"), str(lista)],
                             capture_output=True, text=True, check=True).stdout.splitlines()
    g = {}
    for w, (l1, l2) in zip(ws, zip(out[0::2], out[1::2])):
        _, h1, w1, hx1 = l1.split("\t")
        _, h2, w2, hx2 = l2.split("\t")
        g[w] = cuantiza(hx1, int(w1), 16) + cuantiza(hx2, int(w2), 22)
    L = ["-- generado por tools/glifos.py: no editar a mano",
         "-- w, d, h: 16 filas (verso) · W2, D2, H2: 22 filas (palabra sola); 0 apagado, 1 medio, 2 pleno",
         "return {"]
    for w, (a, d, b, d2) in g.items():
        L.append(f'  ["{w}"] = {{ w = {a}, h = 16, d = "{d}", W2 = {b}, H2 = 22, D2 = "{d2}" }},')
    L += ["}", ""]
    (RAIZ / "lib/ja/glifos.lua").write_text("\n".join(L), encoding="utf-8")
    print(f"listo: {len(g)} palabras en lib/ja/glifos.lua")


if __name__ == "__main__":
    main()
