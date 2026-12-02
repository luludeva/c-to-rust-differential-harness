#!/usr/bin/env bash
# Bộ kiểm chặn trước lượt chính (harness-design.md mục 7.1) bằng package harness/.
# Thứ tự: V1, V2, V4 (unittest, trên đúng máy đo) -> V6 exe, V6 lib -> V5 exe, V5 lib. Resume theo khoá bản ghi nếu chạy lại.
# Timeout 10 giây mỗi lần chạy (G3 chưa chốt; tham số ghi trong manifest). 6 worker trên 8 vCPU; một phía timeout thì chạy lại 10 lần.
set -euo pipefail
ROOT="$PWD"; OUT="$ROOT/ci-out/harness-checks"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus HARNESS_BUILD=$HOME/build/harness RUSTUP_TOOLCHAIN=1.97.0
# Lấy cả thư mục của từng hệ (10 đường dẫn). Liệt kê từng case (khoảng 3380 đường dẫn) vượt giới hạn kích thước biến môi trường
# của Linux.
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P00_perlin_noise Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
# Đĩa: ghi dung lượng, dọn build của các job
# đã có kết quả trên GitHub (không đụng exp04, exp05 mà budget-sweep-pilot dùng), dừng sớm nếu còn dưới 15 GiB trống.
{ echo "== trước khi dọn"; df -h /; du -sh "$HOME"/build/* "$HOME"/corpus "$HOME"/actions-runner/_work 2>/dev/null | sort -h; } > "$OUT/disk.txt"
rm -rf "$HOME"/build/census-exe-ec2 "$HOME"/build/census-lib "$HOME"/build/census-lib-c7i "$HOME"/build/recheck-* "$HOME"/build/ub-cond3*
# File dump của các lần chạy trước (bản cũ của observe.run_lib không xoá sau khi đọc); bản ghi đã giữ phần cần dùng
rm -rf "$HOME"/build/harness/dumps "$HOME"/build/harness/dumps-rq1 /tmp/harness-run-*
{ echo "== sau khi dọn"; df -h /; } >> "$OUT/disk.txt"; cat "$OUT/disk.txt"
avail=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
[ "$avail" -ge 15 ] || { echo "Chỉ còn ${avail} GiB trống, dừng job"; exit 3; }
# Lưới ổ đĩa: ghi vết dung lượng, giữ chỗ 3 GiB, dừng job khi còn dưới 8 GiB để vẫn nộp được kết quả
source ci/disk-guard.sh
# Bản sao HARVEST: thay toàn bộ mẫu sparse-checkout cũ (lần chạy lỗi đã thêm mẫu lấy cả thư mục hệ)
if [ -d "$CORPUS/harvest/.git" ]; then
  : > "$CORPUS/harvest/.git/info/sparse-checkout"
fi
bash ci/setup-corpus.sh
{ echo "== sau khi lấy corpus"; df -h /; du -sh "$CORPUS"/harvest "$CORPUS"/tractor 2>/dev/null; } >> "$OUT/disk.txt"
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
{ rustc --version; clang --version | head -1; nproc; uname -srm; echo "harness $(git rev-parse HEAD)"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true   # F8: loại máy từ metadata
# Ghi RAM mỗi phút
( while true; do echo "$(date -u +%FT%TZ) $(free -m | awk '/Mem:/{print "used_mb="$3, "avail_mb="$7}')"; sleep 60; done ) > "$OUT/mem.txt" 2>&1 &
MEMLOG=$!; trap 'kill $MEMLOG 2>/dev/null || true; dg_stop' EXIT
python3 -m unittest -v tests.test_v1_compare tests.test_v4_sanitizer tests.test_v2_gen tests.test_rq1_san tests.test_disk_safety tests.test_oracle_fixes tests.test_cap_sens tests.test_nonfinite_rq2_nt tests.test_rq2_runner tests.test_tech_audit tests.test_metrics tests.test_merge_shards tests.test_insensitive tests.test_f3_seed_noinput tests.test_f1_output_cap tests.test_f3_timeout_once tests.test_f8_provenance tests.test_v10_fixes tests.test_f2_san_v12 tests.test_cflag_lib tests.test_f7_funnel tests.test_f4_capsens tests.test_f5_rq2_obs tests.test_f1_f6_night tests.test_d26_metrics tests.test_d26_rq2 tests.test_bnu_v5 tests.test_d26_v5_debug tests.test_a37_judge tests.test_mutants tests.test_v8_gz tests.test_census tests.test_census_run tests.test_case_timeout_checks tests.test_queue_24_6 tests.test_p_rep_source tests.test_sweep tests.test_queue_5_22_23 tests.test_v6_san_sep tests.test_rq_macros tests.test_main_run tests.test_analysis > "$OUT/unittest.txt" 2>&1 || echo "unittest có ca trượt, xem unittest.txt"
tail -3 "$OUT/unittest.txt"
# Bộ nhớ: harness đặt trần 2 GB mỗi lần chạy (observe.MEM_LIMIT); lưới cgroup cho cả job. Thay `ulimit -v`
# tạm thời. Một lần chạy trước hết RAM vì runner convert_pix_lib cấp phát dst.resize(w*h) khoảng 8 GB với state sinh ra.
source ci/mem-cgroup.sh
for k in exe lib; do python3 -m harness v6 --kind $k --out "$OUT/v6" --workers 6 --timeout 10 || echo "v6 $k lỗi"; done
source ci/p-rep-lib3.sh; p3_use "$PWD/ci-in/census-lib3" optional "$OUT/env.txt"   # Q9 (a): V5 lib theo P_rep lần ba nếu đã có ở HEAD
for k in exe lib; do python3 -m harness v5 --kind $k --out "$OUT/v5" --workers 6 --timeout 10 || echo "v5 $k lỗi"; done
python3 experiments/10-harness-checks/scripts/summarize.py "$OUT" > "$OUT/summary.txt" || true
cat "$OUT/summary.txt" || true
bash ci/auto-shutdown.sh
