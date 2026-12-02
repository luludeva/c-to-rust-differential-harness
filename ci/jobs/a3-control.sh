#!/usr/bin/env bash
# J4a (kế hoạch A3-A7 mục 2.5, 3.1, 3.3; Q4 (b), Q5 (b), Q6 (a)): mutant control A3 trên bộ a3-seed2, chỉ ở L* (riêng exe và lib),
# `python3 -m harness.sweep a3` rồi `report-a3` (bảng C chặn, bảng D báo). Chạy ở commit đo C*, cùng commit với sweep-a7 (pha R dùng lại).
# Đầu vào: bộ mutant từ đầu nhánh results/mutants-gen (J0); pha R ở L* và mức L* từ results/sweep-a7 (J3) qua ci/lstar.sh; file nhãn
# tương đương: nhánh cấu hình config/a3-labels, file
# ci-config/labels-a3-seed2-<kind>.jsonl; khoá bằng commit của nhánh đó (harness.sweep --labels-commit so nội dung với blob), sha256 và
# commit ghi vào provenance; harness.sweep từ chối chạy khi file chưa khoá hoặc thiếu nhãn cho mutant nào build được mà vector không bắt.
# Không có nhánh hoặc thiếu file thì job dừng (mã 2).
# Ước tính 1 đến 2 giờ máy.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/a3-control"; mkdir -p "$OUT"
IN="$ROOT/ci-in/a3-control"
export CORPUS=$HOME/corpus RUSTUP_TOOLCHAIN=1.97.0 HARNESS_BUILD=$HOME/build/a3-control
WORKERS=6 TIMEOUT=10
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
{ echo "job a3-control"; echo "commit $(git rev-parse HEAD)"; echo "start $(date -u +%FT%TZ)"; } > "$OUT/provenance.txt"
git fetch -q --depth=1 origin +refs/heads/config/a3-labels:refs/remotes/origin/config/a3-labels \
  || { echo "không có nhánh config/a3-labels: chưa có file nhãn đã khoá, dừng" | tee -a "$OUT/provenance.txt"; exit 2; }
LC=$(git rev-parse refs/remotes/origin/config/a3-labels); mkdir -p "$IN/labels"
for k in exe lib; do
  f="ci-config/labels-a3-seed2-$k.jsonl"
  git show "$LC:$f" > "$IN/labels/$k.jsonl" 2>/dev/null || { echo "config/a3-labels $LC thiếu $f, dừng" | tee -a "$OUT/provenance.txt"; exit 2; }
  echo "nhãn $k: config/a3-labels $LC:$f sha256 $(sha256sum "$IN/labels/$k.jsonl" | cut -d' ' -f1)" >> "$OUT/provenance.txt"
done
source ci/disk-guard.sh
( while true; do echo "$(date -u +%FT%TZ) $(free -m | awk '/Mem:/{print "used_mb="$3, "avail_mb="$7}')"; sleep 60; done ) > "$OUT/mem.txt" 2>&1 &
MEMLOG=$!; trap 'kill $MEMLOG 2>/dev/null || true; dg_stop' EXIT
source ci/fetch-results.sh; source ci/lstar.sh
lstar_setup "$IN/sweep" "$OUT/provenance.txt"
GEN_COMMIT=$(fr_fetch mutants-gen "$IN/gen") || { echo "không lấy được results/mutants-gen, dừng"; exit 2; }
GEN="$IN/gen/ci-out/mutants-gen/a3-seed2"
echo "mutants-gen: results $GEN_COMMIT, chạy ở $(fr_source "$IN/gen")" >> "$OUT/provenance.txt"
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
{ rustc --version; clang --version | head -1; nproc; uname -srm; echo "harness $(git rev-parse HEAD)"
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "WORKERS=$WORKERS TIMEOUT=$TIMEOUT L*: exe $LSTAR_EXE, lib $LSTAR_LIB"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true
source ci/mem-cgroup.sh
for k in exe lib; do
  L=$(lstar_of $k); LAB="$IN/labels/$k.jsonl"; SHA=$(sha256sum "$LAB" | cut -d' ' -f1)
  echo "== a3 $k ở $L $(date -u +%FT%TZ)" | tee -a "$OUT/provenance.txt"
  rc=0; python3 -m harness.sweep a3 --kind "$k" --level "$L" --set a3-seed2 --labels "$LAB" --labels-sha256 "$SHA" --labels-commit "$LC:ci-config/labels-a3-seed2-$k.jsonl" \
    --mutants "$GEN/$k" --phase-r "$SWEEP_DIR/$L" --out "$OUT" --workers "$WORKERS" --timeout "$TIMEOUT" > "$OUT/a3-$k-output.txt" 2>&1 || rc=$?
  echo "$rc" > "$OUT/a3-$k-exit.txt"; tail -3 "$OUT/a3-$k-output.txt"
  python3 -m harness.sweep report-a3 --kind "$k" --out "$OUT" --labels "${!lab}" > "$OUT/report-a3-$k.txt" 2>&1 || echo "report-a3 $k lỗi"
done
echo "end $(date -u +%FT%TZ)" >> "$OUT/provenance.txt"
