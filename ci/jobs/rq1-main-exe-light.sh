#!/usr/bin/env bash
# Lượt chính RQ1, exe: case nhẹ còn thiếu seed của rq1-main-exe-1of2 và rq1-main-exe-2of2.
# Danh sách ci/jobs/rq1-main-exe-light.cases sinh bằng ci/make-light-cases.py, ngưỡng 3 giờ, trên checkpoint results/rq1-main-exe-1of2
# d886b3e (48 case) và results/rq1-main-exe-2of2 44fbb29 (38 case). Thư mục OUT mới nên chạy đủ seed 0,1,2; trùng chọn theo L5 (shard gốc
# thắng). Dừng ở T_cut theo L1. Ước tính: khoảng 46 giờ công theo seed dài nhất đã xong, 6 worker, khoảng 8 giờ thực.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-main-exe-light"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
bash ci/build-clean-old.sh | tee -a "$PROV"
# Chạy tiếp từ kết quả dở trên results/rq1-main-exe-light nếu có (cùng cơ chế rq1-main-exe-2of2; record.Store bỏ qua (case, seed) đã có).
if git fetch -q --depth=1 origin "+refs/heads/results/rq1-main-exe-light:refs/remotes/origin/results/rq1-main-exe-light" 2>/dev/null \
   && prev=$(git rev-parse "refs/remotes/origin/results/rq1-main-exe-light") && git cat-file -e "$prev:ci-out/rq1-main-exe-light/rq1-exe.jsonl" 2>/dev/null; then
  git archive "$prev" ci-out/rq1-main-exe-light 2>/dev/null | tar -x -C "$ROOT" --exclude="ci-out/rq1-main-exe-light/div/*.jsonl" \
    --exclude="ci-out/rq1-main-exe-light/div/*.jsonl.part[0-9][0-9][0-9]"
  # split-files.txt có thể không có (bản cứu, checkpoint không có file trên 95 MB): lấy riêng, thiếu thì bỏ qua
  git archive "$prev" ci-out/split-files.txt 2>/dev/null | tar -x -C "$ROOT" 2>/dev/null || true
  if [ -f "$ROOT/ci-out/split-files.txt" ]; then
    while read -r f sum; do case "$f" in *.gz) cat "$ROOT/$f".part[0-9][0-9][0-9] > "$ROOT/$f" && rm -f "$ROOT/$f".part[0-9][0-9][0-9]
      [ "$(sha256sum "$ROOT/$f" | cut -d" " -f1)" = "$sum" ] || { echo "sha256 lệch sau khi ghép $f, dừng"; exit 2; };; esac
    done < "$ROOT/ci-out/split-files.txt"; rm -f "$ROOT/ci-out/split-files.txt"
  fi
  mv "$OUT/provenance.txt" "$OUT/provenance-prev.txt"; : > "$PROV"
  echo "chạy tiếp từ results/rq1-main-exe-light $prev: $(wc -l < "$OUT/rq1-exe.jsonl") bản ghi" | tee -a "$PROV"
fi
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_lstar "$ROOT/ci-in/sweep-a7" "$PROV"
BUDGET=$(mr_budget_args exe "$LSTAR_EXE"); echo "ngân sách exe: $BUDGET" | tee -a "$PROV"
mr_machine "$OUT" "$HOME/build/rq1-main"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
# Heartbeat: báo đơn vị đang chạy, đánh dấu đơn vị quá 4 giờ (trần mềm, chỉ đánh dấu), đẩy checkpoint 2 giờ/lần.
# PUSH_TOKEN chỉ để heartbeat dùng, xoá khỏi môi trường trước khi chạy harness (bản dịch chạy trong môi trường đó).
bash ci/heartbeat.sh "$OUT" rq1-main-exe-light $$ & unset PUSH_TOKEN
python3 -m harness.main_run --kind exe --out "$OUT" --freeze-tag "$FREEZE_TAG" $BUDGET --workers 6 --timeout 10 \
  --cases "$(grep -v '^#' ci/jobs/rq1-main-exe-light.cases | paste -sd, -)"
bash ci/auto-shutdown.sh
