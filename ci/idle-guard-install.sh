#!/usr/bin/env bash
# Cài hoặc cập nhật ci/idle-guard.sh thành systemd timer (mỗi 10 phút). Chạy bằng root; idempotent. Workflow gọi ở đầu mỗi job.
# Gỡ: sudo systemctl disable --now idle-guard.timer
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
install -m 0755 "$here/idle-guard.sh" /usr/local/sbin/idle-guard.sh
cat > /etc/systemd/system/idle-guard.service <<'U'
[Unit]
Description=Tat may EC2 khi khong co job va khong ai dang nhap (ci/idle-guard.sh)
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/idle-guard.sh
U
cat > /etc/systemd/system/idle-guard.timer <<'U'
[Unit]
Description=Kiem may ranh moi 10 phut
[Timer]
OnBootSec=10min
OnUnitActiveSec=10min
[Install]
WantedBy=timers.target
U
systemctl daemon-reload
systemctl enable --now idle-guard.timer >/dev/null
echo "idle-guard: đã cài, $(systemctl is-active idle-guard.timer)"
