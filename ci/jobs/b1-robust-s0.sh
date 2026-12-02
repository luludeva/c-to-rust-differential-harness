#!/usr/bin/env bash
# exp 32 B1: kiểm chéo compiler phía C (clang của harness, gcc của compiler
# control) trên input divergence của D, S₀. Tải và gộp như ci/jobs/metrics-main-v2.sh; môi trường máy như lượt chính (mr_machine).
# B1_LIMIT (tuỳ chọn): số case mỗi kind cho lần chạy thử (ci/jobs/b1-robust-s0-trial.sh). File mới.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
JOB="${B1_JOB:-b1-robust-s0}"
ROOT="$PWD"; OUT="$ROOT/ci-out/$JOB"; W="$HOME/work/$JOB"; mkdir -p "$OUT"; rm -rf "$W"; mkdir -p "$W"
PROV="$OUT/provenance.txt"; : > "$PROV"
WORKERS=6 TIMEOUT=10 K=10
source ci/fetch-results.sh; source ci/fetch-results-v2.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
declare -A SH=([exe]="rq1-main-exe-1of2 rq1-main-exe-2of2 rq1-main-exe-light" [lib]="rq1-main-lib-1of2 rq1-main-lib-2of2 rq1-main-lib-shgeti rq1-main-lib-2of2-light")
for k in exe lib; do
  dirs=()
  for j in ${SH[$k]}; do
    c=$(fr_fetch2 "$j" "$W/in/$j") || { echo "thiếu results/$j" | tee -a "$PROV"; exit 2; }
    echo "$j: results $c" >> "$PROV"; dirs+=("$W/in/$j/ci-out/$j")
  done
  python3 -m harness.main_run --list-cases "$OUT/expect-$k.txt" --kind $k
  python3 -m harness.main_merge_v2 --kind $k --out "$W/merged-$k" --freeze-tag "$FREEZE_TAG" --expect "$OUT/expect-$k.txt" \
    "${dirs[@]}" > /dev/null || { echo "gộp $k không đạt" | tee -a "$PROV"; exit 1; }
done
mr_machine "$OUT" "$HOME/build/b1"
echo "WORKERS=$WORKERS TIMEOUT=$TIMEOUT K=$K B1_LIMIT=${B1_LIMIT:-}; gcc $(gcc --version | head -1)" >> "$OUT/env.txt"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
LIM=(); [ -n "${B1_LIMIT:-}" ] && LIM=(--limit-cases "$B1_LIMIT")
python3 experiments/32-robustness-s0/scripts/b1.py --merged-exe "$W/merged-exe" --merged-lib "$W/merged-lib" --out "$OUT" \
  --k "$K" --workers "$WORKERS" --timeout "$TIMEOUT" "${LIM[@]}" 2>&1 | tail -80
bash ci/auto-shutdown.sh
