#!/usr/bin/env bash
# Genera las capturas de comparacion de docs/PROMPTS_VISUALES_CLAUDE_CODE.md
# y la prueba de rendimiento de docs/BACKLOG_MVP.md tarea 15 (30 fps con
# 200 unidades). Necesita render real (GPU): no corre con --headless.
#
# Uso: GODOT_BIN=/ruta/a/godot tools/capturar_comparacion.sh
set -euo pipefail
cd "$(dirname "$0")/.."

GODOT_BIN="${GODOT_BIN:-godot}"

echo "=== Capturando las camaras de comparacion ==="
"$GODOT_BIN" --path game --resolution 1920x1080 --script res://render/captura_comparacion.gd

echo "=== Midiendo rendimiento con 200 unidades ==="
"$GODOT_BIN" --path game --resolution 1920x1080 --script res://render/prueba_rendimiento.gd
