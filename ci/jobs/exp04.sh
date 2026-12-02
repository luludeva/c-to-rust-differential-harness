#!/usr/bin/env bash
# Pilot exp 04 đầy đủ trên runner EC2: build 9 cặp, tầng M/MS (3 seed, 10k input), tầng A (AFL++ 10k execs, 3 seed),
# negative control, mutant (c2rust, kiro, claude × 3 case). Thiết kế: experiments/04-coverage-pilot/README.md.
set -euo pipefail
export OUT="$PWD/ci-out/exp04"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/exp04 RUNNER=$HOME/corpus/cando2/target/release/cando_binrunner
export RUSTUP_TOOLCHAIN=1.97.0 AFL_SKIP_CPUFREQ=1 AFL_NO_AFFINITY=1
export TRACTOR_PATHS="Public-Tests/B02_organic/qmath Public-Tests/B02_synthetic/tu_linkage Public-Tests/B02_synthetic/static_vars_fpts"
HP=""; for s in kiro claude c2rust; do for c in B02_organic/qmath B02_synthetic/tu_linkage B02_synthetic/static-vars-fpts; do HP="$HP /Test-Corpus/$s/$c/"; done; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
{ rustc --version; cargo --version; clang --version | head -1; afl-fuzz -h 2>&1 | grep -m1 -o 'afl-fuzz++[0-9.a-z]*' || true; nproc; free -g | head -2; uname -srm; } > "$OUT/env.txt"
bash experiments/04-coverage-pilot/scripts/build_pairs.sh
bash experiments/04-coverage-pilot/scripts/run_all.sh
# Dữ liệu chi tiết từng input nén lại; các file tổng hợp giữ dạng thường để đọc trực tiếp
tar czf "$OUT/layers-afl.tar.gz" -C "$OUT" layers afl && rm -rf "$OUT/layers" "$OUT/afl"
ls -la "$OUT" "$OUT/mutants"
