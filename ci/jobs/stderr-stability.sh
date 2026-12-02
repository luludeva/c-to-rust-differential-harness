#!/usr/bin/env bash
# Exp 13: độ ổn định stderr của cùng một binary qua hai lần chạy trên case pilot. Luật đọc kết quả đăng ký trước ở
# experiments/13-stderr-stability/README.md. Input như job đo thời gian mức x1, seed 0; 6 worker, timeout 10 giây.
# Dùng chung thư mục build với rq1-timing-pilot để không build lại các bản Rust.
set -euo pipefail
ROOT="$PWD"; OUT="$ROOT/ci-out/stderr-stability"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus HARNESS_BUILD=$HOME/build/rq1-timing RUSTUP_TOOLCHAIN=1.97.0 AFL_SKIP_CPUFREQ=1 AFL_NO_AFFINITY=1
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P00_perlin_noise Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
{ echo "== trước khi chạy"; df -h /; } > "$OUT/disk.txt"
avail=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
[ "$avail" -ge 15 ] || { echo "Chỉ còn ${avail} GiB trống, dừng job"; exit 3; }
source ci/disk-guard.sh
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
{ rustc --version; clang --version | head -1; nproc; uname -srm; echo "harness $(git rev-parse HEAD)"; } > "$OUT/env.txt"
( while true; do echo "$(date -u +%FT%TZ) $(free -m | awk '/Mem:/{print "used_mb="$3, "avail_mb="$7}')"; sleep 60; done ) > "$OUT/mem.txt" 2>&1 &
MEMLOG=$!; trap 'kill $MEMLOG 2>/dev/null || true; dg_stop' EXIT
source ci/mem-cgroup.sh
for k in exe lib; do
  python3 experiments/13-stderr-stability/scripts/stability.py --kind $k --out "$OUT" --workers 6 --timeout 10 || echo "$k lỗi"
done
rm -rf "$HARNESS_BUILD/dumps-stderr-stab"
{ echo "== sau khi chạy"; df -h /; } >> "$OUT/disk.txt"
cat "$OUT"/summary-*.json || true
bash ci/auto-shutdown.sh
