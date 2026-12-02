#!/usr/bin/env bash
# J0 (kế hoạch A3-A7 mục 2.2, 2.5, 3.2, 3.3, 4.2): sinh hai bộ mutant trên máy đo bằng `python3 -m harness.mutants gen`, tách khỏi harness.
# a7-seed1: bộ chọn ngân sách (seed 1 của exp 08), sinh lại phải trùng danh tính exp 08 (`harness.mutants check`); lệch thì báo người chạy.
#   a3-seed2: bộ A3 (Q4 (b): hệ khác kiro, claude, c2rust; seed 2; bỏ vị trí seed 0, seed 1; 12 mỗi cặp). Nhãn tương đương gán sau job này.
# Không chạy mutant qua oracle. J0 không cần commit đo (danh tính chỉ phụ thuộc mã Rust và coverage của vector, kế hoạch mục 4.3 bước 2).
# Artefact mutant nằm ở $HARNESS_BUILD (mặc định ~/build/mutants-gen) theo đường dẫn tuyệt đối ghi trong mutants-<kind>.jsonl; sweep (J3, J4)
# đọc thẳng đường dẫn đó và kiểm sha256. KHÔNG xoá thư mục này trước khi J3, J4 xong; chạy lại job này thì build lại tại chỗ, nên J3, J4
# phải dùng bản kết quả của lần chạy sau cùng (results/mutants-gen ở đầu nhánh).
# Đầu ra: ci-out/mutants-gen/<set>/<kind>/ (mutants-<kind>.jsonl, identity-<kind>.jsonl, manifest.json, gen.txt), identity-check-<kind>.*,
# summary.txt, summary.json, env.txt, machine.json, provenance.txt.
set -euo pipefail
ROOT="$PWD"; export OUT="$ROOT/ci-out/mutants-gen"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus RUSTUP_TOOLCHAIN=1.97.0 HARNESS_BUILD=${HARNESS_BUILD:-$HOME/build/mutants-gen}
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
HP=""; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
export HARVEST_PATHS="$HP"
echo "start $(date -u +%FT%TZ) commit $(git rev-parse HEAD)" > "$OUT/provenance.txt"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/p-rep-lib3.sh; p3_use "$ROOT/ci-in/census-lib3" required "$OUT/provenance.txt" || { echo "thiếu census-lib3 ở HEAD, dừng"; exit 2; }   # Q9 (a): cặp a3-seed2 lib theo P_rep mới
bash ci/setup-corpus.sh
dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true

# llvm-tools khớp rustc 1.97.0 (coverage của vector gốc cần llvm-profdata, llvm-cov trong sysroot của toolchain). Tên component mới là
# llvm-tools, tên cũ llvm-tools-preview vẫn là alias; thử cả hai.
HOST=$(rustc -vV | sed -n 's/^host: //p'); TOOLS="$(rustc --print sysroot)/lib/rustlib/$HOST/bin"
if [ ! -x "$TOOLS/llvm-profdata" ] || [ ! -x "$TOOLS/llvm-cov" ]; then
  rustup component add llvm-tools --toolchain "$RUSTUP_TOOLCHAIN" || rustup component add llvm-tools-preview --toolchain "$RUSTUP_TOOLCHAIN" || true
fi
for t in llvm-profdata llvm-cov; do [ -x "$TOOLS/$t" ] || { echo "thiếu $TOOLS/$t sau khi cài llvm-tools, dừng job"; exit 4; }; done
[ "$HOST" = x86_64-unknown-linux-gnu ] || echo "CẢNH BÁO: host $HOST, harness/gen/mutants_lib.py cứng đường dẫn x86_64-unknown-linux-gnu"

{ rustc --version; cargo --version; "$TOOLS/llvm-profdata" --version | head -2 | tail -1; clang --version | head -1; nproc; uname -srm
  echo "harness $(git rev-parse HEAD)"; echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  echo "HARNESS_BUILD=$HARNESS_BUILD (có sẵn trước job: $( [ -d "$HARNESS_BUILD" ] && echo có || echo không ))"; } > "$OUT/env.txt"
python3 -c "import json; from harness.record import machine_info; print(json.dumps(machine_info()))" > "$OUT/machine.json" || true
source ci/mem-cgroup.sh

for s in a7-seed1 a3-seed2; do
  for k in exe lib; do
    d="$OUT/$s/$k"; mkdir -p "$d"
    python3 -m harness.mutants pairs --set "$s" --kind "$k" > "$d/pairs.json" || true
    echo "== gen $s $k $(date -u +%FT%TZ)"
    rc=0; python3 -m harness.mutants gen --set "$s" --kind "$k" --out "$d" > "$d/gen.txt" 2>&1 || rc=$?
    echo "$rc" > "$d/gen-exit.txt"; tail -2 "$d/gen.txt"
  done
done
# Kiểm danh tính bộ a7-seed1 với exp 08 (kế hoạch mục 3.2, 2.6): mã thoát 0 khi mọi cặp 'identical'
for k in exe lib; do
  d="$OUT/a7-seed1/$k"; rc=0
  if [ -f "$d/identity-$k.jsonl" ]; then
    python3 -m harness.mutants check --set a7-seed1 --kind "$k" --identity "$d/identity-$k.jsonl" > "$OUT/identity-check-$k.jsonl" 2>&1 || rc=$?
  else
    echo "không có $d/identity-$k.jsonl" > "$OUT/identity-check-$k.jsonl"; rc=99
  fi
  echo "$rc" > "$OUT/identity-check-$k.exit.txt"; tail -1 "$OUT/identity-check-$k.jsonl"
done

# Tóm tắt theo bộ, loại, cặp: số mutant đã thử, build được, không build, vector gốc bắt, cần gán nhãn (build được, vector không bắt);
# cặp bị loại, cặp lỗi; kết quả kiểm danh tính. Số đếm bằng script.
python3 - "$OUT" > "$OUT/summary.txt" <<'EOF' || echo "tóm tắt lỗi"
import collections, json, os, sys
out = sys.argv[1]; S = {}
def load(p): return [json.loads(l) for l in open(p) if l.strip()] if os.path.exists(p) else []
print('Tóm tắt mutants-gen')
for s in ('a7-seed1', 'a3-seed2'):
    for k in ('exe', 'lib'):
        d = f'{out}/{s}/{k}'; recs = {}
        for r in load(f'{d}/mutants-{k}.jsonl'): recs[r['key']] = r        # bản mới nhất theo khoá
        herr = [x for x in recs if x.endswith('#error') and x[:-6] not in recs]
        rows, tot = [], collections.Counter()
        for key, r in recs.items():
            if key.endswith('#error'): continue
            ms = r.get('mutants', [])
            c = dict(pair=key, tried=len(ms), built=sum(bool(m.get('built')) for m in ms), build_failed=sum(not m.get('built') for m in ms),
                     killed_by_vectors=sum(bool(m.get('killed_by_vectors')) for m in ms),
                     vector_unknown=sum(bool(m.get('built')) and m.get('new_vector_fails') is None for m in ms),
                     excluded=r.get('excluded'), error=(r.get('error') or '')[:200] or None)
            c['to_label'] = sum(bool(m.get('built')) and m.get('new_vector_fails') == [] for m in ms)   # vector chạy được, không bắt
            c['short_of_n'] = c['built'] < r.get('n', 12) and not c['excluded'] and not c['error']
            rows.append(c); tot.update({x: c[x] for x in ('tried', 'built', 'build_failed', 'killed_by_vectors', 'vector_unknown', 'to_label')})
            tot['pairs_excluded'] += bool(c['excluded']); tot['pairs_error'] += bool(c['error']); tot['pairs_short_of_n'] += c['short_of_n']
        rc = open(f'{d}/gen-exit.txt').read().strip() if os.path.exists(f'{d}/gen-exit.txt') else '?'
        S[f'{s}/{k}'] = dict(gen_exit=rc, n_pairs=len(rows), harness_error_pairs=herr, totals=dict(tot), pairs=rows)
        print(f'\n== {s} {k}: gen exit {rc}, {len(rows)} cặp, lỗi harness chưa làm lại {len(herr)} {herr}')
        print('   tổng:', dict(tot))
        for c in rows:
            print(f"   {c['pair']}: thử {c['tried']}, build {c['built']}, không build {c['build_failed']}, vector bắt {c['killed_by_vectors']}, "
                  f"cần nhãn {c['to_label']}" + (f", vector không rõ {c['vector_unknown']}" if c['vector_unknown'] else '')
                  + (f", LOẠI: {c['excluded']}" if c['excluded'] else '') + (f", LỖI: {c['error']}" if c['error'] else '')
                  + (', thiếu so với n' if c['short_of_n'] else ''))
print('\n== Kiểm danh tính a7-seed1 với exp 08 (exit 0 = mọi cặp identical)')
for k in ('exe', 'lib'):
    p = f'{out}/identity-check-{k}.exit.txt'; rc = open(p).read().strip() if os.path.exists(p) else '?'
    lines = [l for l in open(f'{out}/identity-check-{k}.jsonl')] if os.path.exists(f'{out}/identity-check-{k}.jsonl') else []
    bad = [l.strip() for l in lines if '"status"' in l and '"identical"' not in l and '"n_pairs"' not in l]
    S[f'identity/{k}'] = dict(exit=rc, summary=lines[-1].strip() if lines else None, not_identical=bad)
    print(f'   {k}: exit {rc}; {lines[-1].strip() if lines else "không có kết quả"}')
    for b in bad: print('     ', b)
json.dump(S, open(f'{out}/summary.json', 'w'), indent=1, ensure_ascii=False)
EOF
cat "$OUT/summary.txt" || true
echo "end $(date -u +%FT%TZ)" >> "$OUT/provenance.txt"
du -sh "$HARNESS_BUILD" >> "$OUT/provenance.txt" 2>/dev/null || true
