#!/usr/bin/env python3
"""Kiểm hàng đợi job EC2. Chạy từ phiên Claude, không chạy trên EC2.
In một dòng ALERT cho mỗi vấn đề, hoặc OK kèm trạng thái. Vấn đề:
  - job chờ (queued/pending) quá PENDING_MIN phút khi không có job nào đang chạy: runner không nhận job (máy tắt, service runner
    chết, hết đĩa);
  - job kết thúc không thành công (failure, cancelled, timed_out) trong LOOKBACK_H giờ qua;
  - job chạy quá RUNNING_H giờ (giới hạn workflow 1440 phút).
Không gọi được API runner (proxy chặn), nên không phân biệt được máy tắt với service runner chết."""
import datetime as dt, json, subprocess, sys

REPO = 'luludeva/code-translation'
PENDING_MIN, LOOKBACK_H, RUNNING_H = 30, 2, 20


def ts(s): return dt.datetime.fromisoformat(s.replace('Z', '+00:00'))


def main():
    out = subprocess.run(['gh', 'run', 'list', '-R', REPO, '-L', '15', '--json',
                          'databaseId,status,conclusion,headBranch,createdAt,updatedAt,startedAt'],
                         capture_output=True, text=True, timeout=120)
    if out.returncode:
        print('ALERT không đọc được danh sách job:', out.stderr.strip()[:200]); return
    now = dt.datetime.now(dt.timezone.utc); alerts, state = [], []
    runs = json.loads(out.stdout)
    busy = any(r['status'] == 'in_progress' for r in runs)   # job chờ sau một job đang chạy là bình thường
    newest = {}
    for r in runs: newest.setdefault(r['headBranch'], r['createdAt'])   # danh sách mới nhất trước
    for r in runs:
        job = r['headBranch'].removeprefix('jobs/')
        if r['status'] in ('queued', 'pending', 'waiting', 'requested'):
            m = (now - ts(r['createdAt'])).total_seconds() / 60
            state.append(f'{job} chờ {m:.0f} phút')
            if m > PENDING_MIN and not busy: alerts.append(f'{job} chờ {m:.0f} phút, runner không nhận job')
        elif r['status'] == 'in_progress':
            # startedAt của run là lúc tạo khi run phải chờ runner; lấy giờ bắt đầu của job (bước chạy thật)
            j = subprocess.run(['gh', 'run', 'view', str(r['databaseId']), '-R', REPO, '--json', 'jobs', '-q', '.jobs[0].startedAt'],
                               capture_output=True, text=True, timeout=120).stdout.strip()
            h = (now - ts(j or r.get('startedAt') or r['createdAt'])).total_seconds() / 3600
            state.append(f'{job} chạy {h:.1f} giờ')
            if h > RUNNING_H: alerts.append(f'{job} chạy {h:.1f} giờ, gần giới hạn 24 giờ')
        elif r['conclusion'] == 'cancelled' and r['createdAt'] != newest[r['headBranch']]:
            continue   # run bị một lần đẩy mới hơn của cùng nhánh thay thế
        elif r['conclusion'] not in ('success', 'skipped') and (now - ts(r['updatedAt'])).total_seconds() < LOOKBACK_H * 3600:
            alerts.append(f'{job} kết thúc {r["conclusion"]} lúc {r["updatedAt"][11:16]} UTC')
    for a in alerts: print('ALERT', a)
    if not alerts: print('OK', '; '.join(state) or 'hàng đợi trống')


if __name__ == '__main__':
    main()
