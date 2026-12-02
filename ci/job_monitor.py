#!/usr/bin/env python3
"""Monitor trung tâm cho job runner-jobs: cập nhật 1 giờ/lần, ngưỡng checkpoint cũ 2,5 giờ, cảnh báo qua GitHub issue, ngưỡng trễ 30%.
Chạy trong .github/workflows/job-monitor.yml trên GitHub-hosted runner (máy đo có chết thì monitor vẫn chạy). Chỉ đọc kết quả và API
GitHub; không đẩy job, không huỷ job, không đụng harness/.

Mỗi lần chạy:
  1. Liệt kê run của runner-jobs.yml đang chờ/đang chạy và run kết thúc trong LOOKBACK_H giờ.
  2. Job lượt chính (có ci-out/<job>/manifest.json trên nhánh results/<job>): tải bản ghi, cases.txt, heartbeat.txt, provenance.txt qua
     API contents, chạy ci/eta.py status, lịch sử cùng kind lấy từ các nhánh results/<HISTORY_GLOB>.
  3. Cập nhật một issue trạng thái (nhãn job-status): bảng mọi job, ETA p50/p90 giờ VN, độ tin cậy, đơn vị đang chạy. Trạng thái
     của monitor (mốc ETA lần đầu, issue cảnh báo đã mở) giữ trong comment ẩn của issue đó.
  4. Mở issue cảnh báo (nhãn job-alert, nhắc @OWNER), mỗi (run, loại, đơn vị) một issue:
       stale          checkpoint của job có heartbeat cũ hơn STALE_H giờ (máy chết, AWS khoá, heartbeat chết)
       stuck          đơn vị library đứng tiến độ qua hai heartbeat
       slow           đơn vị chạy quá p95 dự báo từ seed khác của cùng case
       harness-error  đơn vị lỗi harness trong lượt này (merge_shards sẽ dừng)
       slip           p50 thời gian còn lại cộng đã chạy vượt mốc lần đầu quá SLIP (mặc định 30%); nhắc lại khi trễ thêm 30% nữa
       cap            job đã chạy quá CAP_FRAC timeout-minutes của workflow
       publish-risk   workflow của run không có PAT (RESULTS_PUSH_TOKEN) mà đã chạy quá 22 giờ: Publish sẽ lỗi, cần salvage
       queued         run chờ quá QUEUED_H giờ (GitHub tự huỷ ở 24 giờ)
       failed         run kết thúc không thành công
     Cảnh báo stale/stuck/slow tự đóng kèm comment khi điều kiện hết. Các loại khác đóng tay.
  --dry-run: in ra thay vì ghi issue."""
import argparse, base64, datetime as dt, json, os, re, subprocess, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import eta as E

REPO = os.environ.get('GITHUB_REPOSITORY', 'luludeva/code-translation')
OWNER = os.environ.get('MONITOR_NOTIFY', 'luludeva')
HISTORY_GLOB = os.environ.get('MONITOR_HISTORY', 'rq1-main-')
LOOKBACK_H, STALE_H, QUEUED_H, SLIP, CAP_FRAC, PUBLISH_RISK_H = 26, 2.5, 12, 1.30, 0.85, 22
STATUS_LABEL, ALERT_LABEL = 'job-status', 'job-alert'
STATUS_TITLE = 'Trạng thái job (monitor tự cập nhật)'
AUTO_CLOSE = {'stale', 'stuck', 'slow'}
VN = dt.timezone(dt.timedelta(hours=7))


def gh(*args, input=None, check=True):
    p = subprocess.run(['gh', 'api', *args], capture_output=True, text=True, input=input)
    if check and p.returncode: raise RuntimeError(f'gh api {args[:3]}: {p.stderr.strip()[:300]}')
    return p.stdout if p.returncode == 0 else None


def gh_json(*args, **kw):
    out = gh(*args, **kw); return json.loads(out) if out else None


def raw(path, ref):
    return gh('-H', 'Accept: application/vnd.github.raw', f'repos/{REPO}/contents/{path}?ref={ref}', check=False)


def vn(s):
    if not s: return '?'
    return E.ts(s).astimezone(VN).strftime('%d/%m %H:%M')


def now_utc(): return dt.datetime.now(dt.timezone.utc)


def runs():
    out = []
    for st in ('queued', 'in_progress', 'waiting', 'pending'):
        d = gh_json(f'repos/{REPO}/actions/workflows/runner-jobs.yml/runs?status={st}&per_page=50')
        out += d['workflow_runs']
    since = (now_utc() - dt.timedelta(hours=LOOKBACK_H)).strftime('%Y-%m-%dT%H:%M:%SZ')
    d = gh_json(f'repos/{REPO}/actions/workflows/runner-jobs.yml/runs?status=completed&created=>={since}&per_page=50')
    out += d['workflow_runs']
    seen, uniq = set(), []
    for r in out:
        if r['id'] not in seen and (r.get('head_branch') or '').startswith('jobs/'): seen.add(r['id']); uniq.append(r)
    return uniq


def job_info(run):
    d = gh_json(f'repos/{REPO}/actions/runs/{run["id"]}/jobs')
    j = (d.get('jobs') or [{}])[0]
    return dict(runner=j.get('runner_name'), started=j.get('started_at'), status=j.get('status'),
                step=next((s['name'] for s in j.get('steps', []) if s['status'] == 'in_progress'), None))


def fetch_job_dir(job, tmp):
    """Tải các file nhỏ của ci-out/<job> trên nhánh results/<job>. Trả về (thư mục, giờ commit) hoặc (None, None)."""
    ref = f'results/{job}'
    c = gh_json(f'repos/{REPO}/commits/{ref}', check=False)
    if not c: return None, None
    d = os.path.join(tmp, job); os.makedirs(d, exist_ok=True); got = False
    for f in ('manifest.json', 'cases.txt', 'heartbeat.txt', 'provenance.txt', 'rq1-exe.jsonl', 'rq1-lib.jsonl'):
        t = raw(f'ci-out/{job}/{f}', ref)
        if t is not None:
            open(os.path.join(d, f), 'w').write(t); got = got or f == 'manifest.json'
    return (d if got else None), c['commit']['committer']['date']


def history_files(tmp, exclude):
    refs = gh_json(f'repos/{REPO}/git/matching-refs/heads/results/{HISTORY_GLOB}', check=False) or []
    files = []
    for r in refs:
        job = r['ref'].split('/', 3)[3]
        if job in exclude: continue
        for kind in ('exe', 'lib'):
            t = raw(f'ci-out/{job}/rq1-{kind}.jsonl', r['ref'].removeprefix('refs/heads/'))
            if t:
                p = os.path.join(tmp, f'hist-{job}-{kind}.jsonl'); open(p, 'w').write(t); files.append(p)
    return files


def wf_facts(sha, job):
    wf = raw('.github/workflows/runner-jobs.yml', sha) or ''
    m = re.search(r'timeout-minutes:\s*(\d+)', wf)
    sc = raw(f'ci/jobs/{job}.sh', sha) or ''
    est = re.search(r'x10 ([\d.]+) giờ thực', sc)
    return dict(timeout_min=int(m.group(1)) if m else 360, pat='RESULTS_PUSH_TOKEN' in wf, heartbeat='heartbeat.sh' in sc,
                script_est_h=float(est.group(1)) if est else None)


def load_state():
    iss = gh_json(f'repos/{REPO}/issues?labels={STATUS_LABEL}&state=open&per_page=5') or []
    if not iss: return None, {}
    i = iss[0]; m = re.search(r'<!-- monitor-state:([A-Za-z0-9+/=]+) -->', i.get('body') or '')
    st = json.loads(base64.b64decode(m.group(1))) if m else {}
    return i['number'], st


def ensure_labels():
    for name, color, desc in ((STATUS_LABEL, '0e8a16', 'Bảng trạng thái job do monitor cập nhật'),
                              (ALERT_LABEL, 'd93f0b', 'Cảnh báo job lệch ước tính, treo, chết')):
        gh('-X', 'POST', f'repos/{REPO}/labels', '-f', f'name={name}', '-f', f'color={color}', '-f', f'description={desc}', check=False)


def analyse(run, tmp, hist, state):
    job = run['head_branch'].removeprefix('jobs/'); ji = job_info(run); now = now_utc()
    row = dict(job=job, run=run['id'], status=run['status'], conclusion=run.get('conclusion'), runner=ji['runner'],
               started=ji['started'], step=ji['step'], url=run['html_url'])
    alerts = []
    if run['status'] != 'completed' and not ji['started']:
        waited = (now - E.ts(run['created_at'])).total_seconds() / 3600
        row['waited_h'] = round(waited, 1)
        if waited > QUEUED_H:
            alerts.append(dict(type='queued', key='', msg=f'{job} chờ runner {waited:.1f}h; GitHub tự huỷ run chờ quá 24h'))
        return row, alerts
    if run['status'] == 'completed':
        if run.get('conclusion') not in ('success', 'skipped'):
            alerts.append(dict(type='failed', key='', msg=f"{job} kết thúc {run.get('conclusion')}; xem log và nhánh results/{job}"))
        return row, alerts
    el = (now - E.ts(ji['started'])).total_seconds() / 3600
    wf = wf_facts(run['head_sha'], job); row.update(elapsed_h=round(el, 1), **wf)
    if el > CAP_FRAC * wf['timeout_min'] / 60:
        alerts.append(dict(type='cap', key='', msg=f"{job} đã chạy {el:.1f}h, gần trần {wf['timeout_min']} phút của workflow"))
    if not wf['pat'] and el > PUBLISH_RISK_H:
        alerts.append(dict(type='publish-risk', key='', msg=f'{job} chạy workflow không có PAT đã {el:.1f}h: GITHUB_TOKEN hết hạn ở 24h, '
                                                             'bước Publish sẽ lỗi; khi job kết thúc cần đẩy salvage/<job>/<nhãn máy>'))
    d, snap = fetch_job_dir(job, tmp)
    if not d:
        # chưa có nhánh results (job chưa từng đẩy checkpoint): ETA kế hoạch từ script của run, không quan sát được tiến độ
        sc = raw(f'ci/jobs/{job}.sh', run['head_sha'])
        if sc and '--kind' in sc and 'harness.main_run' in sc:
            p = os.path.join(tmp, f'{job}.sh'); open(p, 'w').write(sc)
            pl = E.plan(p, hist, iters=500, censored_file=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'eta-censored.tsv'))
            st0 = E.ts(ji['started'])
            row['eta'] = dict(done='?', total=pl['units'], eta_p50=E.iso(max(now, st0 + dt.timedelta(hours=pl['makespan_p50_h']))),
                              eta_p90=E.iso(max(now, st0 + dt.timedelta(hours=pl['makespan_p90_h']))), confidence='thấp',
                              source='CHƯA CÓ NHÁNH results: ETA kế hoạch từ script và lịch sử (eta.py plan), không thấy tiến độ thật',
                              queued=pl['units'], unknown_cases=pl['unknown_cases'], rem_p50_h='?', rem_p90_h='?', in_flight=[],
                              heavy_queued=pl['heavy'], notes=[], alerts=[])
        return row, alerts
    row['snapshot'] = snap
    if wf['heartbeat'] and el > STALE_H and (now - E.ts(snap)).total_seconds() / 3600 > STALE_H:
        alerts.append(dict(type='stale', key='', msg=f'{job}: checkpoint gần nhất {vn(snap)} (giờ VN), cũ hơn {STALE_H:g}h; máy chết, '
                                                     'AWS khoá hoặc heartbeat chết. Kiểm EC2 và log run.'))
    try:
        e = E.status(d, job, hist, now, E.ts(ji['started']), snapshot=E.ts(snap),
                     censored_file=os.path.join(os.path.dirname(os.path.abspath(__file__)), 'eta-censored.tsv'))
    except Exception as ex:                                    # không để một job hỏng làm hỏng cả bảng
        row['eta_error'] = str(ex)[:200]; return row, alerts
    row['eta'] = e
    alerts += e['alerts']
    base = state.setdefault('baseline', {}).setdefault(str(run['id']), dict(total_h=round(el + e['rem_p50_h'], 1), at=E.iso(now),
                                                                             confidence=e['confidence']))
    tot = el + e['rem_p50_h']; ratio = tot / base['total_h'] if base['total_h'] > 0 else 1.0
    row['slip'] = round(ratio, 2); row['baseline'] = base
    if ratio > SLIP:
        alerts.append(dict(type='slip', key='', ratio=ratio,
                           msg=f"{job}: tổng thời gian dự báo p50 {tot:.0f}h, gấp {ratio:.2f} lần mốc {base['total_h']:.0f}h "
                               f"(đo lúc {vn(base['at'])} VN, độ tin cậy lúc đó {base['confidence']}); xong p50 {vn(e['eta_p50'])}, "
                               f"p90 {vn(e['eta_p90'])} giờ VN"))
    return row, alerts


def render(rows, now):
    L = [f'Cập nhật {now.astimezone(VN).strftime("%d/%m %H:%M")} giờ VN bởi `ci/job_monitor.py` (1 giờ/lần). ETA '
         'sai số đo ở `ci/eta_backtest.py`. Độ tin cậy "thấp": phần lớn giờ công còn lại thuộc case chưa có seed nào xong, coi ETA là '
         'cận dưới thô.', '',
         '| Job | Máy | Trạng thái | Đã chạy | Xong/tổng | Xong p50 (VN) | Xong p90 (VN) | So mốc | Tin cậy |',
         '|---|---|---|---|---|---|---|---|---|']
    for r in rows:
        e = r.get('eta') or {}
        stt = r['status'] if r['status'] != 'completed' else f"xong: {r.get('conclusion')}"
        L.append(f"| [{r['job']}]({r['url']}) | {r.get('runner') or '-'} | {stt} | {r.get('elapsed_h', '-')}h | "
                 f"{str(e.get('done', '-')) + '/' + str(e.get('total', '-')) if e else '-'} | {vn(e.get('eta_p50')) if e else '-'} | "
                 f"{vn(e.get('eta_p90')) if e else '-'} | {('x' + str(r['slip'])) if 'slip' in r else '-'} | {e.get('confidence', '-')} |")
    for r in rows:
        e = r.get('eta')
        if not e: continue
        L += ['', f"### {r['job']}", f"Nguồn: {e['source']}; checkpoint {vn(r.get('snapshot'))} VN; {e['queued']} đơn vị chờ; "
              f"{e['unknown_cases']} case chưa có seed nào xong; còn lại p50 {e['rem_p50_h']}h, p90 {e['rem_p90_h']}h."]
        if r.get('script_est_h'): L.append(f"Ước tính trong script lúc sinh job (ci/main_cost.py, x10): {r['script_est_h']}h.")
        if e['in_flight']:
            L += ['', '| Đang chạy | Đã chạy | Tiến độ | Còn p50 | Còn p90 | Căn cứ |', '|---|---|---|---|---|---|']
            L += [f"| `{u['key']}` | {u['elapsed_h']}h | {u['progress'] or '-'} | {u['rem_p50_h']}h | {u['rem_p90_h']}h | {u['basis']} |"
                  for u in e['in_flight']]
        if e['heavy_queued']:
            L.append('Nặng nhất đang chờ: ' + ', '.join(f"`{u['key']}` {u['p50_h']}h" for u in e['heavy_queued'][:5]))
        for n in e['notes']: L.append(f'Lưu ý: {n}')
    return '\n'.join(L)


def main():
    ap = argparse.ArgumentParser(); ap.add_argument('--dry-run', action='store_true'); a = ap.parse_args()
    now = now_utc()
    if not a.dry_run: ensure_labels()
    num, state = load_state()
    state.setdefault('alerts', {})
    rr = runs()
    with tempfile.TemporaryDirectory() as tmp:
        active = {r['head_branch'].removeprefix('jobs/') for r in rr}
        hist = history_files(tmp, exclude=set())
        rows, alerts = [], []
        for r in sorted(rr, key=lambda r: r['head_branch']):
            # lịch sử cho một job: mọi nhánh trừ chính nó (bản ghi của nó đã có trong thư mục job)
            h = [f for f in hist if f"hist-{r['head_branch'].removeprefix('jobs/')}-" not in os.path.basename(f)]
            row, al = analyse(r, tmp, h, state)
            rows.append(row); alerts += [dict(x, job=row['job'], run=row['run'], url=row['url']) for x in al]
    body = render(rows, now)
    # cảnh báo: mở mới, nhắc lại slip khi trễ thêm 30%, tự đóng stale/stuck/slow khi hết
    live = set()
    for x in alerts:
        k = f"{x['run']}|{x['type']}|{x.get('key', '')}"; live.add(k)
        old = state['alerts'].get(k)
        title = f"[{x['job']}] {x['type']}" + (f": {x['key']}" if x.get('key') else '') + f" (run {x['run']})"
        text = f"{x['msg']}\n\nRun: {x['url']}\n\n@{OWNER}"
        if old and old.get('open'):
            if x['type'] == 'slip' and x.get('ratio', 0) > old.get('ratio', 0) * SLIP:
                print('NHẮC', title); old['ratio'] = x['ratio']
                if not a.dry_run: gh('-X', 'POST', f"repos/{REPO}/issues/{old['n']}/comments", '-f', f'body=Trễ thêm: {text}')
            continue
        print('MỞ', title, '|', x['msg'])
        n = None
        if not a.dry_run:
            n = gh_json('-X', 'POST', f'repos/{REPO}/issues', '-f', f'title={title}', '-f', f'body={text}', '-f', f'labels[]={ALERT_LABEL}')['number']
        state['alerts'][k] = dict(n=n, open=True, ratio=x.get('ratio', 0), type=x['type'])
    for k, v in state['alerts'].items():
        if v.get('open') and v['type'] in AUTO_CLOSE and k not in live:
            print('ĐÓNG', k); v['open'] = False
            if not a.dry_run and v.get('n'):
                gh('-X', 'POST', f"repos/{REPO}/issues/{v['n']}/comments", '-f', 'body=Điều kiện cảnh báo đã hết ở lần kiểm này; tự đóng.')
                gh('-X', 'PATCH', f"repos/{REPO}/issues/{v['n']}", '-f', 'state=closed')
    # gọn trạng thái: bỏ mốc của run không còn trong danh sách
    keep = {str(r['run']) for r in rows}
    state['baseline'] = {k: v for k, v in state.get('baseline', {}).items() if k in keep}
    full = body + f"\n\n<!-- monitor-state:{base64.b64encode(json.dumps(state).encode()).decode()} -->"
    if a.dry_run:
        print(full); return
    if num: gh('-X', 'PATCH', f'repos/{REPO}/issues/{num}', '-f', f'body={full}')
    else: gh('-X', 'POST', f'repos/{REPO}/issues', '-f', f'title={STATUS_TITLE}', '-f', f'body={full}', '-f', f'labels[]={STATUS_LABEL}')


if __name__ == '__main__':
    main()
