#!/usr/bin/env bash
# J4b (kế hoạch A3-A7 mục 2.5, 3.4; Q7 (b)): compiler control GCC với Clang trên 10 library pilot cộng 3 executable pilot, ở L* (riêng
# exe và lib), `python3 -m harness.sweep cc` rồi `report-cc`. Input: tập input pha R của sweep-a7 ở L*, seed 0 (kế hoạch mục 3.4).
# Chạy ở commit đo C*, cùng commit với sweep-a7. Mã G1 đến G4 gán sau job; `report-cc --codes F` chạy lại ngoài job.
# Ước tính dưới 0,5 đến 1 giờ máy.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/compiler-control"; mkdir -p "$OUT"
IN="$ROOT/ci-in/compiler-control"
export CORPUS=$HOME/corpus RUSTUP_TOOLCHAIN=1.97.0 HARNESS_BUILD=$HOME/build/compiler-control
WORKERS=6 TIMEOUT=10
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
{ echo "job compiler-control"; echo "commit $(git rev-parse HEAD)"; echo "start $(date -u +%FT%TZ)"; } > "$OUT/provenance.txt"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/fetch-results.sh; source ci/lstar.sh
lstar_setup "$IN/sweep" "$OUT/provenance.txt"
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
{ rustc --version; clang --version | head -1; gcc --version | head -1; cmake --version | head -1; nproc; uname -srm
  echo "harness $(git rev-parse HEAD)"; echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"
  echo "WORKERS=$WORKERS TIMEOUT=$TIMEOUT L*: exe $LSTAR_EXE, lib $LSTAR_LIB"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true
source ci/mem-cgroup.sh
for k in exe lib; do
  L=$(lstar_of $k)
  echo "== cc $k ở $L $(date -u +%FT%TZ)" | tee -a "$OUT/provenance.txt"
  rc=0; python3 -m harness.sweep cc --kind "$k" --level "$L" --phase-r "$SWEEP_DIR/$L" --out "$OUT" --workers "$WORKERS" --timeout "$TIMEOUT" \
    > "$OUT/cc-$k-output.txt" 2>&1 || rc=$?
  echo "$rc" > "$OUT/cc-$k-exit.txt"; tail -3 "$OUT/cc-$k-output.txt"
done
python3 -m harness.sweep report-cc --out "$OUT" > "$OUT/report-cc.txt" 2>&1 || echo "report-cc lỗi"
cat "$OUT/report-cc.txt" || true
echo "end $(date -u +%FT%TZ)" >> "$OUT/provenance.txt"
