#!/usr/bin/env bash
# Mốc 1 của checkpoint library: census library × 10 hệ, tái lập verdict TRACTOR, phễu P0 → P_acc → P_rep.
set -euo pipefail
export OUT="$PWD/ci-out/census-lib"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/census-lib RUSTUP_TOOLCHAIN=1.97.0 WORKERS=2
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/*/*_lib/"; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
{ rustc --version; cargo --version; clang --version | head -1; cmake --version | head -1; nproc; uname -srm
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "TIMEOUT=10 (120 khi công bố đỗ mà có vector không Pass) WORKERS=$WORKERS"; } > "$OUT/env.txt"
python3 experiments/06-library-census/scripts/census_lib.py
tar czf "$OUT/reports.tar.gz" -C "$OUT" reports && rm -rf "$OUT/reports"
ls -la "$OUT"
