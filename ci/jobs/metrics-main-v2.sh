#!/usr/bin/env bash
# Bước số liệu lượt chính. Như metrics-main.sh, khác:
# danh sách shard cố định theo thứ tự ưu tiên L5 (gồm rq1-main-lib-shgeti, rq1-main-lib-2of2-light); gộp bằng harness.main_merge_v2
# (đồng nhất mã đo theo blob harness/, chọn bản ghi khi trùng, thiếu (case, seed) ghi vào báo cáo để metrics gán missing_seed/missing_record).
# Chạy khi mọi job lượt chính đã dừng.
# Tải shard bằng fr_fetch2 (ci/fetch-results-v2.sh): bỏ div thô của đơn vị dở, chấp nhận results thiếu job-name.txt.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/metrics-main-v2"; W="$HOME/work/metrics-main-v2"; mkdir -p "$OUT"; rm -rf "$W"; mkdir -p "$W"
PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/fetch-results-v2.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"      # --expect p_rep và danh sách case library theo census lần ba
ok=1
# Thứ tự shard là thứ tự ưu tiên khi trùng: shard gốc trước shard phụ.
declare -A SH=([exe]="rq1-main-exe-1of2 rq1-main-exe-2of2 rq1-main-exe-light" [lib]="rq1-main-lib-1of2 rq1-main-lib-2of2 rq1-main-lib-shgeti rq1-main-lib-2of2-light")
for k in exe lib; do
  dirs=()
  for j in ${SH[$k]}; do
    c=$(fr_fetch2 "$j" "$W/in/$j") || { echo "thiếu results/$j" | tee -a "$PROV"; exit 2; }
    echo "$j: results $c, nguồn $(fr_source "$W/in/$j"), exit $(cat "$W/in/$j/ci-out/exit-code.txt" 2>/dev/null)" >> "$PROV"
    dirs+=("$W/in/$j/ci-out/$j")
  done
  python3 -m harness.main_run --list-cases "$OUT/expect-$k.txt" --kind $k
  python3 -m harness.main_merge_v2 --kind $k --out "$W/merged-$k" --freeze-tag "$FREEZE_TAG" --expect "$OUT/expect-$k.txt" \
    "${dirs[@]}" > /dev/null || { echo "gộp $k không đạt (xem main-merge-report-$k.json)" | tee -a "$PROV"; ok=0; }
  cp "$W/merged-$k/main-merge-report.json" "$OUT/main-merge-report-$k.json"
  python3 -c "import json,sys; r=json.load(open(sys.argv[1])); print(sys.argv[2], 'thiếu (case, seed):', r.get('n_missing'), \
'harness_error chưa giải:', r.get('n_harness_error_unresolved'))" "$OUT/main-merge-report-$k.json" $k | tee -a "$PROV"
done
[ "$ok" = 1 ] || { echo "gộp không đạt: không tính số liệu"; exit 1; }
c=$(fr_fetch2 rq2-main "$W/in/rq2-main") || { echo "thiếu results/rq2-main" | tee -a "$PROV"; exit 2; }
echo "rq2-main: results $c, nguồn $(fr_source "$W/in/rq2-main")" >> "$PROV"
mkdir -p "$W/rq1-all/div" "$W/rq2-all"
for k in exe lib; do
  ln -s "$W/merged-$k/rq1-$k.jsonl" "$W/rq1-all/rq1-$k.jsonl"
  find "$W/merged-$k/div" -maxdepth 1 -type f -exec ln -s {} "$W/rq1-all/div/" \;
  ln -s "$W/in/rq2-main/ci-out/rq2-main/$k/rq2-$k.jsonl" "$W/rq2-all/rq2-$k.jsonl"
done
V6=()
if git fetch -q --depth=1 origin +refs/heads/config/v6-causes:refs/remotes/origin/config/v6-causes 2>/dev/null \
   && git show refs/remotes/origin/config/v6-causes:ci-config/v6-causes.jsonl > "$OUT/v6-causes.jsonl" 2>/dev/null; then
  V6=(--v6-causes "$OUT/v6-causes.jsonl")
  echo "v6-causes: config/v6-causes $(git rev-parse refs/remotes/origin/config/v6-causes), sha256 $(sha256sum "$OUT/v6-causes.jsonl" | cut -d' ' -f1)" >> "$PROV"
else
  rm -f "$OUT/v6-causes.jsonl"; echo "v6-causes: không có nhánh config/v6-causes, không báo tách V6" >> "$PROV"
fi
python3 -m harness.metrics --rq1 "$W/rq1-all" --rq2 "$W/rq2-all" --expect p_rep "${V6[@]}" > "$OUT/metrics.json"
python3 - "$OUT" "$FREEZE_TAG" <<'PY'
import json, subprocess, sys
out, tag = sys.argv[1], sys.argv[2]
g = lambda *a: subprocess.run(['git', *a], capture_output=True, text=True).stdout.strip()
s = dict(mode='main', freeze_tag=tag, tag_commit=g('rev-parse', f'{tag}^{{commit}}'), head=g('rev-parse', 'HEAD'),
         merge={k: json.load(open(f'{out}/main-merge-report-{k}.json'))['ok'] for k in ('exe', 'lib')},
         provenance=open(f'{out}/provenance.txt').read().splitlines(), metrics=json.load(open(f'{out}/metrics.json')))
json.dump(s, open(f'{out}/summary.json', 'w'), indent=1, ensure_ascii=False, sort_keys=True)
print('summary.json:', s['merge'], s['tag_commit'])
PY
bash ci/auto-shutdown.sh
