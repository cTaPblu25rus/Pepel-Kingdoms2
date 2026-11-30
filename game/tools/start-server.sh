#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
exec ./PepelKingdoms2.x86_64 --headless -- --server "$@"
