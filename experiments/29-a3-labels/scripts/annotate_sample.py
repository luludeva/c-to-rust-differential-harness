"""Bản chú giải mẫu tác giả duyệt.

Đọc lại đúng mẫu của merge_passes.py (dòng 1, 5, 9, ... theo (hệ, case, id), cộng mọi dòng NE ở bất kỳ lượt nào, cộng mọi
dòng tin cậy khác "cao"), rồi với mỗi dòng in: nhãn từng lượt, lập luận TRÍCH NGUYÊN VĂN (cắt độ dài, không viết lại, để
tránh lỗi tóm tắt), input chứng cứ từng lượt và kết quả phát lại độc lập.

Phát lại (--replay): chạy lại mọi witness bằng try_input.py vào thư mục log riêng merge/le-replay/ (không ghi vào
labels/), --pass replay<N>: mỗi lượt một thư mục work riêng, tránh đua build khi -j > 1.
Không đổi nhãn, không ghi file nhãn.

  CORPUS=/root/corpus python3 annotate_sample.py --tasks ../tasks-a3-seed2 --labels ../labels --out ../merge [--replay -j 6]
"""
import argparse, glob, json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))


def safe(k): return k.replace('/', '__')


def short(s, n):
    s = ' '.join(str(s or '').split())
    return s if len(s) <= n else s[:n - 1] + '…'


def cell(s): return str(s).replace('|', '\\|').replace('\n', ' ')


def load(labels):
    P = [{}, {}, {}]
    for k in range(3):
        for f in sorted(glob.glob(f'{labels}/pass{k + 1}/*.labels.jsonl')):
            for l in open(f, encoding='utf-8'):
                r = json.loads(l); P[k][r['key']] = r
    return P


def norm(l): return 'UNKNOWN' if l in ('không xác định', 'UNKNOWN') else l


def replay(task, key, k, w, out):
    log = f'{out}/le-replay/{safe(key)}__pass{k + 1}.jsonl'
    cmd = [sys.executable, f'{HERE}/try_input.py', '--task', task, '--pass', f'replay{k + 1}', '--log', log,
           '--input-json', json.dumps(w), '--note', f'replay witness pass{k + 1}']
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=3600)
    last = None
    if os.path.exists(log):
        L = open(log, encoding='utf-8').read().splitlines()
        if L: last = json.loads(L[-1])
    return dict(rc=p.returncode, rec=last, err=p.stderr[-400:] if p.returncode else '')


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--tasks', required=True); ap.add_argument('--labels', required=True); ap.add_argument('--out', required=True)
    ap.add_argument('--replay', action='store_true'); ap.add_argument('-j', type=int, default=4)
    a = ap.parse_args(argv)
    idx = {}
    for kind in ('exe', 'lib'):
        for f in glob.glob(f'{a.tasks}/{kind}/*.json'):
            t = json.load(open(f, encoding='utf-8')); idx[t['key']] = dict(t, **t['identity'], _task=f, kind=kind)
    P = load(a.labels)
    rows = []
    for key, t in idx.items():
        labs = [norm(P[k][key]['label']) if key in P[k] else None for k in range(3)]
        confs = [P[k][key].get('confidence') if key in P[k] else None for k in range(3)]
        rows.append(dict(key=key, labs=labs, confs=confs))
    sk = lambda r: (idx[r['key']]['system'], idx[r['key']]['bundle'], idx[r['key']]['case'], idx[r['key']]['id'])
    sample = []
    for kind in ('exe', 'lib'):
        R = sorted([r for r in rows if idx[r['key']]['kind'] == kind], key=sk)
        for pos, r in enumerate(R, 1):
            why = []
            if pos % 4 == 1: why.append('hệ thống')
            if 'NE' in r['labs']: why.append('NE')
            if any(c != 'cao' for c in r['confs']): why.append('tin cậy khác cao')
            if why: sample.append(dict(r, pos=pos, why=why, kind=kind))
    jobs = []
    for r in sample:
        for k in range(3):
            x = P[k].get(r['key'])
            if x and x.get('witness'): jobs.append((r['key'], k, x['witness']))
    res = {}
    if a.replay:
        os.makedirs(f'{a.out}/le-replay', exist_ok=True)
        with ThreadPoolExecutor(a.j) as ex:
            fut = {(key, k): ex.submit(replay, idx[key]['_task'], key, k, w, a.out) for key, k, w in jobs}
            for kk, f in fut.items():
                try: res[kk] = f.result()
                except Exception as e: res[kk] = dict(rc=-1, rec=None, err=repr(e))
        json.dump({f'{k}|pass{p + 1}': v for (k, p), v in res.items()}, open(f'{a.out}/le-replay/summary.json', 'w'),
                  ensure_ascii=False, indent=1)
    S = ['# Mẫu tác giả duyệt nhãn A3, bản chú giải', '',
         'Sinh bởi `scripts/annotate_sample.py`. Cùng mẫu với `review-sample.md`. Lập luận là TRÍCH nguyên văn từ file nhãn (cắt bớt,',
         'không viết lại). "Phát lại" là chạy lại witness của từng lượt bằng `try_input.py` vào `merge/le-replay/`, tách khỏi labels/.',
         'Nhãn NE đứng khi phát lại cho `harness_would_catch: true`. ', '']
    n_ok = n_bad = 0
    for kind in ('exe', 'lib'):
        S += [f'## {kind}', '']
        for r in [s for s in sample if s['kind'] == kind]:
            t = idx[r['key']]
            lab = r['labs'][0] if len(set(r['labs'])) == 1 else 'bất đồng ' + '/'.join(map(str, r['labs']))
            S += [f"### {kind} #{r['pos']}: {t['system']} / {t['case']} / m{t['id']}: **{lab}** ({'/'.join(map(str, r['confs']))})", '',
                  f"- Vị trí `{t['file']}:{t['line']}`, `{cell(short(t['before'], 100))}` → `{cell(short(t['after'], 100))}`; vào mẫu vì: {', '.join(r['why'])}"]
            for k in range(3):
                x = P[k].get(r['key'])
                if not x: S.append(f'- Lượt {k + 1}: thiếu'); continue
                S.append(f"- Lượt {k + 1} ({norm(x['label'])}): {cell(short(x.get('rationale'), 420))}")
                if x.get('witness'):
                    line = f"  - witness `{cell(short(json.dumps(x['witness'], ensure_ascii=False), 200))}`, người gán: `{json.dumps(x.get('witness_result'))}`"
                    v = res.get((r['key'], k))
                    if v is not None:
                        rec = v.get('rec') or {}
                        hw = (rec.get('result') or {}).get('harness_would_catch')
                        ok = v['rc'] == 0 and hw is True
                        n_ok += ok; n_bad += (not ok)
                        line += f"; phát lại: {'bắt (khớp)' if ok else 'KHÔNG KHỚP, rc=' + str(v['rc']) + ', harness_would_catch=' + str(hw)}"
                    S.append(line)
            S.append('')
    if a.replay:
        S += ['## Tổng phát lại', '', f'- witness phát lại khớp: {n_ok}; không khớp hoặc lỗi: {n_bad}', '']
    open(f'{a.out}/review-sample-annotated.md', 'w', encoding='utf-8').write('\n'.join(S) + '\n')
    print(json.dumps(dict(sample=len(sample), witnesses=len(jobs), replay_ok=n_ok, replay_bad=n_bad)))


if __name__ == '__main__':
    main()
