#!/usr/bin/env bash
# Lượt chính RQ1, lib: chạy riêng case B02_organic/sh_geti_lib trên máy rảnh. sh_geti s1 ở
# rq1-main-lib-1of2 bị harness_error (FileExistsError ở harness/build.py lib_root khi 3 seed cùng tạo thư mục roots). Lượt chính luôn
# chạy đủ seed 0,1,2 nên s0, s2 chạy trùng với lib-1of2. Luật chọn đăng ký trước khi có kết quả: mỗi (case, seed) lấy bản ghi không lỗi
# của rq1-main-lib-1of2; chỉ khi ở đó là harness_error mới lấy của shard này. Gộp cần sửa luật repo_commit.
# Tránh lặp race: làm nóng build và thư mục roots của case tuần tự (gọi đúng các hàm harness mà main_run gọi) trước khi chạy main_run.
# Ước tính: khoảng 50 giờ mỗi đơn vị, 3 đơn vị song song.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-main-lib-shgeti"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
bash ci/build-clean-old.sh | tee -a "$PROV"
# Chạy tiếp từ kết quả dở trên results/rq1-main-lib-shgeti nếu có (cùng cơ chế rq1-main-lib-1of2; record.Store bỏ qua (case, seed) đã có).
if git fetch -q --depth=1 origin "+refs/heads/results/rq1-main-lib-shgeti:refs/remotes/origin/results/rq1-main-lib-shgeti" 2>/dev/null \
   && prev=$(git rev-parse "refs/remotes/origin/results/rq1-main-lib-shgeti") && git cat-file -e "$prev:ci-out/rq1-main-lib-shgeti/rq1-lib.jsonl" 2>/dev/null; then
  git archive "$prev" ci-out/rq1-main-lib-shgeti 2>/dev/null | tar -x -C "$ROOT" --exclude="ci-out/rq1-main-lib-shgeti/div/*.jsonl" \
    --exclude="ci-out/rq1-main-lib-shgeti/div/*.jsonl.part[0-9][0-9][0-9]"
  git archive "$prev" ci-out/split-files.txt 2>/dev/null | tar -x -C "$ROOT" 2>/dev/null || true
  if [ -f "$ROOT/ci-out/split-files.txt" ]; then
    while read -r f sum; do case "$f" in *.gz)
      ls "$ROOT/$f".part[0-9][0-9][0-9] >/dev/null 2>&1 || { echo "thiếu phần của $f trên results (bản cứu không có div?), dừng"; exit 2; }
      cat "$ROOT/$f".part[0-9][0-9][0-9] > "$ROOT/$f" && rm -f "$ROOT/$f".part[0-9][0-9][0-9]
      [ "$(sha256sum "$ROOT/$f" | cut -d" " -f1)" = "$sum" ] || { echo "sha256 lệch sau khi ghép $f, dừng"; exit 2; };; esac
    done < "$ROOT/ci-out/split-files.txt"; rm -f "$ROOT/ci-out/split-files.txt"
  fi
  [ -f "$OUT/provenance.txt" ] && mv "$OUT/provenance.txt" "$OUT/provenance-prev.txt"; : > "$PROV"
  echo "chạy tiếp từ results/rq1-main-lib-shgeti $prev: $(wc -l < "$OUT/rq1-lib.jsonl") bản ghi" | tee -a "$PROV"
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
# Làm nóng tuần tự build và roots của case (tránh FileExistsError khi 3 seed khởi động cùng lúc). Không đổi tham số đo.
{ python3 - <<'PY' 2>&1 || echo "làm nóng lỗi (xem dòng trên), vẫn chạy main_run"; } | tee -a "$PROV"
import os
from harness import build as BD
from harness.main_run import main_pairs, _by_case
B = os.environ['HARNESS_BUILD']; BD.setup_cando2(B)
for (b, c), ps in _by_case(main_pairs('lib')).items():
    if (b, c) != ('B02_organic', 'sh_geti_lib'): continue
    info = BD.build_lib_case(B, b, c)
    if not (info['runner_ok'] and info['c_ok']): print('làm nóng: build C hoặc runner lỗi, để main_run ghi nhận'); break
    BD.lib_root(B, info, 'c')
    if info.get('c-san_ok'): BD.lib_root(B, info, 'c-san')
    n = 0
    for p in ps:
        r = BD.build_rust_lib(B, p['system'], b, c, p['harvest_case'], info['library'])
        if r['ok']: BD.lib_root(B, info, 'rust', r['dir'], tag=f"rust-{p['system']}"); n += 1
    print(f'làm nóng roots {b}/{c}: {n}/{len(ps)} bản dịch build được')
PY
# Heartbeat: báo đơn vị đang chạy, đánh dấu đơn vị quá 4 giờ (trần mềm, chỉ đánh dấu), đẩy checkpoint 2 giờ/lần.
# PUSH_TOKEN chỉ để heartbeat dùng, xoá khỏi môi trường trước khi chạy harness (bản dịch chạy trong môi trường đó).
bash ci/heartbeat.sh "$OUT" rq1-main-lib-shgeti $$ & unset PUSH_TOKEN
python3 -m harness.main_run --kind lib --out "$OUT" --freeze-tag "$FREEZE_TAG" $BUDGET --workers 3 --timeout 10 \
  --cases B02_organic/sh_geti_lib
bash ci/auto-shutdown.sh
