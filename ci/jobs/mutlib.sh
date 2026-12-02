#!/usr/bin/env bash
# Mốc 3 của checkpoint library: mutant control cho library, đột biến chỉ dòng được vector gốc chạy.
set -euo pipefail
export OUT="$PWD/ci-out/mutlib"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/exp05 RUSTUP_TOOLCHAIN=1.97.0 N_INPUTS=200
export EXP05_BUILD="$PWD/experiments/05-library-spike/results/build.json"
rustup component add llvm-tools --toolchain 1.97.0 >/dev/null 2>&1 || true
{ rustc --version; ls "$(rustc --print sysroot)/lib/rustlib/x86_64-unknown-linux-gnu/bin"; echo "N=12 SEED=0 N_INPUTS=$N_INPUTS"; } > "$OUT/env.txt"
python3 experiments/07-library-controls/scripts/mutants_lib.py
