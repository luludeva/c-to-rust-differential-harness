#!/usr/bin/env bash
# Chép tóm tắt job sweep-a7 từ nhánh results/sweep-a7 (54c5a9a) vào results/.
set -euo pipefail
cd "$(dirname "$0")/.."
git fetch --depth=1 origin results/sweep-a7
for f in select.md mutants-gen-summary.txt provenance.txt; do git show FETCH_HEAD:ci-out/sweep-a7/$f > results/$f; done
