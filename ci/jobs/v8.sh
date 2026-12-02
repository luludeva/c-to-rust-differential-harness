#!/usr/bin/env bash
# V8 trên máy đo (kế hoạch A3-A7 mục 2.5, 3.5; phần V8 của J1): dừng job RQ1 giữa chừng rồi chạy tiếp, bản ghi phải giống lần chạy liền.
# Cách chạy và tiêu chí như exp 17 (experiments/17-v8-resume/README.md, scripts/v8.py): mỗi loại hai case pilot, seed 0, 1 worker,
# tầng AFL tắt; A chạy liền, B bị SIGKILL cả nhóm tiến trình ngay khi case đầu ghi xong rồi chạy lại đúng lệnh; so khoá, bản ghi case
# (bỏ trường thời gian), file divergence và file phụ. Thêm v8_inputs.py: file tập input giống theo sha256 nội dung (mục 3.5).
# Job riêng, không gộp vào harness-checks.sh: (1) SIGKILL giết nhóm tiến trình của v8.py, còn runner và binary do observe khởi chạy nằm
# trong session riêng nên có thể sống tiếp (mồ côi), không được để chúng chạy chung máy với V5, V6; (2) V8 trượt thì chạy lại vài phút,
# không phải chạy lại 2,6 giờ harness-checks; (3) không sửa job đã có. Chạy ở commit đo C* (Q11 (a)). Ước tính dưới 0,5 giờ.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/v8"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus HARNESS_BUILD=$HOME/build/v8 RUSTUP_TOOLCHAIN=1.97.0
export TRACTOR_PATHS="Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
{ echo "job v8"; echo "commit $(git rev-parse HEAD)"; echo "start $(date -u +%FT%TZ)"; } > "$OUT/provenance.txt"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
rm -rf "$HARNESS_BUILD"
{ rustc --version; clang --version | head -1; afl-fuzz -h 2>&1 | grep -m1 -o 'afl-fuzz++[0-9.a-z]*' || true; nproc; uname -srm
  echo "harness $(git rev-parse HEAD)"; echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true
source ci/mem-cgroup.sh
for k in exe lib; do
  d="$OUT/$k"; rm -rf "$d"; mkdir -p "$d"
  echo "== V8 $k $(date -u +%FT%TZ)"
  rc=0; V8_KIND=$k python3 experiments/17-v8-resume/scripts/v8.py "$d" > "$d/v8-output.txt" 2>&1 || rc=$?
  echo "$rc" > "$d/v8-exit.txt"; cat "$d/v8-output.txt"
  python3 experiments/17-v8-resume/scripts/v8_inputs.py "$d" > "$d/v8-inputs-output.txt" 2>&1 || true
  head -3 "$d/v8-inputs-output.txt"
  # Tiến trình mồ côi sau lần SIGKILL (trưởng session đã chết hoặc cha là PID 1, exe hoặc argv dưới thư mục build): ghi rồi dừng
  python3 - "$HARNESS_BUILD" > "$d/orphans-after.json" <<'EOF' || true
import json, sys
from harness.census import orphans
print(json.dumps(dict(dir=sys.argv[1], pids=orphans(sys.argv[1], kill=True))))
EOF
  cat "$d/orphans-after.json"
done
# Tóm tắt: đạt khi v8.py pass và tập input giống ở cả hai loại
python3 - "$OUT" > "$OUT/summary.txt" <<'EOF' || true
import json, os, sys
out = sys.argv[1]
def j(p):
    try: return json.load(open(p))
    except Exception: return None
allp = True
for k in ('exe', 'lib'):
    r, i, o = j(f'{out}/{k}/v8-result.json'), j(f'{out}/{k}/v8-inputs-result.json'), j(f'{out}/{k}/orphans-after.json')
    p = bool(r and r.get('pass')) and bool(i and i.get('pass_'))
    allp &= p
    print(f"V8 {k}: {'ĐẠT' if p else 'TRƯỢT'}; v8.py pass={r and r.get('pass')}, dừng sau {r and r.get('killed_after')}, "
          f"tập input giống={i and i.get('pass_')} ({len((i or {}).get('equal', {}))} file), mồ côi sau V8={(o or {}).get('pids')}")
print('V8 tổng:', 'ĐẠT' if allp else 'TRƯỢT')
EOF
cat "$OUT/summary.txt"
echo "end $(date -u +%FT%TZ)" >> "$OUT/provenance.txt"
