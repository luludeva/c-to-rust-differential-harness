#!/usr/bin/env bash
# DRYRUN đầu cuối của lượt chính (KHÔNG PHẢI KẾT QUẢ LƯỢT CHÍNH; mọi đầu ra nằm dưới ci-out/e2e-dryrun, manifest tag=dryrun, file
# DRYRUN.txt). Không đòi tag freeze. Mẫu phân tầng 5% theo nhóm B01, B02, P00, P01 (mỗi nhóm ít nhất 1 case), seed mẫu 0, ngân sách x1,
# 3 seed, 6 worker, timeout 10 giây; library chạy 2 shard để thử đường gộp nhiều shard. Sau đó RQ2 trên mẫu R_run cùng luật, gộp bằng
# harness.main_merge --mode dryrun, harness.metrics (không --expect: mẫu, không phải P_rep), rồi ngoại suy giờ lượt chính ở x1, x3, x10
# từ thời gian đo theo (case, seed) và tỉ lệ mức của job rq1-timing-pilot.
set -uo pipefail
ROOT="$PWD"; OUT="$ROOT/ci-out/e2e-dryrun"; W="$HOME/work/e2e-dryrun"; mkdir -p "$OUT"; rm -rf "$W"; mkdir -p "$W"
PROV="$OUT/provenance.txt"; : > "$PROV"; STEPS="$OUT/steps-dryrun.txt"; : > "$STEPS"
echo "*** DRYRUN: CHẠY THỬ ĐẦU CUỐI TRÊN MẪU, KHÔNG PHẢI KẾT QUẢ LƯỢT CHÍNH, KHÔNG DÙNG CHO SỐ LIỆU LUẬN VĂN ***" > "$OUT/DRYRUN.txt"
source ci/fetch-results.sh; source ci/main-run-env.sh
set -e
mr_history
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
mr_machine "$OUT" "$HOME/build/e2e-dryrun"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
set +e
S=(--dryrun-sample 0.05 --sample-seed 0 --workers 6 --timeout 10)
step() { local name=$1; shift; local t0=$SECONDS; "$@"; local rc=$?; echo "$name rc=$rc secs=$((SECONDS - t0))" | tee -a "$STEPS"; return $rc; }
step rq1-exe python3 -m harness.main_run --kind exe --out "$OUT/rq1-exe" "${S[@]}" $(mr_budget_args exe x1)
step rq1-lib-1of2 python3 -m harness.main_run --kind lib --out "$OUT/rq1-lib-1of2" "${S[@]}" $(mr_budget_args lib x1) --shard 1/2
step rq1-lib-2of2 python3 -m harness.main_run --kind lib --out "$OUT/rq1-lib-2of2" "${S[@]}" $(mr_budget_args lib x1) --shard 2/2
for k in exe lib; do step rq2-$k python3 -m harness.main_run --rq 2 --kind $k --out "$OUT/rq2-$k" "${S[@]}"; done
cp "$OUT/rq1-exe/cases.txt" "$OUT/expect-exe.txt"
sort "$OUT/rq1-lib-1of2/cases.txt" "$OUT/rq1-lib-2of2/cases.txt" > "$OUT/expect-lib.txt"
step merge-exe python3 -m harness.main_merge --mode dryrun --kind exe --out "$OUT/merged-exe" --expect "$OUT/expect-exe.txt" "$OUT/rq1-exe"
step merge-lib python3 -m harness.main_merge --mode dryrun --kind lib --out "$OUT/merged-lib" --expect "$OUT/expect-lib.txt" \
  "$OUT/rq1-lib-1of2" "$OUT/rq1-lib-2of2"
# metrics đọc rq1-<kind>.jsonl, div/ và rq2-<kind>.jsonl trong một thư mục: ghép bằng symlink ngoài ci-out
mkdir -p "$W/rq1-all/div" "$W/rq2-all"
for k in exe lib; do
  [ -f "$OUT/merged-$k/rq1-$k.jsonl" ] && ln -s "$OUT/merged-$k/rq1-$k.jsonl" "$W/rq1-all/"
  [ -d "$OUT/merged-$k/div" ] && find "$OUT/merged-$k/div" -maxdepth 1 -type f -exec ln -s {} "$W/rq1-all/div/" \;
  [ -f "$OUT/rq2-$k/rq2-$k.jsonl" ] && ln -s "$OUT/rq2-$k/rq2-$k.jsonl" "$W/rq2-all/"
done
step metrics sh -c "python3 -m harness.metrics --rq1 '$W/rq1-all' --rq2 '$W/rq2-all' > '$OUT/metrics-dryrun.json'"
# thời gian theo (case, seed) và ngoại suy
python3 - "$OUT" <<'PY' || echo "bảng thời gian lỗi" | tee -a "$STEPS"
import json, sys
out = sys.argv[1]
with open(f'{out}/case-secs-dryrun.tsv', 'w') as f:
    f.write('# DRYRUN: giây mỗi (case, seed) ở x1\nkind\tkey\tstatus\tsecs\tn_inputs\tinput_insensitive\n')
    for k in ('exe', 'lib'):
        try: rs = [json.loads(l) for l in open(f'{out}/merged-{k}/rq1-{k}.jsonl') if l.strip()]
        except OSError: continue
        for r in rs: f.write(f"{k}\t{r['key']}\t{r.get('status')}\t{r.get('secs')}\t{r.get('n_inputs')}\t{r.get('input_insensitive')}\n")
PY
if c=$(fr_fetch rq1-timing-pilot "$ROOT/ci-in/timing"); then
  echo "rq1-timing-pilot: results $c" >> "$PROV"
  for k in exe lib; do python3 -m harness.main_run --list-cases "$OUT/p-rep-cases-$k.txt" --kind $k; done
  step extrapolate python3 ci/main_cost.py extrapolate --timing "$ROOT/ci-in/timing/ci-out/rq1-timing-pilot" \
    --rq1 exe="$OUT/merged-exe" lib="$OUT/merged-lib" --cases exe="$OUT/p-rep-cases-exe.txt" lib="$OUT/p-rep-cases-lib.txt" \
    --level x1 --out "$OUT/extrapolate-dryrun.json" > /dev/null
else
  echo "extrapolate rc=2 (không tải được results/rq1-timing-pilot)" | tee -a "$STEPS"
fi
rm -rf "$W"
fail=$(grep -vc 'rc=0' "$STEPS")
echo "DRYRUN: $fail bước lỗi (xem steps-dryrun.txt)" | tee -a "$STEPS"
bash ci/auto-shutdown.sh
[ "$fail" = 0 ]
