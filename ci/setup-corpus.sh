#!/usr/bin/env bash
# Clone corpus theo commit đã pin (experiments/02-harvest-repro/results/corpus-pin.txt) vào $CORPUS, dùng lại giữa các job.
# Idempotent. Sparse checkout chỉ lấy phần cần dùng; thêm đường dẫn bằng HARVEST_PATHS / TRACTOR_PATHS.
set -euo pipefail
CORPUS=${CORPUS:-$HOME/corpus}
TRACTOR_COMMIT=37960ee08a7c644ee66e29855eca33903f702e67
HARVEST_COMMIT=38352c21068c8ebcf58457ee246cd97feefeea86
mkdir -p "$CORPUS"
if [ ! -d "$CORPUS/tractor/.git" ]; then
  git clone -q --filter=blob:none --no-checkout https://github.com/DARPA-TRACTOR-Program/PUBLIC-Test-Corpus "$CORPUS/tractor"
  git -C "$CORPUS/tractor" sparse-checkout init --cone
fi
git -C "$CORPUS/tractor" sparse-checkout add tools ${TRACTOR_PATHS:-}
git -C "$CORPUS/tractor" checkout -q "$TRACTOR_COMMIT"
if [ ! -d "$CORPUS/harvest/.git" ]; then
  git clone -q --filter=blob:none --no-checkout https://github.com/UW-HARVEST/harvest-agentic-translate-results "$CORPUS/harvest"
  git -C "$CORPUS/harvest" sparse-checkout init --no-cone
  : > "$CORPUS/harvest/.git/info/sparse-checkout"
fi
for p in ${HARVEST_PATHS:-}; do grep -qxF "$p" "$CORPUS/harvest/.git/info/sparse-checkout" || echo "$p" >> "$CORPUS/harvest/.git/info/sparse-checkout"; done
git -C "$CORPUS/harvest" checkout -q "$HARVEST_COMMIT" && git -C "$CORPUS/harvest" sparse-checkout reapply
# cando_binrunner build riêng ngoài workspace TRACTOR (workspace gốc khai báo member bằng glob, hỏng khi sparse)
if [ ! -x "$CORPUS/cando2/target/release/cando_binrunner" ]; then
  rm -rf "$CORPUS/cando2" && cp -r "$CORPUS/tractor/tools/cando2" "$CORPUS/cando2"
  grep -q '^\[workspace\]' "$CORPUS/cando2/Cargo.toml" || printf '\n[workspace]\n' >> "$CORPUS/cando2/Cargo.toml"
  (cd "$CORPUS/cando2" && cargo build --release -q)
fi
echo "corpus ready: tractor $(git -C "$CORPUS/tractor" rev-parse --short HEAD), harvest $(git -C "$CORPUS/harvest" rev-parse --short HEAD)"
