#!/usr/bin/env bash
# Test the selected installation tree, including only its platform-specific files.
set -euo pipefail
cd "$(dirname "$0")/.."
python3 generator/generate.py --check
tree=$(bash generator/build.sh "$1")
case "$1" in
  standard) version=v702 ;;
  cloud) version=Cloud ;;
esac
run=$(mktemp -d "$PWD/node/run-XXXXXXXX")
trap 'rm -rf "$run"' EXIT
git archive "$tree" src | tar -xf - -C "$run"
cd "$run"
if [[ "$1" == standard ]]; then
  bash ../sap702/prepare.sh
else
  python3 ../platform.py lint
cat > abaplint.json <<JSON
{
  "global": {"files": "/src/**/*.*"},
  "syntax": {"version": "$version", "errorNamespace": "^Z"},
  "rules": {
    "check_syntax": true,
    "parser_error": true,
    "implement_methods": true,
    "check_ddic": true
  }
}
JSON
fi
../node_modules/.bin/abaplint
if [[ "$1" == standard ]]; then
  node ../sap702/contracts.mjs
  python3 ../sap702/selftest.py
fi
python3 ../platform.py node
../node_modules/.bin/abap_transpile ../transpile.json
node out/index.mjs
node ../hu-http.mjs
# A third contract exercises discovery without modifying the shipped distributions.
python3 ../extension.py
../node_modules/.bin/abaplint
../node_modules/.bin/abap_transpile ../transpile.json
node out/index.mjs --filter ltcl_extension
