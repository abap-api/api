#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tree=$(bash generator/build.sh standard)
run=$(mktemp -d "$PWD/node/run-XXXXXXXX")
trap 'rm -rf "$run"' EXIT
git archive "$tree" src | tar -xf - -C "$run"
mkdir -p node/public
cp node/site/index.html node/site/style.css node/public/
cp node/site/*.mjs "$run/"
(
  cd "$run"
  python3 ../platform.py node
  ../node_modules/.bin/abap_transpile ../transpile.json
  ../node_modules/.bin/esbuild app.mjs --bundle --platform=browser --format=esm --minify --outfile=../public/app.mjs
  node smoke.mjs
)
cat node/node_modules/@abaplint/runtime/LICENSE node/node_modules/temporal-*/LICENSE* > node/public/licenses.txt
