#!/usr/bin/env bash
# Lưới an toàn ổ đĩa cho job (sự cố: đĩa EC2 đầy giữa harness-checks, runner chết vì không ghi được log của chính nó,
# nên job không nộp kết quả, máy không tự tắt, job xếp sau bị huỷ, và không còn dấu vết để biết thứ gì chiếm đĩa).
# Dùng: `source ci/disk-guard.sh` trong script job, sau khi đặt OUT. Gọi `dg_stop` khi script kết thúc (trap EXIT).
# Ba việc:
#  1. Ghi vết: dung lượng trống mỗi 15 giây vào $OUT/disk-trace.txt; dung lượng từng thư mục lớn mỗi 10 phút vào $OUT/disk-du.txt.
#  2. Giữ chỗ: file $HOME/.disk-reserve (mặc định 3 GiB) chiếm sẵn chỗ, nhả ra khi chặn để bước nộp kết quả có đĩa mà ghi.
#  3. Chặn: còn dưới HARNESS_DISK_MIN_GB (mặc định 8) GiB trống thì ghi $OUT/disk-abort.txt, nhả file giữ chỗ, dừng mọi tiến trình con
#     của script job rồi dừng script. Workflow vẫn chạy bước nộp kết quả (if: always) với các bản ghi đã có, rồi bước tự tắt máy.
# Không chạm tới runner; chỉ dừng cây tiến trình của script job.
DG_OUT=${OUT:-$PWD/ci-out}
DG_MIN_GB=${HARNESS_DISK_MIN_GB:-8}
DG_RESERVE_GB=${HARNESS_DISK_RESERVE_GB:-3}
DG_RESERVE=${HARNESS_DISK_RESERVE_FILE:-$HOME/.disk-reserve}
DG_EVERY=${HARNESS_DISK_EVERY:-15}
DG_DU_DIRS=${HARNESS_DISK_DU_DIRS:-"$HOME/build/* $HOME/corpus $HOME/actions-runner/_work $HOME/actions-runner/_diag /tmp /var/tmp /var/log /var/crash /var/lib/apport/coredump /var/lib/systemd/coredump"}
DG_JOB=$$
mkdir -p "$DG_OUT"
ulimit -c 0 2>/dev/null || true          # không core dump cho mọi tiến trình con của job (harness còn đặt riêng cho từng lần chạy đo)

DG_SUDO=""; sudo -n true 2>/dev/null && DG_SUDO="sudo -n"   # đọc được /var/lib/apport và thư mục của root
dg_avail_gb() { df --output=avail -k / | tail -1 | awk '{printf "%d", $1/1048576}'; }
dg_du() {   # $1 nhãn; du có timeout để không treo khi cây thư mục rất lớn
  { echo "== $(date -u +%FT%TZ) $1"; df -h / | tail -1
    # shellcheck disable=SC2086
    $DG_SUDO timeout 300 du -xsh $DG_DU_DIRS 2>/dev/null | sort -h
  } >> "$DG_OUT/disk-du.txt" || true
}
dg_tree() { local c; for c in $(pgrep -P "$1"); do dg_tree "$c"; echo "$c"; done; }

if [ ! -f "$DG_RESERVE" ] && [ "$DG_RESERVE_GB" -gt 0 ]; then
  fallocate -l "${DG_RESERVE_GB}G" "$DG_RESERVE" 2>/dev/null || dd if=/dev/zero of="$DG_RESERVE" bs=1M count=$((DG_RESERVE_GB * 1024)) status=none
fi
dg_du "bắt đầu job (đã giữ chỗ ${DG_RESERVE_GB} GiB)"

(
  set +e; me=$BASHPID; n=0
  while sleep "$DG_EVERY"; do
    a=$(dg_avail_gb); echo "$(date -u +%FT%TZ) avail_gb=$a" >> "$DG_OUT/disk-trace.txt"
    n=$((n + 1)); [ $((n * DG_EVERY % 600)) -lt "$DG_EVERY" ] && dg_du "định kỳ"
    if [ "$a" -lt "$DG_MIN_GB" ]; then
      rm -f "$DG_RESERVE"
      echo "$(date -u +%FT%TZ) còn ${a} GiB trống (ngưỡng ${DG_MIN_GB} GiB): dừng job, nhả ${DG_RESERVE_GB} GiB giữ chỗ" | tee "$DG_OUT/disk-abort.txt" >&2
      dg_du "lúc chặn"
      ps -eo pid,ppid,etimes,rss,args --sort=-rss | head -30 >> "$DG_OUT/disk-abort.txt"
      victims=$(dg_tree "$DG_JOB" | grep -vx "$me")
      # shellcheck disable=SC2086
      kill -TERM $victims "$DG_JOB" 2>/dev/null
      sleep 20
      # shellcheck disable=SC2086
      kill -KILL $victims "$DG_JOB" 2>/dev/null
      exit 0
    fi
  done
) &
DG_PID=$!

dg_stop() {
  kill "$DG_PID" 2>/dev/null || true
  [ -f "$DG_OUT/disk-abort.txt" ] || dg_du "kết thúc job"
  rm -f "$DG_RESERVE"
}
echo "disk-guard: ngưỡng ${DG_MIN_GB} GiB, giữ chỗ ${DG_RESERVE_GB} GiB, còn trống $(dg_avail_gb) GiB"
