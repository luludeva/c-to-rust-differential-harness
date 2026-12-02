"""Test pipeline exp 29 trên dữ liệu tổng hợp và fixture exp 07, 04 (fixtures/exp07-04, dựng bằng build_fixture.py).

  cd experiments/29-a3-labels/scripts && CORPUS=/root/corpus python3 -m unittest -v test_pipeline
  A3LAB_BUILD=1 ...: thêm test try_input (build C, bản gốc, mutant; vài phút lần đầu).

Không ghi vào repo: mọi đầu ra ở thư mục tạm."""
import contextlib, io, json, os, shutil, sys, tempfile, unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import common as CM
CM.init(os.environ.get('CORPUS', '/root/corpus'))
import make_tasks as MT, merge_passes as MP, to_config as TC

FIX = os.path.join(CM.EXP, 'fixtures', 'exp07-04')
P = [f'{FIX}/labels/pass{i}' for i in (1, 2, 3)]


def run(fn, argv):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf): fn(argv)
    return buf.getvalue()


def fails(fn, argv):
    buf = io.StringIO()
    with contextlib.redirect_stdout(buf):
        try: fn(argv)
        except SystemExit as e:
            return (str(e.code) if e.code not in (None, 0) else '') + buf.getvalue() or 'exit'
    return None


class Base(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.mkdtemp(prefix='e29-test-')
        cls.tasks = f'{cls.tmp}/tasks'
        run(MT.main, ['--gen', FIX, '--out', cls.tasks, '--shard-size', '6'])

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def passdir(self, name, rows):
        d = f'{self.tmp}/{name}'; CM.write_jsonl(f'{d}/x.labels.jsonl', rows); return d

    def p1(self): return CM.read_jsonl(f'{P[0]}/shard-all.labels.jsonl')


class Tasks(Base):
    def test_counts_and_denominators(self):
        man = json.load(open(f'{self.tasks}/manifest.json'))
        self.assertEqual(man['kinds']['exe']['n_tasks'], 6); self.assertEqual(man['kinds']['lib']['n_tasks'], 31)
        c = man['kinds']['lib']['counts']
        self.assertEqual((c['mutants_tried'], c['built'], c['not_built'], c['killed_by_vectors'], c['to_label']), (61, 60, 1, 29, 31))
        reasons = {r['reason'].split(':')[0] for r in man['kinds']['lib']['excluded_or_unusable_pairs']}
        self.assertEqual(reasons, {'orig_fails_vectors', 'mutant_gen_harness_error'})
        self.assertEqual(man['problems'], [])

    def test_task_content(self):
        t = json.load(open(f'{self.tasks}/exe/a3-seed2__exe__B02_synthetic__tu_linkage__claude__m4.json'))
        self.assertEqual(t['source']['line_check'], 'ok')
        self.assertEqual(sum(1 for l in t['source']['snippet'] if l.startswith('>>')), 1)
        self.assertEqual(len(t['source']['snippet']), 31)
        self.assertEqual(t['source']['mutated_line'].strip(), 'i += 2;')
        t = json.load(open(f'{self.tasks}/lib/a3-seed2__lib__B02_organic__aabb_lib__kiro__m0.json'))
        self.assertEqual((t['c']['match'], t['c']['function']['name']), ('normalized', 'c2GJK'))
        self.assertIn('harness!', ''.join(t['runner']['runner_main_text']))

    def test_shards_cover_all_once(self):
        idx = CM.read_jsonl(f'{self.tasks}/index.jsonl')
        keys = [k for f in sorted(os.listdir(f'{self.tasks}/shards')) for k in json.load(open(f'{self.tasks}/shards/{f}'))['keys']]
        self.assertEqual(sorted(keys), sorted(r['key'] for r in idx)); self.assertEqual(len(keys), len(set(keys)))

    def test_refuses_nonempty_out(self):
        self.assertIsNotNone(fails(MT.main, ['--gen', FIX, '--out', self.tasks]))

    def _mutated_fixture(self, fn):
        d = tempfile.mkdtemp(dir=self.tmp, prefix='fixmod-'); shutil.copytree(FIX, d, dirs_exist_ok=True)
        g = f'{d}/ci-out/mutants-gen/a3-seed2/lib'
        recs = CM.read_jsonl(f'{g}/mutants-lib.jsonl'); fn(recs, g)
        CM.write_jsonl(f'{g}/mutants-lib.jsonl', recs)
        return d

    def test_source_mismatch_stops(self):
        def f(recs, g):
            recs[0]['mutants'][0]['before'] = 'không phải dòng này'
            from harness import mutants as MU
            CM.write_jsonl(f'{g}/identity-lib.jsonl', MU.identity_rows([r for r in recs if r.get('status') != 'harness_error']))
        d = self._mutated_fixture(f)
        out = fails(MT.main, ['--gen', d, '--out', f'{self.tmp}/t-mis'])
        self.assertIsNotNone(out); self.assertIn('before_mismatch', out)

    def test_vector_unknown_still_needs_label(self):
        """new_vector_fails None (runner không ra report): sweep để riêng nhưng check_labels vẫn đòi nhãn, nên vẫn có task."""
        def f(recs, g):
            m = next(m for m in recs[0]['mutants'] if m['built'] and not m['killed_by_vectors']); m['new_vector_fails'] = None
        d = self._mutated_fixture(f)
        run(MT.main, ['--gen', d, '--out', f'{self.tmp}/t-vu'])
        man = json.load(open(f'{self.tmp}/t-vu/manifest.json'))
        self.assertEqual((man['kinds']['lib']['n_tasks'], man['kinds']['lib']['n_vector_unknown']), (31, 1))

    def test_identity_mismatch_stops(self):
        d = self._mutated_fixture(lambda recs, g: recs[0]['mutants'][0].update(line=recs[0]['mutants'][0]['line'] + 1))
        out = fails(MT.main, ['--gen', d, '--out', f'{self.tmp}/t-id'])
        self.assertIsNotNone(out); self.assertIn('danh tính lệch', out)


class Merge(Base):
    def test_categories(self):
        self.assertEqual(MP.category(['NE', 'NE', 'NE']), '3/3'); self.assertEqual(MP.category(['NE', 'EQ', 'NE']), '2/3')
        self.assertEqual(MP.category(['NE', 'EQ', 'DEAD']), '1/1/1'); self.assertEqual(MP.category(['NE', None, 'NE']), 'thiếu lượt')

    def test_fixture_agreement(self):
        out = f'{self.tmp}/m1'
        run(MP.main, ['--tasks', self.tasks, '--pass', P[0], '--pass', P[1], '--pass', P[2], '--out', out])
        st = json.load(open(f'{out}/agreement.json'))['by_kind']['all']
        self.assertEqual(st['categories'], {'3/3': 33, '2/3': 2, '1/1/1': 1, 'thiếu lượt': 1})
        self.assertEqual(st['exact_agreement'], dict(k=33, n=37))
        self.assertEqual(len(CM.read_jsonl(f'{out}/final-unanimous.jsonl')), 33)
        self.assertEqual(len(CM.read_jsonl(f'{out}/disagreements.jsonl')), 4)
        self.assertFalse(os.path.exists(f'{out}/final.jsonl'))
        self.assertEqual(st['label_distribution_by_pass'][2].get('UNKNOWN'), 4)   # alias 'không xác định' của lượt 3 được nhận

    def test_rejects(self):
        base = self.p1(); key0 = base[0]['key']
        killed = next(r['key'] for r in CM.read_jsonl(json.load(open(f'{self.tasks}/manifest.json'))['kinds']['lib']['identity_file'])
                      if r['key'] not in {x['key'] for x in base})
        cases = dict(
            bad_label=[dict(base[0], label='EQUIV')] + base[1:],
            unknown_key=base + [dict(base[0], key='a3-seed2/lib/X/Y/kimi/m0')],
            not_needed=base + [dict(base[0], key=killed)],
            dup=base + [base[0]],
            ident=[dict(base[0], line=base[0].get('line', 0) + 999)] + base[1:])
        for name, rows in cases.items():
            d = self.passdir(f'rej-{name}', rows)
            out = fails(MP.main, ['--tasks', self.tasks, '--pass', d, '--pass', P[1], '--pass', P[2], '--out', f'{self.tmp}/rej-out-{name}'])
            self.assertIsNotNone(out, name); self.assertFalse(os.path.exists(f'{self.tmp}/rej-out-{name}'), name)
        self.assertIn(key0, ''.join(r['key'] for r in base))

    def test_needs_three_passes(self):
        self.assertIsNotNone(fails(MP.main, ['--tasks', self.tasks, '--pass', P[0], '--pass', P[1], '--out', f'{self.tmp}/two']))

    def test_le_incomplete_refuses_final(self):
        le = f'{self.tmp}/le-part.jsonl'
        CM.write_jsonl(le, CM.read_jsonl(f'{FIX}/labels/le-decisions.jsonl')[:2])
        out = f'{self.tmp}/m-le-part'
        self.assertIsNotNone(fails(MP.main, ['--tasks', self.tasks, '--pass', P[0], '--pass', P[1], '--pass', P[2], '--out', out, '--le', le]))
        self.assertFalse(os.path.exists(f'{out}/final.jsonl'))


class Config(Base):
    @classmethod
    def setUpClass(cls):
        super().setUpClass()
        cls.merge = f'{cls.tmp}/merge'
        run(MP.main, ['--tasks', cls.tasks, '--pass', P[0], '--pass', P[1], '--pass', P[2], '--out', cls.merge,
                      '--le', f'{FIX}/labels/le-decisions.jsonl'])

    def test_files_pass_sweep_checks(self):
        cfg = f'{self.tmp}/cfg'
        run(TC.main, ['--final', f'{self.merge}/final.jsonl', '--tasks', self.tasks, '--out', cfg])
        S = CM.sweep()
        man = json.load(open(f'{self.tasks}/manifest.json'))
        for kind in ('exe', 'lib'):
            p = f'{cfg}/ci-config/labels-a3-seed2-{kind}.jsonl'
            labs = S.load_labels(p)
            gp = S.gen_pairs(man['kinds'][kind]['gen_dir'], 'a3-seed2', kind)
            self.assertEqual(set(labs), {k for k, _, _ in CM.needed(gp)})
            real = S.labels_locked; S.labels_locked = lambda *a, **k: True
            try: S.check_labels(p, CM.sha256_file(p), gp, kind)
            finally: S.labels_locked = real
            rows = CM.read_jsonl(p); self.assertEqual([r['key'] for r in rows], sorted(r['key'] for r in rows))
            self.assertTrue(all(set(r) >= {'key', 'label', 'file', 'line', 'col', 'op', 'before', 'after'} for r in rows))

    def test_report_a3_reads_config(self):
        """report_a3 của sweep đọc được file nhãn (bảng C, D) trên bản ghi pha M giả: mọi mutant 'scan', một NE bị bắt."""
        cfg = f'{self.tmp}/cfg2'
        run(TC.main, ['--final', f'{self.merge}/final.jsonl', '--tasks', self.tasks, '--out', cfg])
        S = CM.sweep(); man = json.load(open(f'{self.tasks}/manifest.json'))
        gp = S.gen_pairs(man['kinds']['lib']['gen_dir'], 'a3-seed2', 'lib')
        p = f'{cfg}/ci-config/labels-a3-seed2-lib.jsonl'; labs = S.load_labels(p)
        ne = sorted(k for k, v in labs.items() if v['label'] == 'NE')
        recs = []
        for pr in gp.values():
            ms = []
            for m in S.classify_mutants(pr, 'lib'):
                if m['key'] in labs: m['status'] = 'scan'; m['caught'] = m['key'] == ne[0]
                if m.get('caught'): m.update(catch=dict(idx=0), confirm=dict(confirmed=True))
                ms.append(m)
            recs.append(dict(key=f"x1/{pr['key']}", status='done', mutants=ms))
        out = f'{self.tmp}/a3out'; CM.write_jsonl(f'{out}/mutants-lib.jsonl', recs)
        rep = S.report_a3(out, 'lib', p)
        self.assertEqual(rep['C']['status'], 'đạt'); self.assertEqual((rep['D']['k'], rep['D']['n']), (1, len(ne)))

    def test_refuses_incomplete_final(self):
        f = f'{self.tmp}/final-part.jsonl'; CM.write_jsonl(f, CM.read_jsonl(f'{self.merge}/final.jsonl')[1:])
        self.assertIsNotNone(fails(TC.main, ['--final', f, '--tasks', self.tasks, '--out', f'{self.tmp}/cfg-part']))


@unittest.skipUnless(os.environ.get('A3LAB_BUILD'), 'đặt A3LAB_BUILD=1 để chạy test build và chạy thật')
class TryInput(Base):
    def test_known_ne_exe_and_lib(self):
        import try_input as TI
        os.environ['HARNESS_BUILD'] = os.environ.get('A3LAB_BUILD_DIR', f'{self.tmp}/build')
        for task, inp in ((f'{self.tasks}/exe/a3-seed2__exe__B02_synthetic__tu_linkage__claude__m4.json',
                           {'argv': ['0', ' 5', '0', '7', '1', '10'], 'stdin': ''}),
                          (f'{self.tasks}/lib/a3-seed2__lib__B02_organic__aabb_lib__kiro__m4.json',
                           {'lib_state_in': {'min_x': -15.0, 'min_y': -30.0, 'max_x': -10.0, 'max_y': -20.0, 'returns': 0}})):
            log = f'{self.tmp}/try.jsonl'
            out = run(TI.main, ['--task', task, '--pass', 't', '--log', log, '--input-json', json.dumps(inp)])
            res = json.loads(out[out.index('{'):])
            self.assertTrue(res['harness_would_catch'], task); self.assertFalse(res['orig_vs_mutant']['equal'])
        self.assertEqual(len(CM.read_jsonl(log)), 2)


if __name__ == '__main__':
    unittest.main()
