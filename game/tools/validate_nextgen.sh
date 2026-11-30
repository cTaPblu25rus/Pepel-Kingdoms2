#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
LOG_DIR="${LOG_DIR:-$(mktemp -d)}"
mkdir -p "$LOG_DIR"
"$GODOT" --headless --path . --editor --import --quit 2>&1 | tee "$LOG_DIR/import.log"
if grep -Ei 'SCRIPT ERROR|Parse Error|Failed to load script|Shader compilation failed|shader.*error' "$LOG_DIR/import.log"; then exit 1; fi
"$GODOT" --headless --path . --quit-after 180 2>&1 | tee "$LOG_DIR/menu.log"
if grep -Ei 'SCRIPT ERROR|Parse Error|Failed to load script|Shader compilation failed|shader.*error' "$LOG_DIR/menu.log"; then exit 1; fi
printf 'Import/menu smoke checks complete. Logs: %s\n' "$LOG_DIR"
printf 'A real rendered session and Android device test are still required.\n'
