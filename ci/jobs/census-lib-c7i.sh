#!/usr/bin/env bash
# Chạy lại census library trên máy đo chính c7i.2xlarge, tuần tự (WORKERS=1), thư mục build mới, cho cùng môi trường với
# census executable EC2; sau census, kiểm lại cặp công bố đỗ mà tái lập trượt (alias.so, 120 giây, 3 lần).
# Census cũ (2 worker, m7i-flex.large) mất khoảng 1 giờ; ước lượng bản tuần tự 2 đến 4 giờ.
set -euo pipefail
export OUT="$PWD/ci-out/census-lib-c7i"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/census-lib-c7i RUSTUP_TOOLCHAIN=1.97.0 WORKERS=1 REPS=3 TO=120
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/*/*_lib/"; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
rm -rf "$B"
{ rustc --version; cargo --version; clang --version | head -1; cmake --version | head -1; nproc; uname -srm
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "TIMEOUT=10 (120 khi công bố đỗ mà có vector không Pass) WORKERS=$WORKERS; kiểm lại REPS=$REPS TO=$TO tuần tự"; } > "$OUT/env.txt"
python3 experiments/06-library-census/scripts/census_lib_c7i.py
tar czf "$OUT/reports.tar.gz" -C "$OUT" reports && rm -rf "$OUT/reports"
ls -la "$OUT"
