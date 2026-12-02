#!/usr/bin/env bash
# Exp 21: như budget-sweep-pilot nhưng bộ sinh lấy từ harness/gen (experiments/21-sweep-harness-gen/scripts/run_accept.py).
# Hiệu chỉnh ngân sách trên pilot (đầu vào memo W6, Protocol Freeze).
# Chạy lại nguyên quy trình nghiệm thu harness v2 (accept_exe.py, accept_lib.py; bộ mutant seed 1) ở 3 mức ngân sách:
# x1 executable BUDGET=3000 AFL_EXECS=10000 library N_INPUTS=200
#   x3  executable BUDGET=9000  AFL_EXECS=30000   library N_INPUTS=600
#   x10 executable BUDGET=30000 AFL_EXECS=100000  library N_INPUTS=2000
# Đo: số mutant bị bắt theo mức (độ nhạy), thời gian thực mỗi tầng. Thư mục AFL tách theo mức để không dùng lại queue cũ.
# Chỉ case pilot. Mức thấp chạy trước; job chạm giới hạn
# 1440 phút thì kết quả các mức đã xong vẫn được đẩy.
set -euo pipefail
ROOT="$PWD"; export OUT_ALL="$ROOT/ci-out/budget-sweep-hgen"; mkdir -p "$OUT_ALL"
export CORPUS=$HOME/corpus RUSTUP_TOOLCHAIN=1.97.0 AFL_SKIP_CPUFREQ=1 AFL_NO_AFFINITY=1
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude c2rust; do HP="$HP /Test-Corpus/$s/*/*_lib/"; for c in B02_organic/qmath B02_synthetic/tu_linkage B02_synthetic/static-vars-fpts; do HP="$HP /Test-Corpus/$s/$c/"; done; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
rustup component add llvm-tools --toolchain 1.97.0 >/dev/null 2>&1 || true
{ rustc --version; clang --version | head -1; gcc --version | head -1; afl-fuzz -h 2>&1 | grep -m1 -o 'afl-fuzz++[0-9.a-z]*' || true; nproc; uname -srm
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"; echo "MUT_SEED=1 N=12"; echo "harness $(git rev-parse HEAD)"; } > "$OUT_ALL/env.txt"
EXE_B=$HOME/build/exp04
# giữ queue AFL cũ ra chỗ riêng, không xoá
for d in afl-out afl-out-v2; do [ -d "$EXE_B/$d" ] && [ ! -d "$EXE_B/$d.keep-2026-10-21" ] && mv "$EXE_B/$d" "$EXE_B/$d.keep-2026-10-21"; done
export RUNNER=$HOME/corpus/cando2/target/release/cando_binrunner EXP05_BUILD="$ROOT/experiments/05-library-spike/results/build.json"
B=$HOME/build/exp05 OUT="$OUT_ALL/gcc-clang-v1" python3 experiments/07-library-controls/scripts/gcc_clang_control.py
for lvl in "x1 3000 10000 200" "x3 9000 30000 600" "x10 30000 100000 2000"; do
  set -- $lvl; L=$1
  rm -rf "$EXE_B/afl-out" "$EXE_B/afl-out-v2"
  t0=$(date +%s)
  B=$EXE_B BUDGET=$2 AFL_EXECS=$3 OUT="$OUT_ALL/$L/exe" python3 experiments/21-sweep-harness-gen/scripts/run_accept.py exe || echo "exe $L lỗi"
  t1=$(date +%s)
  B=$HOME/build/exp05 N_INPUTS=$4 OUT="$OUT_ALL/$L/lib" python3 experiments/21-sweep-harness-gen/scripts/run_accept.py lib || echo "lib $L lỗi"
  t2=$(date +%s)
  echo "$L exe_secs=$((t1-t0)) lib_secs=$((t2-t1)) BUDGET=$2 AFL_EXECS=$3 N_INPUTS=$4" | tee -a "$OUT_ALL/timing.txt"
  mkdir -p "$OUT_ALL/$L/afl"; tar czf "$OUT_ALL/$L/afl/afl-out-v2.tar.gz" -C "$EXE_B" afl-out-v2 2>/dev/null || true
done
find "$OUT_ALL" -type d -name reports -prune -exec sh -c 'tar czf "$1.tar.gz" -C "$(dirname "$1")" reports && rm -rf "$1"' _ {} \;
bash ci/auto-shutdown.sh
