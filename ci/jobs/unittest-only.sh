#!/usr/bin/env bash
# Chỉ chạy bộ unittest của harness-checks (cùng danh sách module, đọc từ ci/jobs/harness-checks.sh) trên máy đo, không chạy V5, V6.
# Dùng khi commit mới chỉ đổi tests/ (harness/ giữ nguyên so với commit đã chạy đủ harness-checks), để có bằng chứng test đạt ở đúng
# commit gắn tag. Khoảng 2 phút.
set -euo pipefail
ROOT="$PWD"; OUT="$ROOT/ci-out/unittest-only"; mkdir -p "$OUT"
MODS=$(grep -o 'tests\.test_[a-z0-9_]*' ci/jobs/harness-checks.sh | tr '\n' ' ')
{ python3 --version; rustc --version || true; clang --version | head -1 || true; nproc; uname -srm; echo "harness $(git rev-parse HEAD)"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true
rc=0; python3 -m unittest -v $MODS > "$OUT/unittest.txt" 2>&1 || rc=$?
echo "$rc" > "$OUT/unittest-exit.txt"; tail -3 "$OUT/unittest.txt"
bash ci/auto-shutdown.sh || true
exit $rc
