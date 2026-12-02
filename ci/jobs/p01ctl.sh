#!/usr/bin/env bash
# Mốc 2 của checkpoint library: control C-gcc với C-clang trên 10 case mẫu exp 05 (P01 là đối tượng chính).
set -euo pipefail
export OUT="$PWD/ci-out/p01ctl"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/exp05 RUSTUP_TOOLCHAIN=1.97.0 N_INPUTS=200
export EXP05_BUILD="$PWD/experiments/05-library-spike/results/build.json"
{ gcc --version | head -1; clang --version | head -1; cmake --version | head -1; echo "N_INPUTS=$N_INPUTS SEED=0"; } > "$OUT/env.txt"
python3 experiments/07-library-controls/scripts/gcc_clang_control.py
