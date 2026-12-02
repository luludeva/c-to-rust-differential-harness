#!/usr/bin/env bash
# Điều kiện 3 của luật xác nhận UB ngầm cho betagamma.
# Phía C, ma trận ASLR × MALLOC_PERTURB_ × allocator glibc/jemalloc, mỗi ô 3 lần, 4 vector: 96 lần chạy.
# Ước lượng: dưới 15 phút gồm cả build.
set -euo pipefail
export OUT="$PWD/ci-out/ub-cond3-betagamma"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/ub-cond3 RUSTUP_TOOLCHAIN=1.97.0 REPS=3 TO=120
export TRACTOR_PATHS="Public-Tests/B02_synthetic/betagamma_lib" HARVEST_PATHS=""
dpkg -s libjemalloc2 >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libjemalloc2 >/dev/null
bash ci/setup-corpus.sh
{ rustc --version; clang --version | head -1; nproc; uname -a; ldd --version | head -1; dpkg -s libjemalloc2 | grep -i '^version';
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "REPS=$REPS TO=$TO tuần tự"; } > "$OUT/env.txt"
python3 experiments/06-library-census/scripts/ub_cond3.py
tar czf "$OUT/runs.tar.gz" -C "$OUT" runs && rm -rf "$OUT/runs"
