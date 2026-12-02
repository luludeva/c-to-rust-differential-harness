#!/usr/bin/env bash
# Q9 (a): P_rep library lấy từ census lần ba (job census-lib3) chạy ở cùng commit. Dùng: `source ci/p-rep-lib3.sh` rồi
# `p3_use <dest> <required|optional> <provenance-file>`. Đặt HARNESS_P_REP_LIB_CENSUS, HARNESS_P_REP_LIB_RECHECK (harness/pairs.py đọc;
# luật kế thừa tag: đổi nguồn không sửa harness/). required: thiếu hoặc khác commit thì trả mã 2; optional: giữ nguồn mặc
# định và ghi lý do vào provenance.
source ci/fetch-results.sh
p3_use() {
  local dest=$1 mode=$2 prov=$3 c
  rm -rf "$dest"
  if ! c=$(fr_fetch census-lib3 "$dest" 2>/dev/null) || [ "$(fr_source "$dest")" != "$(git rev-parse HEAD)" ] \
     || [ ! -s "$dest/ci-out/census-lib3/census-lib.jsonl" ] || [ ! -f "$dest/ci-out/census-lib3/recheck-loss.jsonl" ]; then
    echo "census-lib3: không có kết quả ở commit $(git rev-parse HEAD); P_rep library dùng nguồn mặc định (census c7i/m7i)" >> "$prov"
    [ "$mode" = required ] && return 2
    return 0
  fi
  export HARNESS_P_REP_LIB_CENSUS="$dest/ci-out/census-lib3/census-lib.jsonl" HARNESS_P_REP_LIB_RECHECK="$dest/ci-out/census-lib3/recheck-loss.jsonl"
  echo "census-lib3: results $c; P_rep library $HARNESS_P_REP_LIB_CENSUS sha256 $(sha256sum "$HARNESS_P_REP_LIB_CENSUS" | cut -d' ' -f1)" >> "$prov"
}
