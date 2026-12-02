"""Mở rộng duyệt (plan mục 3.3: sai một dòng thì duyệt toàn bộ dòng cùng nhãn). tác giả đổi EQ thành UNKNOWN ở hai dòng mẫu (#6, #66),
nên ở đây in mọi dòng có nhãn EQ ở bất kỳ lượt nào mà CHƯA nằm trong mẫu của annotate_sample.py, cùng định dạng chú giải
(lập luận trích nguyên văn từng lượt). Dòng EQ không có witness nên không phát lại.

  python3 annotate_expand.py --tasks ../tasks-a3-seed2 --labels ../labels --out ../merge [--label EQ]
"""
import argparse, glob, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import annotate_sample as A


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--tasks', required=True); ap.add_argument('--labels', required=True); ap.add_argument('--out', required=True)
    ap.add_argument('--label', default='EQ')
    a = ap.parse_args(argv)
    idx = {}
    for kind in ('exe', 'lib'):
        for f in glob.glob(f'{a.tasks}/{kind}/*.json'):
            t = json.load(open(f, encoding='utf-8')); idx[t['key']] = dict(t, **t['identity'], _task=f, kind=kind)
    P = A.load(a.labels)
    rows = []
    for key in idx:
        labs = [A.norm(P[k][key]['label']) if key in P[k] else None for k in range(3)]
        confs = [P[k][key].get('confidence') if key in P[k] else None for k in range(3)]
        rows.append(dict(key=key, labs=labs, confs=confs))
    sk = lambda r: (idx[r['key']]['system'], idx[r['key']]['bundle'], idx[r['key']]['case'], idx[r['key']]['id'])
    S = [f'# Mở rộng duyệt nhãn {a.label} (plan mục 3.3)', '',
         f'Sinh bởi `scripts/annotate_expand.py`. Mọi dòng có nhãn {a.label} ở ít nhất một lượt, KHÔNG nằm trong mẫu `review-sample.md`',
         '(mẫu: dòng 1, 5, 9, ..., mọi NE, mọi dòng tin cậy khác cao). Lý do: tác giả đổi aabb c2saferrust m5 và kimi m5 từ EQ thành UNKNOWN',
         '(#6, #66). Lập luận trích nguyên văn từ file nhãn, cắt bớt. ', '']
    n = 0
    for kind in ('exe', 'lib'):
        R = sorted([r for r in rows if idx[r['key']]['kind'] == kind], key=sk)
        part = []
        for pos, r in enumerate(R, 1):
            in_sample = pos % 4 == 1 or 'NE' in r['labs'] or any(c != 'cao' for c in r['confs'])
            if in_sample or a.label not in r['labs']: continue
            n += 1; t = idx[r['key']]
            lab = r['labs'][0] if len(set(r['labs'])) == 1 else 'bất đồng ' + '/'.join(map(str, r['labs']))
            part += [f"### {kind} #{pos}: {t['system']} / {t['case']} / m{t['id']}: **{lab}** ({'/'.join(map(str, r['confs']))})", '',
                     f"- Vị trí `{t['file']}:{t['line']}`, `{A.cell(A.short(t['before'], 100))}` → `{A.cell(A.short(t['after'], 100))}`"]
            for k in range(3):
                x = P[k].get(r['key'])
                part.append(f'- Lượt {k + 1}: thiếu' if not x else
                            f"- Lượt {k + 1} ({A.norm(x['label'])}): {A.cell(A.short(x.get('rationale'), 420))}")
            part.append('')
        S += [f'## {kind} ({sum(1 for l in part if l.startswith("### "))} dòng)', ''] + part
    S += [f'Tổng: {n} dòng.', '']
    open(f'{a.out}/expand-{a.label}.md', 'w', encoding='utf-8').write('\n'.join(S) + '\n')
    print(json.dumps(dict(label=a.label, rows=n)))


if __name__ == '__main__':
    main()
