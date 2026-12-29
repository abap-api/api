#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tree=$(bash build/build.sh standard)
run=$(mktemp -d "$PWD/node/run-XXXXXXXX")
trap 'rm -rf "$run"' EXIT
git archive "$tree" src | tar -xf - -C "$run"
mkdir -p node/public
cp node/site/index.html node/site/style.css node/public/
cp node/site/*.mjs "$run/"
(
  cd "$run"
  bash ../core.sh
  python3 ../platform.py node
  python3 ../site/trim.py
  ../node_modules/.bin/abap_transpile ../transpile.json
  bundle="--bundle --platform=browser --inject:buffer.mjs --external:util --external:crypto --external:zlib --format=esm --minify --keep-names"
  ../node_modules/.bin/esbuild app.mjs $bundle --outfile=../public/app.mjs
  ../node_modules/.bin/esbuild demo.mjs $bundle --outfile=bundle.mjs
  node smoke.mjs ./demo.mjs
  node smoke.mjs ./bundle.mjs
  cp lib/LICENSE ../public/core-license.txt
)
cat node/node_modules/@abaplint/runtime/LICENSE node/node_modules/temporal-*/LICENSE* node/public/core-license.txt > node/public/licenses.txt
rm node/public/core-license.txt
