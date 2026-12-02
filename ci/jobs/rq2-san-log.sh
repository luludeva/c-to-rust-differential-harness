#!/usr/bin/env bash
# B0: đọc lại marker build C-san của 36 case P01_sphincs_plus bị `san_build_failed` ở rq2-main (codex-gpt54, 36 bản dịch not_re_examined
# với lý do incomplete_harness_run:san_build_failed), để xác nhận lỗi trên runner trùng bản tái hiện local: ld báo
# "relocation R_X86_64_PC32 against symbol ... can not be used when making a shared object; recompile with -fPIC" khi link
# libsphincs_core.so (local: cmake 3.28, clang 18.1.3).
# Chỉ đọc: không xoá, không build lại, không lấy khoá, không sửa gì dưới $HOME/build hay corpus; chỉ ghi vào ci-out/rq2-san-log/.
# Marker do harness.build.build_c_exe(B, bundle, case, san) ghi ở {B}/{c|c-san}/{bundle}/{case}.build.json; B của rq2-main là
# $HOME/build/rq2-main (ci/jobs/rq2-main.sh, mr_machine). Thiếu thư mục build là một phát hiện, ghi vào summary.txt và thoát 0.
# Lịch sử: rq2-san-log-runs.jsonl chép mọi dòng của lần nộp trước rồi thêm một dòng cho lần này (summary
# đầy đủ). Không tải được lần nộp trước thì không ghi file này: bước Publish của workflow thấy ít dòng rq2-*.jsonl hơn nhánh hiện có và
# đẩy sang results-failed/rq2-san-log-<run>, nên results/rq2-san-log không mất lần chạy nào (guard có sẵn của runner-jobs.yml, không sửa
# workflow). Job smoke của exp 37 và recompute_supp.py đọc cả results/rq2-san-log lẫn mọi results-failed/rq2-san-log-<run>.
set -euo pipefail
OUT="$PWD/ci-out/rq2-san-log"; mkdir -p "$OUT/c-san" "$OUT/c"
B="${RQ2_BUILD:-$HOME/build/rq2-main}"; BUNDLE=P01_sphincs_plus
EXPECTED_INSTANCE=i-01773fe09af1a559c      # máy chạy rq2-main exe (manifest của results/rq2-main, us-east-1d)
HIST_DIR=$(mktemp -d); trap 'rm -rf "$HIST_DIR"' EXIT; PREV_REF=refs/remotes/origin/results/rq2-san-log
# Lần nộp trước: ls-remote mã 2 là chưa có nhánh; nhánh có thì tải và đọc rq2-san-log-runs.jsonl (bản cũ chưa có file này: lấy summary.txt)
B0_HIST=fail; lsrc=0
git ls-remote --exit-code origin refs/heads/results/rq2-san-log >/dev/null 2>&1 || lsrc=$?
if [ "$lsrc" -eq 2 ]; then B0_HIST=ok
elif [ "$lsrc" -eq 0 ] && git fetch -q --depth=1 origin "+refs/heads/results/rq2-san-log:$PREV_REF" 2>/dev/null; then
  git rev-parse "$PREV_REF" > "$HIST_DIR/prev-commit"
  if git show "$PREV_REF:ci-out/rq2-san-log/rq2-san-log-runs.jsonl" > "$HIST_DIR/prev-runs" 2>/dev/null; then B0_HIST=ok
  elif git show "$PREV_REF:ci-out/rq2-san-log/summary.txt" > "$HIST_DIR/prev-summary" 2>/dev/null; then rm -f "$HIST_DIR/prev-runs"; B0_HIST=ok
  fi
fi
export B0_HIST HIST_DIR

# sed -n 1p đọc hết đầu vào (head -1 đóng pipe sớm, dưới pipefail làm lệnh trước nhận SIGPIPE và in thêm 'không có')
v1() { command -v "$1" >/dev/null 2>&1 && "$@" 2>&1 | sed -n 1p || echo 'không có'; }
# Instance id đọc thẳng từ IMDSv2 (chỉ đọc); runner-env.txt chỉ là nguồn dự phòng vì workflow có thể chép bản cũ từ $HOME
imds() { local t v; t=$(curl -sf -m 2 -X PUT http://169.254.169.254/latest/api/token -H 'X-aws-ec2-metadata-token-ttl-seconds: 60' || true)
         [ -n "$t" ] && v=$(curl -sf -m 2 -H "X-aws-ec2-metadata-token: $t" "http://169.254.169.254/latest/meta-data/$1" || true)
         # chỉ nhận giá trị đúng dạng (i-xxxx, hoặc loại máy như c7i.2xlarge); còn lại để trống
         [[ "${v:-}" =~ ^(i-[0-9a-f]+|[a-z0-9]+\.[a-z0-9]+)$ ]] && echo "$v" || true; }
{ echo "date_utc: $(date -u +%FT%TZ)"; echo "uname: $(uname -a)"
  echo "imds_instance_id: $(imds instance-id)"; echo "imds_instance_type: $(imds instance-type)"
  echo "clang: $(v1 clang --version)"
  echo "cmake: $(v1 cmake --version)"
  echo "ninja: $(v1 ninja --version)"
  echo "ld: $(v1 ld --version)"
  echo "build_dir: $B"; ls -ld --time-style=+%FT%T "$B" "$B/c-san/$BUNDLE" "$B/c/$BUNDLE" 2>&1 || true
  echo "== df"; df -h / "$HOME" 2>&1 || true
  echo "== ls \$HOME/build"; ls -la --time-style=+%FT%T "$HOME/build" 2>&1 || true
} > "$OUT/env.txt"

# Danh sách 36 case lấy từ job-output.txt của results/rq2-main (dòng not_re_examined, codex-gpt54, san_build_failed)
cat > "$OUT/expected-cases.txt" <<'EOF'
005_sphincs_PQCgenKAT_sign_blake_128f_simple
006_sphincs_PQCgenKAT_sign_blake_128f_robust
007_sphincs_PQCgenKAT_sign_blake_128s_simple
008_sphincs_PQCgenKAT_sign_blake_128s_robust
009_sphincs_PQCgenKAT_sign_blake_192f_simple
010_sphincs_PQCgenKAT_sign_blake_192f_robust
011_sphincs_PQCgenKAT_sign_blake_192s_simple
012_sphincs_PQCgenKAT_sign_blake_192s_robust
013_sphincs_PQCgenKAT_sign_blake_256f_simple
014_sphincs_PQCgenKAT_sign_blake_256f_robust
015_sphincs_PQCgenKAT_sign_blake_256s_simple
016_sphincs_PQCgenKAT_sign_blake_256s_robust
029_sphincs_PQCgenKAT_sign_shake_128f_simple
030_sphincs_PQCgenKAT_sign_shake_128f_robust
031_sphincs_PQCgenKAT_sign_shake_128s_simple
032_sphincs_PQCgenKAT_sign_shake_128s_robust
033_sphincs_PQCgenKAT_sign_shake_192f_simple
034_sphincs_PQCgenKAT_sign_shake_192f_robust
035_sphincs_PQCgenKAT_sign_shake_192s_simple
036_sphincs_PQCgenKAT_sign_shake_192s_robust
037_sphincs_PQCgenKAT_sign_shake_256f_simple
038_sphincs_PQCgenKAT_sign_shake_256f_robust
039_sphincs_PQCgenKAT_sign_shake_256s_simple
040_sphincs_PQCgenKAT_sign_shake_256s_robust
041_sphincs_PQCgenKAT_sign_haraka_128f_simple
042_sphincs_PQCgenKAT_sign_haraka_128f_robust
043_sphincs_PQCgenKAT_sign_haraka_128s_simple
044_sphincs_PQCgenKAT_sign_haraka_128s_robust
045_sphincs_PQCgenKAT_sign_haraka_192f_simple
046_sphincs_PQCgenKAT_sign_haraka_192f_robust
047_sphincs_PQCgenKAT_sign_haraka_192s_simple
048_sphincs_PQCgenKAT_sign_haraka_192s_robust
049_sphincs_PQCgenKAT_sign_haraka_256f_simple
050_sphincs_PQCgenKAT_sign_haraka_256f_robust
051_sphincs_PQCgenKAT_sign_haraka_256s_simple
052_sphincs_PQCgenKAT_sign_haraka_256s_robust
EOF

# Chép marker (JSON, commit được); cp không theo symlink thư mục, không sửa nguồn
for kind in c-san c; do
  d="$B/$kind/$BUNDLE"
  [ -d "$d" ] || continue
  find "$d" -maxdepth 1 -type f -name '*.build.json' -exec cp -p {} "$OUT/$kind/" \;
done

python3 - "$OUT" "$B" "$BUNDLE" "$EXPECTED_INSTANCE" <<'PY'
import collections, glob, json, os, re, sys, time
out, B, bundle, want_iid = sys.argv[1:5]
L = []; p = L.append

def finish():
    """Ghi summary.txt và (khi tải được lần nộp trước) rq2-san-log-runs.jsonl: các dòng cũ cộng dòng của lần này."""
    hd = os.environ.get('HIST_DIR', '')
    if os.environ.get('B0_HIST') == 'ok':
        rp, sp, cp = (os.path.join(hd, x) for x in ('prev-runs', 'prev-summary', 'prev-commit'))
        prev = [l for l in open(rp) if l.strip()] if os.path.exists(rp) else []
        if not prev and os.path.exists(sp):
            prev = [json.dumps(dict(legacy=True, result_commit=open(cp).read().strip() if os.path.exists(cp) else None,
                                    summary=open(sp).read()), ensure_ascii=False) + '\n']
        p(f'lịch sử B0: {len(prev)} lần chạy trước (rq2-san-log-runs.jsonl); lần này là lần thứ {len(prev) + 1}')
        text = '\n'.join(L) + '\n'
        cur = dict(run_id=os.environ.get('GITHUB_RUN_ID'), run_attempt=os.environ.get('GITHUB_RUN_ATTEMPT'),
                   source_commit=os.environ.get('GITHUB_SHA'), utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), summary=text)
        with open(os.path.join(out, 'rq2-san-log-runs.jsonl'), 'w') as f:
            f.writelines(prev); f.write(json.dumps(cur, ensure_ascii=False, sort_keys=True) + '\n')
    else:
        p('lịch sử B0: KHÔNG tải được lần nộp trước của results/rq2-san-log; không ghi rq2-san-log-runs.jsonl (bước Publish giữ nguyên '
          'nhánh hiện có, đẩy lần này sang results-failed/)')
        text = '\n'.join(L) + '\n'
    open(os.path.join(out, 'summary.txt'), 'w').write(text); print(text, end='')

env = {}
try: env = json.load(open(os.path.join(os.path.dirname(out), 'runner-env.txt')))
except Exception: pass
imds = {}
for line in open(os.path.join(out, 'env.txt')):
    if line.startswith('imds_'):
        k, _, v = line.partition(':'); imds[k.strip()] = v.strip()
iid = imds.get('imds_instance_id') or env.get('instance_id')
src = 'IMDSv2' if imds.get('imds_instance_id') else 'ci-out/runner-env.txt (dự phòng; có thể là bản chép từ $HOME)'
p(f'B0 rq2-san-log: marker build C-san của {bundle} dưới {B}')
p(f'máy: instance_id={iid} (nguồn: {src}) instance_type={imds.get("imds_instance_type") or env.get("instance_type")} '
  f'(rq2-main exe chạy ở {want_iid})')
if iid != want_iid:
    p(f'CẢNH BÁO: job không chạy trên máy của rq2-main ({iid} khác {want_iid}); thiếu cache ở đây không nói gì về máy kia')
for line in open(os.path.join(out, 'env.txt')):
    if line.startswith(('clang:', 'cmake:', 'ninja:', 'ld:')): p('runner ' + line.rstrip())
p('local repro: cmake 3.28.3, clang 18.1.3')
expected = [l.strip() for l in open(os.path.join(out, 'expected-cases.txt')) if l.strip()]
if not os.path.isdir(B):
    p(f'KẾT LUẬN: thư mục build {B} KHÔNG tồn tại trên máy này; không có marker để đối chiếu (cache mất hoặc máy khác). Không phải lỗi job.')
    finish(); sys.exit(0)

def load(kind):
    r = {}
    for f in sorted(glob.glob(os.path.join(out, kind, '*.build.json'))):
        case = os.path.basename(f)[:-len('.build.json')]
        try: r[case] = json.load(open(f))
        except Exception as e: r[case] = {'_unreadable': type(e).__name__}
    return r
san, plain = load('c-san'), load('c')
PC32, FPIC = 'R_X86_64_PC32', 'recompile with -fPIC'
ERR = re.compile(r'(error:|/ld: |CMake Error|undefined reference)')
WRAP = re.compile(r'(linker command failed|final link failed|ld: warning)')   # dòng bọc ngoài, không mang nguyên nhân
def last_error(log):
    lines = [x for x in (log or '').splitlines() if ERR.search(x) and not WRAP.search(x)]
    if not lines:
        lines = [x for x in (log or '').splitlines() if x.strip()][-1:]
    if not lines: return '<log rỗng>'
    s = lines[-1].strip()
    s = re.sub(r'`[^\']*\'', '`<sym>\'', s)          # tên symbol
    s = re.sub(r'\S+\.c\.o\b', '<obj>', s)          # file object
    s = re.sub(r'(?<![\w.])/[^\s:]+', '<path>', s)   # đường dẫn tuyệt đối
    return s

p(f'marker C-san tìm thấy: {len(san)}; ok=true: {sum(1 for v in san.values() if v.get("ok") is True)}; '
  f'ok=false: {sum(1 for v in san.values() if v.get("ok") is False)}; không đọc được: {sum(1 for v in san.values() if "_unreadable" in v)}')
p(f'marker C (không san) tìm thấy: {len(plain)}; ok=true: {sum(1 for v in plain.values() if v.get("ok") is True)}')
miss = [c for c in expected if c not in san]
extra = sorted(set(san) - set(expected))
p(f'36 case mục tiêu: có marker C-san {len(expected) - len(miss)}/{len(expected)}; thiếu: {miss or "không"}')
if extra: p(f'marker C-san ngoài danh sách 36: {extra}')
tgt = {c: san[c] for c in expected if c in san}
has = [c for c, v in tgt.items() if PC32 in (v.get('log') or '') and FPIC in (v.get('log') or '')]
lib = [c for c in has if 'libsphincs_core.so' in (tgt[c].get('log') or '')]
p(f'chứa cả "{PC32}" và "{FPIC}": {len(has)}/{len(expected)} (trong đó log nhắc libsphincs_core.so: {len(lib)})')
p(f'chứa "{PC32}": {sum(1 for v in tgt.values() if PC32 in (v.get("log") or ""))}; chứa "{FPIC}": {sum(1 for v in tgt.values() if FPIC in (v.get("log") or ""))}')
notsig = [c for c in expected if c in tgt and c not in has]
p(f'case KHÔNG chứa chữ ký: {notsig or "không"}')
okplain = [c for c in expected if plain.get(c, {}).get('ok') is True]
p(f'36 case mục tiêu có bản C không san ok=true: {len(okplain)}/{len(expected)}')
pres = collections.Counter(str(v.get('preset')) for v in tgt.values()); p(f'preset C-san: {dict(pres)}')
okt = [c for c, v in tgt.items() if v.get('ok') is True]
if okt: p(f'LƯU Ý: case mục tiêu có C-san ok=true (lệch với kết quả rq2-main): {okt}')
p('== nhóm theo dòng lỗi cuối đã chuẩn hoá (chỉ marker ok=false)')
g = collections.defaultdict(list)
for c, v in sorted(san.items()):
    if v.get('ok') is False: g[last_error(v.get('log'))].append(c)
for sig, cs in sorted(g.items(), key=lambda kv: -len(kv[1])):
    p(f'[{len(cs)}] {sig}')
    for c in cs: p(f'    {c}')
# Chữ ký đủ: PC32 + "-fPIC" + libsphincs_core.so (như mô tả ở đầu file). Log bị cắt 2000 ký tự cuối có thể làm mất một phần chữ ký,
# nên "CHƯA TRÙNG" cần đọc tay marker trong c-san/ trước khi kết luận lỗi khác.
full = len(miss) == 0 and len(lib) == len(expected) and iid == want_iid
p(f'KẾT LUẬN: {"TRÙNG" if full else "CHƯA TRÙNG HOÀN TOÀN"} với bản tái hiện local '
  f'({len(lib)}/{len(expected)} có đủ chữ ký PC32 + -fPIC + libsphincs_core.so, {len(miss)} thiếu marker, '
  f'{len(notsig)} khác chữ ký, máy {"đúng" if iid == want_iid else "KHÁC"})')
if iid != want_iid:
    p(f'Theo luật B0: B0 trên máy khác {want_iid} hoặc không đọc được instance id là fail; chạy lại B0 khi chỉ máy '
      'đó online.')
elif not full:
    p('Theo luật B0: đúng máy mà không đủ 36 marker mang chữ ký là nhánh (c), luật dừng.')
finish()
PY
