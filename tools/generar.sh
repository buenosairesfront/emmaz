#!/bin/sh
# EMMA Z: genera la voz de las palabras y los versos y lo sube a la norns.
#   sh tools/generar.sh                 los tres idiomas (es de ja) y copia a la norns
#   sh tools/generar.sh de              solo un idioma
#   sh tools/generar.sh --solo-mac ...  genera sin copiar
set -e
cd "$(dirname "$0")/.."
COPIAR=1
if [ "$1" = "--solo-mac" ]; then COPIAR=0; shift; fi
IDIOMAS=${*:-"es de ja"}
S=$(xcrun --show-sdk-path)
if [ ! -x tools/.venv/bin/python ]; then
  python3 -m venv tools/.venv
  tools/.venv/bin/pip install -q piper-tts soundfile scipy certifi
  SDKROOT=$S tools/.venv/bin/pip install -q pyworld
fi
# japonés: Piper necesita pyopenjtalk (se compila; el diccionario baja la 1ª vez)
if ! tools/.venv/bin/python -c "import pyopenjtalk" 2>/dev/null; then
  ARCHFLAGS="-arch arm64" CFLAGS="-isysroot $S" CXXFLAGS="-isysroot $S -I$S/usr/include/c++/v1" \
    SDKROOT=$S tools/.venv/bin/pip install -q pyopenjtalk
fi
export SSL_CERT_FILE=$(tools/.venv/bin/python -c "import certifi; print(certifi.where())" 2>/dev/null || echo /etc/ssl/cert.pem)
B=https://huggingface.co/rhasspy/piper-voices/resolve/main
baja() {   # baja una voz de Piper si no está
  [ -f "tools/voces/$2.onnx" ] && return
  mkdir -p tools/voces
  curl -fL -o "tools/voces/$2.onnx" "$B/$1/$2.onnx"
  curl -fL -o "tools/voces/$2.onnx.json" "$B/$1/$2.onnx.json"
}
baja es/es_AR/daniela/high es_AR-daniela-high
baja de/de_DE/kerstin/medium de_DE-kerstin-medium
baja ja/ja_JP/hi_fi_captain/medium ja_JP-hi_fi_captain-medium
for L in $IDIOMAS; do
  tools/.venv/bin/python tools/generar.py "$L"
  tools/.venv/bin/python tools/frases.py "$L"
done
[ $COPIAR = 0 ] && exit 0
rsync -a --delete --exclude tools --exclude pruebas --exclude .git ./ we@norns.local:dust/code/EMMA_Z/
echo "copiado a la norns: volvé a cargar EMMA_Z"
