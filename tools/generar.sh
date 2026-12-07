#!/bin/sh
# EMMA Z: genera la voz de las palabras de lib/palabras.lua y lo sube a la norns.
#   sh tools/generar.sh            genera y copia a la norns (we@norns.local)
#   sh tools/generar.sh --solo-mac genera sin copiar
set -e
cd "$(dirname "$0")/.."
if [ ! -x tools/.venv/bin/python ]; then
  python3 -m venv tools/.venv
  tools/.venv/bin/pip install -q piper-tts soundfile scipy
  SDKROOT=$(xcrun --show-sdk-path) tools/.venv/bin/pip install -q pyworld
fi
if [ ! -f tools/voces/es_AR-daniela-high.onnx ]; then
  mkdir -p tools/voces
  B=https://huggingface.co/rhasspy/piper-voices/resolve/main/es/es_AR/daniela/high/es_AR-daniela-high
  curl -fL -o tools/voces/es_AR-daniela-high.onnx "$B.onnx"
  curl -fL -o tools/voces/es_AR-daniela-high.onnx.json "$B.onnx.json"
fi
tools/.venv/bin/python tools/generar.py
tools/.venv/bin/python tools/frases.py
[ "$1" = "--solo-mac" ] && exit 0
rsync -a --delete --exclude tools --exclude pruebas --exclude .git ./ we@norns.local:dust/code/EMMA_Z/
echo "copiado a la norns: volvé a cargar EMMA_Z"
