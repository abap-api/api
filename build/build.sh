#!/usr/bin/env bash
# Print the Git tree of one installation branch, built from HEAD without touching the checkout.
set -euo pipefail
case "${1:-}" in
  standard) exclude=cloud ;;
  cloud) exclude=standard ;;
  *) echo "Expected standard or cloud" >&2; exit 2 ;;
esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_INDEX_FILE="$tmp/index"
git read-tree HEAD
git rm --cached -qr -- .github build node
git ls-tree -d -r --name-only HEAD src | grep "/$exclude\$" | xargs -r git rm --cached -qr --
git checkout-index --all --prefix="$tmp/"
python3 build/check.py "$tmp" "$1"
git write-tree
