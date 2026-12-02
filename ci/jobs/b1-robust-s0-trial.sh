#!/usr/bin/env bash
# Chạy thử B1 (exp 32) trên 2 case mỗi kind trước lượt đầy đủ. Kết quả chỉ để kiểm code, không dùng làm số liệu.
set -euo pipefail
B1_LIMIT=2 B1_JOB=b1-robust-s0-trial exec bash ci/jobs/b1-robust-s0.sh
