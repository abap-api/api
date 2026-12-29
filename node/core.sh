#!/usr/bin/env bash
# Put the pinned open-abap-core into lib/ of a disposable run directory: the ABAP
# runtime classes (exceptions, RTTI, UUID) the tests run against. It never ships.
set -euo pipefail
revision=$(cat ../core.rev)
core=${OPEN_ABAP_CORE:-}
if [[ -z "$core" ]]; then
  core="$PWD/core"
  git init -q "$core"
  git -C "$core" fetch -q --depth=1 https://github.com/open-abap/open-abap-core.git "$revision"
fi
mkdir lib
git -C "$core" archive "$revision" src LICENSE | tar -xf - -C lib
