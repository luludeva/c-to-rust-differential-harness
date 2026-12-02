#!/usr/bin/env bash
# Lượt chính RQ1, lib, shard 1/2 (sinh bởi ci/make-main-jobs.py; 62 case, 240 bản dịch).
# Ước tính: x1 0.5 giờ thực (1.5 giờ công), x3 1.2 giờ thực (3.7 giờ công), x10 3.7 giờ thực (11.1 giờ công)
# Chạy sau Protocol Freeze: đặt FREEZE_TAG dưới đây hoặc ghi nhánh config/freeze (ci-config/freeze.env); L* từ config/lstar.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-main-lib-1of2"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
bash ci/build-clean-old.sh | tee -a "$PROV"
# Chạy tiếp từ kết quả dở trên results/rq1-main-lib-1of2 (job kẹt ở sh_geti, huỷ rồi cứu bằng
# .github/workflows/salvage.yml; record.Store bỏ qua (case, seed) đã có). Cùng cơ chế rq1-main-exe-2of2; khác: file .gz trong
# split-files.txt mà thiếu phần (bản cứu đã bỏ div/ vì gói quá lớn) thì DỪNG, không chạy tiếp thiếu div.
if git fetch -q --depth=1 origin "+refs/heads/results/rq1-main-lib-1of2:refs/remotes/origin/results/rq1-main-lib-1of2" 2>/dev/null \
   && prev=$(git rev-parse "refs/remotes/origin/results/rq1-main-lib-1of2") && git cat-file -e "$prev:ci-out/rq1-main-lib-1of2/rq1-lib.jsonl" 2>/dev/null; then
  git archive "$prev" ci-out/rq1-main-lib-1of2 2>/dev/null | tar -x -C "$ROOT" --exclude="ci-out/rq1-main-lib-1of2/div/*.jsonl" \
    --exclude="ci-out/rq1-main-lib-1of2/div/*.jsonl.part[0-9][0-9][0-9]"
  git archive "$prev" ci-out/split-files.txt 2>/dev/null | tar -x -C "$ROOT" 2>/dev/null || true
  if [ -f "$ROOT/ci-out/split-files.txt" ]; then
    while read -r f sum; do case "$f" in *.gz)
      ls "$ROOT/$f".part[0-9][0-9][0-9] >/dev/null 2>&1 || { echo "thiếu phần của $f trên results (bản cứu không có div?), dừng"; exit 2; }
      cat "$ROOT/$f".part[0-9][0-9][0-9] > "$ROOT/$f" && rm -f "$ROOT/$f".part[0-9][0-9][0-9]
      [ "$(sha256sum "$ROOT/$f" | cut -d" " -f1)" = "$sum" ] || { echo "sha256 lệch sau khi ghép $f, dừng"; exit 2; };; esac
    done < "$ROOT/ci-out/split-files.txt"; rm -f "$ROOT/ci-out/split-files.txt"
  fi
  [ -f "$OUT/provenance.txt" ] && mv "$OUT/provenance.txt" "$OUT/provenance-prev.txt"; : > "$PROV"
  echo "chạy tiếp từ results/rq1-main-lib-1of2 $prev: $(wc -l < "$OUT/rq1-lib.jsonl") bản ghi" | tee -a "$PROV"
  for p0 in "$OUT"/div/*.jsonl.gz.part000; do [ -e "$p0" ] || continue; f=${p0%.part000}
    cat "$f".part[0-9][0-9][0-9] > "$f" && rm -f "$f".part[0-9][0-9][0-9]
    gzip -t "$f" || { echo "gzip hỏng sau khi ghép $f, dừng"; exit 2; }
    echo "ghép $(basename "$f") không có sha256 (bản cứu thiếu split-files.txt), kiểm bằng gzip -t" | tee -a "$PROV"; done
fi
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_lstar "$ROOT/ci-in/sweep-a7" "$PROV"
mr_p_rep_lib "$ROOT/ci-in/census-lib3" "$PROV"
BUDGET=$(mr_budget_args lib "$LSTAR_LIB"); echo "ngân sách lib: $BUDGET" | tee -a "$PROV"
mr_machine "$OUT" "$HOME/build/rq1-main"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
# Heartbeat: báo đơn vị đang chạy, đánh dấu đơn vị quá 4 giờ (trần mềm, chỉ đánh dấu), đẩy checkpoint 2 giờ/lần.
# PUSH_TOKEN chỉ để heartbeat dùng, xoá khỏi môi trường trước khi chạy harness (bản dịch chạy trong môi trường đó).
bash ci/heartbeat.sh "$OUT" rq1-main-lib-1of2 $$ & unset PUSH_TOKEN
python3 -m harness.main_run --kind lib --out "$OUT" --freeze-tag "$FREEZE_TAG" $BUDGET --workers 6 --timeout 10 \
  --cases B01_organic/contrast_ratio_lib,B01_organic/merge_sort_lib,B01_organic/to_barycentric_lib,B01_synthetic/014_dead_code_lib,B01_synthetic/023_struct_and_errno_lib,B01_synthetic/027_ctype_ascii_lib,B01_synthetic/042_float_union_lib,B02_organic/agglom_lib,B02_organic/capsule_lib,B02_organic/decode_base64_lib,B02_organic/file_queue_lib,B02_organic/gjk_cache_lib,B02_organic/gjk_lib,B02_organic/lines_in_buffer_lib,B02_organic/sh_geti_lib,B02_organic/unfilter_lib,B02_synthetic/arity_lib,B02_synthetic/betagamma_lib,B02_synthetic/buffapp_lib,B02_synthetic/complexmode_lib,B02_synthetic/confusion_lib,B02_synthetic/gotomach_lib,B02_synthetic/mathop_lib,B02_synthetic/maxnmin_lib,P01_sphincs_plus/057_blake_128f_r_initialize_hash_function_lib,P01_sphincs_plus/060_blake_128f_r_hash_message_lib,P01_sphincs_plus/062_blake_128s_s_prf_addr_lib,P01_sphincs_plus/065_blake_128s_r_initialize_hash_function_lib,P01_sphincs_plus/067_blake_128s_r_gen_message_random_lib,P01_sphincs_plus/068_blake_128s_r_hash_message_lib,P01_sphincs_plus/070_blake_192f_s_prf_addr_lib,P01_sphincs_plus/073_blake_192f_r_initialize_hash_function_lib,P01_sphincs_plus/075_blake_192f_r_gen_message_random_lib,P01_sphincs_plus/076_blake_192f_r_hash_message_lib,P01_sphincs_plus/078_blake_192s_s_prf_addr_lib,P01_sphincs_plus/081_blake_192s_r_initialize_hash_function_lib,P01_sphincs_plus/083_blake_192s_r_gen_message_random_lib,P01_sphincs_plus/084_blake_192s_r_hash_message_lib,P01_sphincs_plus/086_blake_256f_s_prf_addr_lib,P01_sphincs_plus/089_blake_256f_r_initialize_hash_function_lib,P01_sphincs_plus/091_blake_256f_r_gen_message_random_lib,P01_sphincs_plus/092_blake_256f_r_hash_message_lib,P01_sphincs_plus/094_blake_256s_s_prf_addr_lib,P01_sphincs_plus/097_blake_256s_r_initialize_hash_function_lib,P01_sphincs_plus/099_blake_256s_r_gen_message_random_lib,P01_sphincs_plus/100_blake_256s_r_hash_message_lib,P01_sphincs_plus/102_sha2_128f_s_prf_addr_lib,P01_sphincs_plus/104_sha2_128f_s_hash_message_lib,P01_sphincs_plus/105_sha2_128f_r_initialize_hash_function_lib,P01_sphincs_plus/107_sha2_128f_r_gen_message_random_lib,P01_sphincs_plus/110_sha2_128s_s_prf_addr_lib,P01_sphincs_plus/112_sha2_128s_s_hash_message_lib,P01_sphincs_plus/113_sha2_128s_r_initialize_hash_function_lib,P01_sphincs_plus/115_sha2_128s_r_gen_message_random_lib,P01_sphincs_plus/117_sha2_192f_s_initialize_hash_function_lib,P01_sphincs_plus/119_sha2_192f_s_gen_message_random_lib,P01_sphincs_plus/121_sha2_192f_r_initialize_hash_function_lib,P01_sphincs_plus/123_sha2_192f_r_gen_message_random_lib,P01_sphincs_plus/125_sha2_192s_s_initialize_hash_function_lib,P01_sphincs_plus/127_sha2_192s_s_gen_message_random_lib,P01_sphincs_plus/129_sha2_192s_r_initialize_hash_function_lib,P01_sphincs_plus/131_sha2_192s_r_gen_message_random_lib
bash ci/auto-shutdown.sh
