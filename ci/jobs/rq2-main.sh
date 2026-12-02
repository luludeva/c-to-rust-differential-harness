#!/usr/bin/env bash
# Lượt chính RQ2 trên toàn R_run (harness.main_run --rq 2: rq2.r_run(kind, pilot=False), rq2_case như harness.rq2 ở pilot), exe rồi lib.
# R_run executable lấy nguồn mặc định của harness/rq2.py (census-exe-ec2). R_run library lấy từ census lần ba  qua
# --r-run-census, --r-run-reports. Không có tham số ngân sách.
# Chạy sau Protocol Freeze: đặt FREEZE_TAG dưới đây hoặc ghi nhánh config/freeze (ci-config/freeze.env).
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq2-main"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
C3DIR=$(dirname "$HARNESS_P_REP_LIB_CENSUS")
mr_machine "$OUT" "$HOME/build/rq2-main"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
rc=0
for k in exe lib; do
  extra=(); [ "$k" = lib ] && extra=(--r-run-census "$C3DIR/census-lib.jsonl" --r-run-reports "$C3DIR/reports.tar.gz")
  python3 -m harness.main_run --rq 2 --kind $k --out "$OUT/$k" --freeze-tag "$FREEZE_TAG" --workers 6 --timeout 10 "${extra[@]}" || { echo "rq2 $k lỗi"; rc=1; }
done
bash ci/auto-shutdown.sh
exit $rc
