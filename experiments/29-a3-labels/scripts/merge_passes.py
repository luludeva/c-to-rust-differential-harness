"""Gộp ba lượt nhãn độc lập (exp 29, Q5 (b)): kiểm, tính đồng thuận, ghi nhãn nhất trí, bảng bất đồng và mẫu tác giả duyệt.

  python3 merge_passes.py --tasks TASKS --pass DIR1 --pass DIR2 --pass DIR3 --out MERGE [--le LE.jsonl]

DIRk: thư mục của lượt k (mọi file `*.labels.jsonl` bên dưới) hoặc một file. Mỗi dòng: key, label, confidence, rationale, evidence
(xem prompt-pass.md). Kiểm (lỗi thì dừng, không ghi gì): khoá có trong identity-<kind>.jsonl của mutants-gen (đường dẫn, sha256 ở
TASKS/manifest.json) và thuộc tập cần nhãn; nhãn thuộc sweep.LABELS hoặc alias 'không xác định'; không trùng khoá trong một lượt; trường
danh tính (nếu có) khớp identity.
Đầu ra MERGE/: agreement.json, agreement.md (tỉ lệ đồng thuận kèm mẫu số, 3/3, 2/3, ba nhãn khác nhau, thiếu lượt; đồng thuận từng cặp
lượt; phân bố nhãn từng lượt), final-unanimous.jsonl (chỉ nhãn nhất trí 3/3), disagreements.md và disagreements.jsonl (mọi mutant không
nhất trí, chuyển tác giả), le-decisions-template.jsonl, review-sample.md.
--le LE.jsonl: ghi final.jsonl = nhất trí + quyết định của tác giả (tác giả có thể đổi cả nhãn nhất trí, ghi
basis 'le_override'); chỉ ghi khi mọi mutant cần nhãn đã có nhãn."""
import argparse, collections, json, os, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as CM

ID_FIELDS = ('file', 'line', 'col', 'op', 'before', 'after')


def load_universe(tasks):
    """Tập cần nhãn từ TASKS/index.jsonl, kiểm lại với identity-<kind>.jsonl (sha256 ghi ở manifest)."""
    man = json.load(open(f'{tasks}/manifest.json', encoding='utf-8'))
    idx = {r['key']: r for r in CM.read_jsonl(f'{tasks}/index.jsonl')}
    ident, err = {}, []
    for kind, k in man['kinds'].items():
        p = k['identity_file']
        if not os.path.exists(p): err.append(f'thiếu identity {p}'); continue
        if CM.sha256_file(p) != k['identity_sha256']: err.append(f'identity {p} đổi sau khi dựng task (sha256 khác manifest)')
        for r in CM.read_jsonl(p): ident[r['key']] = r
    for key, r in idx.items():
        i = ident.get(key)
        if i is None: err.append(f'{key}: có trong task nhưng không có trong identity'); continue
        bad = [f for f in ID_FIELDS if i.get(f) != r.get(f)]
        if bad: err.append(f'{key}: task lệch identity ở {bad}')
    return man, idx, ident, err


def load_pass(d, k, idx, ident):
    rows, err = {}, []
    files = CM.pass_files(d)
    if not files: err.append(f'lượt {k}: không có file *.labels.jsonl dưới {d}')
    for f in files:
        for n, l in enumerate(open(f, encoding='utf-8'), 1):
            if not l.strip(): continue
            try: r = json.loads(l)
            except ValueError as e: err.append(f'lượt {k} {f}:{n}: JSON hỏng ({e})'); continue
            key = r.get('key')
            if key not in ident: err.append(f'lượt {k} {f}:{n}: khoá không có trong identity: {key!r}'); continue
            if key not in idx: err.append(f'lượt {k} {f}:{n}: khoá không thuộc tập cần nhãn (không build hoặc vector đã bắt): {key}'); continue
            lab = CM.norm_label(r.get('label'))
            if lab is None: err.append(f"lượt {k} {f}:{n}: nhãn không hợp lệ {r.get('label')!r} ở {key}"); continue
            bad = [x for x in ID_FIELDS if x in r and r[x] != ident[key].get(x)]
            if bad: err.append(f'lượt {k} {f}:{n}: trường danh tính lệch {bad} ở {key}'); continue
            if key in rows: err.append(f'lượt {k}: trùng khoá {key} ({f}:{n})'); continue
            rows[key] = dict(r, label=lab, confidence=CM.norm_conf(r.get('confidence')), _src=f'{os.path.basename(f)}:{n}')
    return rows, files, err


def category(labs):
    """labs: danh sách nhãn của các lượt (None khi lượt thiếu). '3/3', '2/3', '1/1/1', 'thiếu lượt'."""
    if any(x is None for x in labs): return 'thiếu lượt'
    c = collections.Counter(labs).most_common()
    return {3: '3/3', 2: '2/3', 1: '1/1/1'}[c[0][1]] if len(labs) == 3 else f'{c[0][1]}/{len(labs)}'


def frac(a, b): return f'{a}/{b} ({a / b:.1%})' if b else f'{a}/0'


def short(s, n=220):
    s = ' '.join(str(s or '').split())
    return s if len(s) <= n else s[:n] + '...'


def md_cell(s): return str(s).replace('|', '\\|').replace('\n', ' ')


def sort_key(r): return (r['system'], r['bundle'], r['case'], r['id'])


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--tasks', required=True); ap.add_argument('--pass', dest='passes', action='append', required=True)
    ap.add_argument('--out', required=True); ap.add_argument('--le')
    a = ap.parse_args(argv)
    if len(a.passes) != 3: raise SystemExit('cần đúng 3 lượt (Q5 (b))')
    man, idx, ident, err = load_universe(a.tasks)
    P, files = [], []
    for k, d in enumerate(a.passes, 1):
        rows, fs, e = load_pass(d, k, idx, ident); P.append(rows); files.append(fs); err += e
    le = {}
    if a.le:
        for n, r in enumerate(CM.read_jsonl(a.le), 1):
            lab = CM.norm_label(r.get('label'))
            if r.get('key') not in idx: err.append(f"--le dòng {n}: khoá không thuộc tập cần nhãn {r.get('key')!r}")
            elif lab is None: err.append(f"--le dòng {n}: nhãn không hợp lệ {r.get('label')!r}")
            elif r['key'] in le: err.append(f"--le dòng {n}: trùng khoá {r['key']}")
            else: le[r['key']] = dict(r, label=lab)
    if err:
        print('\n'.join(err[:50])); raise SystemExit(f'{len(err)} lỗi kiểm: không ghi kết quả')
    os.makedirs(a.out, exist_ok=True)
    keys = sorted(idx, key=lambda k: (idx[k]['kind'], sort_key(idx[k])))
    rows = []
    for key in keys:
        labs = [p.get(key, {}).get('label') for p in P]
        confs = [p.get(key, {}).get('confidence') for p in P]
        rows.append(dict(key=key, kind=idx[key]['kind'], labs=labs, confs=confs, cat=category(labs)))
    # ---- thống kê ----
    st = dict(created_utc=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()), script_commit=CM.sweep().head_commit() or None,
              tasks=os.path.abspath(a.tasks), pass_files=[[dict(path=os.path.abspath(f), sha256=CM.sha256_file(f)) for f in fs] for fs in files],
              by_kind={})
    for kind in ['all'] + sorted({r['kind'] for r in rows}):
        R = [r for r in rows if kind == 'all' or r['kind'] == kind]; n = len(R)
        cat = collections.Counter(r['cat'] for r in R)
        pair = {}
        for i, j in ((0, 1), (0, 2), (1, 2)):
            both = [r for r in R if r['labs'][i] is not None and r['labs'][j] is not None]
            pair[f'lượt {i + 1}-{j + 1}'] = dict(agree=sum(r['labs'][i] == r['labs'][j] for r in both), n=len(both))
        dist = [dict(collections.Counter(r['labs'][k] or 'thiếu' for r in R)) for k in range(3)]
        unan = collections.Counter(r['labs'][0] for r in R if r['cat'] == '3/3')
        st['by_kind'][kind] = dict(n_mutants=n, exact_agreement=dict(k=cat.get('3/3', 0), n=n), categories=dict(cat), pairwise=pair,
                                   label_distribution_by_pass=dist, unanimous_labels=dict(unan),
                                   missing_by_pass=[sum(r['labs'][k] is None for r in R) for k in range(3)])
    CM.dump_json(f'{a.out}/agreement.json', st)
    # ---- nhãn nhất trí ----
    def out_row(key, lab, basis, conf=None, note=None):
        r = dict(key=key, label=lab, basis=basis, **{f: ident[key].get(f) for f in ID_FIELDS})
        if conf: r['confidence'] = conf
        if note: r['note'] = note
        return r
    def min_conf(cs):
        order = ['thấp', 'trung bình', 'cao']
        cs = [c for c in cs if c]
        return min(cs, key=order.index) if cs and len(cs) == 3 else None
    unan = [out_row(r['key'], r['labs'][0], 'unanimous', min_conf(r['confs'])) for r in rows if r['cat'] == '3/3']
    CM.write_jsonl(f'{a.out}/final-unanimous.jsonl', unan)
    # ---- bất đồng ----
    dis = [r for r in rows if r['cat'] != '3/3']
    def pinfo(key, k):
        x = P[k].get(key)
        if not x: return dict(label=None)
        ev = x.get('evidence') or {}
        return dict(label=x['label'], confidence=x.get('confidence'), rationale=x.get('rationale'), witness=x.get('witness'),
                    inputs_tried=ev.get('inputs_tried'), src=x['_src'])
    CM.write_jsonl(f'{a.out}/disagreements.jsonl', [dict(key=r['key'], kind=r['kind'], category=r['cat'],
                                                         passes=[pinfo(r['key'], k) for k in range(3)],
                                                         **{f: ident[r['key']].get(f) for f in ID_FIELDS}) for r in dis])
    CM.write_jsonl(f'{a.out}/le-decisions-template.jsonl', [dict(key=r['key'], label='', note='') for r in dis])
    L = [f'# Bất đồng giữa ba lượt nhãn A3 ({len(dis)} mutant)', '',
         'Sinh bởi `scripts/merge_passes.py`. Mỗi dòng: nhãn, độ tin cậy và lập luận rút gọn của từng lượt; lượt thiếu ghi "thiếu".',
         'Tác giả điền quyết định vào `le-decisions-template.jsonl` (key, label, note) rồi chạy lại merge với `--le`.', '',
         '| # | Loại | Hệ | Case | id | Vị trí | Trước → sau | Nhóm | Lượt 1 | Lượt 2 | Lượt 3 | Tác giả chọn |', '|---|---|---|---|---|---|---|---|---|---|---|---|']
    for i, r in enumerate(dis, 1):
        x = idx[r['key']]
        cells = []
        for k in range(3):
            p = pinfo(r['key'], k)
            cells.append('thiếu' if p['label'] is None else f"**{p['label']}** ({p.get('confidence') or '?'}): {short(p.get('rationale'))}"
                         + (f" Input chứng cứ: `{short(json.dumps(p['witness'], ensure_ascii=False), 160)}`" if p.get('witness') else ''))
        L.append('| ' + ' | '.join(md_cell(c) for c in [i, x['kind'], x['system'], x['case'], x['id'], f"`{x['file']}:{x['line']}`",
                                                          f"`{short(x['before'], 90)}` → `{short(x['after'], 90)}`", r['cat'], *cells, '']) + ' |')
    open(f'{a.out}/disagreements.md', 'w', encoding='utf-8').write('\n'.join(L) + '\n')
    # ---- mẫu tác giả duyệt (exp 04 mục 2; plan 3.3) ----
    S = ['# Mẫu tác giả duyệt nhãn A3 (quy tắc exp 04 mục 2)', '',
         'Mỗi loại một bảng, sắp theo (hệ, case, id). Mẫu: dòng 1, 5, 9, ... (không phụ thuộc nhãn), cộng mọi dòng có nhãn NE ở bất kỳ lượt',
         'nào, cộng mọi dòng có độ tin cậy khác "cao" ở bất kỳ lượt nào. Dòng bất đồng đã chuyển tác giả ở `disagreements.md`, ghi "bất đồng".',
         'Sai một dòng thì mở rộng duyệt toàn bộ dòng cùng nhãn (plan mục 3.3).', '']
    for kind in sorted({r['kind'] for r in rows}):
        R = sorted([r for r in rows if r['kind'] == kind], key=lambda r: sort_key(idx[r['key']]))
        S += [f'## {kind}', '', '| # | Hệ | Case | id | Vị trí | Trước → sau | Nhãn | Tin cậy | Lý do vào mẫu |', '|---|---|---|---|---|---|---|---|---|']
        n_s = 0
        for pos, r in enumerate(R, 1):
            why = []
            if pos % 4 == 1: why.append('hệ thống (mỗi 4 dòng 1)')
            if 'NE' in r['labs']: why.append('NE')
            if any(c != 'cao' for c in r['confs']): why.append('tin cậy khác cao')
            if not why: continue
            n_s += 1; x = idx[r['key']]
            lab = r['labs'][0] if r['cat'] == '3/3' else 'bất đồng: ' + '/'.join(l or 'thiếu' for l in r['labs'])
            S.append('| ' + ' | '.join(md_cell(c) for c in [pos, x['system'], x['case'], x['id'], f"`{x['file']}:{x['line']}`",
                                                              f"`{short(x['before'], 80)}` → `{short(x['after'], 80)}`", lab,
                                                              '/'.join(c or '?' for c in r['confs']), ', '.join(why)]) + ' |')
        S += ['', f'Mẫu {kind}: {n_s}/{len(R)} dòng.', '']
    open(f'{a.out}/review-sample.md', 'w', encoding='utf-8').write('\n'.join(S) + '\n')
    # ---- agreement.md ----
    M = ['# Đồng thuận ba lượt nhãn A3', '', f"Sinh {st['created_utc']} bởi `scripts/merge_passes.py` (commit {st['script_commit']}).",
         'Số đếm bằng script.', '']
    for kind, v in st['by_kind'].items():
        c = v['categories']; n = v['n_mutants']
        M += [f'## {kind}', '', f"- Đồng thuận chính xác theo mutant (3/3): {frac(c.get('3/3', 0), n)}",
              f"- 2/3: {c.get('2/3', 0)}; ba nhãn khác nhau: {c.get('1/1/1', 0)}; thiếu ít nhất một lượt: {c.get('thiếu lượt', 0)} "
              f"(thiếu theo lượt: {v['missing_by_pass']})",
              '- Đồng thuận từng cặp lượt: ' + '; '.join(f"{k} {frac(x['agree'], x['n'])}" for k, x in v['pairwise'].items()),
              f"- Nhãn nhất trí: {json.dumps(v['unanimous_labels'], ensure_ascii=False)}"]
        M += [f"- Phân bố nhãn lượt {k + 1}: {json.dumps(d, ensure_ascii=False, sort_keys=True)}" for k, d in enumerate(v['label_distribution_by_pass'])]
        M.append('')
    open(f'{a.out}/agreement.md', 'w', encoding='utf-8').write('\n'.join(M) + '\n')
    # ---- final với quyết định của tác giả ----
    res = dict(n_needed=len(keys), n_unanimous=len(unan), n_disagreements=len(dis))
    if a.le:
        fin = {r['key']: r for r in unan}
        for key, d in le.items():
            basis = 'le_override' if key in fin else 'le'
            if basis == 'le_override' and fin[key]['label'] == d['label']: basis = 'unanimous_le_confirmed'
            fin[key] = out_row(key, d['label'], basis, note=d.get('note'))
        miss = [k for k in keys if k not in fin]
        res.update(n_le=len(le), n_final=len(fin), missing_after_le=miss[:20], n_missing_after_le=len(miss))
        if miss:
            print(json.dumps(res, ensure_ascii=False)); raise SystemExit(f'{len(miss)} mutant chưa có nhãn sau quyết định của tác giả: không ghi final.jsonl')
        CM.write_jsonl(f'{a.out}/final.jsonl', [fin[k] for k in keys])
        res['final'] = f'{a.out}/final.jsonl'; res['final_sha256'] = CM.sha256_file(f'{a.out}/final.jsonl')
    print(json.dumps(dict(res, agreement={k: v['categories'] for k, v in st['by_kind'].items()}), ensure_ascii=False))


if __name__ == '__main__':
    main()
