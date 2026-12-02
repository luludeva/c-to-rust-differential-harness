#!/usr/bin/env bash
# Chạy lại census executable (A2.2) trên EC2 để mọi tập của phễu cùng một môi trường với lượt đo chính.
# Tuần tự (WORKERS=1), timeout 10 giây rồi 120 giây như census gốc; cặp chỉ trượt vì
# Timeout chạy lại theo luật 3/3.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/census-exe-ec2"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/census-exe-ec2 RUSTUP_TOOLCHAIN=1.97.0 WORKERS=1
LIST=$(python3 - <<'E'
import csv
rows=[r for r in csv.DictReader(open('experiments/02-harvest-repro/data/case-name-map.tsv'),delimiter='\t') if r['kind']=='exe']
S=['kiro','claude','codex-gpt54','c2rust','laertes','c2saferrust','smartc2rust','gpt-5.4','kimi','gemini-3.1-pro-preview']
print(' '.join(sorted({f"Public-Tests/{r['bundle']}/{r['tractor_case']}" for r in rows})))
print(' '.join(sorted({f"/Test-Corpus/{s}/{r['bundle']}/{r['harvest_case']}/" for r in rows for s in S})))
E
)
export TRACTOR_PATHS="$(echo "$LIST" | sed -n 1p)" HARVEST_PATHS="$(echo "$LIST" | sed -n 2p)"
bash ci/setup-corpus.sh
export RUNNER=$CORPUS/cando2/target/release/cando_binrunner
{ rustc --version; cargo --version; clang --version | head -1; cmake --version | head -1; nproc
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "WORKERS=$WORKERS TIMEOUT=10 TIMEOUT_FULL=120 retry=3of3"; } > "$OUT/env.txt"
python3 experiments/02-harvest-repro/scripts/census_ec2.py
for d in results recheck/reports; do [ -d "$OUT/$d" ] && tar czf "$OUT/$(echo $d | tr / -).tar.gz" -C "$OUT" "$d" && rm -rf "$OUT/$d"; done
