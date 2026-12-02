#!/usr/bin/env python3
"""Danh sách case cho job rq1-main-lib-2of2-light. Chỉ dùng dữ liệu thực thi.
Case được chọn khi: thuộc cases.txt của bản cứu; có ít nhất một seed chưa có bản ghi khác harness_error; có ít nhất một seed đã xong và
mọi seed đã xong đều dưới NGƯỠNG giờ (theo trường secs). Case chưa có seed nào xong (họ sh_*/str_*, 021, 008) không được chọn.
Cách dùng: python3 ci/make-light-cases.py REC.jsonl CASES.txt [NGƯỠNG_GIỜ=3] > danh sách (mỗi dòng bundle/case)"""
import json, sys
recs = [json.loads(l) for l in open(sys.argv[1]) if l.strip()]
cases = [l.strip() for l in open(sys.argv[2]) if l.strip()]
H = float(sys.argv[3]) if len(sys.argv) > 3 else 3.0
done = {}
for r in recs:
    if r.get('status') == 'harness_error' or r.get('secs') is None: continue
    done.setdefault(f"{r['bundle']}/{r['case']}", {})[r['seed']] = float(r['secs'])
n_skip_heavy = n_skip_none = n_skip_full = 0
for c in cases:
    d = done.get(c, {})
    if len(d) == 3: n_skip_full += 1; continue
    if not d: n_skip_none += 1; continue
    if max(d.values()) >= H * 3600: n_skip_heavy += 1; continue
    print(c)
print(f'# bỏ: đủ 3 seed {n_skip_full}, chưa seed nào xong {n_skip_none}, nặng >= {H} giờ {n_skip_heavy}', file=sys.stderr)
