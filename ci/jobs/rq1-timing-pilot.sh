#!/usr/bin/env bash
# Đo thời gian lượt chính bằng mô-đun RQ1 thật (harness/rq1.py) trên case pilot, 3 mức ngân sách, seed 0.
# Mức (như budget-sweep-pilot): x1 exe 3000/3000 input mỗi tầng M, MS + AFL -E 10000, lib 200 input; x3 9000/30000/600;
# x10 30000/100000/2000. 6 worker, timeout 10 giây. Build dùng chung giữa các mức (cache), nên chi phí build đo ở mức đầu tiên.
set -euo pipefail
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-timing-pilot"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus HARNESS_BUILD=$HOME/build/rq1-timing RUSTUP_TOOLCHAIN=1.97.0 AFL_SKIP_CPUFREQ=1 AFL_NO_AFFINITY=1
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P00_perlin_noise Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
{ echo "== trước khi chạy"; df -h /; du -sh "$HOME"/build/* 2>/dev/null | sort -h; } > "$OUT/disk.txt"
avail=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
[ "$avail" -ge 15 ] || { echo "Chỉ còn ${avail} GiB trống, dừng job"; exit 3; }
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
{ rustc --version; clang --version | head -1; afl-fuzz -h 2>&1 | grep -m1 -o 'afl-fuzz++[0-9.a-z]*' || true; nproc; uname -srm
  echo "harness $(git rev-parse HEAD)"; } > "$OUT/env.txt"
( while true; do echo "$(date -u +%FT%TZ) $(free -m | awk '/Mem:/{print "used_mb="$3, "avail_mb="$7}')"; sleep 60; done ) > "$OUT/mem.txt" 2>&1 &
MEMLOG=$!; trap 'kill $MEMLOG 2>/dev/null || true' EXIT
for lvl in "x1 3000 10000 200" "x3 9000 30000 600" "x10 30000 100000 2000"; do
  set -- $lvl; L=$1
  python3 -m harness.rq1 --pilot --kind exe --tag $L --out "$OUT/$L" --seeds 0 --workers 6 --timeout 10 --budget $2 --afl-execs $3 || echo "exe $L lỗi"
  python3 -m harness.rq1 --pilot --kind lib --tag $L --out "$OUT/$L" --seeds 0 --workers 6 --timeout 10 --n-inputs $4 || echo "lib $L lỗi"
  # divergence của pilot không cần để ước tính thời gian; nén lại để nhánh kết quả gọn
  tar czf "$OUT/$L/div.tar.gz" -C "$OUT/$L" div && rm -rf "$OUT/$L/div"
  { echo "== sau $L"; df -h /; } >> "$OUT/disk.txt"
done
bash ci/auto-shutdown.sh
