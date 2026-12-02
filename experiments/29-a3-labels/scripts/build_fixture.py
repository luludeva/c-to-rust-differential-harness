"""Dựng fixture giả bố cục results/mutants-gen từ mutant đã lưu của exp 07 (library) và exp 04 (executable), để thử pipeline exp 29 đầu
cuối. Chỉ để thử: khoá dùng tên bộ a3-seed2 nhưng mutant là của bộ seed 0, trên ba hệ đã dùng chỉnh harness (kiro, claude, c2rust).

  python3 build_fixture.py --out fixtures/exp07-04 [--corpus /root/corpus]

Bản ghi exp 04, 07 không lưu cột; cột, end, rep tìm lại bằng cách thử mọi vị trí OPS, LIT của `harness/gen/mutants_lib.py` trên dòng
nguồn HARVEST, lấy vị trí cho đúng chuỗi `after`. sha256 artefact để None (không build). Nhãn giả ba lượt: lượt 1 lấy nhãn đã công bố
(`experiments/07-library-controls/mutant-equivalence-lib.md`, `experiments/04-coverage-pilot/mutant-equivalence.md` mục 4), mutant
harness exp 07 bắt (không có trong bảng) gán NE; lượt 2, 3 đổi vài dòng có chủ đích để có đủ ca 3/3, 2/3, ba nhãn khác nhau, thiếu nhãn."""
import argparse, json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as CM

PICK = dict(lib=[('kiro', 'aabb_lib'), ('claude', 'aabb_lib'), ('c2rust', 'aabb_lib'), ('c2rust', 'gaussian_kernel_lib'),
                 ('claude', 'gaussian_kernel_lib')],
            exe=[('claude', 'tu_linkage'), ('kiro', 'tu_linkage')])
SRC = dict(lib='experiments/07-library-controls/results/mutants/{s}-{c}.json', exe='experiments/04-coverage-pilot/results/mutants/{s}-{c}.json')
TABLE = dict(lib='experiments/07-library-controls/mutant-equivalence-lib.md', exe='experiments/04-coverage-pilot/mutant-equivalence.md')


def locate(line, m, OPS, LIT):
    cands = []
    if '"' not in line:
        for pat, rep in OPS:
            for x in re.finditer(pat, line): cands.append((x.start(), x.end(), rep, pat))
    for x in LIT.finditer(line): cands.append((x.start(1), x.end(1), str(int(x.group(1)) + 1), 'lit+1'))
    for a, b, rep, op in cands:
        new = line[:a] + rep + line[b:]
        if op == m['op'] and new.strip()[:160] == m['after']: return a, b, rep
    return None


def published(kind):
    """{(hệ, case, id): nhãn} từ bảng mục 4 của tài liệu tiền lệ."""
    out = {}
    for l in open(f'{CM.REPO}/{TABLE[kind]}', encoding='utf-8'):
        c = [x.strip() for x in l.strip().strip('|').split('|')]
        if len(c) >= 8 and c[0].isdigit() and c[3].isdigit(): out[(c[1], c[2], int(c[3]))] = c[6]
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(); ap.add_argument('--out', required=True); ap.add_argument('--corpus', default='/root/corpus')
    a = ap.parse_args(argv)
    CM.init(a.corpus)
    from harness import build as BD, mutants as MU
    from harness.config import PILOT_EXE, PILOT_LIB
    from harness.gen import mutants_lib as ML
    labels = {1: [], 2: [], 3: []}
    for kind in ('exe', 'lib'):
        bundles = {c: b for b, c in (PILOT_EXE if kind == 'exe' else PILOT_LIB)}
        hc = MU._hcase_map(kind)
        pub = published(kind)
        d = f'{a.out}/ci-out/mutants-gen/{CM.SET}/{kind}'; os.makedirs(d, exist_ok=True)
        recs = []
        for s, c in PICK[kind]:
            src = json.load(open(f"{CM.REPO}/{SRC[kind].format(s=s, c=c)}"))
            b = bundles[c]; p = dict(system=s, bundle=b, case=c, hcase=hc.get((b, c), c))
            root = BD.rust_src(s, b, p['hcase'])
            rec = dict(key=MU.pair_key(CM.SET, kind, p), set=CM.SET, kind=kind, seed=2, n=12, **p, mutants=[],
                       source_dir=os.path.basename(root), orig_sha256=None, base_vector_fails=src.get('base_vector_fails') or [],
                       coverage='lcov', n_covered_lines=src.get('n_covered_lines'), fixture='exp07/exp04, không build')
            for m in src['mutants']:
                line = open(f"{root}/{m['file']}", errors='ignore').read().split('\n')[m['line'] - 1]
                loc = locate(line, m, ML.OPS, ML.LIT)
                if loc is None: raise SystemExit(f"không tìm lại được vị trí {s} {c} m{m['id']}")
                col, end, rep = loc
                mm = dict(id=m['id'], file=m['file'], line=m['line'], col=col, end=end, op=m['op'], rep=rep, before=m['before'],
                          after=m['after'], built=m['built'], sha256=None, rustc_bootstrap=False,
                          new_vector_fails=m.get('new_vector_fails') if m['built'] else None,
                          killed_by_vectors=bool(m.get('killed_by_vectors')))
                rec['mutants'].append(mm)
                if not mm['built'] or mm['killed_by_vectors']: continue
                key = f"{rec['key']}/m{m['id']}"
                lab = pub.get((s, c, m['id']), 'NE')       # không có trong bảng: harness exp 04, 07 đã bắt
                base = dict(key=key, confidence='cao' if lab not in ('Không xác định',) else 'thấp',
                            rationale=f'fixture: nhãn công bố {lab}', evidence=dict(inputs_tried=0, code_refs=[f"{m['file']}:{m['line']}"]))
                labels[1].append(dict(base, label=lab))
                labels[2].append(dict(base, label=lab))
                labels[3].append(dict(base, label=lab))
            recs.append(rec)
        # cặp bị loại (bản gốc trượt vector) và cặp lỗi harness, để thử mẫu số
        recs.append(dict(key=f'{CM.SET}/{kind}/Xfake/excluded_case/kimi', set=CM.SET, kind=kind, system='kimi', bundle='Xfake',
                         case='excluded_case', hcase='excluded_case', mutants=[], base_vector_fails=['v1'],
                         excluded='bản gốc không pass hết vector gốc'))
        with open(f'{d}/mutants-{kind}.jsonl', 'w') as f:
            for r in recs: f.write(json.dumps(r, ensure_ascii=False) + '\n')
            f.write(json.dumps(dict(key=f'{CM.SET}/{kind}/Xfake/err_case/kimi#error', set=CM.SET, kind=kind, system='kimi', bundle='Xfake',
                                    case='err_case', hcase='err_case', status='harness_error', error='fixture'), ensure_ascii=False) + '\n')
        CM.write_jsonl(f'{d}/identity-{kind}.jsonl', MU.identity_rows([r for r in recs if r.get('status') != 'harness_error']))
        CM.dump_json(f'{d}/manifest.json', dict(repo_commit='fixture', params=dict(cmd='mutants-gen', set=CM.SET, kind=kind,
                     pairs=[r['key'] for r in recs] + [f'{CM.SET}/{kind}/Xfake/err_case/kimi'])))
    # bất đồng có chủ đích: (a) 2/3 ở hai dòng; (b) ba nhãn khác nhau ở một dòng; (c) lượt 3 thiếu một dòng; (d) alias tiếng Việt
    L1, L2, L3 = labels[1], labels[2], labels[3]
    idx = {r['key']: i for i, r in enumerate(L1)}
    ks = sorted(idx)
    flip = {'EQ': 'NE', 'NE': 'EQ', 'EQ-UB': 'EQ', 'Không xác định': 'NE', 'DEAD': 'EQ', 'EQ-ENV': 'EQ'}
    L2[idx[ks[0]]] = dict(L2[idx[ks[0]]], label=flip[L1[idx[ks[0]]]['label']], confidence='trung bình')
    L3[idx[ks[1]]] = dict(L3[idx[ks[1]]], label=flip[L1[idx[ks[1]]]['label']])
    L2[idx[ks[2]]] = dict(L2[idx[ks[2]]], label='EQ-ENV'); L3[idx[ks[2]]] = dict(L3[idx[ks[2]]], label='không xác định')
    if L1[idx[ks[2]]]['label'] in ('EQ-ENV', 'Không xác định'): L1[idx[ks[2]]] = dict(L1[idx[ks[2]]], label='EQ')
    del L3[idx[ks[3]]]
    for i, L in labels.items():
        CM.write_jsonl(f'{a.out}/labels/pass{i}/shard-all.labels.jsonl', L)
    print(json.dumps({k: len(v) for k, v in labels.items()}), 'nhãn giả mỗi lượt')


if __name__ == '__main__':
    main()
