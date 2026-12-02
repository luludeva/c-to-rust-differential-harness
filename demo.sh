#!/usr/bin/env bash
# Run the harness on one case of the TRACTOR corpus and print the outcome for each translation.
#   ./demo.sh        executable case, RQ1 (divergences among acceptances), about 5 minutes on 2 vCPUs
#   ./demo.sh lib    library case, RQ1, about 2 minutes
#   ./demo.sh rq2    executable case, RQ2 (replay of test-stage rejections), under a minute
# The run is a dry run: one seed and the base budget. Its counts are not those of the main run.
set -euo pipefail
cd "$(dirname "$0")"

MODE=${1:-exe}
case "$MODE" in
  exe) RQ=1; KIND=exe; CASE=B02_synthetic/macrodepth_add_5 ;;
  lib) RQ=1; KIND=lib; CASE=B02_organic/decode_base64_lib ;;
  rq2) RQ=2; KIND=exe; CASE=B01_synthetic/002_stdin_echo ;;
  *) echo "usage: $0 [exe|lib|rq2]" >&2; exit 2 ;;
esac

export CORPUS=${CORPUS:-$HOME/corpus} HARNESS_BUILD=${HARNESS_BUILD:-$HOME/build} RUSTUP_TOOLCHAIN=${RUSTUP_TOOLCHAIN:-1.97.0}
SYSTEMS="kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview"
export TRACTOR_PATHS="Public-Tests/$CASE"
export HARVEST_PATHS="$(for s in $SYSTEMS; do printf '/Test-Corpus/%s/%s/ ' "$s" "$CASE"; done)"

echo "== setting up the pinned corpus for $CASE"
bash ci/setup-corpus.sh

OUT=out/dryrun-$MODE
rm -rf "$OUT"
ARGS=(--rq "$RQ" --kind "$KIND" --dryrun-sample 1.0 --cases "$CASE" --workers "${WORKERS:-4}" --timeout 10 --out "$OUT")
[ "$RQ" = 1 ] && ARGS+=(--seeds 0 --level x1)
echo "== running the harness: python3 -m harness.main_run ${ARGS[*]}"
python3 -m harness.main_run "${ARGS[@]}"

echo "== outcome ($OUT)"
python3 - "$OUT" "$RQ" "$KIND" <<'EOF'
import base64, glob, gzip, json, sys
out, rq, kind = sys.argv[1], sys.argv[2], sys.argv[3]
if rq == '2':
    for l in open(f'{out}/rq2-{kind}.jsonl'):
        r = json.loads(l)
        print(f"{r['system']:24s} {r['outcome']}")
    sys.exit(0)
r = json.loads(open(f'{out}/rq1-{kind}.jsonl').readline())
print(f"{'translation':24s} {'inputs':>7s} {'match':>7s} {'diverge':>8s} {'stable, no UB':>14s}  retained divergence")
for s, c in sorted(r['counts'].items()):
    kept = c.get('div_stable_noub', 0)
    print(f"{s:24s} {c.get('observed', 0):7d} {c.get('match', 0):7d} {c.get('div', 0):8d} {kept:14d}  {'yes' if kept else 'no'}")
dec = lambda b: gzip.decompress(base64.b64decode(b['gz64'])).decode(errors='replace') if b else ''
for f in glob.glob(f'{out}/div/*[0-9].jsonl.gz'):
    for l in gzip.open(f, 'rt'):
        d = json.loads(l)
        if kind != 'exe' or d.get('system') != 'gpt-5.4' or not d.get('stable') or d.get('c_ub'): continue
        print(f"\nexample, gpt-5.4: argv {[dec(a) for a in d['argv']]}")
        print(f"  C program:   exit {d['c_rc']}, stdout {dec(d['c_out'])[:60]!r}")
        print(f"  translation: exit {d.get('r_rc')}, stderr {dec(d.get('r_err'))[:60]!r}")
        sys.exit(0)
EOF
