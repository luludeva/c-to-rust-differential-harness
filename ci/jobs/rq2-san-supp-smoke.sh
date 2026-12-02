#!/usr/bin/env bash
# exp 37: cổng smoke build rồi kiểm sanitizer của key smoke (005 blake 128f simple).
# Kết quả ở results/rq2-san-supp-smoke; job đầy đủ (ci/jobs/rq2-san-supp.sh) đọc kết quả này.
# SUPP_ATTEMPT: số lần thử khai báo (mục 7 bước 5), sửa theo quy tắc khai báo ở experiments/37-rq2-san-supp/README.md mục "Trước mỗi lần đẩy".
set -euo pipefail
SUPP_MODE=smoke SUPP_JOB=rq2-san-supp-smoke SUPP_ATTEMPT=1 exec bash ci/jobs/rq2-san-supp.sh
