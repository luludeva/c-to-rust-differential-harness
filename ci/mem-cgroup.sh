#!/usr/bin/env bash
# Lưới an toàn bộ nhớ cho cả job: đưa shell của job vào một cgroup v2 có trần RAM tổng, để khi các lần chạy
# vẫn vượt (dù harness đã đặt trần 2 GB mỗi lần chạy) thì kernel kill tiến trình trong cgroup này, không kill dịch vụ runner hay làm
# treo máy. Dùng: `source ci/mem-cgroup.sh` ở đầu script job. Best effort: không đặt được thì in cảnh báo và chạy tiếp.
JOB_MEM=${HARNESS_JOB_MEM:-13G}
CG=/sys/fs/cgroup/harness-job
if sudo -n true 2>/dev/null && [ -f /sys/fs/cgroup/cgroup.controllers ]; then
  grep -qw memory /sys/fs/cgroup/cgroup.subtree_control || echo +memory | sudo tee /sys/fs/cgroup/cgroup.subtree_control >/dev/null
  sudo mkdir -p "$CG"
  echo "$JOB_MEM" | sudo tee "$CG/memory.max" >/dev/null
  echo 0 | sudo tee "$CG/memory.swap.max" >/dev/null 2>&1 || true
  if echo $$ | sudo tee "$CG/cgroup.procs" >/dev/null; then
    echo "mem-cgroup: job trong $CG, memory.max=$(cat "$CG/memory.max")"
  else
    echo "mem-cgroup: không chuyển được shell vào $CG, chạy không có lưới"
  fi
else
  echo "mem-cgroup: không có sudo hoặc cgroup v2, chạy không có lưới"
fi
