#!/usr/bin/env bash
# Hỗ trợ phân tích tương đương mốc 3: chạy 62 mutant sống sót trên tập input mở rộng (StateGen seed 1).
# Chẩn đoán, không thuộc harness, không đổi số "harness bắt".
set -euo pipefail
export OUT="$PWD/ci-out/mutlib-ext"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/exp05 RUSTUP_TOOLCHAIN=1.97.0 N_INPUTS=500 EXT_SEED=1
export EXP05_BUILD="$PWD/experiments/05-library-spike/results/build.json"
{ rustc --version; echo "EXT_SEED=$EXT_SEED N_INPUTS=$N_INPUTS"; } > "$OUT/env.txt"
python3 experiments/07-library-controls/scripts/mutlib_ext.py
