#!/usr/bin/env bash
# Dùng chung cho a3-control và compiler-control (J4): lấy pha R của sweep-a7 (J3) và mức L* đã duyệt, riêng exe và lib.
# Dùng: `source ci/fetch-results.sh; source ci/lstar.sh; lstar_setup <thư mục tải về> <file provenance>`; sau đó có biến
#   SWEEP_DIR (thư mục OUT của sweep-a7 đã tải), LSTAR_EXE, LSTAR_LIB, LSTAR_SOURCE.
# Pha R phải ở đúng commit của job này (harness.sweep kiểm repo_commit bằng HEAD; kế hoạch mục 3.7, Q11 (a)): kiểm sớm ở đây bằng
# ci-out/source-commit.txt của results/sweep-a7.
# Nguồn L*, theo thứ tự:
# 1. nhánh config/lstar có file ci-config/lstar.env (dòng LSTAR_EXE=xN, LSTAR_LIB=xN): ghi khi chọn khác đề xuất, hoặc khi luật
#      không tự chọn (Q2 (c), 'conflict', không có nghiệm dưới trần). Nhánh này không phải nhánh job, không đổi HEAD của job.
# 2. select.json của sweep-a7 có cap.status 'chosen': dùng cap.pick. Đẩy job J4 khi không có nhánh config/lstar nghĩa là đã duyệt
#      đúng mức đề xuất.
#   Không có cả hai thì dừng (mã 2).
lstar_setup() {
  local dest=$1 prov=$2 sc sw cfg pick
  rm -rf "$dest"; sw=$(fr_fetch sweep-a7 "$dest") || { echo "không lấy được results/sweep-a7, dừng"; exit 2; }
  SWEEP_DIR="$dest/ci-out/sweep-a7"; sc=$(fr_source "$dest")
  echo "sweep-a7: results $sw, chạy ở $sc, exit $(cat "$dest/ci-out/exit-code.txt" 2>/dev/null)" >> "$prov"
  [ "$sc" = "$(git rev-parse HEAD)" ] || { echo "pha R của sweep-a7 ở commit $sc, job ở $(git rev-parse HEAD): phải cùng commit đo, dừng" | tee -a "$prov"; exit 2; }
  LSTAR_EXE=""; LSTAR_LIB=""; LSTAR_SOURCE=""
  if git fetch -q --depth=1 origin +refs/heads/config/lstar:refs/remotes/origin/config/lstar 2>/dev/null \
     && cfg=$(git show refs/remotes/origin/config/lstar:ci-config/lstar.env 2>/dev/null); then
    LSTAR_EXE=$(printf '%s\n' "$cfg" | sed -n 's/^LSTAR_EXE=\(x[0-9]*\)$/\1/p'); LSTAR_LIB=$(printf '%s\n' "$cfg" | sed -n 's/^LSTAR_LIB=\(x[0-9]*\)$/\1/p')
    LSTAR_SOURCE="config/lstar $(git rev-parse refs/remotes/origin/config/lstar)"
  else
    pick=$(python3 -c "import json,sys; c=json.load(open(sys.argv[1])).get('cap') or {}; print(c['pick']['exe'], c['pick']['lib']) if c.get('status') == 'chosen' else None" "$SWEEP_DIR/select.json" 2>/dev/null) || pick=""
    [ -n "$pick" ] && { LSTAR_EXE=${pick% *}; LSTAR_LIB=${pick#* }; }
    LSTAR_SOURCE="select.json cap.pick (results/sweep-a7 $sw)"
  fi
  case "$LSTAR_EXE" in x1|x3|x10) ;; *) echo "không có L* exe hợp lệ ($LSTAR_SOURCE): báo người chạy, dừng" | tee -a "$prov"; exit 2;; esac
  case "$LSTAR_LIB" in x1|x3|x10) ;; *) echo "không có L* lib hợp lệ ($LSTAR_SOURCE): báo người chạy, dừng" | tee -a "$prov"; exit 2;; esac
  echo "L*: exe $LSTAR_EXE, lib $LSTAR_LIB, nguồn $LSTAR_SOURCE" | tee -a "$prov"
  python3 -c "import json,sys; print('đề xuất của select:', json.dumps((json.load(open(sys.argv[1])).get('cap') or {}).get('pick')))" "$SWEEP_DIR/select.json" >> "$prov" 2>/dev/null || true
  export SWEEP_DIR LSTAR_EXE LSTAR_LIB LSTAR_SOURCE
}
lstar_of() { [ "$1" = exe ] && echo "$LSTAR_EXE" || echo "$LSTAR_LIB"; }
