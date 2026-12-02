#!/usr/bin/env bash
# exp 35: kiểm hợp đồng buffer của runner trên lib-030, xlib-051, 052, 053. File mới.
set -euo pipefail
ROOT="$PWD"; OUT="$ROOT/ci-out/buffer-contract"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
mr_machine "$OUT" "$HOME/build/buffer-contract"
command -v gdb >/dev/null || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q gdb >/dev/null || echo "không cài được gdb" | tee -a "$PROV"
python3 experiments/35-buffer-contract/scripts/check.py "$OUT" 2>&1 | tail -120
bash ci/auto-shutdown.sh
