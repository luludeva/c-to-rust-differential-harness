#!/usr/bin/env bash
# exp 36 held-out control. File mới.
# Harness ở commit đo (mr_freeze: harness/ chỉ thêm file so với tag); mỗi lượt một corpus phủ bỏ vector bị giữ lại; tham số lượt chính
# (mức x10, 3 seed, 6 worker, timeout 10). Kết quả: ci-out/heldout/heldout-result.json.
set -euo pipefail
ROOT="$PWD"; OUT="$ROOT/ci-out/heldout"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_machine "$OUT" "$HOME/build/heldout"
REAL_CORPUS="$CORPUS"; PLAN="$ROOT/experiments/36-heldout/results/plan.json"
budget() { python3 -c "
import sys
from harness.sweep import LEVELS
t = LEVELS['x10'][sys.argv[1]]
print(f'--budget {t[\"budget\"]} --afl-execs {t[\"afl_execs\"]}' if sys.argv[1] == 'exe' else f'--n-inputs {t[\"n_inputs\"]}')" "$1"; }
for u in $(python3 -c "import json; print(' '.join(x['unit'] for x in json.load(open('$PLAN'))['units']))"); do
  read -r kind bc < <(python3 -c "import json; x=next(x for x in json.load(open('$PLAN'))['units'] if x['unit']=='$u'); print(x['kind'], x['bundle']+'/'+x['case'])")
  [ -f "$OUT/$u/done.txt" ] && { echo "$u: đã xong, bỏ qua" | tee -a "$PROV"; continue; }
  OV="$HOME/work/heldout-overlay/$u"; rm -rf "${OV:?}"; mkdir -p "$OUT/$u" "$(dirname "$OV")"
  python3 experiments/36-heldout/scripts/overlay.py "$PLAN" "$u" "$REAL_CORPUS" "$OV" > "$OUT/$u/overlay.json"
  echo "$u $kind $bc: $(cat "$OUT/$u/overlay.json" | head -c 300)" | tee -a "$PROV"
  t0=$(date +%s)
  CORPUS="$OV" HARNESS_BUILD="$HOME/build/heldout/$u" python3 -m harness.rq1 --pilot --kind "$kind" --out "$OUT/$u" --tag x10 \
    --seeds 0,1,2 --workers 6 --timeout 10 $(budget "$kind") --cases "$bc" > "$OUT/$u/rq1-output.txt" 2>&1 \
    || echo "$u: harness.rq1 thoát khác 0" | tee -a "$PROV"
  echo "$u: $(( $(date +%s) - t0 )) giây" | tee -a "$PROV"; date -u +%FT%TZ > "$OUT/$u/done.txt"
done
python3 experiments/36-heldout/scripts/evaluate.py "$PLAN" "$OUT" > "$OUT/heldout-result.json" || echo "evaluate lỗi" | tee -a "$PROV"
python3 -c "import json; r=json.load(open('$OUT/heldout-result.json')); print(json.dumps(r['primary']), json.dumps(r['secondary_with_remaining_vectors']))" | tee -a "$PROV" || true
bash ci/auto-shutdown.sh
