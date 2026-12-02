#!/usr/bin/env bash
# Tự tắt máy EC2 khi máy bật mà không làm gì (sự cố: runner chết giữa job vì hết đĩa, bước tự tắt trong job không chạy, máy bật
# không người trông). Độc lập với GitHub và với job: systemd timer gọi script này mỗi 10 phút (cài bằng ci/idle-guard-install.sh).
# Rảnh = không có tiến trình Runner.Worker (đang chạy job) và không có ai đăng nhập (who). Rảnh 3 lần kiểm liên tiếp (khoảng 30 phút),
# và máy đã bật quá 30 phút, thì tắt máy. Có job hoặc có người đăng nhập thì đếm lại từ 0.
# Giới hạn đã biết: phiên Session Manager của AWS có thể không hiện trong `who`; khi debug qua đó, tắt timer trước:
#   sudo systemctl stop idle-guard.timer
set -u
ST=${IDLE_GUARD_STATE:-/var/lib/idle-guard/count}; N=${IDLE_GUARD_ROUNDS:-3}; MIN_UP=${IDLE_GUARD_MIN_UPTIME:-1800}
mkdir -p "$(dirname "$ST")"
up=$(cut -d. -f1 /proc/uptime)
reason=""
pgrep -x 'Runner.Worker' >/dev/null && reason="có job"
[ -z "$reason" ] && [ -n "$(who 2>/dev/null)" ] && reason="có người đăng nhập"
[ -z "$reason" ] && [ "$up" -lt "$MIN_UP" ] && reason="mới khởi động"
if [ -n "$reason" ]; then echo 0 > "$ST"; echo "idle-guard: bận ($reason)"; exit 0; fi
c=$(( $(cat "$ST" 2>/dev/null || echo 0) + 1 )); echo "$c" > "$ST"
logger -t idle-guard "rảnh lần $c/$N" 2>/dev/null; echo "idle-guard: rảnh lần $c/$N"
if [ "$c" -ge "$N" ]; then
  logger -t idle-guard "rảnh $N lần liên tiếp, tắt máy" 2>/dev/null
  if [ -n "${IDLE_GUARD_DRYRUN:-}" ]; then echo "idle-guard: (thử) sẽ tắt máy"; else shutdown -h now "idle-guard: máy rảnh"; fi
fi
