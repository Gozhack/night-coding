#!/usr/bin/env bash
# Importa cada juego, arranca su escena principal y corre workspace/<juego>/tests/test_*.gd.
# Los juegos corren en paralelo. Sale con 1 si algo falla.
# Uso: scripts/run-tests.sh   (GODOT=/ruta/godot para usar otro binario)
set -uo pipefail
shopt -s nullglob
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT

# Godot puede salir con 0 aunque un script no compile, así que también se revisa la salida.
run() {
  local name="$1"; shift
  local out code
  out=$(timeout 180 "$GODOT" --headless "$@" 2>&1); code=$?
  if [ $code -ne 0 ] || grep -qE 'SCRIPT ERROR|Parse Error|Failed to load|Assertion failed' <<<"$out"; then
    echo "✗ $name (código $code)"
    tail -40 <<<"$out" | sed 's/^/    /'
  else
    echo "✓ $name"
  fi
}

test_game() {
  local dir="$1" game
  game=$(basename "$dir")
  timeout 180 "$GODOT" --headless --path "$dir" --import >/dev/null 2>&1
  run "$game: arranca" --path "$dir" --quit-after 120
  for test in "$dir"/tests/test_*.gd; do
    run "$game: $(basename "$test" .gd)" --path "$dir" --script "res://tests/$(basename "$test")"
  done
  echo "fin" >"$logs/$game.done"
}

# Archivos compartidos: cada juego es un proyecto aparte y lleva su copia.
for shared in scripts/Screens.gd scripts/Arcade.gd scripts/PixelArt.gd fonts/arcade.ttf tests/TestCase.gd; do
  if [ "$(cat workspace/*/"$shared" | wc -c)" -gt 0 ] && [ "$(md5sum workspace/*/"$shared" | cut -d' ' -f1 | sort -u | wc -l)" -eq 1 ]; then
    echo "✓ copias iguales de $shared"
  else
    echo "✗ las copias de $shared difieren"
  fi
done >"$logs/shared.log"

games=0
for project in workspace/*/project.godot; do
  dir=$(dirname "$project")
  games=$((games + 1))
  test_game "$dir" >"$logs/$(basename "$dir").log" 2>&1 &
done
wait

cat "$logs"/*.log
finished=$(ls "$logs"/*.done 2>/dev/null | wc -l)
failed=$(cat "$logs"/*.log | grep -c '^✗')
passed=$(cat "$logs"/*.log | grep -c '^✓')
echo "$passed bien, $failed con fallas, $finished de $games juegos"
[ "$games" -gt 0 ] && [ "$finished" -eq "$games" ] && [ "$failed" -eq 0 ]
