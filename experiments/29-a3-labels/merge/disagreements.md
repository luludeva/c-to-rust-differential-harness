# Bất đồng giữa ba lượt nhãn A3 (1 mutant)

Sinh bởi `scripts/merge_passes.py`. Mỗi dòng: nhãn, độ tin cậy và lập luận rút gọn của từng lượt; lượt thiếu ghi "thiếu".
Tác giả điền quyết định vào `le-decisions-template.jsonl` (key, label, note) rồi chạy lại merge với `--le`.

| # | Loại | Hệ | Case | id | Vị trí | Trước → sau | Nhóm | Lượt 1 | Lượt 2 | Lượt 3 | Tác giả chọn |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | lib | gemini-3.1-pro-preview | encode_base64_lib | 11 | `src/lib.rs:38` | `let out_ptr = unsafe { calloc(out_len, 1) as *mut u8 };` → `let out_ptr = unsafe { calloc(out_len, 2) as *mut u8 };` | 2/3 | **EQ-ENV** (trung bình): Mutant đổi calloc(out_len, 1) thành calloc(out_len, 2) ở src/lib.rs:38: vùng trả về lớn gấp đôi, vẫn toàn 0. Chỉ out.len() = 4*ceil(n/3) byte được chép vào (dòng 76), nhỏ hơn out_len = 4n/3 + 4 (dòng 34), nên chuỗi kết t... | **UNKNOWN** (trung bình): calloc(out_len, 1) thành calloc(out_len, 2) (src/lib.rs:38): vùng trả về gấp đôi, vẫn toàn 0. Chỉ out.len() <= out_len - 1 byte được chép vào (lib.rs:76), nên chuỗi NUL-terminated runner đọc qua CString::from_raw không đ... | **EQ-ENV** (cao): calloc(out_len, 1) đổi thành calloc(out_len, 2) (src/lib.rs:38): cấp gấp đôi, vẫn toàn số 0. Chỉ out.len() = 4*ceil(n/3) < out_len byte đầu được ghi (dòng 76), nên byte NUL kết thúc luôn nằm trong out_len byte đầu ở cả h... |  |
