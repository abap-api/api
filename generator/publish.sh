#!/usr/bin/env bash
set -euo pipefail
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
source_sha=$(git rev-parse HEAD)
if [[ $(git ls-remote origin refs/heads/main | cut -f1) != "$source_sha" ]]; then
  echo "Skipping outdated build"
  exit 0
fi
refs=()
for branch in standard cloud; do
  tree=$(bash generator/build.sh "$branch")
  parent=()
  old="refs/remotes/origin/$branch"
  if git show-ref --verify --quiet "$old"; then
    if [[ $(git rev-parse "$old^{tree}") == "$tree" ]]; then
      echo "$branch is up to date"
      continue
    fi
    parent=(-p "$old")
  fi
  commit=$(git commit-tree "$tree" "${parent[@]}" -m "Build $branch from $source_sha")
  refs+=("$commit:refs/heads/$branch")
done
if (( ${#refs[@]} )); then
  git push --atomic origin "${refs[@]}"
fi
