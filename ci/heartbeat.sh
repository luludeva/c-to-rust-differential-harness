#!/usr/bin/env bash
# Heartbeat cho job lượt chính. Chạy nền cạnh harness.main_run:
#   bash ci/heartbeat.sh OUT JOB PARENT_PID &
# Mỗi HEARTBEAT_INTERVAL giây (mặc định 7200):
#   1. In và ghi OUT/heartbeat.txt: số bản ghi đã xong, các (case, seed) đang chạy kèm thời gian đã chạy; library kèm chỉ số input đang
#      chạy (đọc từ dòng lệnh runner TRACTOR, --vectors .../s<seed>-n<N>/i<k>.json). Đơn vị chạy quá HEARTBEAT_SOFT_H giờ (mặc định 4)
#      được đánh dấu SOFT. Trần mềm CHỈ để đánh dấu và xem nguyên nhân, không dừng, không đổi trạng thái đơn vị nào.
#      Đang chạy = có file tập input (inputs/<bundle>__<case>__s<seed>.inputs.jsonl.gz, ghi sau bước sinh input, trước khi chạy) mà chưa có
#      bản ghi; thời gian đã chạy tính từ mtime file đó, nên không gồm bước build và sinh input.
#   2. Đẩy checkpoint ci-out/<JOB> lên nhánh results/<JOB> bằng PAT (biến PUSH_TOKEN; thiếu thì bỏ bước này). Không gồm div/*.jsonl chưa
#      nén (đơn vị đang chạy dở, main_run đặt lại khi chạy tiếp); file trên 95 MB chia bằng ci/split-large.sh; kèm ci-out/CHECKPOINT.txt.
#      Định dạng như bước Publish nên bước chạy tiếp (rq1-main-exe-2of2, rq1-main-lib-2of2) đọc được. Bước Publish cuối job ghi đè.
#      Repo checkpoint giữ ở $HOME/checkpoint/<JOB> để mỗi lần chỉ đẩy phần mới.
# Thoát khi PARENT_PID không còn. Không đụng harness/, không đổi tham số đo.
set -u
OUT=$1; JOB=$2; PARENT=$3
INT=${HEARTBEAT_INTERVAL:-7200}; SOFT_H=${HEARTBEAT_SOFT_H:-4}
CK="$HOME/checkpoint/$JOB"; HB="$OUT/heartbeat.txt"
TOKEN="${PUSH_TOKEN:-}"; unset PUSH_TOKEN
REPO="${GITHUB_REPOSITORY:-luludeva/code-translation}"; ROOT="$PWD"

report() {
  local now recs kind
  now=$(date -u +%s)
  kind=$(ls "$OUT"/rq1-*.jsonl 2>/dev/null | head -1)
  recs=$( [ -n "$kind" ] && grep -c . "$kind" || echo 0 )
  echo "== heartbeat $(date -u +%FT%TZ) $JOB: $recs bản ghi; đĩa trống $(df -BG --output=avail / | tail -1 | tr -d ' ')"
  for f in "$OUT"/inputs/*.inputs.jsonl.gz; do
    [ -e "$f" ] || continue
    local b k bundle rest seed case key h flag prog
    b=$(basename "$f" .inputs.jsonl.gz)                # <bundle>__<case>__s<seed>
    bundle=${b%%__*}; rest=${b#*__}; seed=${rest##*__s}; case=${rest%__s*}
    key="$bundle/$case/s$seed"
    # bản ghi harness_error có key <key>#error: đơn vị đã kết thúc trong lượt này, không còn chạy
    [ -n "$kind" ] && grep -q "\"key\": \"$key\(#error\)\?\"" "$kind" && continue
    h=$(( (now - $(stat -c %Y "$f")) / 3600 ))
    flag=""; [ "$h" -ge "$SOFT_H" ] && flag=" SOFT(>=${SOFT_H}h)"
    prog=$(ps -eo args 2>/dev/null | grep -o "vec/$bundle/$case/s$seed-n[0-9]*/i[0-9]*\.json" | sed 's/.*-n\([0-9]*\)\/i\([0-9]*\)\.json/i\2\/\1/' | sort -t/ -k1.2 -n | tail -1)
    echo "  đang chạy $key: ${h}h${prog:+, input $prog}$flag"
  done
}

checkpoint() {
  [ -n "$TOKEN" ] || { echo "  checkpoint: không có PUSH_TOKEN, bỏ qua"; return 0; }
  mkdir -p "$CK/ci-out/$JOB"
  [ -d "$CK/.git" ] || { git -C "$CK" init -q; git -C "$CK" checkout -q -b checkpoint; }
  rm -rf "$CK/ci-out/$JOB"; cp -a "$OUT" "$CK/ci-out/$JOB" || { echo "  checkpoint: chép lỗi"; return 0; }
  find "$CK/ci-out/$JOB" \( -path '*/div/*.jsonl' -o -path '*/div/*.jsonl.part[0-9][0-9][0-9]' -o -name '*.part[0-9][0-9][0-9]' \) -delete
  rm -f "$CK/ci-out/split-files.txt"
  (cd "$CK" && LIMIT_MB=95 bash "$ROOT/ci/split-large.sh" ci-out >/dev/null) || echo "  checkpoint: split-large lỗi"
  echo "CHECKPOINT giữa chừng của job $JOB lúc $(date -u +%FT%TZ) (ci/heartbeat.sh). Kết quả DỞ, chưa dùng cho số liệu." > "$CK/ci-out/CHECKPOINT.txt"
  local AUTH
  AUTH=$(printf 'x-access-token:%s' "$TOKEN" | base64 -w0)
  git -C "$CK" add -A -f ci-out >/dev/null
  git -C "$CK" -c user.name="thesis-runner" -c user.email="thesis-runner@users.noreply.github.com" \
    commit -q -m "results/$JOB: checkpoint $(date -u +%FT%TZ)" >/dev/null || true
  if git -C "$CK" -c http.https://github.com/.extraheader= -c "http.https://github.com/.extraheader=AUTHORIZATION: basic ${AUTH}" \
       push -q -f "https://github.com/${REPO}.git" "HEAD:refs/heads/results/$JOB" 2>/dev/null; then
    echo "  checkpoint: đã đẩy results/$JOB"
  else
    echo "  checkpoint: đẩy lỗi"
  fi
}

while kill -0 "$PARENT" 2>/dev/null; do
  for _ in $(seq 1 $((INT / 30))); do sleep 30; kill -0 "$PARENT" 2>/dev/null || exit 0; done
  report 2>&1 | tee -a "$HB"
  checkpoint 2>&1 | tee -a "$HB"
done
