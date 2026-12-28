#!/usr/bin/env bash
# Run only inside node/check.sh's disposable directory, after the core library is in lib/.
set -euo pipefail
mkdir deps
cp -r lib/src deps/src
cp ../sap702/abaplint.json .
python3 ../sap702/metadata.py
