#!/usr/bin/env bash
# Kiểm máy nhãn DEAD của exp 04 (mutant-equivalence.md): coverage phía Rust của bản dịch gốc trên đúng các input mutant control đã dùng.
set -euo pipefail
export OUT="$PWD/ci-out/cov04"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/cov04 B04=$HOME/build/exp04 RUSTUP_TOOLCHAIN=1.97.0
rustup component add llvm-tools --toolchain 1.97.0 >/dev/null 2>&1 || true
{ rustc --version; ls "$(rustc --print sysroot)/lib/rustlib/x86_64-unknown-linux-gnu/bin"; ls -d $B04/afl-out/*-s0 2>/dev/null || echo "no afl-out"; } > "$OUT/env.txt"
python3 experiments/04-coverage-pilot/scripts/dead_check.py
