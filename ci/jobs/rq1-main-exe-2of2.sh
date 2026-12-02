#!/usr/bin/env bash
# Lượt chính RQ1, exe, shard 2/2 (sinh bởi ci/make-main-jobs.py; 49 case, 261 bản dịch).
# Ước tính: x1 1.4 giờ thực (4.2 giờ công), x3 3.9 giờ thực (11.8 giờ công), x10 12.4 giờ thực (37.2 giờ công)
# Chạy sau Protocol Freeze: đặt FREEZE_TAG dưới đây hoặc ghi nhánh config/freeze (ci-config/freeze.env); L* từ config/lstar.
set -euo pipefail
FREEZE_TAG="${FREEZE_TAG:-}"
ROOT="$PWD"; OUT="$ROOT/ci-out/rq1-main-exe-2of2"; mkdir -p "$OUT"; PROV="$OUT/provenance.txt"; : > "$PROV"
bash ci/build-clean-old.sh | tee -a "$PROV"
# Chạy tiếp từ kết quả dở trên results/rq1-main-exe-2of2 nếu có. Bỏ div/*.jsonl
# chưa nén (thuộc (case, seed) đang chạy dở, main_run đặt lại) để không chép hàng GB lên đĩa; ghép file .gz đã chia (ci/split-large.sh).
if git fetch -q --depth=1 origin "+refs/heads/results/rq1-main-exe-2of2:refs/remotes/origin/results/rq1-main-exe-2of2" 2>/dev/null \
   && prev=$(git rev-parse "refs/remotes/origin/results/rq1-main-exe-2of2") && git cat-file -e "$prev:ci-out/rq1-main-exe-2of2/rq1-exe.jsonl" 2>/dev/null; then
  git archive "$prev" ci-out/rq1-main-exe-2of2 2>/dev/null | tar -x -C "$ROOT" --exclude="ci-out/rq1-main-exe-2of2/div/*.jsonl" \
    --exclude="ci-out/rq1-main-exe-2of2/div/*.jsonl.part[0-9][0-9][0-9]"
  # split-files.txt có thể không có (bản cứu, checkpoint không có file trên 95 MB): lấy riêng, thiếu thì bỏ qua
  git archive "$prev" ci-out/split-files.txt 2>/dev/null | tar -x -C "$ROOT" 2>/dev/null || true
  if [ -f "$ROOT/ci-out/split-files.txt" ]; then
    while read -r f sum; do case "$f" in *.gz) cat "$ROOT/$f".part[0-9][0-9][0-9] > "$ROOT/$f" && rm -f "$ROOT/$f".part[0-9][0-9][0-9]
      [ "$(sha256sum "$ROOT/$f" | cut -d" " -f1)" = "$sum" ] || { echo "sha256 lệch sau khi ghép $f, dừng"; exit 2; };; esac
    done < "$ROOT/ci-out/split-files.txt"; rm -f "$ROOT/ci-out/split-files.txt"
  fi
  mv "$OUT/provenance.txt" "$OUT/provenance-prev.txt"; : > "$PROV"
  echo "chạy tiếp từ results/rq1-main-exe-2of2 $prev: $(wc -l < "$OUT/rq1-exe.jsonl") bản ghi" | tee -a "$PROV"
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
bash ci/heartbeat.sh "$OUT" rq1-main-exe-2of2 $$ & unset PUSH_TOKEN
python3 -m harness.main_run --kind exe --out "$OUT" --freeze-tag "$FREEZE_TAG" $BUDGET --workers 6 --timeout 10 \
  --cases B01_synthetic/001_helloworld,B01_synthetic/001_helloworld_with_header,B01_synthetic/002_stdin_echo,B01_synthetic/003_string_slicing,B01_synthetic/004_nineality_sieve,B01_synthetic/005_static_loop,B01_synthetic/009_stack_buffer_overflow,B01_synthetic/010_integer_overflow,B01_synthetic/014_dead_code,B01_synthetic/015_return_stack_buffer,B01_synthetic/018_stack_buffer_overflow_loop1,B01_synthetic/022_stdlib_div,B01_synthetic/023_struct_and_errno,B01_synthetic/024_struct_and_static,B01_synthetic/027_ctype_ascii,B01_synthetic/031_disjoint_arrays,B01_synthetic/034_cast_to_char_ptr_int,B01_synthetic/036_cast_to_char_ptr_struct,B01_synthetic/038_cast_to_char_ptr_float_no_strict_aliasing,B01_synthetic/039_cast_to_char_ptr_struct_no_strict_aliasing,B01_synthetic/042_float_union,B02_organic/underhanded_c_luggage,B02_synthetic/generic_foreach,B02_synthetic/hashmap_tree,B02_synthetic/macrodepth_add_5,B02_synthetic/memcpy_fun_buffers,B02_synthetic/strcmp,B02_synthetic/strcpy,P01_sphincs_plus/006_sphincs_PQCgenKAT_sign_blake_128f_robust,P01_sphincs_plus/007_sphincs_PQCgenKAT_sign_blake_128s_simple,P01_sphincs_plus/008_sphincs_PQCgenKAT_sign_blake_128s_robust,P01_sphincs_plus/009_sphincs_PQCgenKAT_sign_blake_192f_simple,P01_sphincs_plus/013_sphincs_PQCgenKAT_sign_blake_256f_simple,P01_sphincs_plus/015_sphincs_PQCgenKAT_sign_blake_256s_simple,P01_sphincs_plus/018_sphincs_PQCgenKAT_sign_sha2_128f_robust,P01_sphincs_plus/019_sphincs_PQCgenKAT_sign_sha2_128s_simple,P01_sphincs_plus/020_sphincs_PQCgenKAT_sign_sha2_128s_robust,P01_sphincs_plus/022_sphincs_PQCgenKAT_sign_sha2_192f_robust,P01_sphincs_plus/029_sphincs_PQCgenKAT_sign_shake_128f_simple,P01_sphincs_plus/030_sphincs_PQCgenKAT_sign_shake_128f_robust,P01_sphincs_plus/032_sphincs_PQCgenKAT_sign_shake_128s_robust,P01_sphincs_plus/034_sphincs_PQCgenKAT_sign_shake_192f_robust,P01_sphincs_plus/038_sphincs_PQCgenKAT_sign_shake_256f_robust,P01_sphincs_plus/042_sphincs_PQCgenKAT_sign_haraka_128f_robust,P01_sphincs_plus/043_sphincs_PQCgenKAT_sign_haraka_128s_simple,P01_sphincs_plus/046_sphincs_PQCgenKAT_sign_haraka_192f_robust,P01_sphincs_plus/047_sphincs_PQCgenKAT_sign_haraka_192s_simple,P01_sphincs_plus/051_sphincs_PQCgenKAT_sign_haraka_256s_simple,P01_sphincs_plus/052_sphincs_PQCgenKAT_sign_haraka_256s_robust
bash ci/auto-shutdown.sh
