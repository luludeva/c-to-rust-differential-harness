#!/usr/bin/env bash
# Tách số theo (nhóm, hệ) và theo seed cho Chương 4 (writing/scripts/gen-rq-macros.py chế độ split) trên S₀, cùng bước tải và gộp với
# ci/jobs/metrics-main-v2.sh; rồi sinh rq-numbers.tex (chế độ sinh macro) từ metrics.json (results/metrics-main-v2), metrics-split.json
# (bước này) và analysis-<kind>.json (results/analysis-main-v2). Bản.tex sinh ra chỉ nằm ở ci-out để duyệt diff trước khi đưa vào
# writing/generated/. File mới. Cần máy nhiều RAM như metrics.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rqsplit-main-v2"; W="$HOME/work/rqsplit-main-v2"; mkdir -p "$OUT"; rm -rf "$W"; mkdir -p "$W"
PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/fetch-results-v2.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
declare -A SH=([exe]="rq1-main-exe-1of2 rq1-main-exe-2of2 rq1-main-exe-light" [lib]="rq1-main-lib-1of2 rq1-main-lib-2of2 rq1-main-lib-shgeti rq1-main-lib-2of2-light")
for k in exe lib; do
  dirs=()
  for j in ${SH[$k]}; do
    c=$(fr_fetch2 "$j" "$W/in/$j") || { echo "thiếu results/$j" | tee -a "$PROV"; exit 2; }
    echo "$j: results $c, nguồn $(fr_source "$W/in/$j")" >> "$PROV"
    dirs+=("$W/in/$j/ci-out/$j")
  done
  python3 -m harness.main_run --list-cases "$OUT/expect-$k.txt" --kind $k
  python3 -m harness.main_merge_v2 --kind $k --out "$W/merged-$k" --freeze-tag "$FREEZE_TAG" --expect "$OUT/expect-$k.txt" \
    "${dirs[@]}" > /dev/null || { echo "gộp $k không đạt" | tee -a "$PROV"; exit 1; }
done
c=$(fr_fetch2 rq2-main "$W/in/rq2-main") || { echo "thiếu results/rq2-main" | tee -a "$PROV"; exit 2; }
echo "rq2-main: results $c" >> "$PROV"
mkdir -p "$W/rq1-all/div" "$W/rq2-all"
for k in exe lib; do
  ln -s "$W/merged-$k/rq1-$k.jsonl" "$W/rq1-all/rq1-$k.jsonl"
  find "$W/merged-$k/div" -maxdepth 1 -type f -exec ln -s {} "$W/rq1-all/div/" \;
  ln -s "$W/in/rq2-main/ci-out/rq2-main/$k/rq2-$k.jsonl" "$W/rq2-all/rq2-$k.jsonl"
done
IN="$W/macro-in"; mkdir -p "$IN"
python3 writing/scripts/gen-rq-macros.py split --rq1 "$W/rq1-all" --rq2 "$W/rq2-all" --seeds 0,1,2 --expect p_rep -o "$IN/metrics-split.json"
cp "$IN/metrics-split.json" "$OUT/"
c=$(fr_fetch2 metrics-main-v2 "$W/in/metrics-main-v2") || { echo "thiếu results/metrics-main-v2" | tee -a "$PROV"; exit 2; }
echo "metrics-main-v2: results $c" >> "$PROV"; cp "$W/in/metrics-main-v2/ci-out/metrics-main-v2/metrics.json" "$IN/"
if c=$(fr_fetch2 analysis-main-v2 "$W/in/analysis-main-v2"); then
  echo "analysis-main-v2: results $c" >> "$PROV"
  for k in exe lib; do cp "$W/in/analysis-main-v2/ci-out/analysis-main-v2/analysis-$k.json" "$IN/" 2>/dev/null || echo "thiếu analysis-$k.json" >> "$PROV"; done
else echo "thiếu results/analysis-main-v2: họ macro analysis là ??" >> "$PROV"; fi
python3 writing/scripts/gen-rq-macros.py --in "$IN" --out "$OUT/rq-numbers.tex" 2>&1 | tail -40
bash ci/auto-shutdown.sh
