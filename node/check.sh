#!/usr/bin/env bash
# Test the selected installation tree, including only its platform-specific files.
set -euo pipefail
cd "$(dirname "$0")/.."
tree=$(bash build/build.sh "$1")
case "$1" in
  standard) version=v702 ;;
  cloud) version=Cloud ;;
esac
run=$(mktemp -d "$PWD/node/run-XXXXXXXX")
trap 'rm -rf "$run"' EXIT
git archive "$tree" src | tar -xf - -C "$run"
cd "$run"
bash ../core.sh
if [[ "$1" == standard ]]; then
  bash ../sap702/prepare.sh
else
cat > abaplint.json <<JSON
{
  "global": {"files": "/src/**/*.*"},
  "dependencies": [{"folder": "/lib", "files": "/src/**/*.*"}],
  "syntax": {"version": "$version", "errorNamespace": "^Z"},
  "rules": {
    "check_syntax": true,
    "parser_error": true,
    "implement_methods": true,
    "check_ddic": true,
    "unknown_types": true,
    "xml_consistency": true,
    "xml_bom": true,
    "xml_indentation": true,
    "local_testclass_consistency": true,
    "final_newline": true,
    "whitespace_end": true,
    "subrc_after_assign": true,
    "is_assigned_in_loop": true,
    "changing_sorted_line": true,
    "unused_variables": {"skipNames": ["io_dispatch"]},
    "unused_types": true,
    "unused_methods": true,
    "unreachable_code": true,
    "identical_conditions": true,
    "empty_statement": true,
    "exit_or_check": true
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
node ../http.mjs
