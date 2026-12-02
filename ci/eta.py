#!/usr/bin/env python3
"""Ước tính time-to-complete cho job lượt chính (harness.main_run): monitor trung tâm, cập nhật 2 giờ/lần,
cảnh báo khi p50 trễ hơn mốc 30%. Chỉ đọc kết quả, không đụng harness/, không đổi tham số đo, không dừng hay cắt đơn vị nào.

Hai chế độ:
  status  job đang chạy: đọc thư mục ci-out/<job> của nhánh checkpoint (bản ghi rq1-*.jsonl, cases.txt, manifest.json, heartbeat.txt,
          provenance.txt) và trả về JSON: đã xong / tổng, đơn vị đang chạy kèm tiến độ, ETA p50/p90, cảnh báo.
  plan    trước khi đẩy job: đọc ci/jobs/<job>.sh (--kind, --workers, --cases) và lịch sử, trả về makespan p50/p90 làm mốc.

Mô hình:
  * Thứ tự chạy giống harness.main_run: seed ngoài, case theo cases.txt; ProcessPoolExecutor W worker nhận việc theo thứ tự nộp.
  * Thời lượng một đơn vị (case, seed) = độ dài ẩn của case nhân nhiễu lognormal giữa các seed (sigma ước từ dữ liệu, sàn SIGMA_FLOOR).
    Độ dài ẩn của case: lấy từ seed khác đã xong của cùng case (lịch sử mọi job cùng kind); case chưa có seed nào xong thì rút từ phân
    bố thực nghiệm của seed đầu các case khác, có điều kiện lớn hơn cận dưới đã quan sát (đơn vị đang chạy hoặc đã chạy dở ở lượt trước).
  * Case input_insensitive (exe): seed > 0 rút từ phân bố seed > 0 của các case insensitive.
  * Đơn vị library đang chạy có tiến độ i<k>/N: ngoại suy elapsed * N / k, nhiễu lognormal LIB_EXTRAP_SIGMA.
  * Heartbeat chỉ ghi số giờ nguyên đã chạy (cắt xuống), nên elapsed lấy giữa khoảng [h, h+1).
Giới hạn đã biết: case chưa từng chạy chỉ có phân bố chung (khoảng rộng); đơn vị exe không có tiến độ bên trong, chỉ so được elapsed với
phân bố dự báo; job không có heartbeat (workflow cũ) thì giả định các đơn vị đầu hàng đợi đang chạy từ lúc bắt đầu và chưa có gì xong."""
import argparse, datetime as dt, heapq, json, math, os, random, re, statistics as st, sys

SEEDS = (0, 1, 2)
SIGMA_FLOOR, LIB_EXTRAP_SIGMA, MIN_PROGRESS_K = 0.15, 0.20, 20
SETUP_SECS = 1800          # build + sinh input trước khi đơn vị đầu tiên vào hàng
STUCK_MIN_GAP_H = 1.5
ITERS = 2000


def ts(s): return dt.datetime.fromisoformat(s.replace('Z', '+00:00'))
def iso(t): return t.astimezone(dt.timezone.utc).strftime('%Y-%m-%dT%H:%MZ')


def load_records(path):
    out = []
    if path and os.path.exists(path):
        for line in open(path):
            line = line.strip()
            if line:
                try: out.append(json.loads(line))
                except ValueError: pass
    return out


def parse_script(path):
    s = open(path).read()
    kind = re.search(r'--kind (\w+)', s).group(1)
    w = re.search(r'--workers (\d+)', s); cases = re.search(r'--cases (\S+)', s)
    return kind, int(w.group(1)) if w else 6, cases.group(1).split(',') if cases else []


def parse_heartbeat(path):
    """Các khối '== heartbeat <ts> <job>: N bản ghi; ...' rồi dòng '  đang chạy <key>: <h>h[, input i<k>/<N>][ SOFT...]'."""
    blocks = []
    if not path or not os.path.exists(path): return blocks
    for line in open(path, encoding='utf-8', errors='replace'):
        m = re.match(r'== heartbeat (\S+) \S+: (\d+) ', line)
        if m: blocks.append(dict(t=ts(m.group(1)), recs=int(m.group(2)), units={})); continue
        m = re.match(r'\s+đang chạy (\S+): (\d+)h(?:, input i(\d+)/(\d+))?', line)
        if m and blocks:
            blocks[-1]['units'][m.group(1)] = dict(h=int(m.group(2)), k=int(m.group(3)) if m.group(3) else None,
                                                   n=int(m.group(4)) if m.group(4) else None)
    return blocks


def prior_count(prov):
    if prov and os.path.exists(prov):
        m = re.search(r'chạy tiếp từ \S+ \S+: (\d+) bản ghi', open(prov, encoding='utf-8', errors='replace').read())
        if m: return int(m.group(1))
    return 0


def case_of(key): return key.split('#')[0].rsplit('/', 1)[0]
def seed_of(key): return int(key.split('#')[0].rsplit('/s', 1)[1])


class Model:
    def __init__(self, history, censored=None):
        """history: bản ghi cùng kind (mọi job, mọi lượt); censored: {key: cận dưới giây} của đơn vị chưa xong."""
        self.sib = {}                                 # case -> {seed: (secs, insensitive)}
        for r in history:
            if r.get('status') == 'harness_error' or r.get('secs') is None: continue
            self.sib.setdefault(f"{r['bundle']}/{r['case']}", {})[r['seed']] = (float(r['secs']), bool(r.get('input_insensitive')))
        self.lb = {}                                  # case -> cận dưới (giây) từ đơn vị chưa xong
        for k, v in (censored or {}).items():
            c = case_of(k); self.lb[c] = max(self.lb.get(c, 0.0), v)
        first = []
        for c, d in self.sib.items():
            sd = min(d); first.append((d[sd][0], False))
        for c, v in self.lb.items():
            if c not in self.sib: first.append((v, True))
        self.pool = first or [(60.0, False)]
        self.ins_pool = [s for d in self.sib.values() for sd, (s, ins) in d.items() if ins and sd > 0] or [1.0]
        lr = []
        for d in self.sib.values():
            xs = [s for s, _ in d.values() if s >= 60]
            if len(xs) >= 2:
                m = st.mean(math.log(x) for x in xs); lr += [math.log(x) - m for x in xs]
        self.sigma = max(SIGMA_FLOOR, st.pstdev(lr) if len(lr) >= 5 else 0.3)

    def known(self, case): return case in self.sib

    def _pool_draw(self, rng, lb):
        """Rút từ phân bố seed đầu, có điều kiện > lb. Phần tử bị kiểm duyệt (cận dưới) được nối đuôi bằng một rút có điều kiện."""
        above = [x for x in self.pool if x[0] > lb]
        for _ in range(4):
            if not above: break
            v, cen = rng.choice(above)
            if not cen: return v
            tail = [x for x, c in self.pool if x > v and not c]
            return rng.choice(tail) if tail else v * (1 + rng.expovariate(1 / 0.5))
        return max(lb, 1.0) * (1 + rng.expovariate(1 / 0.5))

    def latent(self, case, rng, lb=0.0):
        d = self.sib.get(case)
        if d:
            base = rng.choice([s for s, _ in d.values()])
            return base if base > lb else max(lb, 1.0) * (1 + rng.expovariate(1 / 0.3))
        return self._pool_draw(rng, max(lb, self.lb.get(case, 0.0)))

    def unit_total(self, case, seed, lat, rng, lb=0.0):
        d = self.sib.get(case) or {}
        if seed in d: return d[seed][0]
        if seed > 0 and any(ins for _, ins in d.values()):
            xs = [s for sd, (s, ins) in d.items() if sd > 0]
            return rng.choice(xs) if xs else rng.choice(self.ins_pool)
        v = lat * math.exp(rng.gauss(0, self.sigma))
        for _ in range(20):
            if v > lb: return v
            v = lat * math.exp(rng.gauss(0, self.sigma))
        return max(lb, v) * (1 + rng.expovariate(1 / 0.2))


def simulate(model, inflight, queued, workers, iters=ITERS, seed=1):
    """inflight: [(key, elapsed_secs, extrap_total or None)]; queued: [key] theo thứ tự nộp. Trả về makespan (giây) và tổng mỗi đơn vị."""
    rng = random.Random(seed); spans = []; per = {k: [] for k, *_ in inflight}; per.update({k: [] for k in queued})
    for _ in range(iters):
        lat = {}
        def L(c, lb=0.0):
            if c not in lat: lat[c] = model.latent(c, rng, lb)
            return lat[c]
        # đơn vị đang chạy trước: cận dưới của case = elapsed lớn nhất trong các đơn vị đang chạy của case đó
        clb = {}
        for k, e, _ in inflight: clb[case_of(k)] = max(clb.get(case_of(k), 0.0), e)
        free = []
        for k, e, ex in inflight:
            c, sd = case_of(k), seed_of(k)
            if ex: tot = max(e, ex * math.exp(rng.gauss(0, LIB_EXTRAP_SIGMA)))
            else: tot = model.unit_total(c, sd, L(c, clb.get(c, 0.0)), rng, lb=e)
            per[k].append(tot); free.append(tot - e)
        free += [0.0] * max(0, workers - len(free))
        free.sort()
        heapq.heapify(free)
        for k in queued:
            c, sd = case_of(k), seed_of(k)
            tot = model.unit_total(c, sd, L(c, clb.get(c, 0.0)), rng)
            per[k].append(tot)
            t = heapq.heappop(free); heapq.heappush(free, t + tot)
        spans.append(max(free) if free else 0.0)
    return spans, per


def q(xs, p):
    xs = sorted(xs); return xs[min(len(xs) - 1, int(p * len(xs)))] if xs else 0.0


def load_censored(path):
    """TSV: key<TAB>cận dưới (giờ)<TAB>nguồn. Cận dưới của đơn vị đã chạy dở ở lượt trước mà không có heartbeat ghi lại."""
    out = {}
    if path and os.path.exists(path):
        for line in open(path, encoding='utf-8'):
            if line.startswith('#') or not line.strip(): continue
            f = line.rstrip('\n').split('\t')
            out[f[0]] = max(out.get(f[0], 0.0), float(f[1]) * 3600)
    return out


def status(d, job, history_files, now, run_start, workers=None, iters=ITERS, snapshot=None, censored_file=None):
    kind = 'lib' if os.path.exists(f'{d}/rq1-lib.jsonl') else 'exe'
    recs = load_records(f'{d}/rq1-{kind}.jsonl')
    man = json.load(open(f'{d}/manifest.json')) if os.path.exists(f'{d}/manifest.json') else {}
    W = workers or (man.get('params') or {}).get('workers') or 6
    cases = [l.strip() for l in open(f'{d}/cases.txt') if l.strip()] if os.path.exists(f'{d}/cases.txt') else []
    npr = prior_count(f'{d}/provenance.txt')
    stale_snapshot = bool(snapshot and run_start and snapshot < run_start)
    if stale_snapshot: npr = len(recs)            # ảnh chụp có trước lượt này (bản cứu, chưa có checkpoint mới): mọi bản ghi thuộc lượt trước
    done = {r['key'] for r in recs if r.get('status') != 'harness_error' and '#' not in r['key']}
    err_now = [r['key'] for r in recs[npr:] if r.get('status') == 'harness_error']
    err_prior = [r['key'] for r in recs[:npr] if r.get('status') == 'harness_error']
    # đơn vị lỗi trong lượt này coi như đã kết thúc (main_run không thử lại trong cùng lượt), lượt sau sẽ chạy lại
    ended = done | {k.split('#')[0] for k in err_now}
    order = [f'{c}/s{s}' for s in SEEDS for c in cases]
    todo = [k for k in order if k not in ended]
    hb = [b for b in parse_heartbeat(f'{d}/heartbeat.txt')]
    cur = [b for b in hb if run_start is None or b['t'] >= run_start]
    censored = load_censored(censored_file)
    for b in hb:                                       # cận dưới từ mọi heartbeat, cả lượt trước (đơn vị chạy lại từ đầu khi resume)
        for k, u in b['units'].items():
            if k not in done: censored[k] = max(censored.get(k, 0.0), u['h'] * 3600.0)
    hist = []
    for f in history_files: hist += [r for r in load_records(f) if r.get('kind') == kind]
    model = Model(hist + recs, censored)
    notes, alerts = [], []
    if cur and not stale_snapshot:
        last = cur[-1]; age = (now - last['t']).total_seconds()
        infl = []
        for k, u in last['units'].items():
            if k in ended: continue
            e = (u['h'] + 0.5) * 3600 + age
            ex = None
            if u['k'] and u['n'] and u['k'] >= MIN_PROGRESS_K:
                ex = (u['h'] + 0.5) * 3600 * u['n'] / u['k']
            infl.append((k, e, ex, u))
        src = f"heartbeat {iso(last['t'])}"
    else:
        start = (run_start or now) + dt.timedelta(seconds=SETUP_SECS)
        e = max(0.0, (now - start).total_seconds())
        infl = [(k, e, None, dict(h=int(e // 3600), k=None, n=None)) for k in todo[:W]] if e > 0 else []
        src = ('KHÔNG CÓ HEARTBEAT của lượt này: giả định W đơn vị đầu hàng đợi đang chạy từ lúc bắt đầu và chưa có đơn vị nào xong từ '
               'đó; ETA là cận dưới thô, không phát cảnh báo theo đơn vị')
        notes.append(src)
    observed = bool(cur) and not stale_snapshot
    inkeys = {k for k, *_ in infl}
    queued = [k for k in todo if k not in inkeys]
    spans, per = simulate(model, [(k, e, ex) for k, e, ex, _ in infl], queued, W, iters=iters)
    # cảnh báo theo từng đơn vị
    rows = []
    for k, e, ex, u in infl:
        tot = per[k]; c = case_of(k)
        r = dict(key=k, elapsed_h=round(e / 3600, 1), progress=f"i{u['k']}/{u['n']}" if u['k'] else None,
                 rem_p50_h=round(max(0.0, q(tot, .5) - e) / 3600, 1), rem_p90_h=round(max(0.0, q(tot, .9) - e) / 3600, 1),
                 basis='ngoại suy tiến độ' if ex else ('seed khác của case' if model.known(c) else 'phân bố chung (case chưa có dữ liệu)'))
        if observed and model.known(c) and not ex:
            prior = [model.unit_total(c, seed_of(k), model.latent(c, random.Random(i)), random.Random(i + 7)) for i in range(400)]
            p95 = q(prior, .95)
            if e > max(p95 * 1.2, 4 * 3600):
                alerts.append(dict(type='slow', key=k, msg=f'{k}: đã chạy {e/3600:.1f}h, vượt p95 dự báo từ seed khác ({p95/3600:.1f}h); '
                                                            'chậm bất thường hoặc treo' + (' (exe không có tiến độ bên trong để phân biệt)' if kind == 'exe' else '')))
        rows.append(r)
    if observed and len(cur) >= 2:
        a, b = cur[-2], cur[-1]
        if (b['t'] - a['t']).total_seconds() >= STUCK_MIN_GAP_H * 3600:
            for k, u in b['units'].items():
                pu = a['units'].get(k)
                if pu and u['k'] is not None and pu['k'] == u['k']:
                    alerts.append(dict(type='stuck', key=k, msg=f"{k}: tiến độ đứng ở i{u['k']}/{u['n']} giữa heartbeat {iso(a['t'])} và {iso(b['t'])}"))
    for k in (err_now if not stale_snapshot else []):
        alerts.append(dict(type='harness-error', key=k, msg=f'{k}: harness_error trong lượt này; merge_shards sẽ dừng nếu lượt sau không chạy lại được'))
    unknown = sorted({case_of(k) for k in todo if not model.known(case_of(k))})
    heavy = sorted(((q(per[k], .5), q(per[k], .9), k) for k in queued), reverse=True)[:8]
    # độ tin cậy: phần giờ công còn lại (trung bình mô phỏng) dựa trên phân bố chung thay vì seed khác của cùng case hoặc tiến độ
    ie = {k: e for k, e, _, _ in infl}; extrap = {k for k, _, ex, _ in infl if ex}
    rem = {k: max(0.0, st.mean(per[k]) - ie.get(k, 0.0)) for k in per}
    weak = sum(v for k, v in rem.items() if not model.known(case_of(k)) and k not in extrap)
    weak_share = weak / sum(rem.values()) if sum(rem.values()) > 0 else 0.0
    conf = 'cao' if weak_share < .2 and observed else ('trung bình' if weak_share < .5 and observed else 'thấp')
    p50, p90 = q(spans, .5), q(spans, .9)
    return dict(job=job, kind=kind, workers=W, total=len(order), done=len(done), errors_this_run=err_now, errors_retry=err_prior,
                in_flight=rows, queued=len(queued), unknown_cases=len(unknown), unknown_examples=unknown[:6],
                rem_p50_h=round(p50 / 3600, 1), rem_p90_h=round(p90 / 3600, 1),
                eta_p50=iso(now + dt.timedelta(seconds=p50)), eta_p90=iso(now + dt.timedelta(seconds=p90)),
                heavy_queued=[dict(key=k, p50_h=round(a / 3600, 1), p90_h=round(b / 3600, 1)) for a, b, k in heavy],
                sigma_seed=round(model.sigma, 3), source=src, observed=observed,
                weak_share=round(weak_share, 2), confidence=conf, notes=notes, alerts=alerts, now=iso(now),
                run_start=iso(run_start) if run_start else None)


def plan(script, history_files, iters=ITERS, censored_file=None):
    kind, W, cases = parse_script(script)
    hist = []
    for f in history_files:
        hist += [r for r in load_records(f) if r.get('kind', kind) == kind]
    model = Model(hist, load_censored(censored_file))
    order = [f'{c}/s{s}' for s in SEEDS for c in cases]
    spans, per = simulate(model, [], order, W, iters=iters)
    work = [st.mean(v) for v in per.values()]
    heavy = sorted(((q(per[k], .5), q(per[k], .9), k) for k in order), reverse=True)[:10]
    unknown = sorted({case_of(k) for k in order if not model.known(case_of(k))})
    return dict(script=script, kind=kind, workers=W, units=len(order), worker_hours_mean=round(sum(work) / 3600, 1),
                makespan_p50_h=round((q(spans, .5) + SETUP_SECS) / 3600, 1), makespan_p90_h=round((q(spans, .9) + SETUP_SECS) / 3600, 1),
                unknown_cases=len(unknown), heavy=[dict(key=k, p50_h=round(a / 3600, 1), p90_h=round(b / 3600, 1)) for a, b, k in heavy])


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    sub = ap.add_subparsers(dest='cmd', required=True)
    s = sub.add_parser('status'); s.add_argument('dir'); s.add_argument('--job', required=True)
    s.add_argument('--history', nargs='*', default=[]); s.add_argument('--now'); s.add_argument('--run-start')
    s.add_argument('--workers', type=int); s.add_argument('--iters', type=int, default=ITERS)
    s.add_argument('--snapshot-time', help='giờ commit của nhánh checkpoint/bản cứu')
    s.add_argument('--censored', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'eta-censored.tsv'))
    p = sub.add_parser('plan'); p.add_argument('script'); p.add_argument('--history', nargs='*', default=[])
    p.add_argument('--iters', type=int, default=ITERS)
    p.add_argument('--censored', default=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'eta-censored.tsv'))
    a = ap.parse_args()
    if a.cmd == 'status':
        now = ts(a.now) if a.now else dt.datetime.now(dt.timezone.utc)
        out = status(a.dir, a.job, a.history, now, ts(a.run_start) if a.run_start else None, a.workers, a.iters,
                     ts(a.snapshot_time) if a.snapshot_time else None, a.censored)
    else:
        out = plan(a.script, a.history, a.iters, a.censored)
    json.dump(out, sys.stdout, ensure_ascii=False, indent=1); print()


if __name__ == '__main__':
    main()
