#!/usr/bin/env bash
# Bước số liệu của lượt chính: tải mọi shard results/rq1-main-<kind>-<i>of<n> (một giá trị n mỗi kind, đủ i = 1..n), gộp bằng
# harness.main_merge (kiểm chế độ main, cùng tag freeze, rồi merge_shards.merge với --expect là toàn bộ case P_rep), tải results/rq2-main,
# chạy harness.metrics --expect p_rep (thêm --v6-causes khi nhánh config/v6-causes có ci-config/v6-causes.jsonl), ghi summary.json.
# Bản gộp đặt ngoài ci-out (lớn); ci-out chỉ giữ báo cáo gộp, metrics.json, summary.json, provenance.
# Chạy sau khi mọi shard và rq2-main đã có trên results/*. Đặt FREEZE_TAG dưới đây hoặc nhánh config/freeze.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/metrics-main"; W="$HOME/work/metrics-main"; mkdir -p "$OUT"; rm -rf "$W"; mkdir -p "$W"
PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"      # --expect p_rep và danh sách case library theo census lần ba
ok=1
for k in exe lib; do
  names=$(git ls-remote origin "refs/heads/results/rq1-main-$k-*" | sed -n "s#.*refs/heads/results/\(rq1-main-$k-[0-9]*of[0-9]*\)\$#\1#p" | sort -V)
  ns=$(printf '%s\n' $names | sed -n 's/.*of\([0-9]*\)$/\1/p' | sort -u)
  [ "$(printf '%s\n' $ns | grep -c .)" = 1 ] || { echo "$k: số shard không duy nhất hoặc không có shard: '$ns'" | tee -a "$PROV"; exit 2; }
  dirs=()
  for i in $(seq 1 "$ns"); do
    j="rq1-main-$k-${i}of$ns"
    c=$(fr_fetch "$j" "$W/in/$j") || { echo "thiếu results/$j" | tee -a "$PROV"; exit 2; }
    echo "$j: results $c, nguồn $(fr_source "$W/in/$j"), exit $(cat "$W/in/$j/ci-out/exit-code.txt" 2>/dev/null)" >> "$PROV"
    dirs+=("$W/in/$j/ci-out/$j")
  done
  python3 -m harness.main_run --list-cases "$OUT/expect-$k.txt" --kind $k
  python3 -m harness.main_merge --mode main --kind $k --out "$W/merged-$k" --freeze-tag "$FREEZE_TAG" --expect "$OUT/expect-$k.txt" \
    "${dirs[@]}" > /dev/null || { echo "gộp $k không đạt (xem main-merge-report-$k.json)" | tee -a "$PROV"; ok=0; }
  cp "$W/merged-$k/main-merge-report.json" "$OUT/main-merge-report-$k.json"
done
[ "$ok" = 1 ] || { echo "gộp không đạt: không tính số liệu"; exit 1; }
c=$(fr_fetch rq2-main "$W/in/rq2-main") || { echo "thiếu results/rq2-main" | tee -a "$PROV"; exit 2; }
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
