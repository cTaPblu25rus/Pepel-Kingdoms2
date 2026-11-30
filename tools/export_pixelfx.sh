#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
git clone -q https://github.com/patch-gg/pixelfx.git "$TMP/pixelfx"
cd "$TMP/pixelfx"
git checkout -q 5294518ce7c72e48b6100a744596e0acf57f2826
node tools/render.mjs ice/frost-nova fire/campfire holy/heal --sheet --no-actor --out "$TMP/rendered"
for id in ice/frost-nova fire/campfire holy/heal; do
  name="${id##*/}"
  mkdir -p "$ROOT/assets/fx"
  cp "$TMP/rendered/$id/$name.png" "$TMP/rendered/$id/$name.json" "$ROOT/assets/fx/"
done
cp LICENSE "$ROOT/assets/fx/LICENSE.txt"
