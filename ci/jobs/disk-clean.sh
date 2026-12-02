#!/usr/bin/env bash
# Dọn cache build của các job đã xong trên máy đo: rq1-main-exe-2of2 bị disk-guard dừng ở 7 GiB trống (ngưỡng 8 GiB).
# Chỉ xoá thư mục build (tạo lại được) của job đã có kết quả trên nhánh results/*; giữ build/rq1-main (lượt chính đang dùng), corpus.
set -uo pipefail
OUT="$PWD/ci-out/disk-clean"; mkdir -p "$OUT"
DIRS="harness exp04 exp05 cov04 smoke rq1-timing e2e-dryrun census-lib3 mutants-gen v8 a3-control compiler-control sweep-a7"
{
echo "== trước"; df -h /; sudo -n du -xsh "$HOME"/build/* 2>/dev/null | sort -h
for d in $DIRS; do
  p="$HOME/build/$d"
  [ -d "$p" ] && { echo "xoá $p ($(du -sh "$p" 2>/dev/null | cut -f1))"; rm -rf "$p"; } || echo "không có $p"
done
echo "xoá /var/lib/apport/coredump/*"; sudo -n rm -rf /var/lib/apport/coredump/* 2>/dev/null || true
echo "== sau"; df -h /; sudo -n du -xsh "$HOME"/build/* 2>/dev/null | sort -h
} > "$OUT/report.txt" 2>&1
cat "$OUT/report.txt"
