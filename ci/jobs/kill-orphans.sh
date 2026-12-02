#!/usr/bin/env bash
# Dừng các tiến trình con mồ côi của runner library TRACTOR còn chạy từ job harness-checks chết vì hết đĩa (cha là PID 1,
# binary nằm trong build/harness/runner-target). Chúng chạy vòng lặp vô hạn từ khoảng 20:19 UTC và giữ file stdout tạm đã bị xoá
# trong /tmp. Không xoá file nào.
set -uo pipefail
OUT="$PWD/ci-out/kill-orphans"; mkdir -p "$OUT"
{
echo "== trước"; uptime; df -h / | tail -1
pids=$(ps -eo pid=,ppid=,args= | awk '$2==1 && $3 ~ /\/build\/[^ ]*\/runner-target\/release\// {print $1}')
echo "số tiến trình mồ côi: $(echo $pids | wc -w)"
[ -n "$pids" ] && ps -o pid,etime,pcpu,args -p $(echo $pids | tr ' ' ',') | cut -c1-200
[ -n "$pids" ] && kill -KILL $pids
sleep 5
echo "== sau"; uptime; df -h / | tail -1
left=$(ps -eo pid=,ppid=,args= | awk '$2==1 && $3 ~ /\/runner-target\/release\// {print $1}'); echo "còn lại: $(echo $left | wc -w)"
echo "== /tmp/.tmp*"; ls -la /tmp/.tmp* 2>/dev/null
echo "== file mở đã xoá còn lại"; sudo -n find /proc/*/fd -lname '*(deleted)' 2>/dev/null | wc -l
} > "$OUT/report.txt" 2>&1
cat "$OUT/report.txt"
