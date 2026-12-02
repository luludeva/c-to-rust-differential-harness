#!/usr/bin/env python3
"""Backtest mô hình ci/eta.py trên bản ghi lượt chính đã có.
  python3 ci/eta_backtest.py REC.jsonl [REC.jsonl ...]
Bốn phép đo, mỗi phép bỏ chính case đang dự báo ra khỏi dữ liệu huấn luyện (leave-one-case-out):
  1. seed khác: dự báo một seed từ các seed còn lại của cùng case; tỉ lệ thật nằm trong [p10, p90], sai số trung vị.
  2. case mới: dự báo seed đầu của case từ phân bố chung các case khác; tỉ lệ nằm trong [p10, p90] (đo độ rộng khoảng).
  3. makespan: lịch FIFO W worker với thời lượng thật so với dự báo kế hoạch, cho từng file (chỉ đơn vị đã xong).
  4. đang chạy: phát lại lịch FIFO thật, tại 10/25/50/75% makespan đưa cho mô hình các đơn vị đã xong và đơn vị đang chạy kèm elapsed
     (như heartbeat), so makespan dự báo p50/p90 với makespan thật. Đây là phép đo cho chế độ status."""
import json, math, random, statistics as st, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import eta as E


def q(xs, p): return E.q(xs, p)


def main(files):
    allrec = {f: [r for r in E.load_records(f) if r.get('secs') is not None and r.get('status') != 'harness_error'] for f in files}
    for f, recs in allrec.items():
        by = {}
        for r in recs: by.setdefault(E.case_of(r['key']), {})[r['seed']] = r
        kind = recs[0].get('kind') if recs else None
        others = [r for g, rr in allrec.items() if g != f for r in rr if r.get('kind') == kind]   # chỉ cùng kind
        rng = random.Random(3)
        sib_in, sib_err, new_in, new_heavy = [], [], [], []
        for c, d in by.items():
            train = others + [r for cc, dd in by.items() if cc != c for r in dd.values()]
            for sd, r in d.items():
                rest = [x for s2, x in d.items() if s2 != sd]
                truth = float(r['secs'])
                if rest:
                    m = E.Model(train + rest)
                    xs = [m.unit_total(c, sd, m.latent(c, rng), rng) for _ in range(300)]
                    sib_in.append(q(xs, .1) <= truth <= q(xs, .9))
                    if truth >= 60: sib_err.append(abs(math.log(q(xs, .5) / truth)))
            sd0 = min(d); truth = float(d[sd0]['secs'])
            m = E.Model(train)
            xs = [m.unit_total(c, sd0, m.latent(c, rng), rng) for _ in range(300)]
            new_in.append(q(xs, .1) <= truth <= q(xs, .9))
            if truth >= 3 * 3600: new_heavy.append((c, round(truth / 3600, 1), round(q(xs, .5) / 3600, 2), round(q(xs, .9) / 3600, 1)))
        W = 6
        order = sorted(recs, key=lambda r: r['seed'])            # seed ngoài; trong seed giữ thứ tự file (gần đúng thứ tự nộp)
        import heapq
        h = [0.0] * W
        for r in order:
            t = heapq.heappop(h); heapq.heappush(h, t + float(r['secs']))
        actual = max(h)
        m = E.Model(others)
        keys = [r['key'] for r in order]
        spans, _ = E.simulate(m, [], keys, W, iters=400)
        print(f'== {os.path.basename(os.path.dirname(f)) or f}: {len(recs)} đơn vị, {len(by)} case')
        if sib_in:
            print(f'  1. seed khác: {sum(sib_in)}/{len(sib_in)} trong [p10,p90]; sai số log trung vị {st.median(sib_err) if sib_err else 0:.2f} '
                  f'(tức x{math.exp(st.median(sib_err)) if sib_err else 1:.2f})')
        print(f'  2. case mới: {sum(new_in)}/{len(new_in)} trong [p10,p90]; case nặng >=3h (thật h, p50 h, p90 h): {new_heavy}')
        # 4. phát lại
        h = [(0.0, i) for i in range(W)]; start = {}; fin = {}
        for r in order:
            t, i = heapq.heappop(h); start[r['key']] = t; fin[r['key']] = t + float(r['secs']); heapq.heappush(h, (fin[r['key']], i))
        res = []
        for frac in (.10, .25, .50, .75):
            t = frac * actual
            seen = [r for r in order if fin[r['key']] <= t]
            infl = [(r['key'], t - start[r['key']], None) for r in order if start[r['key']] <= t < fin[r['key']]]
            qd = [r['key'] for r in order if start[r['key']] > t]
            cen = {k: e for k, e, _ in infl}
            mm = E.Model(others + seen, cen)
            sp, _ = E.simulate(mm, infl, qd, W, iters=300)
            res.append(f'{int(frac*100)}%: p50 {(t+q(sp,.5))/3600:.1f}h p90 {(t+q(sp,.9))/3600:.1f}h')
        print(f'  3. makespan FIFO thật {actual/3600:.1f}h; dự báo kế hoạch không biết case nào: p50 {q(spans,.5)/3600:.1f}h, p90 {q(spans,.9)/3600:.1f}h')
        print(f'  4. đang chạy, makespan dự báo tại mốc (thật {actual/3600:.1f}h): ' + '; '.join(res))


if __name__ == '__main__':
    main(sys.argv[1:])
