"""Cómo tiene que sonar cada palabra cuando la voz la dice mal.

Piper lee el texto con espeak (español latino) y algunas palabras no suenan
como en Buenos Aires. Acá van los fonemas a mano (IPA, ˈ = acento, ː = más
largo); se le pasan a Piper como [[fonemas]]. Lo usan generar.py (cada
palabra sola) y frases.py (los versos de POEM).

Para agregar una: palabra -> fonemas. Para ver cómo la escribe Piper hoy:
  tools/.venv/bin/python -c "from piper import PiperVoice as V; \\
    print(V.load('tools/voces/es_AR-daniela-high.onnx').phonemize('abre'))"
"""

U = "ũ"  # u nasal (la voz la tiene como u + tilde aparte)

PRONUNCIA = {
    "abre": "ˈaːbɾe",          # a-bre, que se oiga la a
    "ayer": "aʒˈeɾ",           # a-ʒer
    "mañana": "manjˈana",      # ñ = ni
    "sueños": "swˈenjos",      # ñ = ni
    "hacia": "asˈia",          # a-cí-a
    "un": f"ˈ{U}ŋ",            # ũŋ, más claro
    "una": f"ˈ{U}na",
    "unos": f"ˈ{U}nos",
    "unas": f"ˈ{U}nas",
    "fervor": "feɾbˈoɾ",       # fer-bor
    "arrabales": "arrabˈales",  # a-rra-ba-les
    "guitarra": "ɡitˈarra",     # rr como arrabales
    "relato": "rrelˈato",       # rre-la-to
    "tango": "tˈaːŋɡo",        # TÁN-go
    "hábito": "ˈaːβito",       # Á-bito, sin comerse la a
    "sustancia": "sustˈansia",  # que se oiga la i
    "bosquejada": "boskexˈaða",
    "jardín": "xarðˈin",
    # ll como "sh" (lluvia = shu-via)
    "lluvia": "ʃˈuβja",
    "follaje": "foʃˈaxe",
    "camello": "kamˈeʃo",
    "calla": "kˈaʃa",
    "llora": "ʃˈoɾa",
    "brilla": "bɾˈiʃa",
    "estrella": "estɾˈeʃa",
    "huye": "ˈuʃe",
    "skater": "eskˈejteɾ",     # es-kei-ter
}


def texto(palabra):
    """la palabra como se le pasa a Piper"""
    f = PRONUNCIA.get(palabra)
    return f"[[{f}]]" if f else palabra


def texto_verso(voz, palabras):
    """un verso entero como fonemas: Piper lo escribe como frase (acentos de
    frase) y sólo se cambian las palabras de PRONUNCIA. Si algo no cuadra,
    vuelve al texto común con las palabras de la tabla entre [[ ]]."""
    frase = " ".join(palabras) + "."
    ph = voz.phonemize(frase)
    if len(ph) != 1:
        return " ".join(texto(w) for w in palabras) + "."
    ph = "".join(ph[0])
    fin = ph[-1] if ph and ph[-1] in ".,;:!?" else ""
    partes = (ph[:-1] if fin else ph).split(" ")
    if len(partes) != len(palabras):
        return " ".join(texto(w) for w in palabras) + "."
    partes = [PRONUNCIA.get(w, p) for w, p in zip(palabras, partes)]
    return "[[" + " ".join(partes) + fin + "]]"
