#!/usr/bin/env bash
# Importa cada juego, arranca su escena principal y corre workspace/<juego>/tests/test_*.gd.
# Sale con 1 si algo falla. Uso: scripts/run-tests.sh   (GODOT=/ruta/godot para otro binario)
set -uo pipefail
shopt -s nullglob
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
failed=()
ran=0

# Godot puede salir con 0 aunque un script no compile, así que también se revisa la salida.
run() {
  local name="$1"; shift
  local out code
  out=$(timeout 180 "$GODOT" --headless "$@" 2>&1); code=$?
  ran=$((ran + 1))
  if [ $code -ne 0 ] || grep -qE 'SCRIPT ERROR|Parse Error|Failed to load|Assertion failed' <<<"$out"; then
    echo "✗ $name (código $code)"
    tail -40 <<<"$out" | sed 's/^/    /'
    failed+=("$name")
  else
    echo "✓ $name"
  fi
}

for project in workspace/*/project.godot; do
  dir=$(dirname "$project"); game=$(basename "$dir")
  timeout 180 "$GODOT" --headless --path "$dir" --import >/dev/null 2>&1
  run "$game: arranca" --path "$dir" --quit-after 120
  for test in "$dir"/tests/test_*.gd; do
    run "$game: $(basename "$test" .gd)" --path "$dir" --script "res://tests/$(basename "$test")"
  done
done

echo "$ran pruebas, ${#failed[@]} con fallas"
[ $ran -gt 0 ] && [ ${#failed[@]} -eq 0 ]
