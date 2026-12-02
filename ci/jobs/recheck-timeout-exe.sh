#!/usr/bin/env bash
# Kiểm lại 55 cặp executable hao hụt chỉ vì Timeout (census A2.2), cùng thủ tục với recheck-loss của library:
# tuần tự, timeout 120 giây mỗi vector, 3 lần mỗi cặp.
# Ước lượng trần: 58 vector Timeout × 120 s × 3 lần ≈ 5,8 giờ, cộng thời gian build.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/recheck-timeout-exe"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/recheck-timeout-exe RUSTUP_TOOLCHAIN=1.97.0 REPS=3 TO=120
LIST=$(python3 - <<'E'
import json
P={('B02_organic','qmath'),('B02_synthetic','tu_linkage'),('B02_synthetic','static_vars_fpts')}
rs=[json.loads(l) for l in open('experiments/02-harvest-repro/results/census-exe.jsonl')]
t=[r for r in rs if r.get('pub_passed') and (r['bundle'],r['tractor_case']) not in P and r.get('results') and set(r['results'])-{'Pass','Skip'}=={'Timeout'}]
tp=sorted({f"Public-Tests/{r['bundle']}/{r['tractor_case']}" for r in t})
hp=sorted({f"/Test-Corpus/{r['system']}/{r['bundle']}/{r['harvest_case']}/" for r in t})
print(' '.join(tp)); print(' '.join(hp))
E
)
export TRACTOR_PATHS="$(echo "$LIST" | sed -n 1p)" HARVEST_PATHS="$(echo "$LIST" | sed -n 2p)"
bash ci/setup-corpus.sh
export RUNNER=$CORPUS/cando2/target/release/cando_binrunner
{ rustc --version; nproc; echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)";
  echo "REPS=$REPS TO=$TO tuần tự"; } > "$OUT/env.txt"
python3 experiments/02-harvest-repro/scripts/recheck_timeouts.py
tar czf "$OUT/reports.tar.gz" -C "$OUT" reports && rm -rf "$OUT/reports"
