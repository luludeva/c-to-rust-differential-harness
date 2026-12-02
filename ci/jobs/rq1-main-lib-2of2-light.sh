#!/usr/bin/env bash
# Lượt chính RQ1, lib: case nhẹ của rq1-main-lib-2of2. Danh sách
# ci/jobs/rq1-main-lib-2of2-light.cases sinh bằng ci/make-light-cases.py trên bản cứu results/rq1-main-lib-2of2 5b67382, ngưỡng 3 giờ
# (143 case). Thư mục OUT mới nên chạy đủ seed 0,1,2; trùng với lib-2of2 chọn theo L5 (lib-2of2 thắng). Dừng ở T_cut theo L1.
# Ước tính: khoảng 41 giờ công theo seed dài nhất đã xong của mỗi case, 6 worker, khoảng 7 giờ thực cộng build.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-main-lib-2of2-light"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
bash ci/build-clean-old.sh | tee -a "$PROV"
# Chạy tiếp từ kết quả dở trên results/rq1-main-lib-2of2-light nếu có (cùng cơ chế rq1-main-lib-1of2; record.Store bỏ qua (case, seed) đã có).
if git fetch -q --depth=1 origin "+refs/heads/results/rq1-main-lib-2of2-light:refs/remotes/origin/results/rq1-main-lib-2of2-light" 2>/dev/null \
   && prev=$(git rev-parse "refs/remotes/origin/results/rq1-main-lib-2of2-light") && git cat-file -e "$prev:ci-out/rq1-main-lib-2of2-light/rq1-lib.jsonl" 2>/dev/null; then
  git archive "$prev" ci-out/rq1-main-lib-2of2-light 2>/dev/null | tar -x -C "$ROOT" --exclude="ci-out/rq1-main-lib-2of2-light/div/*.jsonl" \
    --exclude="ci-out/rq1-main-lib-2of2-light/div/*.jsonl.part[0-9][0-9][0-9]"
  git archive "$prev" ci-out/split-files.txt 2>/dev/null | tar -x -C "$ROOT" 2>/dev/null || true
  if [ -f "$ROOT/ci-out/split-files.txt" ]; then
    while read -r f sum; do case "$f" in *.gz)
      ls "$ROOT/$f".part[0-9][0-9][0-9] >/dev/null 2>&1 || { echo "thiếu phần của $f trên results (bản cứu không có div?), dừng"; exit 2; }
      cat "$ROOT/$f".part[0-9][0-9][0-9] > "$ROOT/$f" && rm -f "$ROOT/$f".part[0-9][0-9][0-9]
      [ "$(sha256sum "$ROOT/$f" | cut -d" " -f1)" = "$sum" ] || { echo "sha256 lệch sau khi ghép $f, dừng"; exit 2; };; esac
    done < "$ROOT/ci-out/split-files.txt"; rm -f "$ROOT/ci-out/split-files.txt"
  fi
  [ -f "$OUT/provenance.txt" ] && mv "$OUT/provenance.txt" "$OUT/provenance-prev.txt"; : > "$PROV"
  echo "chạy tiếp từ results/rq1-main-lib-2of2-light $prev: $(wc -l < "$OUT/rq1-lib.jsonl") bản ghi" | tee -a "$PROV"
  for p0 in "$OUT"/div/*.jsonl.gz.part000; do [ -e "$p0" ] || continue; f=${p0%.part000}
    cat "$f".part[0-9][0-9][0-9] > "$f" && rm -f "$f".part[0-9][0-9][0-9]
    gzip -t "$f" || { echo "gzip hỏng sau khi ghép $f, dừng"; exit 2; }
    echo "ghép $(basename "$f") không có sha256 (bản cứu thiếu split-files.txt), kiểm bằng gzip -t" | tee -a "$PROV"; done
fi
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_lstar "$ROOT/ci-in/sweep-a7" "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
BUDGET=$(mr_budget_args lib "$LSTAR_LIB"); echo "ngân sách lib: $BUDGET" | tee -a "$PROV"
mr_machine "$OUT" "$HOME/build/rq1-main"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
# Heartbeat: báo đơn vị đang chạy, đánh dấu đơn vị quá 4 giờ (trần mềm, chỉ đánh dấu), đẩy checkpoint 2 giờ/lần.
# PUSH_TOKEN chỉ để heartbeat dùng, xoá khỏi môi trường trước khi chạy harness (bản dịch chạy trong môi trường đó).
bash ci/heartbeat.sh "$OUT" rq1-main-lib-2of2-light $$ & unset PUSH_TOKEN
python3 -m harness.main_run --kind lib --out "$OUT" --freeze-tag "$FREEZE_TAG" $BUDGET --workers 6 --timeout 10 \
  --cases "$(grep -v '^#' ci/jobs/rq1-main-lib-2of2-light.cases | paste -sd, -)"
bash ci/auto-shutdown.sh
