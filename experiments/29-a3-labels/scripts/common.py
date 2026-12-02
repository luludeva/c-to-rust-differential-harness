"""Hàm dùng chung cho exp 29 (nhãn tương đương bộ A3 a3-seed2, Q5 (b)).

Mọi quy tắc chọn mutant và kiểm nhãn gọi thẳng `harness.sweep` (gen_pairs, mutant_key, LABELS, LABEL_ALIASES, load_labels,
check_labels), để file nhãn sinh ra đúng thứ job a3-control kiểm. Đặt CORPUS trước khi import harness (harness.config đọc lúc import)."""
import glob, hashlib, json, os, sys, unicodedata

REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..', '..'))
EXP = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
SET = 'a3-seed2'
KINDS = ('exe', 'lib')
CONF = {'cao': 'cao', 'trung bình': 'trung bình', 'trung binh': 'trung bình', 'thấp': 'thấp', 'thap': 'thấp',
        'high': 'cao', 'medium': 'trung bình', 'low': 'thấp'}


def init(corpus=None):
    if corpus: os.environ['CORPUS'] = os.path.abspath(corpus)
    if REPO not in sys.path: sys.path.insert(0, REPO)


def sweep():
    init()
    from harness import sweep as S
    return S


def sha256_file(p):
    h = hashlib.sha256()
    with open(p, 'rb') as f:
        for b in iter(lambda: f.read(1 << 20), b''): h.update(b)
    return h.hexdigest()


def read_jsonl(p):
    with open(p, encoding='utf-8') as f:
        return [json.loads(l) for l in f if l.strip()]


def write_jsonl(p, rows):
    os.makedirs(os.path.dirname(os.path.abspath(p)), exist_ok=True)
    with open(p, 'w', encoding='utf-8') as f:
        for r in rows: f.write(json.dumps(r, ensure_ascii=False, sort_keys=True) + '\n')


def dump_json(p, obj):
    os.makedirs(os.path.dirname(os.path.abspath(p)), exist_ok=True)
    with open(p, 'w', encoding='utf-8') as f: json.dump(obj, f, indent=1, ensure_ascii=False, sort_keys=False)


def safe(key):
    return key.replace('/', '__')


def gen_dir(root, kind, set_name=SET):
    """Thư mục chứa mutants-<kind>.jsonl của bộ: nhận gốc nhánh results/mutants-gen đã fetch, ci-out/mutants-gen, thư mục bộ hoặc chính
    thư mục loại."""
    for d in (f'{root}/ci-out/mutants-gen/{set_name}/{kind}', f'{root}/mutants-gen/{set_name}/{kind}', f'{root}/{set_name}/{kind}',
              f'{root}/{kind}', root):
        if os.path.isfile(f'{d}/mutants-{kind}.jsonl'): return os.path.abspath(d)
    return None


def norm_label(x):
    """Nhãn chuẩn theo sweep.LABELS (alias 'không xác định' thành UNKNOWN, như sweep.load_labels); NFC trước khi so. Trả None nếu không
    hợp lệ."""
    S = sweep()
    s = unicodedata.normalize('NFC', str(x if x is not None else '')).strip()
    lab = S.LABEL_ALIASES.get(s.lower(), s)
    if lab.upper() in S.LABELS: lab = lab.upper()
    return lab if lab in S.LABELS else None


def norm_conf(x):
    s = unicodedata.normalize('NFC', str(x or '')).strip().lower()
    return CONF.get(s)


def needed(gp):
    """Mutant cần nhãn, đúng điều kiện của sweep.check_labels: build được và killed_by_vectors falsy. Gồm mutant mà runner không ra report
    vector (new_vector_fails None, sweep để riêng 'vector_unknown'): check_labels vẫn đòi nhãn cho chúng."""
    S = sweep(); out = []
    for pr in gp.values():
        for m in pr.get('mutants', []):
            if not m.get('built') or m.get('killed_by_vectors'): continue
            out.append((S.mutant_key(pr['key'], m['id']), pr, m))
    return out


def denominators(gp, ps_keys=None):
    """Mẫu số đầy đủ của bộ (nguyên tắc số liệu CLAUDE.md): cặp, cặp loại kèm lý do, mutant thử, build, vector bắt, vector không rõ, cần nhãn."""
    S = sweep(); c = dict(pairs=0, pairs_excluded=0, pairs_error=0, mutants_tried=0, built=0, not_built=0, killed_by_vectors=0,
                          vector_unknown=0, to_label=0)
    excl = []
    for k, pr in sorted(gp.items()):
        c['pairs'] += 1
        why = S.pair_exclusion(pr)
        if pr.get('excluded'): c['pairs_excluded'] += 1
        if pr.get('error') or pr.get('status') == 'harness_error': c['pairs_error'] += 1
        if why: excl.append(dict(pair=k, reason=why))
        for m in pr.get('mutants', []):
            c['mutants_tried'] += 1
            if not m.get('built'): c['not_built'] += 1; continue
            c['built'] += 1
            if m.get('killed_by_vectors'): c['killed_by_vectors'] += 1
            elif m.get('new_vector_fails') is None: c['vector_unknown'] += 1; c['to_label'] += 1
            else: c['to_label'] += 1
    missing = sorted(set(ps_keys or []) - set(gp)) if ps_keys is not None else None
    return dict(counts=c, excluded_or_unusable_pairs=excl, pairs_missing_from_gen=missing)


def pass_files(d):
    """File nhãn của một lượt: mọi `*.labels.jsonl` dưới thư mục lượt (nhật ký input `inputs/*.jsonl` không tính), hoặc chính file."""
    return sorted(glob.glob(f'{d}/**/*.labels.jsonl', recursive=True)) if os.path.isdir(d) else [d]
