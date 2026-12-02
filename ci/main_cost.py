#!/usr/bin/env python3
"""Mô hình chi phí cho lượt chính RQ1 (dùng chung bởi ci/make-main-jobs.py và ci/jobs/e2e-dryrun.sh). Mọi số ra là ước tính.

Nguồn số đo:
  - job rq1-timing-pilot (nhánh results/rq1-timing-pilot, thư mục x1, x3, x10; seed 0; 6 worker, c7i.2xlarge): giây mỗi case
    (trường secs), số input (n_inputs), số hệ (n_systems), wall-<kind>.json;
  - harness/data/exe-c-time.json (max_c_secs: thời gian C lớn nhất trên vector của case executable);
  - census (trường run_secs, vectors của dòng P_rep) làm dự phòng khi thiếu hai nguồn trên.
Mô hình một case (cả 3 seed), giây công worker:
  exe đọc input:      3 * N_L * (1 + số hệ) * max(e0_exe, t_c) + BUILD
  exe không đọc input (ước bằng bundle P01, như harness/insensitive.py: 48 case P01): V * (1 + số hệ) * max(e0_exe, t_c) + BUILD,
                      chỉ seed 0 (rq1: INSENSITIVE_SEED), V là số vector (census), t_c là max_c_secs
  lib:                3 * N_L * (1 + số hệ) * max(e0_lib, t_v) + BUILD; case mọi cặp no_input: BUILD
N_L: số input trung bình mỗi case pilot ở mức L. e0: trung vị trên case pilot ở x10 của secs / (n_inputs * (1 + n_systems)), tức giây mỗi
lần chạy gồm cả phần kiểm ổn định, C-san của pilot. t_v: trung vị run_secs / vectors của census theo cặp. BUILD theo
experiments/11-rq1-timing/results/estimate.txt (exe 8, lib 26 giây mỗi case). Không tính chạy lại gấp 10 ngoài pilot, case sát timeout.
Giờ thực của một shard: tổng giây công / song song; báo hai mức: song song 6 (lạc quan) và song song đo ở pilot (tổng secs / wall,
bi quan vì pilot có một case chiếm gần hết wall); không thấp hơn case lớn nhất của shard."""
import collections, json, math, os, statistics, subprocess, sys, tempfile

LEVELS = ('x1', 'x3', 'x10')
BUILD = dict(exe=8.0, lib=26.0)
SEEDS = 3
IDEAL_PAR = 6


def load_timing(d):
    """d: thư mục chứa x1/, x3/, x10/ (ci-out/rq1-timing-pilot của job)."""
    t = {}
    for L in LEVELS:
        for k in ('exe', 'lib'):
            f = f'{d}/{L}/rq1-{k}.jsonl'
            recs = [json.loads(l) for l in open(f) if l.strip()] if os.path.exists(f) else []
            w = f'{d}/{L}/wall-{k}.json'
            t[(L, k)] = dict(records=recs, wall=json.load(open(w))['wall_secs'] if os.path.exists(w) else None)
    return t


def timing_from_git(ref='refs/remotes/origin/results/rq1-timing-pilot', repo='.'):
    """Giải ci-out/rq1-timing-pilot của nhánh kết quả (đã fetch) vào thư mục tạm; trả về đường dẫn thư mục x1/x3/x10."""
    tmp = tempfile.mkdtemp(prefix='timing-')
    a = subprocess.run(['git', '-C', repo, 'archive', ref, 'ci-out/rq1-timing-pilot'], capture_output=True)
    if a.returncode != 0: raise SystemExit(f'không đọc được {ref}: {a.stderr.decode()[:200]} (git fetch origin results/rq1-timing-pilot trước)')
    subprocess.run(['tar', '-x', '-C', tmp], input=a.stdout, check=True)
    return f'{tmp}/ci-out/rq1-timing-pilot'


def pilot_stats(timing):
    st = {}
    for k in ('exe', 'lib'):
        s = dict(n_inputs={}, total_secs={}, par={}, ratio_vs_x1={})
        for L in LEVELS:
            rs = [r for r in timing[(L, k)]['records'] if r.get('status') == 'done']
            ni = [r['n_inputs'] for r in rs if r.get('n_inputs')]
            s['n_inputs'][L] = statistics.mean(ni) if ni else None
            s['total_secs'][L] = sum(r.get('secs') or 0 for r in rs)
            w = timing[(L, k)]['wall']
            s['par'][L] = s['total_secs'][L] / w if w else None
        for L in LEVELS:
            s['ratio_vs_x1'][L] = s['total_secs'][L] / s['total_secs']['x1'] if s['total_secs'].get('x1') else None
        per = [r['secs'] / (r['n_inputs'] * (1 + r['n_systems'])) for r in timing[('x10', k)]['records']
               if r.get('status') == 'done' and r.get('n_inputs') and r.get('n_systems')]
        s['e0'] = statistics.median(per) if per else None
        st[k] = s
    return st


def load_ctime(path):
    return json.load(open(path))['max_c_secs'] if path and os.path.exists(path) else {}


def _t_vec(rows):
    v = [r['run_secs'] / r['vectors'] for r in rows if r.get('run_secs') is not None and r.get('vectors')]
    return statistics.median(v) if v else 0.0


def case_costs(kind, pairs, stats, level, ctime=None):
    """{(bundle, case): giây công cả 3 seed}, {(bundle, case): dict nguồn số} theo mô hình ở docstring. src[k]['unit']: giây của một
    (case, seed), đơn vị nhỏ nhất mà pool worker chia được, nên là cận dưới giờ thực của shard chứa case."""
    by = collections.defaultdict(list)
    for p in pairs: by[(p['bundle'], p['tractor_case'])].append(p)
    s = stats[kind]; e0 = s['e0']; N = s['n_inputs'][level]
    costs, src = {}, {}
    for (b, c), rows in by.items():
        n = len(rows)
        if kind == 'lib' and all(r.get('no_input') for r in rows):
            costs[(b, c)] = BUILD[kind]; src[(b, c)] = dict(model='no_input', unit=BUILD[kind]); continue
        if kind == 'exe' and f'{b}/{c}' in (ctime or {}):
            t, ts = ctime[f'{b}/{c}'], 'exe-c-time'
        else:
            t, ts = _t_vec(rows), 'census'
        per = max(e0, t)
        if kind == 'exe' and b.startswith('P01'):
            V = max([r.get('vectors') or 0 for r in rows] + [1])
            costs[(b, c)] = V * (1 + n) * per + BUILD[kind]; src[(b, c)] = dict(model='insensitive_P01', t=t, t_src=ts, V=V, n_sys=n, unit=costs[(b, c)])
        else:
            costs[(b, c)] = SEEDS * N * (1 + n) * per + BUILD[kind]; src[(b, c)] = dict(model='inputs', t=t, t_src=ts, n_sys=n, unit=N * (1 + n) * per + BUILD[kind])
    return costs, src


def lpt(costs, n):
    """Tham lam theo chi phí giảm dần (LPT), như ci/make-shard-jobs.py."""
    bins = [[0.0, []] for _ in range(n)]
    for k, c in sorted(costs.items(), key=lambda x: (-x[1], x[0])):
        b = min(bins, key=lambda b: b[0]); b[0] += c; b[1].append(k)
    return bins


def wall_hours(secs, biggest, par):
    """biggest: giây của (case, seed) lớn nhất trong shard (cận dưới)."""
    return max(secs / par, biggest) / 3600 if par else None


def extrapolate(rq1_records, all_cases, stats, measured_level='x1'):
    """Ngoại suy từ dryrun (mẫu phân tầng, ở measured_level) ra lượt chính ở x1, x3, x10.
    rq1_records: {kind: [bản ghi rq1-<kind>.jsonl]}; all_cases: {kind: [(bundle, case)]} của P_rep.
    Mỗi nhóm g: tổng secs của mẫu * |case g| / |mẫu g|; phần case không đọc input (input_insensitive) không nhân tỉ lệ mức."""
    from harness.main_run import group_of
    out = {}
    for kind, recs in rq1_records.items():
        N = collections.Counter(group_of(b) for b, c in all_cases[kind])
        samp = collections.defaultdict(set); sens = collections.Counter(); ins = collections.Counter()
        for r in recs:
            g = group_of(r['bundle']); samp[g].add((r['bundle'], r['case']))
            (ins if r.get('input_insensitive') else sens)[g] += r.get('secs') or 0
        s = stats[kind]; base = s['total_secs'].get(measured_level)
        res = dict(measured_level=measured_level, groups={}, levels={})
        for g in sorted(N):
            res['groups'][g] = dict(n_cases=N[g], n_sampled=len(samp[g]), secs_sens=round(sens[g], 1), secs_insens=round(ins[g], 1))
        for L in LEVELS:
            r_L = s['total_secs'][L] / base if base else None
            tot = sum((sens[g] * (r_L or 0) + ins[g]) * N[g] / len(samp[g]) for g in N if samp[g])
            miss = [g for g in N if not samp[g]]
            res['levels'][L] = dict(ratio_vs_measured=r_L, worker_hours=round(tot / 3600, 2),
                                    wall_hours_par6=round(tot / 3600 / IDEAL_PAR, 2),
                                    wall_hours_par_pilot=round(tot / 3600 / s['par'][L], 2) if s['par'].get(L) else None,
                                    groups_not_sampled=miss)
        out[kind] = res
    out['label'] = 'ngoại suy từ DRYRUN (mẫu phân tầng) và tỉ lệ mức của job rq1-timing-pilot'
    return out


def main(argv=None):
    """python3 ci/main_cost.py extrapolate --timing DIR --rq1 kind=DIR [kind=DIR ...] --cases kind=FILE ... --level x1 --out F.json"""
    import argparse
    sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), '..')))
    ap = argparse.ArgumentParser(prog='ci/main_cost.py'); ap.add_argument('cmd', choices=['extrapolate'])
    ap.add_argument('--timing', required=True); ap.add_argument('--rq1', nargs='+', required=True)
    ap.add_argument('--cases', nargs='+', required=True); ap.add_argument('--level', default='x1'); ap.add_argument('--out')
    a = ap.parse_args(argv)
    st = pilot_stats(load_timing(a.timing))
    recs = {}
    for x in a.rq1:
        k, d = x.split('=', 1)
        recs[k] = recs.get(k, []) + [json.loads(l) for l in open(f'{d}/rq1-{k}.jsonl') if l.strip()]
    allc = {}
    for x in a.cases:
        k, f = x.split('=', 1); allc[k] = [tuple(l.strip().split('/', 1)) for l in open(f) if l.strip()]
    res = extrapolate(recs, allc, st, a.level)
    res['pilot_stats'] = st
    txt = json.dumps(res, indent=1, ensure_ascii=False)
    if a.out: open(a.out, 'w').write(txt + '\n')
    print(txt)


if __name__ == '__main__':
    main()
