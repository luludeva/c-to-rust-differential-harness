"""Chạy một input tự dựng trên C, bản dịch gốc và mutant của một task, bằng đúng phép so của oracle RQ1 (`rq1.judge_exe`,
`rq1.judge_lib`), rồi ghi input và kết quả vào nhật ký của lượt. Công cụ cho lượt gán nhãn (exp 29); không thuộc harness, không đổi số đo.

  python3 try_input.py --task TASK.json --pass N --input IN.json [--log LOG.jsonl] [--note "..."]
  python3 try_input.py --task TASK.json --pass N --input-json '{"argv": ["0", " 5"], "stdin": ""}'
  python3 try_input.py --task TASK.json --pass N --build-only

Input executable: {"argv": [chuỗi...], "stdin": chuỗi, "env": {..} (tuỳ chọn)}; chuỗi viết như văn bản Unicode, đổi sang byte UTF-8
(vectors.u2b), như runner TRACTOR truyền argv và stdin. argv không gồm argv[0] (harness đặt "driver" cho cả hai phía).
Input library: {"lib_state_in": {...}, "stdin": .., "env": ..} hoặc {"vector": {...}}; harness dựng vector như RQ1
(`checks._lib_inputs`: lib_state_out rỗng).

Build: C, C-san, bản gốc dùng cache chung ở $HARNESS_BUILD (mặc định ~/build/a3-labels; build.py có khoá nên các lượt chạy song song an
toàn). Mutant: chép nguồn của task, thay đoạn [col, end) của dòng đột biến bằng rep (kiểm dòng gốc khớp before), build bằng
`harness.mutants.build_mutant` trong thư mục riêng của lượt ($HARNESS_BUILD/a3-labels-work/pass<N>/<khoá>), cache theo sha256 file đã sửa.
Kết quả in ra JSON: miền, C, bản gốc so với C, mutant so với C (verdict, kênh khác, ổn định, sanitizer phía C), bản gốc so với mutant, và
`harness_would_catch` (đúng điều kiện 1 đến 5 của tiêu chí 3.1: bản gốc khớp C, mutant khác C, ổn định, sanitizer 'no_report')."""
import argparse, hashlib, json, os, shutil, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as CM


def _txt(b, n=400):
    if b is None: return None
    if isinstance(b, bytes): b = b.decode('utf-8', 'replace')
    return b if len(b) <= n else b[:n] + f'... (+{len(b) - n} ký tự)'


def brief(o, kind):
    if o is None: return None
    if kind == 'exe':
        from harness import observe as OB
        return dict(status=o.get('status'), rc=o.get('rc'), sig=o.get('sig'), stdout=_txt(OB.norm(o.get('out') or b'')),
                    stderr_norm=_txt(OB.norm_err(o.get('err') or b'')), secs=o.get('secs'))
    st = json.dumps(o.get('state_out'), ensure_ascii=False, default=str)
    return dict(k1=o.get('k1'), result=o.get('result'), state_out=_txt(st, 600), state_nonfinite=o.get('state_nonfinite'),
                stdout=_txt(o.get('stdout')), stderr=_txt(o.get('stderr')))


def jbrief(j, kind):
    if j is None: return None
    return dict(verdict=j['verdict'], channels=j.get('channels'), stable=j.get('stable'),
                san=(j.get('san') or {}).get('status'), retained=j.get('retained'),
                timeout_rerun=(j.get('info') or {}).get('timeout_rerun'), rust_side=brief(j.get('r'), kind))


def build_mutant(t, B, work, library=None):
    from harness import mutants as MU
    pdir = f"{work}/{CM.safe(t['key'])}"; src = f'{pdir}/src'
    idn = t['identity']; root = t['source']['rust_root']
    shutil.rmtree(src, ignore_errors=True); os.makedirs(pdir, exist_ok=True)
    shutil.copytree(root, src, ignore=shutil.ignore_patterns('target', 'logs', 'c_src'))
    path = f"{src}/{idn['file']}"
    text = open(path, errors='ignore').read(); L = text.split('\n'); orig = L[idn['line'] - 1]
    if orig.strip()[:160] != idn['before']: raise SystemExit(f"dòng {idn['line']} không khớp before: {orig.strip()[:160]!r}")
    L[idn['line'] - 1] = orig[:idn['col']] + idn['rep'] + orig[idn['end']:]
    if L[idn['line'] - 1].strip()[:160] != idn['after']: raise SystemExit('phép thay không cho after')
    new = '\n'.join(L); open(path, 'w').write(new)
    h = hashlib.sha256(new.encode('utf-8', 'surrogateescape')).hexdigest()
    stamp = f'{pdir}/built.json'
    if os.path.exists(stamp):
        s = json.load(open(stamp))
        if s.get('patched_sha256') == h and s.get('artifact') and os.path.exists(s['artifact']): return s
    b = MU.build_mutant(t['kind'], B, src, pdir, 0, library)
    b['patched_sha256'] = h
    json.dump(b, open(stamp, 'w'), indent=1)
    if not b.get('built'): raise SystemExit('mutant không build được ở máy này: ' + str(b.get('build_log'))[-800:])
    return b


def read_input(a):
    if a.input_json: return json.loads(a.input_json)
    if a.input: return json.load(open(a.input, encoding='utf-8'))
    return None


def run_exe(t, inp, B, work):
    from harness import build as BD, observe as OB, rq1, sweep as S
    from harness.vectors import u2b
    b, c, cs = build_mutant(t, B, work), BD.build_c_exe(B, t['bundle'], t['case']), BD.build_c_exe(B, t['bundle'], t['case'], san=True)
    o = BD.build_rust_exe(B, t['system'], t['bundle'], t['case'], t['hcase'])
    if not c.get('ok') or not o.get('ok'): raise SystemExit(f"build C hoặc bản gốc lỗi: {c.get('log') or o.get('log')}")
    if inp is None: return dict(build_only=True, mutant=b.get('artifact'), orig=o['bin'], c=c['bin'])
    argv = [u2b(x) for x in inp.get('argv', [])]; stdin = u2b(inp.get('stdin', '')); env = inp.get('env')
    if not rq1.in_domain(argv, stdin): return dict(in_domain=False, note='ngoài miền runner: harness bỏ input này')
    to = rq1.case_timeout(t['bundle'], t['case'], 10)
    co = OB.run_exe(c['bin'], argv, stdin, to, env); cache = dict(co=co, san=None)
    jo = rq1.judge_exe(c['bin'], cs, o['bin'], argv, stdin, env, to, cache)
    jm = rq1.judge_exe(c['bin'], cs, b['artifact'], argv, stdin, env, to, cache)
    eq, _, mo, info = OB.compare_exe(o['bin'], b['artifact'], argv, stdin, to, c_obs=jo['r'], env=env)
    return dict(in_domain=True, timeout_s=to, c=brief(co, 'exe'), orig_vs_c=jbrief(jo, 'exe'), mutant_vs_c=jbrief(jm, 'exe'),
                orig_vs_mutant=dict(equal=eq, channels=info.get('channels'), timeout_rerun=info.get('timeout_rerun')),
                harness_would_catch=jo['verdict'] == 'match' and S.is_catch(jm))


def run_lib(t, inp, B, work, n):
    from harness import build as BD, observe as OB, rq1, sweep as S
    info = BD.build_lib_case(B, t['bundle'], t['case'])
    if not (info.get('runner_ok') and info.get('c_ok')): raise SystemExit('runner hoặc C library không build')
    b = build_mutant(t, B, work, info['library'])
    o = BD.build_rust_lib(B, t['system'], t['bundle'], t['case'], t['hcase'], info['library'])
    if not o.get('ok'): raise SystemExit(f"bản gốc không build: {o.get('log')}")
    pdir = f"{work}/{CM.safe(t['key'])}"
    croot = BD.lib_root(B, info, 'c'); csroot = BD.lib_root(B, info, 'c-san') if info.get('c-san_ok') else None
    oroot = BD.lib_root(B, info, 'rust', o['dir'], tag=f"rust-{t['system']}")
    mroot = BD.lib_root(B, info, 'c', f'{pdir}/m0', tag=f"a3lab-{os.path.basename(work)}-{CM.safe(t['key'])}")
    if inp is None: return dict(build_only=True, mutant_root=mroot, orig_root=oroot)
    v = inp['vector'] if 'vector' in inp else dict(lib_state_in=inp['lib_state_in'], lib_state_out={}, note='a3lab')
    for f in ('stdin', 'env'):
        if f in inp and 'vector' not in inp: v[f] = inp[f]
    os.makedirs(f'{pdir}/vec', exist_ok=True); os.makedirs(f'{pdir}/dumps', exist_ok=True)
    p = f'{pdir}/vec/{n}.json'; json.dump(v, open(p, 'w'))
    dumps = f'{pdir}/dumps/{n}'; rb = info['runner_bin']; to = 10
    co = rq1._rl(rb, croot, p, to, False, f'{dumps}.C.dump')
    if co.get('k1') == 'invalid_input': return dict(in_domain=False, note='runner từ chối vector (invalid_input): harness bỏ input này',
                                                    c=brief(co, 'lib'))
    if co.get('k1') == 'infra': return dict(in_domain=True, c_infra=True, c=brief(co, 'lib'))
    cache = dict(co=co, san=None)
    jo = rq1.judge_lib(rb, croot, csroot, BD.asan_preload(), oroot, 'orig', p, dumps, to, cache)
    jm = rq1.judge_lib(rb, croot, csroot, BD.asan_preload(), mroot, 'mut', p, dumps, to, cache)
    om = None
    if 'infra' not in (jo['verdict'], jm['verdict']):
        ch = OB.channels_lib(jo['r'], jm['r'], completed_same=True); om = dict(equal=not ch, channels=ch)
    return dict(in_domain=True, timeout_s=to, vector=v, c=brief(co, 'lib'), orig_vs_c=jbrief(jo, 'lib'), mutant_vs_c=jbrief(jm, 'lib'),
                orig_vs_mutant=om, harness_would_catch=jo['verdict'] == 'match' and S.is_catch(jm))


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--task', required=True); ap.add_argument('--pass', dest='pass_', required=True)
    ap.add_argument('--input'); ap.add_argument('--input-json'); ap.add_argument('--build-only', action='store_true')
    ap.add_argument('--log', help='mặc định <exp>/labels/pass<N>/inputs/<khoá>.jsonl'); ap.add_argument('--note', default='')
    ap.add_argument('--corpus', default=os.environ.get('CORPUS', os.path.expanduser('~/corpus')))
    a = ap.parse_args(argv)
    CM.init(a.corpus)
    B = os.environ.setdefault('HARNESS_BUILD', os.path.expanduser('~/build/a3-labels'))
    t = json.load(open(a.task, encoding='utf-8'))
    work = f'{B}/a3-labels-work/pass{a.pass_}'
    inp = None if a.build_only else read_input(a)
    if inp is None and not a.build_only: raise SystemExit('cần --input, --input-json hoặc --build-only')
    log = a.log or f"{CM.EXP}/labels/pass{a.pass_}/inputs/{CM.safe(t['key'])}.jsonl"
    n = sum(1 for _ in open(log)) if os.path.exists(log) else 0
    t0 = time.time()
    res = run_exe(t, inp, B, work) if t['kind'] == 'exe' else run_lib(t, inp, B, work, n)
    res['secs'] = round(time.time() - t0, 2)
    if inp is not None:
        os.makedirs(os.path.dirname(os.path.abspath(log)), exist_ok=True)
        with open(log, 'a', encoding='utf-8') as f:
            f.write(json.dumps(dict(n=n, utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), pass_=a.pass_, key=t['key'], input=inp,
                                    note=a.note, result=res), ensure_ascii=False, default=str) + '\n')
        res['logged'] = f'{log} (dòng {n})'
    print(json.dumps(res, ensure_ascii=False, indent=1, default=str))


if __name__ == '__main__':
    main()
