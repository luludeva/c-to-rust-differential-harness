#!/usr/bin/env bash
# J3 (kế hoạch A3-A7 mục 2.2, 2.3, 3.1, 3.2, 4.2): sweep chọn ngân sách A7 (b) trên package, `python3 -m harness.sweep a7` cho exe và lib,
# mức x1, x3, x10 (pha R = rq1 --pilot mỗi mức vào OUT/<mức>/, pha M vào OUT/<mức>/sweep-<kind>/), rồi `select` (luật chọn mức, Q2 (c),
# estimate.py sửa cơ học, trần 72 giờ, Q3 (c) tham khảo). Chạy ở commit đo C* (Q11 (a)); a3-control và compiler-control dùng lại pha R
# của job này, nên phải chạy đúng cùng commit (harness.sweep kiểm repo_commit của pha R bằng HEAD).
# Đầu vào bộ mutant: đầu nhánh results/mutants-gen (job mutants-gen, J0), tải vào ci-out/sweep-a7/_inputs/ (không nằm trong OUT gửi lên
# results); artefact mutant đọc theo đường dẫn tuyệt đối trên máy (~/build/mutants-gen), sweep kiểm sha256 từng artefact.
# Phụ thuộc: J0 (mutants-gen) xong và kiểm danh tính a7-seed1 đạt; J2 (census-lib3) xong trước nếu muốn N_k của estimate.py theo P_rep mới
# (kế hoạch mục 4.3 bước 4). Ước tính 2,5 đến 5 giờ máy.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/sweep-a7"; mkdir -p "$OUT"
IN="$ROOT/ci-in/sweep-a7"   # đầu vào tải từ results/*, ngoài ci-out nên không bị đẩy lại lên nhánh kết quả
export CORPUS=$HOME/corpus RUSTUP_TOOLCHAIN=1.97.0 AFL_SKIP_CPUFREQ=1 AFL_NO_AFFINITY=1
# 3.2: HARNESS_BUILD mới (ở 71fb40d cache build làm số build mỗi case bằng 0 trong estimate.py). Không đặt HARNESS_RUNDIR (giới hạn độ
# dài đường dẫn unix socket), để mặc định /tmp.
export HARNESS_BUILD=$HOME/build/sweep-a7
WORKERS=6 TIMEOUT=10
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
{ echo "job sweep-a7"; echo "commit $(git rev-parse HEAD)"; echo "start $(date -u +%FT%TZ)"; } > "$OUT/provenance.txt"
source ci/disk-guard.sh
( while true; do echo "$(date -u +%FT%TZ) $(free -m | awk '/Mem:/{print "used_mb="$3, "avail_mb="$7}')"; sleep 60; done ) > "$OUT/mem.txt" 2>&1 &
MEMLOG=$!; trap 'kill $MEMLOG 2>/dev/null || true; dg_stop' EXIT
source ci/fetch-results.sh
rm -rf "$IN"; GEN_COMMIT=$(fr_fetch mutants-gen "$IN") || { echo "không lấy được results/mutants-gen, dừng"; exit 2; }
GEN="$IN/ci-out/mutants-gen/a7-seed1"
{ echo "mutants-gen: results $GEN_COMMIT, chạy ở $(fr_source "$IN"), exit $(cat "$IN/ci-out/exit-code.txt" 2>/dev/null)"
  for k in exe lib; do echo "mutants-$k.jsonl sha256 $(sha256sum "$GEN/$k/mutants-$k.jsonl" | cut -d' ' -f1)"; done; } >> "$OUT/provenance.txt"
cp "$IN/ci-out/mutants-gen/summary.txt" "$OUT/mutants-gen-summary.txt" 2>/dev/null || true
source ci/p-rep-lib3.sh; p3_use "$ROOT/ci-in/census-lib3" required "$OUT/provenance.txt" || { echo "thiếu census-lib3 ở HEAD, dừng"; exit 2; }   # Q9 (a)
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
rm -rf "$HARNESS_BUILD"
{ rustc --version; clang --version | head -1; afl-fuzz -h 2>&1 | grep -m1 -o 'afl-fuzz++[0-9.a-z]*' || true; nproc; uname -srm
  echo "harness $(git rev-parse HEAD)"; echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "WORKERS=$WORKERS TIMEOUT=$TIMEOUT HARNESS_BUILD=$HARNESS_BUILD (xoá trước job)"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true
source ci/mem-cgroup.sh
for k in exe lib; do
  echo "== a7 $k $(date -u +%FT%TZ)" | tee -a "$OUT/provenance.txt"
  rc=0; python3 -m harness.sweep a7 --kind "$k" --out "$OUT" --mutants "$GEN/$k" --levels x1,x3,x10 --workers "$WORKERS" --timeout "$TIMEOUT" \
    > "$OUT/a7-$k-output.txt" 2>&1 || rc=$?
  echo "$rc" > "$OUT/a7-$k-exit.txt"; tail -5 "$OUT/a7-$k-output.txt"
done
echo "== select $(date -u +%FT%TZ)" | tee -a "$OUT/provenance.txt"
python3 -m harness.sweep select --out "$OUT" > "$OUT/select.md" 2>&1 || echo "select lỗi, xem select.md"
cat "$OUT/select.md" || true
{ echo "end $(date -u +%FT%TZ)"; df -h / | tail -1; du -sh "$OUT" "$HARNESS_BUILD" 2>/dev/null; } >> "$OUT/provenance.txt"
