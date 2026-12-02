#!/usr/bin/env python3
"""Sinh job lượt chính RQ1 sau Protocol Freeze (file mới; ci/make-shard-jobs.py giữ nguyên làm bản cũ).

Mỗi script `ci/jobs/rq1-main-<kind>-<i>of<n>.sh` chạy `python3 -m harness.main_run` với danh sách case tường minh (--cases), tag freeze
(biến FREEZE_TAG của script; rỗng thì nhánh config/freeze), L* đọc lúc chạy từ nhánh config/lstar (ci/main-run-env.sh mr_lstar) và đổi ra
số theo harness.sweep.LEVELS (memo W6: x1 exe 3000/10000, lib 200; x3 9000/30000, 600; x10 30000/100000, 2000), P_rep library từ
results/census-lib3 (bắt buộc). Mọi bản dịch của một case nằm trên một máy (ci/MULTI-RUNNER.md).

Danh sách case lấy từ pairs.prep_pairs(kind) lúc sinh; library phải sinh với HARNESS_P_REP_LIB_CENSUS, HARNESS_P_REP_LIB_RECHECK trỏ tới
census lần ba (script từ chối khi thiếu). Lúc chạy, harness.main_run từ chối case ngoài P_rep, và bước gộp (ci/jobs/metrics-main.sh) kiểm
đủ mọi case qua merge_shards --expect.

Cân tải: LPT theo mô hình chi phí ci/main_cost.py (số đo job rq1-timing-pilot, harness/data/exe-c-time.json, census run_secs dự phòng).
Số shard: nhỏ nhất là bội của --runners sao cho shard lớn nhất ở mức --level, song song --par, không vượt --max-hours (job tối đa 1.440
phút). In giờ ước tính mỗi shard ở x1, x3, x10.

Cách dùng: python3 ci/make-main-jobs.py --kind exe|lib|all --runners 1|2 [--level x10] [--par 3] [--max-hours 20] [--n N]
           [--timing DIR] [--dry-run]"""
import argparse, math, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.abspath(os.path.join(HERE, '..'))); sys.path.insert(0, HERE)
from harness import pairs as PR                                       # noqa: E402
import main_cost as MC                                                 # noqa: E402

TEMPLATE = '''#!/usr/bin/env bash
# Lượt chính RQ1, {kind}, shard {i}/{n} (sinh bởi ci/make-main-jobs.py; {ncase} case, {npair} bản dịch).
# Ước tính (ci/main_cost.py, song song {par}): {est}
# Chạy sau Protocol Freeze: đặt FREEZE_TAG dưới đây hoặc ghi nhánh config/freeze (ci-config/freeze.env); L* từ config/lstar.
set -euo pipefail
FREEZE_TAG="${{FREEZE_TAG:-}}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-main-{kind}-{i}of{n}"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_lstar "$ROOT/ci-in/sweep-a7" "$PROV"
{p_rep}BUDGET=$(mr_budget_args {kind} "$LSTAR_{KIND}"); echo "ngân sách {kind}: $BUDGET" | tee -a "$PROV"
mr_machine "$OUT" "$HOME/build/rq1-main"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
python3 -m harness.main_run --kind {kind} --out "$OUT" --freeze-tag "$FREEZE_TAG" $BUDGET --workers 6 --timeout 10 \\
  --cases {cases}
bash ci/auto-shutdown.sh
'''
P_REP = 'mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"\n'


def plan(kind, runners, level, par, max_hours, n=None, timing=None):
    if kind == 'lib' and not (os.environ.get('HARNESS_P_REP_LIB_CENSUS') and os.environ.get('HARNESS_P_REP_LIB_RECHECK')):
        raise SystemExit('library: đặt HARNESS_P_REP_LIB_CENSUS, HARNESS_P_REP_LIB_RECHECK trỏ tới census lần ba (results/census-lib3)')
    st = MC.pilot_stats(MC.load_timing(timing or MC.timing_from_git(repo=os.path.join(HERE, '..'))))
    ps = PR.prep_pairs(kind)
    ct = MC.load_ctime(os.path.join(HERE, '..', 'harness', 'data', 'exe-c-time.json'))
    cc = {L: MC.case_costs(kind, ps, st, L, ct) for L in MC.LEVELS}
    costs = {L: cc[L][0] for L in MC.LEVELS}; unit = {L: {k: v['unit'] for k, v in cc[L][1].items()} for L in MC.LEVELS}
    npair = {}
    for p in ps: k = (p['bundle'], p['tractor_case']); npair[k] = npair.get(k, 0) + 1
    if n is None:
        n = runners
        while True:
            bins = MC.lpt(costs[level], n)
            worst = max(MC.wall_hours(c, max(unit[level][k] for k in ks), par) for c, ks in bins if ks)
            if worst <= max_hours or n >= len(costs[level]): break
            n += runners
    bins = MC.lpt(costs[level], n)
    out = []
    for i, (c, ks) in enumerate(bins, 1):
        est = {L: round(MC.wall_hours(sum(costs[L][k] for k in ks), max(unit[L][k] for k in ks), par), 1) if ks else 0
               for L in MC.LEVELS}
        out.append(dict(i=i, n=n, cases=sorted(ks), npair=sum(npair[k] for k in ks), worker_hours={L: round(sum(costs[L][k] for k in ks) / 3600, 1) for L in MC.LEVELS},
                        wall_hours=est))
    return out, st


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--kind', choices=['exe', 'lib', 'all'], required=True)
    ap.add_argument('--runners', type=int, choices=[1, 2], default=1); ap.add_argument('--level', choices=MC.LEVELS, default='x10')
    ap.add_argument('--par', type=float, default=3.0, help='song song hiệu dụng giả định khi chọn số shard (pilot đo 1,6 đến 3,6)')
    ap.add_argument('--max-hours', type=float, default=20.0); ap.add_argument('--n', type=int)
    ap.add_argument('--timing', help='thư mục ci-out/rq1-timing-pilot (mặc định: git archive nhánh results đã fetch)')
    ap.add_argument('--dry-run', action='store_true')
    a = ap.parse_args()
    for kind in (['exe', 'lib'] if a.kind == 'all' else [a.kind]):
        shards, st = plan(kind, a.runners, a.level, a.par, a.max_hours, a.n, a.timing)
        print(f'== {kind}: {len(shards)} shard cho {a.runners} máy, chọn theo {a.level}, song song {a.par}, trần {a.max_hours} giờ '
              f'(e0 {st[kind]["e0"]:.4f} s, N_x10 {st[kind]["n_inputs"]["x10"]:.0f})')
        for s in shards:
            name = f'ci/jobs/rq1-main-{kind}-{s["i"]}of{s["n"]}.sh'
            est = ', '.join(f'{L} {s["wall_hours"][L]} giờ thực ({s["worker_hours"][L]} giờ công)' for L in MC.LEVELS)
            print(f'{name}: {len(s["cases"])} case, {s["npair"]} bản dịch; ước tính: {est}')
            if a.dry_run: continue
            open(os.path.join(HERE, '..', name), 'w').write(TEMPLATE.format(
                kind=kind, KIND=kind.upper(), i=s['i'], n=s['n'], ncase=len(s['cases']), npair=s['npair'], par=a.par, est=est,
                p_rep=P_REP if kind == 'lib' else '', cases=','.join(f'{b}/{c}' for b, c in s['cases'])))
            os.chmod(os.path.join(HERE, '..', name), 0o755)


if __name__ == '__main__':
    main()
