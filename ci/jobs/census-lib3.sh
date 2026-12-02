#!/usr/bin/env bash
# J2: census library lần ba bằng `python3 -m harness.census`, để bản sửa
# tiến trình mồ côi có hiệu lực; tuần tự (--workers 1) và thư mục build mới như census-lib-c7i.
# Sau census: kiểm lại hao hụt (trong harness.census), rồi so với lần 1 (census-lib.jsonl) và lần 2 (census-lib-c7i.jsonl) theo cặp,
# liệt kê mọi khác biệt, kèm chốt chặn orphans_after = 0 ở mọi bản ghi (compare_census_3runs.py). Lần ba thay P_rep library (Q9 (a)):
# đổi pairs.DEFAULT là việc sau. Chạy ở commit đo C* (Q11 (a)).
# Ước tính: khoảng 2 giờ như census c7i; runner gọi từng vector một nên có thể chậm hơn.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/census-lib3"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/census-lib3 RUSTUP_TOOLCHAIN=1.97.0
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/*/*_lib/"; done
export HARVEST_PATHS="$HP"
{ echo "job census-lib3"; echo "commit $(git rev-parse HEAD)"; echo "start $(date -u +%FT%TZ)"; } > "$OUT/provenance.txt"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
# Thư mục build mới (như census-lib-c7i): không dùng lại build của lần trước
rm -rf "$B"
{ rustc --version; cargo --version; clang --version | head -1; cmake --version | head -1; nproc; uname -srm
  echo "harness $(git rev-parse HEAD)"; echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "python3 -m harness.census --out $OUT --build $B --workers 1 (timeout 10, 120 khi công bố đỗ mà có vector không Pass; kiểm lại 3 lần 120 giây)"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true   # F8: IMDS
# Lưới cgroup cho cả job. Hai lần cũ chạy không có lưới; census không đặt trần bộ nhớ mỗi lần chạy (mem_limit=0)
# như census_lib.py, nên lưới chỉ đổi kết cục khi cả job vượt 13 GiB (khi đó lần cũ có thể đã làm máy OOM).
source ci/mem-cgroup.sh
rc=0; python3 -m harness.census --out "$OUT" --build "$B" --workers 1 > "$OUT/census-output.txt" 2>&1 || rc=$?
echo "$rc" > "$OUT/census-exit.txt"; tail -5 "$OUT/census-output.txt"
echo "census xong $(date -u +%FT%TZ), exit $rc" >> "$OUT/provenance.txt"
# So ba lần trước khi nén (đọc report ở thư mục), rồi nén report
python3 experiments/06-library-census/scripts/compare_census_3runs.py --run3 "$OUT" --json "$OUT/compare-3runs.json" > "$OUT/compare-3runs.txt" 2>&1 \
  && echo "chốt chặn mồ côi: đạt" || echo "chốt chặn mồ côi trượt hoặc so lỗi, xem compare-3runs.txt"
grep '^==' "$OUT/compare-3runs.txt" || true
for d in reports recheck-reports; do
  [ -d "$OUT/$d" ] && tar czf "$OUT/$d.tar.gz" -C "$OUT" "$d" && rm -rf "$OUT/$d"
done
{ echo "end $(date -u +%FT%TZ)"; du -sh "$B" 2>/dev/null; } >> "$OUT/provenance.txt"
ls -la "$OUT"
