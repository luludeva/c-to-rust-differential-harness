#!/usr/bin/env bash
# Nghiệm thu harness v2.
# Library: bộ mutant mới seed 1 trên 9 case mẫu exp 05, v1 với v2, control C-gcc với C-clang trên input v2.
# Executable: bộ mutant mới seed 1 (chỉ dòng được chạy) trên 3 case pilot exp 04, v1 với v2 (M, MS, AFL), negative control v2.
set -euo pipefail
ROOT="$PWD"; export OUT_ALL="$ROOT/ci-out/harness-v2-accept"; mkdir -p "$OUT_ALL"
export CORPUS=$HOME/corpus RUSTUP_TOOLCHAIN=1.97.0 N_INPUTS=200 AFL_SKIP_CPUFREQ=1 AFL_NO_AFFINITY=1
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude c2rust; do HP="$HP /Test-Corpus/$s/*/*_lib/"; for c in B02_organic/qmath B02_synthetic/tu_linkage B02_synthetic/static-vars-fpts; do HP="$HP /Test-Corpus/$s/$c/"; done; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
rustup component add llvm-tools --toolchain 1.97.0 >/dev/null 2>&1 || true
{ rustc --version; clang --version | head -1; gcc --version | head -1; afl-fuzz -h 2>&1 | grep -m1 -o 'afl-fuzz++[0-9.a-z]*' || true; nproc
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "MUT_SEED=1 N=12 N_INPUTS=$N_INPUTS BUDGET_EXE=3000 AFL_EXECS=10000"; } > "$OUT_ALL/env.txt"

# Library
export B=$HOME/build/exp05 EXP05_BUILD="$ROOT/experiments/05-library-spike/results/build.json"
OUT="$OUT_ALL/gcc-clang-v1" python3 experiments/07-library-controls/scripts/gcc_clang_control.py   # dựng lại C-gcc (cờ CLANG_EXECUTABLE), kèm control v1
OUT="$OUT_ALL/lib" python3 experiments/08-harness-v2/scripts/accept_lib.py

# Executable
export B=$HOME/build/exp04 RUNNER=$HOME/corpus/cando2/target/release/cando_binrunner
[ -x "$B/rust/c2rust/qmath/release/driver" ] || OUT="$OUT_ALL/exe" bash experiments/04-coverage-pilot/scripts/build_pairs.sh
OUT="$OUT_ALL/exe" python3 experiments/08-harness-v2/scripts/accept_exe.py
