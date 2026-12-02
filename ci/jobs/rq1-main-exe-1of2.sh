#!/usr/bin/env bash
# Lượt chính RQ1, exe, shard 1/2 (sinh bởi ci/make-main-jobs.py; 55 case, 287 bản dịch).
# Ước tính: x1 1.5 giờ thực (4.4 giờ công), x3 4.0 giờ thực (11.9 giờ công), x10 12.4 giờ thực (37.2 giờ công)
# Chạy sau Protocol Freeze: đặt FREEZE_TAG dưới đây hoặc ghi nhánh config/freeze (ci-config/freeze.env); L* từ config/lstar.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-main-exe-1of2"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
bash ci/build-clean-old.sh | tee -a "$PROV"
# Chạy tiếp từ kết quả dở trên results/rq1-main-exe-1of2 nếu có. Bỏ div/*.jsonl
# chưa nén (thuộc (case, seed) đang chạy dở, main_run đặt lại) để không chép hàng GB lên đĩa; ghép file .gz đã chia (ci/split-large.sh).
if git fetch -q --depth=1 origin "+refs/heads/results/rq1-main-exe-1of2:refs/remotes/origin/results/rq1-main-exe-1of2" 2>/dev/null \
   && prev=$(git rev-parse "refs/remotes/origin/results/rq1-main-exe-1of2") && git cat-file -e "$prev:ci-out/rq1-main-exe-1of2/rq1-exe.jsonl" 2>/dev/null; then
  git archive "$prev" ci-out/rq1-main-exe-1of2 2>/dev/null | tar -x -C "$ROOT" --exclude="ci-out/rq1-main-exe-1of2/div/*.jsonl" \
    --exclude="ci-out/rq1-main-exe-1of2/div/*.jsonl.part[0-9][0-9][0-9]"
  # split-files.txt có thể không có (bản cứu, checkpoint không có file trên 95 MB): lấy riêng, thiếu thì bỏ qua
  git archive "$prev" ci-out/split-files.txt 2>/dev/null | tar -x -C "$ROOT" 2>/dev/null || true
  if [ -f "$ROOT/ci-out/split-files.txt" ]; then
    while read -r f sum; do case "$f" in *.gz) cat "$ROOT/$f".part[0-9][0-9][0-9] > "$ROOT/$f" && rm -f "$ROOT/$f".part[0-9][0-9][0-9]
      [ "$(sha256sum "$ROOT/$f" | cut -d" " -f1)" = "$sum" ] || { echo "sha256 lệch sau khi ghép $f, dừng"; exit 2; };; esac
    done < "$ROOT/ci-out/split-files.txt"; rm -f "$ROOT/ci-out/split-files.txt"
  fi
  mv "$OUT/provenance.txt" "$OUT/provenance-prev.txt"; : > "$PROV"
  echo "chạy tiếp từ results/rq1-main-exe-1of2 $prev: $(wc -l < "$OUT/rq1-exe.jsonl") bản ghi" | tee -a "$PROV"
fi
source ci/fetch-results.sh; source ci/main-run-env.sh
mr_history; mr_freeze "$PROV"
mr_lstar "$ROOT/ci-in/sweep-a7" "$PROV"
BUDGET=$(mr_budget_args exe "$LSTAR_EXE"); echo "ngân sách exe: $BUDGET" | tee -a "$PROV"
mr_machine "$OUT" "$HOME/build/rq1-main"
source ci/disk-guard.sh
trap 'dg_stop' EXIT
source ci/mem-cgroup.sh
# Heartbeat: báo đơn vị đang chạy, đánh dấu đơn vị quá 4 giờ (trần mềm, chỉ đánh dấu), đẩy checkpoint 2 giờ/lần.
# PUSH_TOKEN chỉ để heartbeat dùng, xoá khỏi môi trường trước khi chạy harness (bản dịch chạy trong môi trường đó).
bash ci/heartbeat.sh "$OUT" rq1-main-exe-1of2 $$ & unset PUSH_TOKEN
python3 -m harness.main_run --kind exe --out "$OUT" --freeze-tag "$FREEZE_TAG" $BUDGET --workers 6 --timeout 10 \
  --cases B01_synthetic/006_static_alias,B01_synthetic/007_errno_pow,B01_synthetic/008_long_run,B01_synthetic/011_uninit_char_ptr,B01_synthetic/012_uninit_int_ptr,B01_synthetic/013_poor_quality_addition,B01_synthetic/016_divide_by_zero_float,B01_synthetic/017_signed_length_confusion,B01_synthetic/019_integer_overflow_char_max_multiply,B01_synthetic/021_complex_goto,B01_synthetic/025_struct_and_errno_and_static,B01_synthetic/026_goto_and_static,B01_synthetic/028_strchr,B01_synthetic/029_strcspn,B01_synthetic/030_mutable_buffer_overlap_extrahard,B01_synthetic/032_comma_operator,B01_synthetic/033_bitfield,B01_synthetic/035_cast_to_char_ptr_float,B01_synthetic/037_cast_to_char_ptr_int_no_strict_aliasing,B01_synthetic/040_storage_class_auto,B01_synthetic/041_storage_class_register,B01_synthetic/043_iso646_and_digraphs,B02_synthetic/char_to_bool,B02_synthetic/container_of,B02_synthetic/memmove,B02_synthetic/mutable_duplication_dag,B02_synthetic/pointer_comparison_ascii_art,P00_perlin_noise/001_perlin_noise,P01_sphincs_plus/005_sphincs_PQCgenKAT_sign_blake_128f_simple,P01_sphincs_plus/010_sphincs_PQCgenKAT_sign_blake_192f_robust,P01_sphincs_plus/011_sphincs_PQCgenKAT_sign_blake_192s_simple,P01_sphincs_plus/012_sphincs_PQCgenKAT_sign_blake_192s_robust,P01_sphincs_plus/014_sphincs_PQCgenKAT_sign_blake_256f_robust,P01_sphincs_plus/016_sphincs_PQCgenKAT_sign_blake_256s_robust,P01_sphincs_plus/017_sphincs_PQCgenKAT_sign_sha2_128f_simple,P01_sphincs_plus/021_sphincs_PQCgenKAT_sign_sha2_192f_simple,P01_sphincs_plus/023_sphincs_PQCgenKAT_sign_sha2_192s_simple,P01_sphincs_plus/024_sphincs_PQCgenKAT_sign_sha2_192s_robust,P01_sphincs_plus/025_sphincs_PQCgenKAT_sign_sha2_256f_simple,P01_sphincs_plus/026_sphincs_PQCgenKAT_sign_sha2_256f_robust,P01_sphincs_plus/027_sphincs_PQCgenKAT_sign_sha2_256s_simple,P01_sphincs_plus/028_sphincs_PQCgenKAT_sign_sha2_256s_robust,P01_sphincs_plus/031_sphincs_PQCgenKAT_sign_shake_128s_simple,P01_sphincs_plus/033_sphincs_PQCgenKAT_sign_shake_192f_simple,P01_sphincs_plus/035_sphincs_PQCgenKAT_sign_shake_192s_simple,P01_sphincs_plus/036_sphincs_PQCgenKAT_sign_shake_192s_robust,P01_sphincs_plus/037_sphincs_PQCgenKAT_sign_shake_256f_simple,P01_sphincs_plus/039_sphincs_PQCgenKAT_sign_shake_256s_simple,P01_sphincs_plus/040_sphincs_PQCgenKAT_sign_shake_256s_robust,P01_sphincs_plus/041_sphincs_PQCgenKAT_sign_haraka_128f_simple,P01_sphincs_plus/044_sphincs_PQCgenKAT_sign_haraka_128s_robust,P01_sphincs_plus/045_sphincs_PQCgenKAT_sign_haraka_192f_simple,P01_sphincs_plus/048_sphincs_PQCgenKAT_sign_haraka_192s_robust,P01_sphincs_plus/049_sphincs_PQCgenKAT_sign_haraka_256f_simple,P01_sphincs_plus/050_sphincs_PQCgenKAT_sign_haraka_256f_robust
bash ci/auto-shutdown.sh
