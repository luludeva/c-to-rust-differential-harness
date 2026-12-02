"""Sinh file nhãn cho job a3-control từ nhãn cuối (exp 29) và in sha256 cùng lệnh git để commit vào nhánh cấu hình `config/a3-labels`.

  python3 to_config.py --final MERGE/final.jsonl --tasks TASKS --out CFG [--set a3-seed2]
  python3 to_config.py --verify-ref REF --tasks TASKS [--set a3-seed2]      # sau khi commit: kiểm đúng như job (check_labels, --labels-commit)

Đầu ra: CFG/ci-config/labels-<set>-<kind>.jsonl cho cả exe và lib (job dừng khi thiếu một file, nên loại không có mutant nào cần nhãn vẫn
có file rỗng). Mỗi dòng: key (đúng sweep.mutant_key), label (sweep.LABELS), file, line, col, op, before, after (lấy từ identity của
mutants-gen), basis; sắp theo key, JSON sort_keys, UTF-8.
Kiểm trước khi in lệnh: `sweep.load_labels` đọc được; `sweep.check_labels` trên `gen_pairs` của mutants-gen (sha256 file nhãn, mọi mutant
build được mà vector không bắt có nhãn, danh tính khớp); riêng điều kiện khoá (`labels_locked`) chưa thể đạt trước khi commit nên được
bỏ ở bước này và kiểm lại bằng `--verify-ref` (gọi check_labels với commit 'REF:ci-config/...', đúng như ci/jobs/a3-control.sh)."""
import argparse, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common as CM

FIELDS = ('file', 'line', 'col', 'op', 'before', 'after')


def cfg_name(set_name, kind): return f'ci-config/labels-{set_name}-{kind}.jsonl'


def gen_pairs_of(man, kind, set_name):
    S = CM.sweep()
    return S.gen_pairs(man['kinds'][kind]['gen_dir'], set_name, kind)


def check(path, kind, man, set_name, commit=None):
    S = CM.sweep()
    gp = gen_pairs_of(man, kind, set_name)
    sha = CM.sha256_file(path)
    if commit is None:
        real = S.labels_locked
        S.labels_locked = lambda p, c=None: True          # chỉ ở bước trước commit; --verify-ref kiểm khoá thật
        try: labs = S.check_labels(path, sha, gp, kind)
        finally: S.labels_locked = real
    else:
        labs = S.check_labels(path, sha, gp, kind, commit)
    return sha, labs


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument('--final'); ap.add_argument('--tasks', required=True); ap.add_argument('--out')
    ap.add_argument('--set', default=CM.SET); ap.add_argument('--verify-ref', help='commit hoặc ref của config/a3-labels trong repo này')
    ap.add_argument('--corpus', default=os.environ.get('CORPUS', os.path.expanduser('~/corpus')))
    ap.add_argument('--wt', default='/tmp/cfg-a3-labels', help='thư mục worktree tạm trong lệnh git in ra')
    a = ap.parse_args(argv)
    CM.init(a.corpus)
    man = json.load(open(f'{a.tasks}/manifest.json', encoding='utf-8'))
    for kind, k in man['kinds'].items():
        for f in ('mutants_file', 'identity_file'):
            if CM.sha256_file(k[f]) != k[f.replace('_file', '_sha256')]: raise SystemExit(f'{k[f]} đổi sau khi dựng task: dừng')
    if a.verify_ref:
        S = CM.sweep()
        for kind in CM.KINDS:
            if kind not in man['kinds']: raise SystemExit(f'task thiếu loại {kind}')
            import subprocess, tempfile
            b = subprocess.run(['git', '-C', CM.REPO, 'show', f'{a.verify_ref}:{cfg_name(a.set, kind)}'], capture_output=True)
            if b.returncode: raise SystemExit(f'không đọc được {a.verify_ref}:{cfg_name(a.set, kind)} (fetch nhánh config/a3-labels trước)')
            with tempfile.NamedTemporaryFile('wb', suffix='.jsonl', delete=False) as t: t.write(b.stdout)
            sha, labs = check(t.name, kind, man, a.set, f'{a.verify_ref}:{cfg_name(a.set, kind)}')
            print(json.dumps(dict(kind=kind, ref=a.verify_ref, sha256=sha, n_labels=len(labs), check_labels='đạt'), ensure_ascii=False))
            os.unlink(t.name)
        return
    if not (a.final and a.out): raise SystemExit('cần --final và --out')
    if os.path.exists(f'{a.out}/ci-config') and os.listdir(f'{a.out}/ci-config'): raise SystemExit(f'{a.out}/ci-config đã có file: dùng thư mục mới')
    fin = {}
    for r in CM.read_jsonl(a.final):
        lab = CM.norm_label(r.get('label'))
        if lab is None or r['key'] in fin: raise SystemExit(f"final: nhãn không hợp lệ hoặc trùng khoá ở {r.get('key')}")
        fin[r['key']] = dict(r, label=lab)
    ident = {}
    for kind, k in man['kinds'].items():
        for r in CM.read_jsonl(k['identity_file']): ident[r['key']] = r
    out = {}
    for kind in CM.KINDS:
        if kind not in man['kinds']: raise SystemExit(f'task thiếu loại {kind}: job a3-control cần cả exe và lib')
        need = [key for key, _, _ in CM.needed(gen_pairs_of(man, kind, a.set))]
        miss = [k for k in need if k not in fin]
        if miss: raise SystemExit(f'{kind}: {len(miss)} mutant cần nhãn chưa có trong final (vd {miss[:3]})')
        rows = [dict(key=k, label=fin[k]['label'], basis=fin[k].get('basis'), **{f: ident[k].get(f) for f in FIELDS}) for k in sorted(need)]
        extra = [k for k in fin if k.startswith(f'{a.set}/{kind}/') and k not in set(need)]
        if extra: raise SystemExit(f'{kind}: final có {len(extra)} khoá không cần nhãn (vd {extra[:3]})')
        p = f'{a.out}/{cfg_name(a.set, kind)}'
        CM.write_jsonl(p, rows)
        sha, labs = check(p, kind, man, a.set)
        out[kind] = dict(path=os.path.abspath(p), sha256=sha, n=len(rows), labels=dict(__import__('collections').Counter(r['label'] for r in rows)))
    left = [k for k in fin if not any(k.startswith(f'{a.set}/{kind}/') for kind in CM.KINDS)]
    if left: raise SystemExit(f'final có khoá ngoài bộ {a.set}: {left[:3]}')
    CM.dump_json(f'{a.out}/config-sha256.json', dict(final=os.path.abspath(a.final), final_sha256=CM.sha256_file(a.final), files=out))
    print(json.dumps(out, ensure_ascii=False, indent=1))
    cfg = os.path.abspath(a.out); wt = a.wt
    files = ' '.join(cfg_name(a.set, k) for k in CM.KINDS)
    print(f"""
# Lệnh commit vào nhánh mồ côi config/a3-labels (chỉ có ci-config/). Chạy từ bản sao có quyền push, sau khi duyệt.
# Nhánh chưa có trên origin:
git -C {CM.REPO} worktree add --detach {wt} && git -C {wt} switch --orphan config/a3-labels
# Nhánh đã có (lần gán lại, vd bộ seed 3 theo Q12 (b)): thay dòng trên bằng
#   git -C {CM.REPO} fetch origin config/a3-labels && git -C {CM.REPO} worktree add {wt} -B config/a3-labels FETCH_HEAD
mkdir -p {wt}/ci-config && cp {cfg}/ci-config/labels-{a.set}-*.jsonl {wt}/ci-config/
(cd {wt} && sha256sum {files})      # phải bằng sha256 in ở trên
git -C {wt} add -- ci-config
git -C {wt} -c user.name="luludeva" -c user.email="ducle7531@gmail.com" commit -m "Nhãn tương đương A3 {a.set} (exp 29)" -- ci-config
git -C {wt} push -u origin config/a3-labels
git -C {wt} ls-remote origin refs/heads/config/a3-labels
# Kiểm như job: python3 {os.path.abspath(__file__)} --verify-ref origin/config/a3-labels --tasks {os.path.abspath(a.tasks)}
#   (trước đó: git -C {CM.REPO} fetch origin +refs/heads/config/a3-labels:refs/remotes/origin/config/a3-labels)
git -C {CM.REPO} worktree remove {wt}""")


if __name__ == '__main__':
    main()
