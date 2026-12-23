#!/usr/bin/env bash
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
git rm --cached -qr -- .github generator node "src/technical/$exclude" "src/embedded/$exclude" "src/server/$exclude"
git checkout-index --all --prefix="$tmp/"
python3 generator/check.py "$tmp" "$1"
git write-tree
