#!/usr/bin/env bash
# Điều kiện 3 của luật UB ngầm cho 3 cặp executable "output khác":
# phía C của generic_foreach và pointer_comparison_ascii_art, ma trận ASLR × MALLOC_PERTURB_ × allocator, 3 lần mỗi ô.
# Ước lượng: dưới 30 phút.
set -euo pipefail
export OUT="$PWD/ci-out/ub-cond3-exe"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/ub-cond3-exe RUSTUP_TOOLCHAIN=1.97.0 REPS=3 TO=120
export TRACTOR_PATHS="Public-Tests/B02_synthetic/generic_foreach Public-Tests/B02_synthetic/pointer_comparison_ascii_art" HARVEST_PATHS=""
dpkg -s libjemalloc2 >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libjemalloc2 >/dev/null
bash ci/setup-corpus.sh
{ rustc --version; clang --version | head -1; nproc; uname -a; ldd --version | head -1; dpkg -s libjemalloc2 | grep -i '^version';
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "REPS=$REPS TO=$TO tuần tự"; } > "$OUT/env.txt"
python3 experiments/02-harvest-repro/scripts/ub_cond3_exe.py
tar czf "$OUT/reports.tar.gz" -C "$OUT" reports && rm -rf "$OUT/reports"
