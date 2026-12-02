#!/usr/bin/env bash
# Phân tích phụ L3 trên S₀: cùng bước tải và gộp với ci/jobs/metrics-main-v2.sh, rồi
# harness.secondary_l3 cho exe và lib (P_test theo các seed có bản ghi). Không phải kết quả chính. Cần máy nhiều RAM như metrics.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/l3-main-v2"; W="$HOME/work/l3-main-v2"; mkdir -p "$OUT"; rm -rf "$W"; mkdir -p "$W"
PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/fetch-results-v2.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
declare -A SH=([exe]="rq1-main-exe-1of2 rq1-main-exe-2of2 rq1-main-exe-light" [lib]="rq1-main-lib-1of2 rq1-main-lib-2of2 rq1-main-lib-shgeti rq1-main-lib-2of2-light")
ok=1
for k in exe lib; do
  dirs=()
  for j in ${SH[$k]}; do
    c=$(fr_fetch2 "$j" "$W/in/$j") || { echo "thiếu results/$j" | tee -a "$PROV"; exit 2; }
    echo "$j: results $c, nguồn $(fr_source "$W/in/$j")" >> "$PROV"
    dirs+=("$W/in/$j/ci-out/$j")
  done
  python3 -m harness.main_run --list-cases "$OUT/expect-$k.txt" --kind $k
  python3 -m harness.main_merge_v2 --kind $k --out "$W/merged-$k" --freeze-tag "$FREEZE_TAG" --expect "$OUT/expect-$k.txt" \
    "${dirs[@]}" > /dev/null || { echo "gộp $k không đạt" | tee -a "$PROV"; ok=0; continue; }
  cp "$W/merged-$k/main-merge-report.json" "$OUT/main-merge-report-$k.json"
  python3 -m harness.secondary_l3 --rq1 "$W/merged-$k" --kind $k --expect p_rep --out "$OUT/l3-$k.json" \
    || { echo "secondary_l3 $k lỗi" | tee -a "$PROV"; ok=0; }
done
[ "$ok" = 1 ] || exit 1
bash ci/auto-shutdown.sh
