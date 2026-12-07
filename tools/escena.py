# la escena de Hablon para el OLED de la norns (128x64, 16 grises), en capas,
# con ella a la izquierda de la pantalla y fondo negro (a la derecha van sus palabras):
#   lib/escena/cuerpo.png         cuello, hombros y buzo (quieto)
#   lib/escena/cabeza_J_A_G.png   la cabeza con la mandíbula abierta J (0..5), la boca
#                                 de ancho A (1 redonda, 2 normal, 3 ancha) y girada G (1..5)
#   lib/escena/ojos_G_F.png       parche de párpados para el giro G: F 1 medio cerrado, 2 cerrado
#   lib/escena/fundido_1..3.png   la escena entera más apagada (entrada)
# uso: tools/.venv/bin/python tools/escena.py   (vista grande en tools/escena_preview.png)
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

AQUI = Path(__file__).resolve().parent
SRC = AQUI / "cara_fuente.jpg"
OUT = AQUI.parent / "lib" / "escena"
OUT.mkdir(exist_ok=True)
PREV = AQUI / "escena_preview.png"

SW, SH = 128, 64
ESC = 0.0955                     # foto -> pantalla (cara de ~29 px)
CARA_X = 30                      # centro de la cabeza en la pantalla
X0, Y0 = 703 - round(CARA_X / ESC), 28   # esquina del recorte en la foto
CW, CH = round(SW / ESC), round(SH / ESC)

# en coordenadas del recorte
BOCA_X, BOCA_Y = 700 - X0, 433 - Y0     # centro de la línea entre los labios
MENTON_Y = 525 - Y0
CUELLO_Y = 575 - Y0
BISAGRA_Y = 320 - Y0                    # a la altura de la oreja                     # hasta acá llega el movimiento de la mandíbula
ABIERTA = [0, 7, 14, 22, 30, 38]        # mandíbula, en px de la foto (0..3,6 px de pantalla)
ANCHOS = {1: 50, 2: 72, 3: 84}          # media boca, en px de la foto


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


# ============================================================
# la foto y la silueta
# ============================================================
foto = Image.open(SRC).convert("L").crop((X0, Y0, X0 + CW, Y0 + CH))
src = np.asarray(foto.filter(ImageFilter.GaussianBlur(1.2))).astype(float) / 255

yy, xx = np.mgrid[0:CH, 0:CW].astype(float)
cxg = 703 - X0                     # centro de la cabeza en el recorte
cabeza = ((xx - cxg) / 265) ** 2 + ((yy + Y0 - 328) / 330) ** 2 < 1
hombros = (yy + Y0 > 458) & (np.abs(xx - cxg) < 120 + (yy + Y0 - 458) * 1.6)
piel = ((xx - cxg) / 175) ** 2 + ((yy + Y0 - 328) / 250) ** 2 < 1
sil = ((src < 0.11) & cabeza) | ((src < 0.2) & hombros) | piel
sil = ndimage.binary_closing(sil, iterations=6)
lab, _ = ndimage.label(sil)
sil = ndimage.binary_fill_holes(lab == lab[328 - Y0, int(cxg)])
sil = ndimage.binary_opening(sil, iterations=4).astype(float)


# la piel de la cara (lo claro dentro del óvalo, hasta un poco abajo del mentón)
PIEL = (src > 0.30) & (((xx - cxg) / 190) ** 2 + ((yy + Y0 - 328) / 260) ** 2 < 1) & (yy < 525 - Y0 + 25)
PIEL = ndimage.binary_closing(PIEL, iterations=4)
PIEL = ndimage.binary_fill_holes(PIEL)


def achicar(a):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
                      .resize((SW, SH), Image.LANCZOS)).astype(float) / 255


def niveles_ella(f):
    """piel con contraste, el pelo como mechas que se ven"""
    f = np.clip(f + 0.6 * (f - ndimage.gaussian_filter(f, 1.0)), 0, 1)   # rasgos más enfocados
    cara = np.clip((f - 0.08) / 0.80, 0, 1) ** 0.8
    lc = np.round(cara * 15).astype(int)
    lc[lc < 5] = 0
    detalle = f - ndimage.gaussian_filter(f, 1.2)
    mecha = np.clip(f * 1.8 + detalle * 4.0, 0, 1)
    lp = np.where(mecha > 0.26, np.where(mecha > 0.4, 7, 5), 0)
    return np.where(lc > 0, lc, lp)


# ============================================================
# la boca: deformar la foto para abrir la mandíbula
# ============================================================
def boca(J, A):
    if J == 0:
        return src.copy(), sil.copy()
    hw = ANCHOS[A]
    u = (xx - BOCA_X) / hw
    perfil = np.where(np.abs(u) < 1, (1 - u * u).clip(0) ** 0.6, 0)        # la abertura de los labios
    # la mandíbula gira desde la oreja: cuanto más abajo, más baja; así el contorno
    # de la cara (mejilla -> mentón) se estira parejo y sigue bajando
    bisagra = smooth((yy - BISAGRA_Y) / (BOCA_Y + 45 - BISAGRA_Y))
    t = np.where(yy >= BOCA_Y, smooth((yy - BOCA_Y) / 45), 0)
    lado = smooth((np.abs(xx - BOCA_X) - hw * 0.9) / (hw * 0.8))           # 0 en la boca, 1 en las mejillas
    lejos = 1 - smooth((np.abs(xx - BOCA_X) - 190) / 60)                   # el pelo de lejos no se mueve
    mejilla = bisagra * (lado * (1 - t) + t) * lejos
    labio = np.where(yy >= BOCA_Y, perfil * (1 - t) + t, 0)               # el labio de abajo, ya entero
    baja = 1 - smooth((yy - MENTON_Y) / (CUELLO_Y - MENTON_Y))             # el cuello no se estira
    g = np.maximum(mejilla, labio) * baja
    # solo se mueve la piel de la cara (y lo que el mentón tapa al bajar): el pelo queda quieto
    piel_baja = PIEL.copy()
    for k in range(1, J + 1):
        piel_baja[k:] |= PIEL[:-k]
    g = g * ndimage.gaussian_filter(piel_baja.astype(float), 1.5)
    # el labio de arriba sube un poco
    arriba = (yy < BOCA_Y) & (yy > BOCA_Y - 22)
    g_up = np.where(arriba, -0.18 * perfil * (1 - (BOCA_Y - yy) / 22), 0)
    d = J * (g + g_up)
    sy = yy - d
    out = ndimage.map_coordinates(src, [sy, xx], order=1, mode="nearest")
    m = ndimage.map_coordinates(sil, [sy, xx], order=1, mode="nearest")
    # adentro de la boca: lo que quedó entre los labios
    tope = BOCA_Y - 0.18 * J * perfil
    piso = BOCA_Y + J * perfil
    adentro = (yy >= tope) & (yy < piso) & (perfil > 0.05)
    hondo = np.clip((yy - tope) / np.maximum(piso - tope, 1), 0, 1)
    interior = 0.05 + 0.06 * hondo                                  # oscuro
    if A >= 2 and J >= 14:                                          # dientes de arriba
        alto_d = min(J * 0.32, 10)
        dientes = (yy - tope < alto_d) & (np.abs(u) < 0.62)
        interior = np.where(dientes, 0.80 - 0.25 * np.abs(u), interior)
    if J >= 30:                                                     # la lengua
        lengua = (hondo > 0.72) & (np.abs(u) < 0.5)
        interior = np.where(lengua, 0.38, interior)
    out = np.where(adentro, interior, out)
    m = np.where(adentro, 1, m)
    return out, m


# ============================================================
# el parpadeo: el párpado de arriba baja (la piel y las pestañas de la foto)
# ============================================================
OJOS = [(625 - X0, 277 - Y0), (775 - X0, 277 - Y0)]   # centro de cada ojo
OJO_AW, OJO_AH = 44, 16                              # media abertura


def parpados(f, frac):
    out = f.copy()
    for ex, ey in OJOS:
        u = (xx - ex) / OJO_AW
        dentro = np.abs(u) < 1
        r = np.sqrt(np.clip(1 - u * u, 0, 1))
        sup = ey - OJO_AH * r                 # borde del párpado de arriba
        inf = ey + OJO_AH * 0.95 * r          # borde del de abajo
        top = sup - 18                        # desde el pliegue
        borde = sup + frac * (inf - sup)      # adónde llega el párpado
        LASH = 6
        zona = dentro & (yy >= top) & (yy < borde + LASH)
        sy = top + (yy - top) * (sup + LASH - top) / np.maximum(borde + LASH - top, 1)
        val = ndimage.map_coordinates(f, [np.where(zona, sy, yy), xx], order=1, mode="nearest")
        out = np.where(zona, val, out)
    return out


# ============================================================
# capas
# ============================================================
def guardar(gris, alfa, ruta):
    g = (np.clip(gris, 0, 15) * 17).astype(np.uint8)
    a = (np.asarray(alfa, float) * 255).astype(np.uint8)
    G = Image.fromarray(g, "L")
    Image.merge("RGBA", (G, G, G, Image.fromarray(a, "L"))).save(ruta)


CORTE_CABEZA = 54      # la cabeza llega hasta esta fila (incluye el mentón abierto)
CORTE_CUERPO = 44      # el cuerpo empieza acá (se superponen)
fil = np.arange(SH)[:, None]

lv0 = niveles_ella(achicar(src))
m0 = achicar(sil) > 0.43
borde0 = ndimage.binary_dilation(m0, iterations=1)
cuerpo_alfa = borde0 & (fil >= CORTE_CUERPO)
guardar(np.where(m0, lv0, 0), cuerpo_alfa, OUT / "cuerpo.png")

# la cabeza se inclina sobre el cuello: cada cuadro se guarda ya girado (en la norns
# solo se mueve de a píxeles enteros, así nunca pierde nitidez)
GIROS = [-0.05, -0.025, 0, 0.025, 0.05]          # radianes; índice 1..5, el 3 es derecha
PIV_X, PIV_Y = CARA_X / ESC, 50 / ESC            # el pivote, en px del recorte


def girar(a, ang):
    if ang == 0:
        return a
    c, s_ = np.cos(ang), np.sin(ang)
    dx, dy = xx - PIV_X, yy - PIV_Y
    sx = PIV_X + c * dx + s_ * dy
    sy = PIV_Y - s_ * dx + c * dy
    return ndimage.map_coordinates(a, [sy, sx], order=1, mode="constant", cval=0)


previas = []
for J in range(len(ABIERTA)):
    for A in (1, 2, 3):
        f0, m0_ = boca(ABIERTA[J], A)
        for G, ang in enumerate(GIROS, 1):
            f, m = girar(f0, ang), girar(m0_, ang)
            lv = niveles_ella(achicar(f))
            mm = achicar(m) > 0.43
            borde = ndimage.binary_dilation(mm, iterations=1)
            alfa = borde & (fil < CORTE_CABEZA)
            guardar(np.where(mm, lv, 0), alfa, OUT / ("cabeza_%d_%d_%d.png" % (J, A, G)))
            if A == 2 and G == 3:
                escena = np.where(alfa, np.where(mm, lv, 0),
                                  np.where(cuerpo_alfa, np.where(m0, lv0, 0), 0))
                previas.append(escena)

# los párpados: un parche por giro, solo donde cambia la imagen
f0, m0_ = boca(0, 2)
for G, ang in enumerate(GIROS, 1):
    abierto = niveles_ella(achicar(girar(f0, ang)))
    mm = achicar(girar(m0_, ang)) > 0.43
    for F, frac in ((1, 0.5), (2, 1.0)):
        lv = niveles_ella(achicar(girar(parpados(f0, frac), ang)))
        cambia = ndimage.binary_dilation((lv != abierto) & mm, iterations=1) & mm
        guardar(np.where(cambia, lv, 0), cambia, OUT / ("ojos_%d_%d.png" % (G, F)))
        if G == 3:
            previas.append(np.where(mm, lv, 0) if F else None)

for k in (1, 2, 3):
    g = np.round(previas[0] * k / 4).astype(int)
    g[g < 3] = 0
    guardar(g, np.ones((SH, SW)), OUT / ("fundido_%d.png" % k))

# vista: boca cerrada, media y abierta
sep = np.full((SH, 2), 15)
tira = np.concatenate([previas[0], sep, previas[-2], sep, previas[-1]], 1)
Image.fromarray((tira * 17).astype(np.uint8), "L").resize((tira.shape[1] * 4, SH * 4), Image.NEAREST).save(PREV)
print("ok", OUT)
