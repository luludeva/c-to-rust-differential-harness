#!/usr/bin/env bash
# Như ci/fetch-results.sh (fr_fetch), cho bước gộp lượt chính. File mới, không sửa fetch-results.sh.
# Khác fr_fetch ở hai điểm:
#   1. Không tải file div/ thô chưa nén (div/*.jsonl và phần .partNNN của chúng): đó là đơn vị (case, seed) đang chạy dở khi job dừng,
#      không có bản ghi trong rq1-*.jsonl (cùng luật với salvage-lowdisk.yml và salvage.yml). results/rq1-main-exe-2of2 mang khoảng
#      64 GB loại này (004 s0/s1/s2); tải về sẽ làm đầy đĩa máy gộp. File div đã nén (.gz) của đơn vị đã xong giữ nguyên.
# 2. Thiếu ci-out/job-name.txt thì chấp nhận nếu có ci-out/<job>/manifest.json,
#      ghi cảnh báo ra stderr; có job-name.txt mà khác <job> thì vẫn lỗi như cũ.
# Dùng: `source ci/fetch-results-v2.sh`; fr_fetch2 <job> <dest> in commit kết quả ra stdout; fr_source như cũ.
fr_fetch2() {
  local job=$1 dest=$2 c f sum
  git fetch -q --depth=1 origin "+refs/heads/results/$job:refs/remotes/origin/results/$job" || { echo "fr_fetch2: không tải được results/$job" >&2; return 1; }
  c=$(git rev-parse "refs/remotes/origin/results/$job") || return 1
  mkdir -p "$dest"
  git archive "$c" ci-out ":(exclude)ci-out/$job/div/*.jsonl" ":(exclude)ci-out/$job/div/*.jsonl.part[0-9][0-9][0-9]" | tar -x -C "$dest" \
    || { echo "fr_fetch2: không giải được ci-out của $c" >&2; return 1; }
  if [ -f "$dest/ci-out/split-files.txt" ]; then
    while read -r f sum; do
      [ -n "$f" ] || continue
      case "$f" in */div/*.jsonl) echo "fr_fetch2: bỏ div thô (đơn vị dở) $f" >&2; continue ;; esac
      cat "$dest/$f".part[0-9][0-9][0-9] > "$dest/$f" && rm -f -- "${dest:?}/${f:?}".part[0-9][0-9][0-9]
      [ "$(sha256sum "$dest/$f" | cut -d' ' -f1)" = "$sum" ] || { echo "fr_fetch2: sha256 lệch sau khi ghép $f" >&2; return 1; }
    done < "$dest/ci-out/split-files.txt"
  fi
  if [ -f "$dest/ci-out/job-name.txt" ]; then
    [ "$(cat "$dest/ci-out/job-name.txt")" = "$job" ] || { echo "fr_fetch2: job-name.txt không phải $job" >&2; return 1; }
  else
    [ -f "$dest/ci-out/$job/manifest.json" ] || { echo "fr_fetch2: thiếu job-name.txt và ci-out/$job/manifest.json" >&2; return 1; }
    echo "fr_fetch2: results/$job thiếu job-name.txt, chấp nhận theo ci-out/$job/manifest.json" >&2
  fi
  echo "$c"
}
fr_source() { cat "$1/ci-out/source-commit.txt" 2>/dev/null; }
