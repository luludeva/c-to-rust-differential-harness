#!/usr/bin/env bash
# F8: GitHub từ chối file trên 100 MB khi đẩy nhánh results/*. Chia mọi file trên LIMIT_MB (mặc định 95) trong
# thư mục cho trước thành phần 90 MB <file>.part000, .part001, ...; ghi danh sách vào <thư mục>/split-files.txt.
# Ghép lại: cat <file>.part* > <file>  (sha256 của bản gốc ghi cùng dòng để kiểm).
set -euo pipefail
dir=${1:-ci-out}; lim=${LIMIT_MB:-95}
find "$dir" -type f -size +"${lim}"M ! -name '*.part[0-9][0-9][0-9]' -print0 | while IFS= read -r -d '' f; do
  sum=$(sha256sum "$f" | cut -d' ' -f1)
  split -b 90m -d -a 3 "$f" "$f.part"
  rm -f "$f"
  echo "$f $sum" >> "$dir/split-files.txt"
  echo "split-large: chia $f"
done
