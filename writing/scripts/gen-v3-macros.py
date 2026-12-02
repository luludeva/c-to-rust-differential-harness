#!/usr/bin/env python3
"""Sinh writing/generated/v3-numbers.tex: các số dẫn xuất mà bản v3 (writing/v3/) dùng cho RQ3 và Chương 5.
Mọi con số đi qua file sinh; văn không tính số trong LaTeX.

Đầu vào là hai file macro đã sinh, không đọc lại dữ liệu thí nghiệm:
  - generated/rq-numbers.tex       (gen-rq-macros.py): P0, P_acc, L_P, L_R, khoảng RQ3 theo công thức gốc, nguyên nhân hao hụt
  - generated/sanbound-numbers.tex (gen-sanbound-macros.py, exp 38): cận trên khi 36 bản RQ2 executable không thể thành F
  - generated/census-numbers.tex   (gen-census-macros.py): số case và số cặp theo loại, để tính cột Total của Bảng 3.1
  - experiments/41-lp-star/results/lp-star-{exe,lib}.json (exp 41): acceptance thiếu seed đã có retained divergence (L_P \\ L_P*), theo hệ

Định nghĩa:
  L_R*  = L_R trừ các quyết định từ chối đã có vector trượt khác C ở mọi lượt (executable: rqSanBoundKMaxExeAllNum; library: 0)
  E_P   = acceptance trong L_P đã có retained divergence trên seed hoàn tất (exp 41); L_P* = L_P - E_P
  s_up  = (|P_acc| - D - E_P + F + L_R*) / |P0|; điểm xuất phát: executable rqSanBoundSRHiKZero*, library rqSRHi*; rồi trừ E_P theo hệ
  open  = L_P* + L_R*           (quyết định còn mở, tử số của độ rộng khoảng)
  loss  = L_P + L_R             (quyết định không có kết quả, tổng của bảng nguyên nhân)
  width = 100 * open / |P0|
  decrease_min = 100 * (|P_acc| - s_up_num) / |P0|;  decrease_max = 100 * (|P_acc| - s_low_num) / |P0|
  unfinished = thiếu seed + thiếu record ở nhánh chấp nhận
Chạy: python3 writing/scripts/gen-v3-macros.py   (từ gốc repo hoặc từ writing/)"""
import json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
GEN = os.path.join(HERE, '..', 'generated')
OUT = os.path.join(GEN, 'v3-numbers.tex')
SYSTEMS = ['', 'Kiro', 'Claude', 'Codex', 'CTwoRust', 'Laertes', 'CTwoSaferRust', 'SmartCTwoRust', 'Kimi', 'GptFive', 'Gemini']
HARVEST = {'Kiro': 'kiro', 'Claude': 'claude', 'Codex': 'codex-gpt54', 'CTwoRust': 'c2rust', 'Laertes': 'laertes',
           'CTwoSaferRust': 'c2saferrust', 'SmartCTwoRust': 'smartc2rust', 'Kimi': 'kimi', 'GptFive': 'gpt-5.4',
           'Gemini': 'gemini-3.1-pro-preview'}
EXP41 = os.path.join(HERE, '..', '..', 'experiments', '41-lp-star', 'results')


def load(name):
    d = {}
    for m in re.finditer(r'\\rqSet\{(\w+)\}\{([^}]*)\}', open(os.path.join(GEN, name), encoding='utf-8').read()):
        d[m.group(1)] = m.group(2)
    return d


def pct(num, den):
    n, d = num, den
    return str((__import__('decimal').Decimal(str(100 * n)) / __import__('decimal').Decimal(str(d))).quantize(__import__('decimal').Decimal('0.1'), rounding=__import__('decimal').ROUND_HALF_UP))  # nửa lên


def main():
    rq, sb = load('rq-numbers.tex'), load('sanbound-numbers.tex')
    I = lambda k: int(rq[k])
    out = {}
    # đầu trên chặt theo hệ: mặc định bằng công thức gốc; executable của codex-gpt54 và tổng executable lấy từ exp 38
    for kind in ('Exe', 'Lib'):
        for s in SYSTEMS:
            out[f'rqSRUp{kind}All{s}Pct'] = rq[f'rqSRHi{kind}All{s}Pct']
            out[f'rqSRUp{kind}All{s}Num'] = rq[f'rqSRHi{kind}All{s}Num']
    for s in ('', 'Codex'):
        out[f'rqSRUpExeAll{s}Pct'] = sb[f'rqSanBoundSRHiKZeroExeAll{s}Pct']
        out[f'rqSRUpExeAll{s}Num'] = sb[f'rqSanBoundSRHiKZeroExeAll{s}Num']
    excluded = {'Exe': int(sb['rqSanBoundKMaxExeAllNum']), 'Lib': 0}
    # exp 41: trừ E_P theo hệ khỏi đầu trên; giữ đầu trên khi bỏ chặt L_R* (cho câu 'nếu tính các rejection SPHINCS+')
    ep = {}
    for kind in ('Exe', 'Lib'):
        by = json.load(open(os.path.join(EXP41, f'lp-star-{kind.lower()}.json'), encoding='utf-8'))['retained_by_system']
        assert set(by) <= set(HARVEST.values()), by
        ep[kind] = {s: by.get(HARVEST[s], 0) for s in SYSTEMS if s}
        ep[kind][''] = sum(by.values())
        for s in SYSTEMS:
            p0s = I(f'rqPzero{kind}All{s}Num')
            num = int(out[f'rqSRUp{kind}All{s}Num']) - ep[kind][s]
            out[f'rqSRUp{kind}All{s}Num'] = str(num)
            out[f'rqSRUp{kind}All{s}Pct'] = pct(num, p0s)
            out[f'rqSRUp{kind}All{s}Den'] = str(p0s)
            if kind == 'Exe' and s in ('', 'Codex'):
                # đầu trên khi tính cả các rejection có vector khác C như có thể unsupported (bỏ chặt L_R*, giữ E_P)
                loose = int(rq[f'rqSRHi{kind}All{s}Num']) - ep[kind][s]
                out[f'rqSRUpNoLrStar{kind}All{s}Num'] = str(loose)
                out[f'rqSRUpNoLrStar{kind}All{s}Pct'] = pct(loose, p0s)
        out[f'rqLpStarRet{kind}AllNum'] = str(ep[kind][''])
    for kind in ('Exe', 'Lib'):
        p0, pacc, lp, lr = I(f'rqPzero{kind}AllNum'), I(f'rqPacc{kind}AllNum'), I(f'rqLp{kind}AllNum'), I(f'rqLr{kind}AllNum')
        up, lo = int(out[f'rqSRUp{kind}AllNum']), I(f'rqSRLo{kind}AllNum')
        opened = lp - ep[kind][''] + lr - excluded[kind]
        out[f'rqLpStar{kind}AllNum'] = str(lp - ep[kind][''])
        d, pacc_ = I(f'rqFP{kind}AllNum'), I(f'rqPacc{kind}AllNum')
        out[f'rqFPBoundLoTight{kind}AllNum'] = str(d + ep[kind][''])
        out[f'rqFPBoundLoTight{kind}AllDen'] = str(pacc_)
        out[f'rqFPBoundLoTight{kind}AllPct'] = pct(d + ep[kind][''], pacc_)
        out[f'rqLossTotal{kind}AllNum'] = str(lp + lr)
        out[f'rqOpen{kind}AllNum'] = str(opened)
        out[f'rqLrStar{kind}AllNum'] = str(lr - excluded[kind])
        out[f'rqSRWidthTight{kind}AllPct'] = pct(opened, p0)
        out[f'rqSRDecrMin{kind}AllPct'] = pct(pacc - up, p0)
        out[f'rqSRDecrMax{kind}AllPct'] = pct(pacc - lo, p0)
        out[f'rqUnfinished{kind}AllNum'] = str(I(f'rqLeaveMissingSeed{kind}AllNum') + I(f'rqLeaveMissingRecord{kind}AllNum'))
        out[f'rqUnfinishedOpen{kind}AllNum'] = str(int(out[f'rqUnfinished{kind}AllNum']) - ep[kind][''])
        assert ep[kind][''] <= I(f'rqLeaveMissingSeed{kind}AllNum'), kind
        # kiểm nhất quán: độ rộng tính từ số đếm phải bằng hiệu hai đầu khoảng (số đếm), và đầu trên không vượt công thức gốc
        assert up - lo == opened, (kind, up, lo, opened)
        assert up <= I(f'rqSRHi{kind}AllNum'), kind
    assert int(out['rqOpenLibAllNum']) == I('rqLpLibAllNum') + I('rqLrLibAllNum') - ep['Lib'][''], 'library: L_R* = L_R'
    # RQ1 executable: tách nhóm case không đọc input
    ptest, d, ins_p, ins_d = I('rqPtestExeAllNum'), I('rqFPExeAllNum'), I('rqInsensExeAllDen'), I('rqInsensExeAllNum')
    out['rqInsensPtestExeAllNum'] = str(ins_p)
    out['rqInsensDExeAllNum'] = str(ins_d)
    out['rqSensFPExeAllNum'] = str(d - ins_d)
    out['rqSensFPExeAllDen'] = str(ptest - ins_p)
    out['rqSensFPExeAllPct'] = pct(d - ins_d, ptest - ins_p)
    # Phụ lục A, mục gán nhãn có hỗ trợ của model: số mục và số mục ba lượt cùng nhãn, đọc thẳng từ file nhãn của từng exp
    X = os.path.join(HERE, '..', '..', 'experiments')
    def merged(*fs):
        rows = [json.loads(l) for f in fs for l in open(os.path.join(X, f), encoding='utf-8')]
        return len(rows), sum(bool(r.get('agree')) for r in rows)
    lab = {'Insp': merged('31-r9-check/results/labels-merged.jsonl', '32-robustness-s0/results/r9ext/labels-merged.jsonl'),
           'RqTwo': merged('34-rq2-check/results/labels-merged.jsonl')}
    b3 = json.load(open(os.path.join(X, '32-robustness-s0/results/b3/merged.json'), encoding='utf-8'))
    lab['Theme'] = (len(b3), sum(bool(x['agree']) for x in b3))
    P = [{(r['kind'], r['path'], r['bundle'], r['case'], r['system']): r['group']
          for r in map(json.loads, open(os.path.join(X, f'33-nonrep-evidence/results/labels/pass-{i}.jsonl'), encoding='utf-8'))}
         for i in (1, 2, 3)]
    assert all(set(p) == set(P[0]) for p in P)
    lab['Nonrep'] = (len(P[0]), sum(len({p[k] for p in P}) == 1 for k in P[0]))
    for k, (n, a) in lab.items():
        out[f'rqLab{k}N'] = str(n); out[f'rqLab{k}Agree'] = str(a)
    # Thành phần của mục kiểm false evidence, số mục tác giả xem tay và số mục tác giả đặt nhãn khác.
    # Xem tay: cờ to_le (bất đồng, R18 c2rust, mẫu kiểm ngẫu nhiên của exp 31) cộng hàng đợi le-queue.json của exp 32 (kiểm ngẫu nhiên,
    # đồng thuận unclear, bất đồng), hợp với các mục có khoá override trong le-decisions.json (mục tác giả đặt nhãn khác).
    part, hand, over, c2, seen = {}, 0, 0, set(), set()
    for d in ('31-r9-check/results', '32-robustness-s0/results/r9ext'):
        rows = [json.loads(l) for l in open(os.path.join(X, d, 'labels-merged.jsonl'), encoding='utf-8')]
        for r in rows:
            part[(r['part'].rstrip('ext'), r['kind'])] = part.get((r['part'].rstrip('ext'), r['kind']), 0) + 1
            if r['part'] == 'R18':
                c2.add(r['slot'].rsplit('/', 1)[0])
        ids = {r['id'] for r in rows if r.get('to_le')}
        q = os.path.join(X, d, 'le-queue.json')
        if os.path.exists(q):
            for v in json.load(open(q, encoding='utf-8')).values():
                ids |= set(v)
        ov = set(json.load(open(os.path.join(X, d, 'le-decisions.json'), encoding='utf-8'))['override'])
        seen |= {(d[:2], i) for i in ids | ov}; over += len(ov)
    # exp 43: tác giả xem tay 88 mục đồng thuận còn lại. Dùng câu khác thật (q1), do harness (q3), lớp (cls); cột ub không dùng.
    rev43 = [json.loads(l) for l in open(os.path.join(X, '43-r9-full-review', 'results', 'review-88.jsonl'), encoding='utf-8')]
    seen |= {(r['src'], r['id']) for r in rev43}
    hand = len(seen)
    assert sum(part.values()) == lab['Insp'][0] and hand == lab['Insp'][0], (hand, lab['Insp'][0])
    src_rows = {}
    for d in ('31-r9-check/results', '32-robustness-s0/results/r9ext'):
        for l in open(os.path.join(X, d, 'labels-merged.jsonl'), encoding='utf-8'):
            r = json.loads(l); src_rows[(d[:2], r['id'])] = r
    disagree43 = sum(r['q1'] != src_rows[(r['src'], r['id'])]['labels'][0]['q1'] or r['q3'] != src_rows[(r['src'], r['id'])]['labels'][0]['q3']
                     or r['cls'] != 'right' for r in rev43)
    assert disagree43 == 0, disagree43  # nếu khác 0 phải phân loại vào số đổi nhãn bên dưới
    out['rqLabInspRNineExeN'] = str(part[('R9', 'exe')]); out['rqLabInspRNineLibN'] = str(part[('R9', 'lib')])
    out['rqLabInspCTwoRustN'] = str(part[('R18', 'exe')] + part[('R18', 'lib')]); out['rqInspCTwoRustTransN'] = str(len(c2))
    out['rqLabInspHandN'] = str(hand)
    # Retained divergence ngoài case thiết kế quanh UB, implementation-defined, unspecified (nhãn exp 32 b3)
    rb = load('robust-numbers.tex')
    for K, den in (('Exe', int(rq['rqFPExeAllDen'])), ('Lib', int(rq['rqFPLibAllDen']))):
        n = int(rb[f'rqBThreeDNo{K}AllNum'])
        out[f'rqBThreeDNo{K}AllDen'] = str(den); out[f'rqBThreeDNo{K}AllPct'] = pct(n, den)
    # Quyết định công bố đếm trên mọi case (gồm pilot) so với tổng pass Schesch và Ernst báo

    PAPER = {'kiro': 325, 'claude': 319, 'codex-gpt54': 244, 'c2rust': 204, 'laertes': 201, 'c2saferrust': 154,
             'smartc2rust': 40, 'gpt-5.4': 154, 'kimi': 118, 'gemini-3.1-pro-preview': 156}
    npass, cases = {s: 0 for s in PAPER}, set()
    for line in open(os.path.join(X, '02-harvest-repro', 'data', 'pub-decision-exe.tsv'), encoding='utf-8').read().splitlines()[1:]:
        f = line.split('\t'); cases.add((f[0], f[1])); npass[f[3]] += f[5] == 'true'
    for line in open(os.path.join(X, '06-library-census', 'results', 'census-lib.jsonl'), encoding='utf-8'):
        r = json.loads(line); cases.add((r['bundle'], r['tractor_case'])); npass[r['system']] += bool(r.get('pub_passed'))
    out['rqPubCasesN'] = str(len(cases)); out['rqPubSysN'] = str(len(PAPER))
    out['rqPubMatchSysN'] = str(sum(npass[s] == PAPER[s] for s in PAPER))
    assert out['rqPubMatchSysN'] == out['rqPubSysN'], {s: (npass[s], PAPER[s]) for s in PAPER}
    # Phụ lục A, mục pilot: job sweep-a7, bản sao ở exp 42.
    # c = số mutant sống sót qua vector mà input sinh bắt; mẫu số = mutant a7-seed1 sống sót qua vector (to_label).
    A7 = os.path.join(X, '42-sweep-a7', 'results')
    sel = open(os.path.join(A7, 'select.md'), encoding='utf-8').read()
    summ = open(os.path.join(A7, 'mutants-gen-summary.txt'), encoding='utf-8').read()
    for K, k in (('Exe', 'exe'), ('Lib', 'lib')):
        c = __import__('ast').literal_eval(re.search(rf'- {k}: .*?c = (\{{[^}}]*\}})', sel).group(1))
        out[f'pilotMut{K}One'], out[f'pilotMut{K}Three'], out[f'pilotMut{K}Ten'] = str(c['x1']), str(c['x3']), str(c['x10'])
        blk = summ.split(f'== a7-seed1 {k}:')[1]
        out[f'pilotMut{K}N'] = re.search(r"'to_label': (\d+)", blk).group(1)
    # Đổi nhãn so với đa số ba lượt, theo chiều; độ nhạy của tỉ lệ library; C2Rust có UB phía C.
    def wil_hi(k, n, z=1.96):
        p = k / n; d = 1 + z * z / n
        return f'{100 * (p + z * z / (2 * n) + z * ((p * (1 - p) / n + z * z / (4 * n * n)) ** 0.5)) / d:.1f}'
    chg = cls = uncl = flip = lib_auth = 0
    for d in ('31-r9-check/results', '32-robustness-s0/results/r9ext'):
        rows = {json.loads(l)['id']: json.loads(l) for l in open(os.path.join(X, d, 'labels-merged.jsonl'), encoding='utf-8')}
        for k, ov in json.load(open(os.path.join(X, d, 'le-decisions.json'), encoding='utf-8'))['override'].items():
            labs = rows[k]['labels']
            maj = {q: max({x[q] for x in labs}, key=[x[q] for x in labs].count) for q in ov}
            ch = [q for q in ov if ov[q] != maj[q]]
            if not ch: continue
            chg += 1
            if ch == ['q2']: cls += 1
            elif all(maj[q] == 'unclear' for q in ch if q != 'q2'): uncl += 1
            else: flip += 1
            if rows[k]['kind'] == 'lib' and rows[k]['part'].startswith('R9') and any(maj[q] == 'unclear' for q in ch if q != 'q2'): lib_auth += 1
    out['rqLabInspChangedN'], out['rqLabInspChangedClsN'], out['rqLabInspChangedUnclN'] = str(chg), str(cls), str(uncl)
    assert flip == 0, flip
    fl, fd = int(rb['rqRNineFalseLibNum']), int(rb['rqRNineFalseLibDen']); ln = int(rb['rqRNineLibN'])
    out['rqRNineLibAuthorDecidedN'] = str(lib_auth)
    out['rqRNineLibAltNum'], out['rqRNineLibAltDen'], out['rqRNineLibAltHi'] = str(fl), str(fd - lib_auth), wil_hi(fl, fd - lib_auth)
    worst = fl + (ln - fd) + lib_auth
    out['rqRNineLibWorstNum'], out['rqRNineLibWorstDen'], out['rqRNineLibWorstPct'] = str(worst), str(ln), pct(worst, ln)
    # Bản dịch C2Rust trong D mà divergence truy về UB phía C sanitizer không báo: case ghi ở experiments/31-r9-check/notes.md
    # (R18: 011_uninit_char_ptr, strcmp, strcpy, read_side_info; wcscat không).
    UB_CASES = ('011_uninit_char_ptr', 'strcmp', 'strcpy', 'read_side_info')
    out['rqInspCTwoRustUBTransN'] = str(sum(any(f"'{u}'" in s or f"'{u}_lib'" in s for u in UB_CASES) for s in c2))
    # cột Total của Bảng 3.1 (v3/03-methodology.tex): tổng executable và library
    cen = dict(re.findall(r'\\renewcommand\{\\(\w+)\}\{([^}]*)\}', open(os.path.join(GEN, 'census-numbers.tex'), encoding='utf-8').read()))
    for name, e, l in (('nTotalPilot', 'nExePilot', 'nLibPilot'), ('nTotalPrimary', 'nExePrimary', 'nLibPrimary'),
                       ('nTotalPzero', 'nExePzero', 'nLibPzero'), ('nTotalKimiMissing', 'nKimiMissingExe', 'nKimiMissingLib')):
        out[name] = str(int(cen[e]) + int(cen[l]))
    assert int(cen['nExeCases']) + int(cen['nLibCases']) == int(cen['nCorpusCases'])
    try:
        commit = subprocess.run(['git', 'rev-parse', 'HEAD'], cwd=HERE, capture_output=True, text=True).stdout.strip()
    except Exception:
        commit = '??'
    with open(OUT, 'w', encoding='utf-8') as f:
        f.write('% SINH TU DONG boi writing/scripts/gen-v3-macros.py. KHONG SUA TAY.\n')
        f.write(f'% Repo commit: {commit}. Nguon: generated/rq-numbers.tex, generated/sanbound-numbers.tex (exp 38), generated/census-numbers.tex, experiments/41-lp-star/results (exp 41).\n')
        f.write('% Dinh nghia: v3/03-methodology.tex muc ve khoang RQ3 (dau tren chat L_R*, L_P*).\n')
        f.write('\\providecommand{\\rqSet}[2]{\\expandafter\\def\\csname #1\\endcsname{#2}}\n')
        for k, v in out.items():
            f.write(f'\\rqSet{{{k}}}{{{v}}}\n')
    print(f'{len(out)} macro -> {os.path.relpath(OUT)}', file=sys.stderr)
    for k in ('rqSRUpExeAllPct', 'rqSRUpExeAllCodexPct', 'rqOpenExeAllNum', 'rqOpenLibAllNum', 'rqSRWidthTightExeAllPct',
              'rqSRDecrMinExeAllPct', 'rqSRDecrMaxExeAllPct', 'rqSRDecrMinLibAllPct', 'rqSRDecrMaxLibAllPct', 'rqUnfinishedExeAllNum'):
        print(f'  {k} = {out[k]}', file=sys.stderr)


if __name__ == '__main__':
    main()
