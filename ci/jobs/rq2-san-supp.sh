#!/usr/bin/env bash
# exp 37: lượt bổ sung C-san cho 36 bản RQ2
# executable của codex-gpt54 P01_sphincs_plus. Chế độ (SUPP_MODE), mỗi chế độ một job, trên runner mang nhãn c7i.2xlarge (runner-jobs.yml):
#   gate (tuỳ chọn, ci/jobs/rq2-san-supp-gate.sh): như smoke nhưng dừng sau cổng smoke build, không thực thi binary C-san nào.
# smoke: cổng trước build (harness.rq2_san_supp check); B0 (results/ và
#     results-failed/ của rq2-san-log);
#     build cờ gốc case smoke và configure cờ gốc 35 case còn lại vào $HOME/build/rq2-san-supp-orig (tiến trình không gán cờ); build PIC 36
#     case vào $HOME/build/rq2-san-supp, tuần tự (không thực thi binary); cổng smoke_gate.py; cổng đạt thì kiểm sanitizer của key smoke.
#   full (ci/jobs/rq2-san-supp.sh; mục 7 bước 5): điều kiện từ job smoke (accept-smoke), rồi 35 key còn lại, 6 worker.
# Một job một đoạn: bước đầu (`scan`) đọc results/<job> và results-failed/<job>-<run> của ba job. Có
# STOP.txt thì dừng; job này đã hoàn tất, smoke và full đã hoàn tất, hoặc (gate) smoke đã hoàn tất thì không làm gì (noop.txt, thoát 0).
# Lần chạy là một lần thử khi `run` đã ghi run/manifest.json (trước khi giao key); lần chạy bị từ chối trước đó được nộp kèm lý do, không
# tính. Lần thử thứ hai không tới complete.json thì ghi STOP.txt khi thoát. Job gate không giới hạn lần thử.
# SUPP_ATTEMPT (smoke, đầy đủ): số lần thử khai báo, mặc định 1; quy tắc khai báo ở experiments/37-rq2-san-supp/README.md mục "Trước mỗi lần đẩy".
# Hai loại thoát lỗi: stop (luật dừng mục 10, mã 3 của module) ghi STOP.txt; fail (mã khác): lần thử không hoàn tất nếu đã tới thực thi.
# Biến tuỳ chọn: AMENDMENT_COMMIT.
# Đầu ra: ci-out/<job>/{scan.txt, attempt.json, preflight.json, orig/, build/, gate/, run/{rq2-san-supp-exe.jsonl, manifest.json}, complete.json,
#   rq2-supp-runs.jsonl, summary.txt} hoặc noop.txt, STOP.txt.
set -euo pipefail
MODE="${SUPP_MODE:-full}"
JOB="${SUPP_JOB:-rq2-san-supp}"
DECL="${SUPP_ATTEMPT:-1}"                   # job đầy đủ: sửa ở đây theo quy tắc khai báo (README exp 37, "Trước mỗi lần đẩy")
SMOKE_JOB=rq2-san-supp-smoke
FREEZE_TAG="${FREEZE_TAG:-protocol-freeze-r1}"
ROOT="$PWD"; OUT="$ROOT/ci-out/$JOB"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
W="$HOME/work/$JOB"; rm -rf "$W"; mkdir -p "$W"
B="$HOME/build/rq2-san-supp"; BO="$HOME/build/rq2-san-supp-orig"; BUNDLE=P01_sphincs_plus
KEYS=experiments/37-rq2-san-supp/data/keys.txt
S0_COMMIT=b757f4da7c979623c2e0878c6a644f277d9a8be4; S0_PATH=ci-out/rq2-main/exe/rq2-exe.jsonl
S0_SHA=cd094ca44ca71b5229291ef49a11329e6a25007ed7db1e6dd3bfd3663f26877f
S0="$ROOT/ci-in/rq2-exe.jsonl"
WORKERS=6; BUILD_WORKERS=1
ATTEMPT=""
unset PUSH_TOKEN || true                    # job này không đẩy checkpoint; harness không cần token
case "$MODE" in gate|smoke|full) ;; *) echo "SUPP_MODE phải là gate, smoke hoặc full; đang là '$MODE'" | tee -a "$PROV"; exit 2;; esac
stop() { echo "DỪNG theo luật dừng ($MODE): $*" | tee -a "$PROV" "$OUT/STOP.txt"; exit 1; }
fail() {
  if [ -e "$OUT/run/manifest.json" ]; then echo "LỖI HẠ TẦNG ($MODE), lần thử $ATTEMPT không hoàn tất: $*" | tee -a "$PROV"
  else echo "LỖI HẠ TẦNG ($MODE), bị từ chối trước bước thực thi (không tính là lần thử): $*" | tee -a "$PROV"; fi
  exit 1; }
# mã của harness.rq2_san_supp: 0 đạt, 3 luật dừng, khác là fail (sup_cls_exit của ci/rq2-san-supp-lib.sh)
on_rc() { local rc=$1; shift; case "$(sup_cls_exit "$rc")" in ok) ;; stop) stop "$*";; *) fail "$* (mã $rc)";; esac; }
# Khi thoát: lần thử đã tính (có run/manifest.json) thứ hai không tới complete.json (và chưa ghi STOP, noop) thì ghi STOP.txt (mục 7 bước 5)
finish() {
  local n="${ATTEMPT:-0}"
  if [ -e "$OUT/run/manifest.json" ] && [ ! -e "$OUT/complete.json" ] && [ ! -e "$OUT/noop.txt" ] && [ ! -e "$OUT/STOP.txt" ] \
     && [ "$n" -ge 2 ] 2>/dev/null; then
    echo "DỪNG theo luật dừng ($MODE): lần thử thứ $n của job $JOB không hoàn tất (chạy lại cả job tối đa một lần)" | tee -a "$PROV" "$OUT/STOP.txt"
  fi
  if type dg_stop >/dev/null 2>&1; then dg_stop || true; fi
}
trap finish EXIT
echo "job $JOB mode $MODE, SUPP_ATTEMPT $DECL, run ${GITHUB_RUN_ID:-local}-${GITHUB_RUN_ATTEMPT:-0}, HEAD $(git rev-parse HEAD), $(date -u +%FT%TZ)" >> "$PROV"
source ci/fetch-results.sh; source ci/main-run-env.sh; source ci/rq2-san-supp-lib.sh

# Mục 7 bước 5: các lần nộp của ba job (git ls-remote, fetch), STOP.txt, hoàn tất, số lần thử; chép tiếp lịch sử (rq2-supp-runs.jsonl)
src=0; scan=$(python3 -m harness.rq2_san_supp scan --mode "$MODE" --out "$OUT" --declared-attempt "$DECL" 2> "$W/scan-err.txt") || src=$?
printf '%s\n' "$scan" > "$OUT/scan.txt"; cat "$W/scan-err.txt" >> "$PROV"
if [ "$src" -eq 10 ]; then echo "không làm gì: $(cat "$OUT/noop.txt")" | tee -a "$PROV"; exit 0; fi
on_rc "$src" "kiểm các nhánh kết quả: $(tail -1 "$W/scan-err.txt")"
ATTEMPT=$(printf '%s\n' "$scan" | sed -n 's/^ATTEMPT=\([0-9]*\)$/\1/p')
[ -n "$ATTEMPT" ] || fail "scan không trả số lần thử"
echo "lần thử $ATTEMPT của job $JOB" | tee -a "$PROV"

# Bản ghi S₀
mkdir -p "$ROOT/ci-in"
git cat-file -e "$S0_COMMIT^{commit}" 2>/dev/null || git fetch -q --depth=1 origin "$S0_COMMIT" 2>/dev/null \
  || git fetch -q origin "+refs/heads/results/rq2-main:refs/remotes/origin/results/rq2-main" || fail "không tải được commit S₀ $S0_COMMIT"
git cat-file -e "$S0_COMMIT^{commit}" 2>/dev/null || fail "không có commit S₀ $S0_COMMIT"
git show "$S0_COMMIT:$S0_PATH" > "$S0" || fail "không đọc được $S0_COMMIT:$S0_PATH"
got=$(sha256sum "$S0" | cut -d' ' -f1)
[ "$got" = "$S0_SHA" ] || stop "sha256 bản ghi S₀ là $got, cần $S0_SHA"
echo "S0: $S0_COMMIT:$S0_PATH sha256 $got" >> "$PROV"

# Đầu vào từ job trước (tải trước khi bỏ clone nông: fetch --depth=1 làm repo nông lại)
if [ "$MODE" = full ]; then
  SC=$(sup_fetch_existing "$SMOKE_JOB" "$W/smoke") || fail "không tải được results/$SMOKE_JOB"
  [ -n "$SC" ] || fail "chưa có results/$SMOKE_JOB"
  SO="$W/smoke/ci-out/$SMOKE_JOB"
  echo "smoke: results/$SMOKE_JOB $SC chạy ở $(fr_source "$W/smoke")" >> "$PROV"
fi
# Tag freeze: lỗi tải là fail; freeze_check hỏng là luật dừng, do module xếp ở preflight
[ "$FREEZE_TAG" = protocol-freeze-r1 ] || stop "tag freeze $FREEZE_TAG, lượt này chạy ở protocol-freeze-r1 "
git fetch -q origin "+refs/tags/$FREEZE_TAG:refs/tags/$FREEZE_TAG" || fail "không tải được tag $FREEZE_TAG"
mr_history

mr_machine "$OUT" "$B"
{ echo "MODE=$MODE WORKERS=$WORKERS BUILD_WORKERS=$BUILD_WORKERS B=$B BO=$BO ATTEMPT=$ATTEMPT"
  cmake --version | sed -n 1p; ninja --version; gcc --version | sed -n 1p
  dpkg-query -W -f='libclang-rt-18-dev ${Version}\n' libclang-rt-18-dev 2>/dev/null || echo "libclang-rt-18-dev: không có"
  cat /proc/loadavg; } >> "$OUT/env.txt"
source ci/disk-guard.sh
source ci/mem-cgroup.sh

COMMON=(--keys "$KEYS" --freeze-tag "$FREEZE_TAG" --build-root "$B" --orig-root "$BO")
[ -n "${AMENDMENT_COMMIT:-}" ] && COMMON+=(--amendment-commit "$AMENDMENT_COMMIT")
# Cổng trước build. Lớp do module quyết (classify): amendment, keys, s0, inputs, freeze, hạn chót là luật dừng; môi trường, corpus là fail.
rc=0; python3 -m harness.rq2_san_supp check "${COMMON[@]}" --s0 "$S0" > "$OUT/preflight.json" 2> "$OUT/preflight-err.txt" || rc=$?
on_rc "$rc" "cổng trước build không đạt: $(tail -1 "$OUT/preflight-err.txt")"

if [ "$MODE" = full ]; then
  # Mục 7 bước 5: điều kiện từ job smoke
  arc=0; python3 -m harness.rq2_san_supp accept-smoke --keys "$KEYS" --smoke-dir "$SO" --preflight "$OUT/preflight.json" >> "$PROV" 2>&1 || arc=$?
  on_rc "$arc" "điều kiện từ job smoke không thoả (xem provenance.txt)"
  rc=0; python3 -m harness.rq2_san_supp run "${COMMON[@]}" --s0 "$S0" --out "$OUT/run" --full --workers "$WORKERS" \
    --gate-json "$SO/gate/smoke-gate.json" --expect-builds "$SO/build/builds.json" \
    --attempt "$ATTEMPT" --history "$OUT/rq2-supp-runs.jsonl" || rc=$?
  on_rc "$rc" "lệnh run (job đầy đủ; xem job-output.txt)"
else
  # Mục 7 bước 2: nhánh B0 từ mọi lần nộp (results/rq2-san-log và mọi results-failed/rq2-san-log-<run>; module ls-remote, fetch từng ref;
  # lỗi tải là fail). Module quyết: a, b đi tiếp; c ở bất kỳ lần nộp nào là dừng; còn lại fail.
  b0rc=0; b0=$(python3 -m harness.rq2_san_supp b0 --keys "$KEYS" ${AMENDMENT_COMMIT:+--amendment-commit "$AMENDMENT_COMMIT"} 2>&1) || b0rc=$?
  echo "B0: $b0" | tee -a "$PROV"
  on_rc "$b0rc" "B0: $(printf '%s\n' "$b0" | tail -1)"
  b0l=$(printf '%s\n' "$b0" | sed -n 1p); b0c=$(printf '%s\n' "$b0" | sed -n 's/^B0_COMMIT=//p')
  [ -n "$b0c" ] || fail "B0 không trả commit kết quả"
  B0_RESULT="$b0c ${b0l%%:*}"
  # Mục 7 bước 3. Đối chứng cờ gốc trong tiến trình riêng (không gán SAN_FLAGS_EXE), rồi build PIC tuần tự; không thực thi binary nào.
  orc=0; python3 -m harness.rq2_san_supp orig "${COMMON[@]}" --b0-result "$B0_RESULT" --out "$OUT/orig" --configure-rest || orc=$?
  on_rc "$orc" "build đối chứng cờ gốc"
  brc=0; python3 -m harness.rq2_san_supp build "${COMMON[@]}" --b0-result "$B0_RESULT" --out "$OUT/build" --workers "$BUILD_WORKERS" || brc=$?
  if [ "$brc" -eq 4 ]; then echo "có build PIC không thành công (S-pic sẽ không đạt)" | tee -a "$PROV"; else on_rc "$brc" "build PIC"; fi
  # smoke_gate.py: 0 đạt, 3 không đạt (luật dừng), mã khác là lỗi của script (fail; review R2-12)
  g=0
  python3 experiments/37-rq2-san-supp/scripts/smoke_gate.py --pic-dir "$B/c-san/$BUNDLE" --orig-dir "$BO/c-san/$BUNDLE" --keys "$KEYS" \
    --out "$OUT/gate/smoke-gate.json" --archive "$OUT/gate/archive" --cases-jsonl "$OUT/gate/rq2-gate-cases.jsonl" || g=$?
  [ "$g" -ne 3 ] || stop "cổng smoke build không đạt (xem gate/smoke-gate.txt); không thực thi binary C-san nào"
  [ "$g" -eq 0 ] || fail "smoke_gate.py lỗi (mã $g); cổng chưa có kết quả"
  if [ "$MODE" = gate ]; then
    echo "chế độ gate: cổng đạt, không thực thi binary C-san nào" | tee -a "$PROV"
  else
    # Mục 7 bước 4: kiểm sanitizer của key smoke; bản ghi này là bản ghi chính thức của key đó
    rc=0; python3 -m harness.rq2_san_supp run "${COMMON[@]}" --s0 "$S0" --out "$OUT/run" --smoke --workers "$WORKERS" \
      --gate-json "$OUT/gate/smoke-gate.json" --b0-result "$B0_RESULT" \
      --attempt "$ATTEMPT" --history "$OUT/rq2-supp-runs.jsonl" || rc=$?
    on_rc "$rc" "lệnh run (job smoke; xem job-output.txt)"
  fi
fi
sup_complete "$OUT" "$MODE" "$JOB" "$ATTEMPT"
echo "job $JOB hoàn tất ở lần thử $ATTEMPT" | tee -a "$PROV"

# Tóm tắt (chỉ đếm; số luận văn tính bằng recompute_supp.py)
[ -f "$OUT/run/rq2-san-supp-exe.jsonl" ] && python3 - "$OUT/run/rq2-san-supp-exe.jsonl" <<'PY' | tee "$OUT/summary.txt" || true
import collections, json, sys
rs = [json.loads(l) for l in open(sys.argv[1]) if l.strip()]
print(f'{len(rs)} bản ghi; harness_error {sum(r.get("status") == "harness_error" for r in rs)}')
print(dict(collections.Counter(f'{r.get("outcome")}:{r.get("reason")}' for r in rs if r.get('status') != 'harness_error')))
PY
bash ci/auto-shutdown.sh
