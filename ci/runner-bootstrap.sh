#!/usr/bin/env bash
# Đăng ký lại GitHub runner trên một máy EC2 launch từ AMI của thesis-runner.
# Dùng làm user-data khi launch (chạy bằng root lúc khởi động). Thay <TOKEN> bằng registration token lấy ở GitHub:
#   repo luludeva/code-translation → Settings → Actions → Runners → New self-hosted runner (token hết hạn sau 1 giờ).
# Bản sao từ AMI mang tên và chứng thực runner của máy gốc, nên phải xoá cấu hình cũ và đăng ký với tên mới (theo instance id).
# Giả định (chưa kiểm trên máy): runner ở /home/ubuntu/actions-runner, chạy dưới user ubuntu, cài thành service bằng svc.sh.
set -euo pipefail
TOKEN='<TOKEN>'
RUNNER_DIR=/home/ubuntu/actions-runner; RUNNER_USER=ubuntu
REPO_URL=https://github.com/luludeva/code-translation
log() { echo "[runner-bootstrap] $*" | tee -a /var/log/runner-bootstrap.log; }
[ -d "$RUNNER_DIR" ] || { log "không thấy $RUNNER_DIR"; exit 1; }
IMDS=http://169.254.169.254/latest
T=$(curl -s -X PUT "$IMDS/api/token" -H 'X-aws-ec2-metadata-token-ttl-seconds: 300')
IID=$(curl -s -H "X-aws-ec2-metadata-token: $T" "$IMDS/meta-data/instance-id")
ITYPE=$(curl -s -H "X-aws-ec2-metadata-token: $T" "$IMDS/meta-data/instance-type")
cd "$RUNNER_DIR"
./svc.sh stop >/dev/null 2>&1 || true
./svc.sh uninstall >/dev/null 2>&1 || true
rm -f .runner .credentials .credentials_rsaparams
sudo -u "$RUNNER_USER" ./config.sh --unattended --replace --url "$REPO_URL" --token "$TOKEN" \
  --name "thesis-$IID" --labels "self-hosted,thesis,$ITYPE" --work _work
./svc.sh install "$RUNNER_USER"
./svc.sh start
log "đã đăng ký thesis-$IID ($ITYPE)"
