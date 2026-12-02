"""Dựng file việc (task) cho ba lượt gán nhãn tương đương bộ A3 (exp 29, Q5 (b)).

  python3 make_tasks.py --gen GEN --out TASKS [--corpus /root/corpus] [--build-dir B] [--kinds exe,lib] [--shard-size 8]
                        [--context 15] [--set a3-seed2] [--allow-source-mismatch]

GEN: gốc nhánh results/mutants-gen đã fetch (có ci-out/mutants-gen/a3-seed2/<kind>/), hoặc thư mục bộ, hoặc thư mục loại.
Mutant cần nhãn: đúng điều kiện `harness.sweep.check_labels` (build được, killed_by_vectors falsy), đọc bằng `harness.sweep.gen_pairs`.
Mỗi mutant một file TASKS/<kind>/<khoá>.json: khoá (sweep.mutant_key), danh tính, đoạn nguồn ±context dòng quanh dòng đột biến (đọc từ
HARVEST theo `harness.build.rust_src`, hoặc bản chép trong build dir của mutants-gen nếu có), hàm Rust bao quanh, hàm C tương ứng nếu tìm
được (heuristic theo tên), thông tin vector và coverage, miền input của runner, Cargo.toml. Shard theo cặp: TASKS/shards/<kind>-NN.json.
Kiểm: dòng nguồn khớp trường `before` và phép thay (col, end, rep) cho đúng `after`; danh tính khớp identity-<kind>.jsonl; lệch thì dừng."""
import argparse, collections, glob, json, os, re, subprocess, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as CM

C_KEYWORDS = {'if', 'while', 'for', 'switch', 'return', 'sizeof', 'else', 'do', 'case', 'defined'}
RUST_FN = re.compile(r'\bfn\s+([A-Za-z_][A-Za-z0-9_]*)')
C_DEF = re.compile(r'^[A-Za-z_][\w\s\*]*?\b([A-Za-z_]\w*)\s*\(')   # định nghĩa ở cột 0, có kiểu trả về trước tên
MAX_C_LINES = 150


def numbered(lines, lo, hi, mark=None):
    w = len(str(hi))
    return [f"{'>>' if i == mark else '  '} {str(i).rjust(w)} | {lines[i - 1]}" for i in range(lo, hi + 1)]


def enclosing_rust_fn(lines, line):
    for i in range(line, 0, -1):
        m = RUST_FN.search(lines[i - 1])
        if m and not lines[i - 1].lstrip().startswith('//'): return dict(name=m.group(1), line=i)
    return None


def _strip_c_comments(text):
    """Bỏ chú thích C, giữ nguyên số dòng."""
    def rep(m): return re.sub(r'[^\n]', ' ', m.group(0))
    return re.sub(r'/\*.*?\*/|//[^\n]*', rep, text, flags=re.S)


def c_functions(path):
    """Định nghĩa hàm C (heuristic): dòng có `tên(` không kết thúc bằng ';', có '{' trong 6 dòng trước ';'; thân hàm theo cặp ngoặc."""
    raw = open(path, errors='ignore').read().split('\n')
    s = _strip_c_comments('\n'.join(raw)).split('\n')
    out = []
    for i, l in enumerate(s):
        m = C_DEF.match(l)
        if not m or m.group(1) in C_KEYWORDS or l.rstrip().endswith(';'): continue
        tail = '\n'.join(s[i:i + 6])
        b = tail.find('{'); sc = tail.find(';')
        if b < 0 or (0 <= sc < b): continue
        depth, j, started = 0, i, False
        while j < len(s):
            for ch in s[j]:
                if ch == '{': depth += 1; started = True
                elif ch == '}': depth -= 1
            if started and depth <= 0: break
            j += 1
        out.append(dict(name=m.group(1), file=path, start=i + 1, end=min(j, len(s) - 1) + 1))
    return out


def _n(name): return name.lower().replace('_', '')


def find_c_function(cdir, rust_name):
    files = sorted(glob.glob(f'{cdir}/**/*.c', recursive=True) + glob.glob(f'{cdir}/**/*.h', recursive=True))
    if not rust_name: return None, None, files
    defs = [d for f in files for d in c_functions(f)]
    hit = [d for d in defs if d['name'] == rust_name]; how = 'exact'
    if not hit: hit = [d for d in defs if _n(d['name']) == _n(rust_name)]; how = 'normalized'
    if not hit: return None, None, files
    d = hit[0]; lines = open(d['file'], errors='ignore').read().split('\n')
    hi = min(d['end'], d['start'] + MAX_C_LINES - 1)
    return dict(d, lines=numbered(lines, d['start'], hi), truncated=hi < d['end'], n_candidates=len(hit)), how, files


def load_identity(d, kind):
    p = f'{d}/identity-{kind}.jsonl'
    if not os.path.exists(p): return None, p
    return {r['key']: r for r in CM.read_jsonl(p)}, p


def source_root(args, kind, pr, BD):
    """Bản nguồn để đọc: build dir của mutants-gen (bản chép đã đột biến rồi khôi phục) nếu có, không thì HARVEST theo build.rust_src."""
    if args.build_dir:
        d = f"{args.build_dir}/mutants/{pr['set']}/{kind}/{pr['system']}/{pr['bundle']}/{pr['case']}/src"
        if os.path.isdir(d): return d, 'build_dir'
    return BD.rust_src(pr['system'], pr['bundle'], pr['hcase']), 'corpus'


def check_line(lines, m):
    """Dòng nguồn khớp danh tính: strip()[:160] bằng before; thay đoạn [col, end) bằng rep cho after (như harness.mutants.site_row)."""
    i = m['line']
    if not (1 <= i <= len(lines)): return 'line_out_of_range', None
    orig = lines[i - 1]
    if orig.strip()[:160] != m.get('before'): return 'before_mismatch', None
    if m.get('rep') is None or m.get('col') is None or m.get('end') is None: return 'no_rep_fields', None
    new = orig[:m['col']] + m['rep'] + orig[m['end']:]
    if new.strip()[:160] != m.get('after'): return 'after_mismatch', new
    return 'ok', new


def runner_info(kind, pr, T, rq1, parse_runner, vector_files):
    troot = f"{T}/{pr['bundle']}/{pr['case']}"
    vf = vector_files(troot)
    if kind == 'exe':
        return dict(
            tractor_case_dir=troot, n_vectors=len(vf), vectors=[os.path.basename(v) for v in vf],
            domain='argv và stdin là UTF-8 hợp lệ, argv không chứa byte NUL (harness/rq1.py in_domain); input ngoài miền bị bỏ, không phải divergence',
            argv0='driver (observe.ARGV0, chung cho C và Rust)', env_pinned={'RUST_BACKTRACE': '0'},
            timeout_s=rq1.case_timeout(pr['bundle'], pr['case'], 10), mem_limit='RLIMIT_AS 2 GB (observe.MEM_LIMIT); cấp phát thất bại là mem_limit, thuộc nhóm vượt ngân sách',
            build_profile='cargo build --release (debug_assertions tắt; overflow-checks tắt trừ khi Cargo.toml bật)')
    main = f'{troot}/runner/src/main.rs'
    txt = open(main, errors='ignore').read()
    pr_ = parse_runner(txt)
    ex = None
    if vf:
        try: ex = json.load(open(vf[0])).get('lib_state_in')
        except ValueError: ex = None
    return dict(
        tractor_case_dir=troot, n_vectors=len(vf), vectors=[os.path.basename(v) for v in vf], runner_main=main,
        runner_main_text=txt.split('\n'), library=pr_.get('library') or pr['case'], symbol=pr_.get('symbol'),
        example_lib_state_in=ex,
        domain=('state lib_state_in theo khối state của runner (kiểu từng trường); runner từ chối đọc vector (số ngoài miền kiểu, lỗi '
                'serde_json) là invalid_input: input bị bỏ, không phải divergence; runner gọi hàm qua FFI, so state sau lời gọi'),
        timeout_s=10, build_profile='cargo build --release (debug_assertions tắt; overflow-checks tắt trừ khi Cargo.toml bật)')


def make_task(args, kind, key, pr, m, ctx):
    BD, T, rq1, parse_runner, vector_files = ctx
    root, origin = source_root(args, kind, pr, BD)
    path = f"{root}/{m['file']}"
    if not os.path.isfile(path):
        return None, dict(key=key, problem='source_file_missing', path=path)
    lines = open(path, errors='ignore').read().split('\n')
    st, mutated = check_line(lines, m)
    prob = None if st == 'ok' else dict(key=key, problem=st, path=path, line=m['line'])
    L = m['line']; lo, hi = max(1, L - args.context), min(len(lines), L + args.context)
    fn = enclosing_rust_fn(lines, L)
    cdir = f"{T}/{pr['bundle']}/{pr['case']}/test_case"
    cf, how, cfiles = find_c_function(cdir, fn and fn['name'])
    cargo = f'{root}/Cargo.toml'
    t = dict(
        key=key, kind=kind, set=pr['set'], system=pr['system'], bundle=pr['bundle'], case=pr['case'], hcase=pr['hcase'], id=m['id'],
        identity={k: m.get(k) for k in ('file', 'line', 'col', 'end', 'op', 'rep', 'before', 'after')},
        vector=dict(status='unknown' if m.get('new_vector_fails') is None else 'not_killed',
                    note=('runner TRACTOR không ra report cho mutant: không biết vector có bắt không; sweep để riêng (vector_unknown), '
                          'không chạy qua harness, nhưng check_labels vẫn đòi nhãn') if m.get('new_vector_fails') is None else
                         'mọi vector gốc mà bản gốc pass thì mutant cũng pass',
                    base_vector_fails=pr.get('base_vector_fails'), new_vector_fails=m.get('new_vector_fails'),
                    killed_by_vectors=m.get('killed_by_vectors')),
        coverage=dict(method=pr.get('coverage'), n_covered_lines=pr.get('n_covered_lines'),
                      note='theo quy tắc chọn vị trí A3.3, dòng đột biến được ít nhất một vector gốc chạy trên bản dịch gốc (coverage lcov '
                           'theo dòng; một dòng có nhiều biểu thức thì biểu thức bị đột biến chưa chắc đã chạy)'),
        build=dict(sha256=m.get('sha256'), rustc_bootstrap=m.get('rustc_bootstrap'), source_dir=pr.get('source_dir'),
                   orig_sha256=pr.get('orig_sha256')),
        source=dict(origin=origin, rust_root=root, file_abs=path, line_check=st, enclosing_fn=fn,
                    snippet=numbered(lines, lo, hi, mark=L), mutated_line=mutated,
                    rust_files=sorted(os.path.relpath(f, root) for f in glob.glob(f'{root}/src/**/*.rs', recursive=True))),
        c=dict(test_case_dir=cdir, files=[os.path.relpath(f, cdir) for f in cfiles], function=cf, match=how,
               note=None if cf else 'không tìm được hàm C cùng tên với hàm Rust bao quanh; tự tìm trong các file C'),
        runner=runner_info(kind, pr, T, rq1, parse_runner, vector_files),
        cargo_toml=open(cargo, errors='ignore').read().split('\n')[:80] if os.path.exists(cargo) else None)
    return t, prob


def shard(keys_by_pair, size):
    shards, cur = [], []
    for pk, ks in keys_by_pair:
        if cur and len(cur) + len(ks) > size * 1.5: shards.append(cur); cur = []
        cur.extend(ks)
        if len(cur) >= size: shards.append(cur); cur = []
    if cur: shards.append(cur)
    return shards


def git(*a, cwd=None):
    try: return subprocess.run(['git', *a], cwd=cwd, capture_output=True, text=True).stdout.strip() or None
    except OSError: return None


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--gen', required=True); ap.add_argument('--out', required=True)
    ap.add_argument('--corpus', default=os.environ.get('CORPUS', os.path.expanduser('~/corpus')))
    ap.add_argument('--build-dir', help='HARNESS_BUILD của job mutants-gen nếu có trên máy này (đọc <B>/mutants/<set>/<kind>/.../src)')
    ap.add_argument('--kinds', default='exe,lib'); ap.add_argument('--set', default=CM.SET)
    ap.add_argument('--shard-size', type=int, default=8); ap.add_argument('--context', type=int, default=15)
    ap.add_argument('--allow-source-mismatch', action='store_true', help='chỉ để thử; mặc định dừng khi nguồn lệch danh tính')
    a = ap.parse_args(argv)
    CM.init(a.corpus)
    S = CM.sweep()
    from harness import build as BD, rq1
    from harness.config import T, H, HARVEST_COMMIT, TRACTOR_COMMIT
    from harness.gen.libtypes import parse_runner
    from harness.vectors import vector_files
    ctx = (BD, T, rq1, parse_runner, vector_files)
    if os.path.exists(a.out) and os.listdir(a.out): raise SystemExit(f'{a.out} đã có nội dung: dùng thư mục mới (task là đầu vào đã khoá)')
    os.makedirs(a.out)
    man = dict(created_utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), script_commit=git('rev-parse', 'HEAD', cwd=CM.REPO),
               set=a.set, corpus=a.corpus, harvest_commit=git('rev-parse', 'HEAD', cwd=f'{a.corpus}/harvest'),
               tractor_commit=git('rev-parse', 'HEAD', cwd=f'{a.corpus}/tractor'), harvest_commit_pinned=HARVEST_COMMIT,
               tractor_commit_pinned=TRACTOR_COMMIT, context=a.context, shard_size=a.shard_size, kinds={})
    if man['harvest_commit'] != HARVEST_COMMIT or man['tractor_commit'] != TRACTOR_COMMIT:
        raise SystemExit(f"corpus lệch commit đã pin: harvest {man['harvest_commit']}, tractor {man['tractor_commit']}")
    index, problems, all_shards = [], [], {}
    for kind in a.kinds.split(','):
        d = CM.gen_dir(a.gen, kind, a.set)
        if d is None: raise SystemExit(f'không thấy mutants-{kind}.jsonl dưới {a.gen}')
        mf = f'{d}/mutants-{kind}.jsonl'
        gp = S.gen_pairs(d, a.set, kind)
        gman = json.load(open(f'{d}/manifest.json')) if os.path.exists(f'{d}/manifest.json') else {}
        want_pairs = (gman.get('params') or {}).get('pairs') or gman.get('pairs')
        ident, ip = load_identity(d, kind)
        if ident is None: raise SystemExit(f'thiếu {ip}')
        need = CM.needed(gp)
        bad = []
        for key, pr, m in need:
            r = ident.get(key)
            if r is None: bad.append(f'{key}: không có trong identity'); continue
            for f in ('system', 'bundle', 'case', 'id', 'file', 'line', 'col', 'op', 'before', 'after', 'built', 'sha256'):
                v = pr.get(f) if f in ('system', 'bundle', 'case') else m.get(f)
                if r.get(f) != v: bad.append(f'{key}: trường {f} lệch identity ({r.get(f)!r} khác {v!r})'); break
        if bad: raise SystemExit('danh tính lệch:\n' + '\n'.join(bad[:20]))
        by_pair = collections.OrderedDict()
        os.makedirs(f'{a.out}/{kind}', exist_ok=True)
        for key, pr, m in sorted(need, key=lambda x: (x[1]['system'], x[1]['bundle'], x[1]['case'], x[2]['id'])):
            t, prob = make_task(a, kind, key, pr, m, ctx)
            if prob: problems.append(prob)
            if t is None: continue
            p = f'{a.out}/{kind}/{CM.safe(key)}.json'
            CM.dump_json(p, t)
            by_pair.setdefault(pr['key'], []).append(key)
            index.append(dict(key=key, kind=kind, task=os.path.relpath(p, a.out), system=pr['system'], bundle=pr['bundle'], case=pr['case'],
                              id=m['id'], vector_status=t['vector']['status'], line_check=t['source']['line_check'],
                              **{f: m.get(f) for f in ('file', 'line', 'col', 'op', 'before', 'after')}))
        shards = shard(list(by_pair.items()), a.shard_size)
        for i, ks in enumerate(shards, 1):
            name = f'{kind}-{i:02d}'; all_shards[name] = ks
            CM.dump_json(f'{a.out}/shards/{name}.json', dict(shard=name, kind=kind, n=len(ks), keys=ks,
                                                             tasks=[f'{kind}/{CM.safe(k)}.json' for k in ks]))
        for r in index:
            if r['kind'] == kind: r['shard'] = next(n for n, ks in all_shards.items() if r['key'] in ks)
        den = CM.denominators(gp)
        if want_pairs is not None: den['pairs_missing_from_gen'] = sorted(set(want_pairs) - set(gp))
        man['kinds'][kind] = dict(gen_dir=d, mutants_file=mf, mutants_sha256=CM.sha256_file(mf), identity_file=ip,
                                  identity_sha256=CM.sha256_file(ip), gen_manifest_commit=gman.get('repo_commit'),
                                  n_tasks=sum(1 for r in index if r['kind'] == kind),
                                  n_vector_unknown=sum(1 for r in index if r['kind'] == kind and r['vector_status'] == 'unknown'),
                                  shards=[n for n in all_shards if n.startswith(kind + '-')], **den)
    CM.write_jsonl(f'{a.out}/index.jsonl', index)
    man['problems'] = problems
    CM.dump_json(f'{a.out}/manifest.json', man)
    print(json.dumps({k: dict(n_tasks=v['n_tasks'], n_vector_unknown=v['n_vector_unknown'], shards=len(v['shards']), counts=v['counts'])
                      for k, v in man['kinds'].items()}, ensure_ascii=False))
    if problems:
        print(f'{len(problems)} mutant có vấn đề nguồn (manifest.json problems):', json.dumps(problems[:5], ensure_ascii=False))
        if not a.allow_source_mismatch: raise SystemExit(1)


if __name__ == '__main__':
    main()
