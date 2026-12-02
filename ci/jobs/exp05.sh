#!/usr/bin/env bash
# Spike library exp 05 trên runner EC2: K2a tĩnh trên 229 library, build và chạy 10 case mẫu × (C, C-san, c2rust, kiro, claude),
# negative control, control arm c2rust, ước lượng giờ máy. Thiết kế: experiments/05-library-spike/README.md.
# Không tính so sánh C với kiro hoặc claude (README mục 2).
set -euo pipefail
export OUT="$PWD/ci-out/exp05"; mkdir -p "$OUT"
export CORPUS=$HOME/corpus B=$HOME/build/exp05 RUSTUP_TOOLCHAIN=1.97.0 N_INPUTS=200
# Cả 5 battery có library (P01 cần cả case executable vì test_case của library là symlink sang đó)
export TRACTOR_PATHS="Public-Tests/B01_organic Public-Tests/B01_synthetic Public-Tests/B02_organic Public-Tests/B02_synthetic Public-Tests/P01_sphincs_plus"
SAMPLE="B01_synthetic/001_helloworld_lib B01_synthetic/029_strcspn_lib B01_organic/gaussian_kernel_lib B02_organic/aabb_lib B02_organic/encode_base64_lib B02_synthetic/memchra2_lib P01_sphincs_plus/053_blake_128f_s_initialize_hash_function_lib P01_sphincs_plus/054_blake_128f_s_prf_addr_lib P01_sphincs_plus/055_blake_128f_s_gen_message_random_lib P01_sphincs_plus/056_blake_128f_s_hash_message_lib"
HP=""; for s in kiro claude c2rust; do for c in $SAMPLE; do HP="$HP /Test-Corpus/$s/$c/"; done; done
export HARVEST_PATHS="$HP"
bash ci/setup-corpus.sh
# P01 (sphincs) cần header OpenSSL để build phần app của test_case; cài một lần trên runner, ghi lại trong env.txt
dpkg -s libssl-dev >/dev/null 2>&1 || sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q libssl-dev >/dev/null
{ rustc --version; cargo --version; clang --version | head -1; cmake --version | head -1; nproc; free -g | head -2; uname -srm
  echo "tractor $(git -C "$CORPUS/tractor" rev-parse HEAD)"; echo "harvest $(git -C "$CORPUS/harvest" rev-parse HEAD)"
  dpkg-query -W -f='libssl-dev ${Version}\n' libssl-dev
  echo "N_INPUTS=$N_INPUTS SEED=0 NC=30x5 TIMEOUT=10"; } > "$OUT/env.txt"
python3 experiments/05-library-spike/scripts/spike_lib.py static build run cost
# Chi tiết từng input nén lại; các file tổng hợp giữ dạng thường để đọc trực tiếp
tar czf "$OUT/cases.tar.gz" -C "$OUT" cases timing.json && rm -rf "$OUT/cases" "$OUT/timing.json"
ls -la "$OUT"
