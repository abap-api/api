#!/usr/bin/env bash
# Run only inside node/check.sh's disposable directory.
set -euo pipefail
revision=$(cat ../sap702/core.rev)
core=${OPEN_ABAP_CORE:-../open-abap-core}
if [[ ! -d "$core" ]]; then
  core="$PWD/core"
  git init -q "$core"
  git -C "$core" fetch -q --depth=1 https://github.com/open-abap/open-abap-core.git "$revision"
fi
mkdir deps
git -C "$core" archive "$revision" src | tar -xf - -C deps
cp ../sap702/abaplint.json .
python3 ../sap702/metadata.py
