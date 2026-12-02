#!/usr/bin/env bash
# Lấy đầu ra của một job đã chạy (nhánh results/<job>) vào thư mục cho trước, để job sau dùng làm đầu vào (sweep-a7 đọc mutants-gen;
# a3-control, compiler-control đọc pha R của sweep-a7). Dùng: `source ci/fetch-results.sh` rồi gọi các hàm dưới đây.
#   fr_fetch <job> <dest>   : tải đầu nhánh results/<job>, giải ci-out/ vào <dest>/ci-out/, ghép file đã chia (ci/split-large.sh) và kiểm
#                             sha256; in commit kết quả ra stdout. Lỗi thì trả mã khác 0.
#   fr_source <dest>        : commit nguồn job đó đã chạy (ci-out/source-commit.txt do workflow ghi).
# Chỉ đọc từ remote, không đẩy gì. Đầu nhánh results/<job> là lần chạy sau cùng của job đó.
fr_fetch() {
  local job=$1 dest=$2 c f sum
  git fetch -q --depth=1 origin "+refs/heads/results/$job:refs/remotes/origin/results/$job" || { echo "fr_fetch: không tải được results/$job" >&2; return 1; }
  c=$(git rev-parse "refs/remotes/origin/results/$job") || return 1
  mkdir -p "$dest"
  git archive "$c" ci-out | tar -x -C "$dest" || { echo "fr_fetch: không giải được ci-out của $c" >&2; return 1; }
  if [ -f "$dest/ci-out/split-files.txt" ]; then
    while read -r f sum; do
      [ -n "$f" ] || continue
      cat "$dest/$f".part[0-9][0-9][0-9] > "$dest/$f" && rm -f "$dest/$f".part[0-9][0-9][0-9]
      [ "$(sha256sum "$dest/$f" | cut -d' ' -f1)" = "$sum" ] || { echo "fr_fetch: sha256 lệch sau khi ghép $f" >&2; return 1; }
    done < "$dest/ci-out/split-files.txt"
  fi
  [ "$(cat "$dest/ci-out/job-name.txt" 2>/dev/null)" = "$job" ] || { echo "fr_fetch: job-name.txt không phải $job" >&2; return 1; }
  echo "$c"
}
fr_source() { cat "$1/ci-out/source-commit.txt" 2>/dev/null; }
