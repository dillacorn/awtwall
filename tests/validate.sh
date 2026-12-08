#!/usr/bin/env bash
# Portable validation entrypoint; used by contributors and active CI.
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."

for dependency in git jq; do
  command -v "$dependency" >/dev/null || {
    printf 'Missing validation dependency: %s\n' "$dependency" >&2
    exit 1
  }
done

shopt -s nullglob
tests=(tests/test-*.sh)
(( ${#tests[@]} > 0 )) || { printf 'No regression tests found\n' >&2; exit 1; }
for file in awtwall awtwall-installer awtwall-update tests/validate.sh "${tests[@]}"; do
  bash -n "$file"
done
for test_file in "${tests[@]}"; do
  printf '\n=== %s ===\n' "$test_file"
  bash "$test_file"
done
git diff --check HEAD
printf '\nPASS: awtwall validation (%s regression scripts)\n' "${#tests[@]}"
