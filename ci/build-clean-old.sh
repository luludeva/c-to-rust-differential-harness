#!/usr/bin/env bash
# Dọn cache build của các job đã xong, gọi ở đầu job lượt chính executable để
# việc dọn chạy trên đúng máy nhận job (có hai runner; không chỉ định được máy cho job disk-clean). Idempotent; không đụng build/rq1-main, corpus.
for d in harness exp04 exp05 cov04 smoke rq1-timing e2e-dryrun census-lib3 mutants-gen v8 a3-control compiler-control sweep-a7; do
  [ -d "$HOME/build/$d" ] && rm -rf "$HOME/build/$d"
done
sudo -n rm -rf /var/lib/apport/coredump/* 2>/dev/null || true
echo "build-clean-old: $(df -h / | awk 'NR==2{print $4}') trống"
