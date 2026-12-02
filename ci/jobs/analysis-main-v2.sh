#!/usr/bin/env bash
# Phân tích sau đo (harness.analysis, bảy nhóm số §3.6) trên S₀ lượt chính, cùng đầu vào và cùng bước gộp với ci/jobs/metrics-main-v2.sh.
# File mới. Mục 7 (nonrep_groups) chạy không có --nonrep-evidence:
# số theo nhóm là null (cần bằng chứng tay, câu hỏi mở Q-N1). Cần máy nhiều RAM như metrics.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/analysis-main-v2"; W="$HOME/work/analysis-main-v2"; mkdir -p "$OUT"; rm -rf "$W"; mkdir -p "$W"
PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/fetch-results-v2.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
declare -A SH=([exe]="rq1-main-exe-1of2 rq1-main-exe-2of2 rq1-main-exe-light" [lib]="rq1-main-lib-1of2 rq1-main-lib-2of2 rq1-main-lib-shgeti rq1-main-lib-2of2-light")
c=$(fr_fetch2 rq2-main "$W/in/rq2-main") || { echo "thiếu results/rq2-main" | tee -a "$PROV"; exit 2; }
echo "rq2-main: results $c, nguồn $(fr_source "$W/in/rq2-main")" >> "$PROV"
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
  python3 -m harness.analysis --rq1 "$W/merged-$k" --kind $k --rq2 "$W/in/rq2-main/ci-out/rq2-main/$k" \
    --expect p_rep --out "$OUT/analysis-$k.json" 2> >(tee "$OUT/analysis-$k-stderr.txt" >&2) \
    || { echo "analysis $k lỗi" | tee -a "$PROV"; ok=0; }
done
[ "$ok" = 1 ] || exit 1
bash ci/auto-shutdown.sh
