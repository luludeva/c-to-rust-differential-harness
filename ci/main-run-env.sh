#!/usr/bin/env bash
# Dùng chung cho job lượt chính (ci/jobs/rq1-main-*.sh, rq2-main.sh, metrics-main.sh) và e2e-dryrun.sh. File mới, không sửa
# ci/p-rep-lib3.sh, ci/lstar.sh: hai file đó đòi kết quả census-lib3, sweep-a7 chạy ở đúng HEAD của job, trong khi lượt chính chạy ở commit
# sau commit đo (thêm harness/main_run.py), nên luật ở đây là luật kế thừa tag: commit nguồn S phải là HEAD hoặc
# tổ tiên của HEAD và `git diff --no-renames --name-status S HEAD -- harness/` chỉ có trạng thái A.
# Dùng: `source ci/fetch-results.sh; source ci/main-run-env.sh` rồi:
#   mr_history                     : bỏ clone nông (checkout@v4 mặc định depth 1, không có tag), cần cho kiểm tổ tiên và diff
#   mr_freeze <prov>               : FREEZE_TAG lấy từ biến của script; rỗng thì từ nhánh config/freeze (ci-config/freeze.env, dòng
#                                    FREEZE_TAG=<tag>); fetch tag, kiểm bằng harness.main_run.freeze_check; lỗi thì dừng (mã 2)
#   mr_inherit_ok <commit>         : mã 0 khi commit thoả luật kế thừa tới HEAD
#   mr_p_rep_lib <dest> <prov>     : P_rep library từ results/census-lib3 (bắt buộc), nguồn phải thoả mr_inherit_ok; đặt
#                                    HARNESS_P_REP_LIB_CENSUS, HARNESS_P_REP_LIB_RECHECK
#   mr_lstar <dest> <prov>         : L* từ config/lstar (ci-config/lstar.env, LSTAR_EXE=xN, LSTAR_LIB=xN); không có thì select.json
#                                    cap.pick (status 'chosen') của results/sweep-a7 với commit nguồn thoả mr_inherit_ok; không có thì dừng
#   mr_budget_args <kind> <xN>     : in tham số ngân sách cho harness.main_run theo harness.sweep.LEVELS (memo W6)
mr_history() {
  if [ "$(git rev-parse --is-shallow-repository)" = true ]; then git fetch -q --unshallow origin || { echo "không bỏ được clone nông"; exit 2; }; fi
}
mr_inherit_ok() {
  local s=$1
  mr_history                     # fr_fetch tải nhánh kết quả với --depth=1, có thể làm repo nông lại
  git merge-base --is-ancestor "$s" HEAD 2>/dev/null || return 1
  ! git diff --no-renames --name-status "$s" HEAD -- harness/ | grep -qv '^A'
}
mr_freeze() {
  local prov=$1 cfg
  if [ -z "${FREEZE_TAG:-}" ]; then
    if git fetch -q --depth=1 origin +refs/heads/config/freeze:refs/remotes/origin/config/freeze 2>/dev/null \
       && cfg=$(git show refs/remotes/origin/config/freeze:ci-config/freeze.env 2>/dev/null); then
      FREEZE_TAG=$(printf '%s\n' "$cfg" | sed -n 's/^FREEZE_TAG=\([A-Za-z0-9._/-]*\)$/\1/p' | head -1)
      echo "FREEZE_TAG từ config/freeze $(git rev-parse refs/remotes/origin/config/freeze): $FREEZE_TAG" >> "$prov"
    fi
  fi
  [ -n "${FREEZE_TAG:-}" ] || { echo "chưa có FREEZE_TAG (biến của script hoặc config/freeze): lượt chính không chạy, dừng" | tee -a "$prov"; exit 2; }
  git fetch -q origin "+refs/tags/$FREEZE_TAG:refs/tags/$FREEZE_TAG" || { echo "không fetch được tag $FREEZE_TAG, dừng" | tee -a "$prov"; exit 2; }
  mr_history
  python3 -c "
import json, sys
from harness.main_run import freeze_check
r = freeze_check(sys.argv[1]); print(json.dumps(r, ensure_ascii=False)); sys.exit(0 if r['ok'] else 2)" "$FREEZE_TAG" >> "$prov" \
    || { echo "tag $FREEZE_TAG không thoả luật kế thừa (xem $prov), dừng"; exit 2; }
  echo "freeze: tag $FREEZE_TAG -> $(git rev-parse "$FREEZE_TAG^{commit}"), HEAD $(git rev-parse HEAD)" | tee -a "$prov"
  export FREEZE_TAG
}
mr_p_rep_lib() {
  local dest=$1 prov=$2 c s
  rm -rf "$dest"
  c=$(fr_fetch census-lib3 "$dest") || { echo "không lấy được results/census-lib3, dừng" | tee -a "$prov"; exit 2; }
  s=$(fr_source "$dest")
  mr_inherit_ok "$s" || { echo "census-lib3 chạy ở $s, không thoả luật kế thừa tới HEAD $(git rev-parse HEAD), dừng" | tee -a "$prov"; exit 2; }
  [ -s "$dest/ci-out/census-lib3/census-lib.jsonl" ] && [ -f "$dest/ci-out/census-lib3/recheck-loss.jsonl" ] \
    || { echo "census-lib3 thiếu file, dừng" | tee -a "$prov"; exit 2; }
  export HARNESS_P_REP_LIB_CENSUS="$dest/ci-out/census-lib3/census-lib.jsonl" HARNESS_P_REP_LIB_RECHECK="$dest/ci-out/census-lib3/recheck-loss.jsonl"
  echo "census-lib3: results $c chạy ở $s; P_rep library $HARNESS_P_REP_LIB_CENSUS sha256 $(sha256sum "$HARNESS_P_REP_LIB_CENSUS" | cut -d' ' -f1)" >> "$prov"
}
mr_lstar() {
  local dest=$1 prov=$2 cfg sw sc pick
  LSTAR_EXE=""; LSTAR_LIB=""; LSTAR_SOURCE=""
  if git fetch -q --depth=1 origin +refs/heads/config/lstar:refs/remotes/origin/config/lstar 2>/dev/null \
     && cfg=$(git show refs/remotes/origin/config/lstar:ci-config/lstar.env 2>/dev/null); then
    LSTAR_EXE=$(printf '%s\n' "$cfg" | sed -n 's/^LSTAR_EXE=\(x[0-9]*\)$/\1/p'); LSTAR_LIB=$(printf '%s\n' "$cfg" | sed -n 's/^LSTAR_LIB=\(x[0-9]*\)$/\1/p')
    LSTAR_SOURCE="config/lstar $(git rev-parse refs/remotes/origin/config/lstar)"
  else
    rm -rf "$dest"
    if sw=$(fr_fetch sweep-a7 "$dest"); then
      sc=$(fr_source "$dest")
      if mr_inherit_ok "$sc"; then
        pick=$(python3 -c "import json,sys; c=json.load(open(sys.argv[1])).get('cap') or {}; print(c['pick']['exe'], c['pick']['lib']) if c.get('status') == 'chosen' else None" "$dest/ci-out/sweep-a7/select.json" 2>/dev/null) || pick=""
        [ -n "$pick" ] && [ "$pick" != None ] && { LSTAR_EXE=${pick% *}; LSTAR_LIB=${pick#* }; }
        LSTAR_SOURCE="select.json cap.pick (results/sweep-a7 $sw, chạy ở $sc)"
      else
        LSTAR_SOURCE="results/sweep-a7 chạy ở $sc, không thoả luật kế thừa"
      fi
    fi
  fi
  case "$LSTAR_EXE" in x1|x3|x10) ;; *) echo "không có L* exe hợp lệ ($LSTAR_SOURCE): báo người chạy, dừng" | tee -a "$prov"; exit 2;; esac
  case "$LSTAR_LIB" in x1|x3|x10) ;; *) echo "không có L* lib hợp lệ ($LSTAR_SOURCE): báo người chạy, dừng" | tee -a "$prov"; exit 2;; esac
  echo "L*: exe $LSTAR_EXE, lib $LSTAR_LIB, nguồn $LSTAR_SOURCE" | tee -a "$prov"
  export LSTAR_EXE LSTAR_LIB LSTAR_SOURCE
}
mr_budget_args() {
  python3 -c "
import sys
from harness.sweep import LEVELS
k, L = sys.argv[1], sys.argv[2]; t = LEVELS[L][k]
print(f'--level {L} ' + (f'--budget {t[\"budget\"]} --afl-execs {t[\"afl_execs\"]}' if k == 'exe' else f'--n-inputs {t[\"n_inputs\"]}'))" "$1" "$2"
}
# Môi trường chung của máy đo (như ci/make-shard-jobs.py, ci/jobs/rq1-timing-pilot.sh)
mr_machine() {
  local out=$1 build=$2
  export CORPUS=$HOME/corpus HARNESS_BUILD=$build RUSTUP_TOOLCHAIN=1.97.0 AFL_SKIP_CPUFREQ=1 AFL_NO_AFFINITY=1
  export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P00_perlin_noise Public-Tests/P01_sphincs_plus"
  local HP="" s; for s in kiro claude codex-gpt54 c2rust laertes c2saferrust smartc2rust gpt-5.4 kimi gemini-3.1-pro-preview; do HP="$HP /Test-Corpus/$s/"; done
  export HARVEST_PATHS="$HP"
  local avail; avail=$(df --output=avail -BG / | tail -1 | tr -dc 0-9)
  [ "$avail" -ge 15 ] || { echo "Chỉ còn ${avail} GiB trống, dừng job"; exit 3; }
  bash ci/setup-corpus.sh
  dpkg -s libclang-rt-18-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libclang-rt-18-dev >/dev/null || true
  { rustc --version; clang --version | head -1; afl-fuzz -h 2>&1 | grep -m1 -o 'afl-fuzz++[0-9.a-z]*' || true; nproc; uname -srm
    echo "harness $(git rev-parse HEAD)"; } > "$out/env.txt"
}
