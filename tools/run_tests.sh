#!/usr/bin/env bash
# Corre todos los tests headless de game/tests/test_*.gd y falla si alguno
# falla. Usa el ejecutable "godot" del PATH, o la ruta en $GODOT_BIN.
# Uso: tools/run_tests.sh
set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"

if ! command -v "$GODOT_BIN" >/dev/null 2>&1 && [ ! -x "$GODOT_BIN" ]; then
	echo "No se encontro el ejecutable de Godot ('$GODOT_BIN'). Instalalo o fija GODOT_BIN." >&2
	exit 1
fi

fallo=0
for script in "$RAIZ"/game/tests/test_*.gd; do
	nombre="$(basename "$script")"
	echo "=== Corriendo $nombre ==="
	if "$GODOT_BIN" --headless --path "$RAIZ/game" --script "res://tests/$nombre"; then
		echo "=== $nombre: PASO ==="
	else
		echo "=== $nombre: FALLO ==="
		fallo=1
	fi
	echo
done

exit $fallo
