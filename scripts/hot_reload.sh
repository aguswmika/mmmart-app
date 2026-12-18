#!/usr/bin/env bash
# Hot reloads a running `flutter run` whenever a Dart file in lib/ changes. Needs entr.
# A file added after the start is watched from the next start.
set -eu

cd "$(dirname "$0")/.."

command -v entr >/dev/null || { echo "entr is not installed."; exit 1; }

echo "Watching lib/ for changes..."
find lib -type f -name '*.dart' | entr -n bash -c 'pkill -USR1 -f "[f]lutter_tool.*run" || echo "flutter run is not running."'
