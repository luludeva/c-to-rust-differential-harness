#!/usr/bin/env bash
# Tự tắt máy EC2 khi hàng đợi job trống.
# Hàng đợi trống = mọi nhánh jobs/<ten> trên remote đã có results/<ten> sinh từ đúng commit hiện tại của jobs/<ten> (commit cha của
# results/<ten> là commit job đã chạy, xem bước Publish results của workflow), trừ job đang chạy.
# bản cũ chỉ kiểm results/<ten> có tồn tại; job đẩy lại mà còn results/* của lần chạy cũ bị coi là xong, máy tự tắt
# giữa lúc job đó đang chạy.
# Job bị huỷ không có results/* mới nên chặn việc tắt máy: lệch về phía an toàn (máy chạy tiếp), ghi rõ trong log.
# Hẹn tắt sau 10 phút để bước Publish results của workflow kịp đẩy kết quả.
set -uo pipefail
CUR="${GITHUB_REF_NAME#jobs/}"
refs=$(git ls-remote --heads origin 'refs/heads/jobs/*' 2>/dev/null) || { echo "auto-shutdown: không đọc được remote, không tắt"; exit 0; }
git fetch -q --depth=2 origin '+refs/heads/results/*:refs/remotes/origin/results/*' 2>/dev/null \
  || { echo "auto-shutdown: không lấy được results/*, không tắt"; exit 0; }
pending=""
while read -r sha ref; do
  j=${ref#refs/heads/jobs/}; [ -z "$j" ] || [ "$j" = "$CUR" ] && continue
  par=$(git rev-parse -q --verify "refs/remotes/origin/results/$j^" 2>/dev/null || true)
  [ "$par" = "$sha" ] || pending="$pending $j"
done <<< "$refs"
if [ -n "$pending" ]; then
  echo "auto-shutdown: còn job chưa có kết quả, không tắt: $(echo $pending)"
else
  echo "auto-shutdown: hàng đợi trống, hẹn tắt máy sau 10 phút"
  sudo shutdown -h +10 "auto-shutdown sau job $CUR" || echo "auto-shutdown: lệnh shutdown lỗi"
fi
