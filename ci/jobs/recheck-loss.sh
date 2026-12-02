#!/usr/bin/env bash
# DoD mốc 1: kiểm lại 22 ca hao hụt P_acc → P_rep của census library,
# tuần tự, timeout 120 giây, 3 lần; .so lệch tên đặt alias.
set -euo pipefail
export OUT="$PWD/ci-out/recheck-loss"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/census-lib RUSTUP_TOOLCHAIN=1.97.0 REPS=3 TO=120
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/*/*_lib/"; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
{ rustc --version; clang --version | head -1; nproc; echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)";
  echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"; echo "REPS=$REPS TO=$TO tuần tự"; } > "$OUT/env.txt"
python3 experiments/06-library-census/scripts/recheck_loss.py
tar czf "$OUT/reports.tar.gz" -C "$OUT" reports && rm -rf "$OUT/reports"
