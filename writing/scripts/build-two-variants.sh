#!/usr/bin/env bash
# Dựng hai bản khoá luận từ writing/main.tex:
#   build/thesis-en-only.pdf  : front matter toàn tiếng Anh (mặc định)
#   build/thesis-with-vi.pdf  : thêm trang tóm tắt tiếng Việt trước Abstract
# Chạy từ thư mục writing/: bash scripts/build-two-variants.sh
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
latexmk -xelatex -interaction=nonstopmode -halt-on-error -jobname=thesis-en-only main.tex
latexmk -xelatex -interaction=nonstopmode -halt-on-error -jobname=thesis-with-vi \
  -usepretex='\def\withVNAbstract{1}' main.tex
mv -f thesis-en-only.pdf thesis-with-vi.pdf build/
echo "Xong: build/thesis-en-only.pdf, build/thesis-with-vi.pdf"
