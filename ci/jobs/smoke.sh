#!/usr/bin/env bash
# Job thử trên runner EC2: dựng corpus đã pin, build 9 cặp pilot, tái lập verdict bằng cando_binrunner.
# Kỳ vọng (exp 02/04): kiro static_vars_fpts fail 7/95 vector; 8 cặp còn lại và cả 3 bản C pass toàn bộ.
set -euo pipefail
OUT="$PWD/ci-out"
export CORPUS=$HOME/corpus
export TRACTOR_PATHS="Public-Tests/B02_organic/qmath Public-Tests/B02_synthetic/tu_linkage Public-Tests/B02_synthetic/static_vars_fpts"
HP=""; for s in kiro claude c2rust; do for c in B02_organic/qmath B02_synthetic/tu_linkage B02_synthetic/static-vars-fpts; do HP="$HP /Test-Corpus/$s/$c/"; done; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
export RUSTUP_TOOLCHAIN=1.97.0
B=$HOME/build/smoke OUT=$OUT RUNNER=$CORPUS/cando2/target/release/cando_binrunner \
  bash experiments/04-coverage-pilot/scripts/build_pairs.sh
