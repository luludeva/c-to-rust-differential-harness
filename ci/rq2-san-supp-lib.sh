#!/usr/bin/env bash
# Hàm dùng chung của job exp 37 (ci/jobs/rq2-san-supp.sh). File mới, không sửa ci/fetch-results.sh. Cần `source ci/fetch-results.sh` trước.
# Tách riêng để test được bằng stub (tests/test_rq2_san_supp.py, lớp Shell, JobScript).
#   sup_branch_state <job>          : in "present" hoặc "absent" theo `git ls-remote --exit-code` (mã 2 = không có nhánh); lỗi khác thì
#                                     trả 1 (mạng, quyền): không được coi là "chưa có kết quả".
#   sup_fetch_existing <job> <dest> : nhánh có thì fr_fetch và in commit; không có thì in chuỗi rỗng; nhánh có mà tải lỗi thì trả 1.
#   sup_cls_exit <rc>               : 0 -> ok, 3 -> stop, khác -> fail (mã thoát của harness.rq2_san_supp).
# sup_complete <out> <mode> <job> <attempt>: ghi <out>/complete.json.
sup_branch_state() {
  local rc=0
  git ls-remote --exit-code origin "refs/heads/results/$1" >/dev/null 2>&1 || rc=$?
  case "$rc" in
    0) echo present;;
    2) echo absent;;
    *) echo "sup_branch_state: git ls-remote lỗi (mã $rc) cho results/$1" >&2; return 1;;
  esac
}
sup_fetch_existing() {
  local job=$1 dest=$2 st c
  st=$(sup_branch_state "$job") || return 1
  if [ "$st" = absent ]; then echo ""; return 0; fi
  c=$(fr_fetch "$job" "$dest") || { echo "sup_fetch_existing: results/$job có trên remote nhưng tải lỗi" >&2; return 1; }
  echo "$c"
}
sup_cls_exit() { case "$1" in 0) echo ok;; 3) echo stop;; *) echo fail;; esac; }
sup_complete() {
  printf '{"mode": "%s", "job": "%s", "attempt": %s, "utc": "%s", "run_id": "%s", "run_attempt": "%s"}\n' \
    "$2" "$3" "$4" "$(date -u +%FT%TZ)" "${GITHUB_RUN_ID:-}" "${GITHUB_RUN_ATTEMPT:-}" > "$1/complete.json"
}
