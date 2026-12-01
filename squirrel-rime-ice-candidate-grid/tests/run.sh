#!/usr/bin/env bash
set -euo pipefail

archive_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
test_dir=$(mktemp -d "${TMPDIR:-/tmp}/squirrel-grid-source.XXXXXX")
trap 'rm -rf -- "$test_dir"' EXIT
cd "$test_dir"

# Use the same three files that the full build applies and tests.
git apply --include='sources/CandidateGridState.swift' \
  --include='tests/CandidateGridStateTests.swift' \
  --include='tests/run-grid-state-tests.sh' \
  "$archive_root/candidate-grid.patch"
export CLANG_MODULE_CACHE_PATH="${CLANG_MODULE_CACHE_PATH:-$test_dir/module-cache}"
bash tests/run-grid-state-tests.sh
