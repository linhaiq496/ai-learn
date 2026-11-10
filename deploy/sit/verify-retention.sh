#!/usr/bin/env bash
set -Eeuo pipefail
# Runs only against temporary fixtures; never connects to the SIT server.
SCRIPT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
PROJECTS=$(cd "$SCRIPT/../../.." && pwd -P)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/sit-retention-XXXXXX")
WORK=$(realpath -e -- "$WORK")
[[ "${WORK##*/}" == sit-retention-* ]] || exit 1
trap 'rm -rf -- "$WORK"' EXIT

for project in my-awesome-font-project yudao-template-project-min-font yudao-template-project; do
  file="$PROJECTS/$project/deploy/sit/publish.sh"
  if [[ "$project" == yudao-template-project ]]; then file="$SCRIPT/deploy.sh"; fi
  bash -n "$file"
  source <(sed -n '/^prune_releases() {$/,/^}$/p' "$file")
  BASE="$WORK/$project"
  mkdir -p "$BASE/releases"
  for number in {1..6}; do
    mkdir "$BASE/releases/build-$number"
    touch -t "20260101000$number" "$BASE/releases/build-$number"
  done
  # A rollback must preserve the older active and previous versions.
  ID=build-1 OLD=releases/build-2
  prune_releases
  [[ "$(find "$BASE/releases" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 3 ]]
  for number in 1 2 6; do [[ -d "$BASE/releases/build-$number" ]]; done

  mkdir "$BASE/releases/build-7"
  ID=build-7 OLD=releases/build-1
  prune_releases
  [[ ! -e "$BASE/releases/build-2" ]]
  for number in 1 6 7; do [[ -d "$BASE/releases/build-$number" ]]; done
  prune_releases # Repeating cleanup is safe.

  # Unexpected paths abort before any deletion.
  mkdir "$BASE/releases/invalid name" "$BASE/releases/build-8"
  if prune_releases; then echo 'Accepted an invalid directory' >&2; exit 1; fi
  [[ "$(find "$BASE/releases" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 5 ]]
  mv "$BASE/releases" "$BASE/real-releases"
  ln -s real-releases "$BASE/releases"
  if prune_releases; then echo 'Accepted a releases symlink' >&2; exit 1; fi
  [[ -d "$BASE/real-releases/build-1" ]]
  echo "PASS: $project retention limit, protected rollback versions, repeat cleanup and path validation"
done
