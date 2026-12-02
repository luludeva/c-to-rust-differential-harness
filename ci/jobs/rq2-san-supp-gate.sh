#!/usr/bin/env bash
# exp 37, tuỳ chọn: chỉ cổng smoke build, không thực thi binary C-san nào. Job smoke chạy sau, dùng lại build đã
# cache nếu cùng máy (máy khác thì build lại), và tính lại cổng (chỉ đọc file). Không thay job smoke: bản ghi smoke vẫn do ci/jobs/rq2-san-supp-smoke.sh ghi.
# Job gate không giới hạn lần thử; không chạy khi job smoke đã hoàn tất (noop).
set -euo pipefail
SUPP_MODE=gate SUPP_JOB=rq2-san-supp-gate exec bash ci/jobs/rq2-san-supp.sh
