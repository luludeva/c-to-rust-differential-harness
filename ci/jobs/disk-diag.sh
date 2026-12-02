#!/usr/bin/env bash
# Chẩn đoán sự cố hết đĩa (harness-checks run 39826396853). Chỉ đọc, không xoá gì.
set -uo pipefail
OUT="$PWD/ci-out/disk-diag"; mkdir -p "$OUT"
{
echo "== uptime, lần khởi động"; uptime; who -b; last -x reboot | head -5
echo "== df"; df -h /; df -i / | tail -1
echo "== du thư mục chính"
sudo -n du -xsh "$HOME"/build/* "$HOME"/corpus "$HOME"/actions-runner/_work "$HOME"/actions-runner/_diag /tmp /var/tmp /var/log /var/crash /var/lib/apport/coredump /var/lib/systemd/coredump /var/cache /home/* /root /snap /var/lib/docker 2>/dev/null | sort -h
echo "== du cấp 2 trong build/harness"; sudo -n du -xh --max-depth=1 "$HOME"/build/harness 2>/dev/null | sort -h | tail -25
echo "== du toàn đĩa cấp 2"; sudo -n du -xh --max-depth=2 / 2>/dev/null | sort -h | tail -30
echo "== file lớn hơn 200 MB"; sudo -n find / -xdev -size +200M -printf '%s %TY-%Tm-%TdT%TH:%TM %p\n' 2>/dev/null | sort -n | tail -30
echo "== core"; cat /proc/sys/kernel/core_pattern; systemctl show 'actions.runner.*' -p LimitCORE; ulimit -c
grep -i -E 'enabled' /etc/default/apport 2>/dev/null; sudo -n ls -la /var/lib/apport/coredump 2>/dev/null | head -20; sudo -n ls -la /var/crash | head -20
sudo -n tail -30 /var/log/apport.log 2>/dev/null
echo "== số file core trong /tmp và build"; sudo -n find /tmp "$HOME"/build -xdev -name 'core*' -type f 2>/dev/null | head -20
echo "== /tmp"; ls -la /tmp | head -40; ls /tmp | wc -l
echo "== journal"; journalctl --disk-usage 2>/dev/null
echo "== _diag (log runner)"; ls -la "$HOME"/actions-runner/_diag | tail -15
echo "== tmpfs /tmp?"; findmnt /tmp || echo "/tmp nằm trên đĩa gốc"
echo "== ci-out cũ trong _work"; sudo -n du -sh "$HOME"/actions-runner/_work/*/*/ci-out/* 2>/dev/null | sort -h | tail
echo "== tiến trình (lần 2): theo CPU"; ps -eo pid,ppid,pgid,user,etime,pcpu,rss,stat,args --sort=-pcpu | head -60
echo "== cây tiến trình của user ubuntu"; ps -u ubuntu -o pid,ppid,etime,pcpu,args --forest | cut -c1-220 | head -120
echo "== file mở đã xoá (chiếm đĩa ẩn)"; sudo -n find /proc/*/fd -lname '*(deleted)' -printf '%p -> %l\n' 2>/dev/null | head -30
echo "== /tmp/.tmp*"; ls -la /tmp/.tmp* 2>/dev/null
} > "$OUT/report.txt" 2>&1
cat "$OUT/report.txt"
