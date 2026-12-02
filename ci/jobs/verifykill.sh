#!/usr/bin/env bash
# Ngưỡng A2.10: xác nhận 11 mutant harness bắt và 14 input lệch của kiro-encode_base64_lib
# là lệch thật hay báo nhầm. Dùng lại build của exp 05 trên EC2.
set -euo pipefail
export OUT="$PWD/ci-out/verifykill"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/exp05 RUSTUP_TOOLCHAIN=1.97.0 N_INPUTS=200
export EXP05_BUILD="$PWD/experiments/05-library-spike/results/build.json"
{ rustc --version; echo "SEED=0 N_INPUTS=$N_INPUTS REPS=2"; } > "$OUT/env.txt"
python3 experiments/07-library-controls/scripts/verify_kills.py
