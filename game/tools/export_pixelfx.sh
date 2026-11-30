#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# Use the exact upstream revision already used by the earlier prototype CI.
git clone -q https://github.com/patch-gg/pixelfx.git "$TMP/pixelfx"
cd "$TMP/pixelfx"
git checkout -q 5294518ce7c72e48b6100a744596e0acf57f2826
node tools/render.mjs ice/frost-nova holy/heal --sheet --no-actor --out "$TMP/rendered"
mkdir -p "$ROOT/assets/pixelfx"
for id in ice/frost-nova holy/heal; do
  name="${id##*/}"
  cp "$TMP/rendered/$id/$name.png" "$TMP/rendered/$id/$name.json" "$ROOT/assets/pixelfx/"
done
cp LICENSE "$ROOT/assets/pixelfx/LICENSE.txt"
