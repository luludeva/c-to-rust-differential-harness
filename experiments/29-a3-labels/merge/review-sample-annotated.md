# Mẫu tác giả duyệt nhãn A3, bản chú giải

Sinh bởi `scripts/annotate_sample.py`. Cùng mẫu với `review-sample.md`. Lập luận là TRÍCH nguyên văn từ file nhãn (cắt bớt,
không viết lại). "Phát lại" là chạy lại witness của từng lượt bằng `try_input.py` vào `merge/le-replay/`, tách khỏi labels/.
Nhãn NE đứng khi phát lại cho `harness_would_catch: true`. 

## exe

### exe #1: c2saferrust / qmath / m9: **EQ** (cao/cao/cao)

- Vị trí `src/q_math.rs:913`, `let mut i: uint32_t = 0;` → `let mut i: uint32_t = 1;`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Dòng 913 khởi tạo i: u32 (uint32_t = __uint32_t = u32, q_math.rs:36) bằng 1 thay vì 0. Trước mọi lần đọc i, memcpy ở q_math.rs:919-923 chép đủ size_of::<c_float>() = 4 byte từ y vào i, ghi đè toàn bộ 4 byte của i với mọi giá trị number. memcpy là libc extern (q_math.rs:7). Giá trị khởi tạo không bao giờ được đọc nên quan sát không đổi với mọi input. Q_rsqrt chỉ được gọi từ VectorNormalizeFast (main.rs:74), luôn chạy…
- Lượt 2 (EQ): Mutant đổi giá trị khởi tạo của i trong Q_rsqrt (src/q_math.rs:913) từ 0 thành 1. Trước mọi lần đọc, i bị ghi đè toàn bộ bởi memcpy 4 byte từ y (src/q_math.rs:919-923, size_of c_float = 4 = size_of uint32_t, memcpy là libc extern src/q_math.rs:7). Lần đọc đầu tiên ở dòng 924 dùng giá trị sau memcpy, nên giá trị khởi tạo không bao giờ được quan sát với mọi input. Đã thử 3 input (3 4 0; 0 0 0; -1e-30 nan 2): orig và m…
- Lượt 3 (EQ): Mutant đổi giá trị khởi tạo của i (uint32_t, 4 byte) từ 0 thành 1 ở src/q_math.rs:913. Ngay sau đó memcpy ở src/q_math.rs:919-923 chép size_of::<c_float>() = 4 byte từ y vào &i, ghi đè toàn bộ i trước lần đọc đầu tiên ở src/q_math.rs:924. Không có đường nào đọc i giữa khởi tạo và memcpy, không có nhánh bỏ qua memcpy. Do đó với mọi input, giá trị i dùng ở dòng 924 trùng bản gốc. Ba input thử (3 4 0; 0 0 0; -1e20 nan …

### exe #3: c2saferrust / static_vars_fpts / m4: **NE** (cao/cao/cao)

- Vị trí `src/analyzer.rs:171`, `if num_common_words < 100 as ::core::ffi::c_int {` → `if num_common_words <= 100 as ::core::ffi::c_int {`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi điều kiện analyzer.rs:171 từ num_common_words < 100 thành <= 100. Khi đã có 100 từ phân biệt và gặp từ thứ 101 (menu 1, text >= 101 identifier khác nhau), bản gốc và C (analyzer.c track_word) bỏ qua, còn mutant đi vào nhánh: strncpy ghi ra ngoài common_words (UB phía Rust) rồi analyzer.rs:178 chỉ số common_words[100] bị bounds check, panic 'index out of bounds: the len is 100 but the index is 100', tiến trình ch…
  - witness `{"argv": [], "stdin": "1\nw0 w1 w2 w3 w4 w5 w6 w7 w8 w9 w10 w11 w12 w13 w14 w15 w16 w17 w18 w19\nw20 w21 w22 w23 w24 w25 w26 w27 w28 w29 w30 w31 w32 w33 w34 w35 w36 w37 w38 w39\nw40 w41 w42 w43 w44 w…`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Mutant đổi điều kiện num_common_words < 100 thành <= 100 trong track_word (src/analyzer.rs:171). Khi đã có 100 từ khác nhau và gặp từ thứ 101, mutant vào nhánh thêm từ với chỉ số 100; strncpy ghi qua con trỏ ngoài mảng rồi phép index có kiểm biên common_words[100] ở src/analyzer.rs:178 panic trong hàm extern "C", tiến trình abort (SIGABRT). C (test_case/src/analyzer.c:38) và bản gốc bỏ qua từ thứ 101 và thoát 0. Inp…
  - witness `{"argv": [], "stdin": "1\nw0 w1 w2 w3 w4 w5 w6 w7 w8 w9 w10 w11 w12 w13 w14 w15 w16 w17 w18 w19\nw20 w21 w22 w23 w24 w25 w26 w27 w28 w29 w30 w31 w32 w33 w34 w35 w36 w37 w38 w39\nw40 w41 w42 w43 w44 w…`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi num_common_words < 100 thành <= 100 trong track_word (src/analyzer.rs:171). num_common_words chỉ reset trong analyzer_init, tăng mỗi từ mới (src/analyzer.rs:182). Khi đã có 100 từ phân biệt và gặp từ thứ 101, mutant đi vào nhánh, strncpy ghi ra ngoài mảng rồi chỉ số common_words[100] (src/analyzer.rs:178) bị bounds check, panic trong hàm extern "C" nên process abort (SIGABRT), stderr có thông báo panic. C…
  - witness `{"argv": [], "stdin": "1\nw0 w1 w2 w3 w4 w5 w6 w7 w8 w9 w10 w11 w12 w13 w14 w15 w16 w17 w18 w19\nw20 w21 w22 w23 w24 w25 w26 w27 w28 w29 w30 w31 w32 w33 w34 w35 w36 w37 w38 w39\nw40 w41 w42 w43 w44 w…`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### exe #4: c2saferrust / static_vars_fpts / m8: **NE** (cao/cao/cao)

- Vị trí `src/tokenizer.rs:374`, `length = length.wrapping_add(1);` → `length = length.wrapping_add(2);`; vào mẫu vì: NE
- Lượt 1 (NE): tokenizer.rs:374 trong scan_comment (nhánh block comment, khi gặp '*' rồi '/') tăng length thêm 2 thay vì 1. Ký tự ghi vào buffer giữ nguyên (chỉ số fresh8 là giá trị cũ), nhưng token.length lớn hơn 1, nên create_token tính token.column = current_column - length (tokenizer.rs:240) nhỏ hơn 1. Menu 6 (interactive_tokenizer) in cột mỗi token (main.rs:280). Input chứng cứ '/* a */ x': C và bản gốc in (L1:C1), mutant in …
  - witness `{"argv": [], "stdin": "6\n/* a */ x\n\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Mutant đổi bước tăng length sau khi đọc dấu '/' đóng block comment trong scan_comment (src/tokenizer.rs:374) từ +1 thành +2. Token COMMENT của mọi block comment đóng được có length lớn hơn 1, nên create_token tính column = current_column - length nhỏ hơn 1 (src/tokenizer.rs:236). find_patterns in 'Line %d, Column %d' cho token khớp pattern (src/analyzer.rs:386-391). Input chứng cứ: menu 1, text 'ab /* xy */ cd', dòn…
  - witness `{"argv": [], "stdin": "1\nab /* xy */ cd\n\n5\nxy\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi length.wrapping_add(1) thành wrapping_add(2) ở nhánh gặp '*/' trong scan_comment (src/tokenizer.rs:374). Kết quả length của token comment khối dư 1; ký tự buffer[length-1] vẫn là 0 nên value giống nhau, nhưng create_token tính column = current_column - token.length (src/tokenizer.rs:240), nên cột bị lệch 1. Cột được in ở interactive_tokenizer (src/main.rs:279-285). Input chứng cứ: menu 6, dòng '/* hi */ x…
  - witness `{"argv": [], "stdin": "6\n/* hi */ x\n\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### exe #5: c2saferrust / static_vars_fpts / m10: **EQ** (cao/cao/cao)

- Vị trí `src/analyzer.rs:375`, `line: 0,` → `line: 1,`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): analyzer.rs:375 đổi trường line của biến token khởi tạo trong find_patterns từ 0 thành 1. Biến này bị gán nguyên struct ở analyzer.rs:379 (token = next_token()), lệnh đầu của loop, trước mọi lần đọc; token.line chỉ được đọc ở analyzer.rs:388 sau lần gán đó. Nhánh return sớm (362-364) nằm trước khởi tạo. Do đó giá trị khởi tạo không quan sát được với mọi stdin.
- Lượt 2 (EQ): Mutant đổi trường line trong giá trị khởi tạo của biến cục bộ token trong find_patterns (src/analyzer.rs:375) từ 0 thành 1. Lệnh đầu tiên của loop (src/analyzer.rs:379) gán đè cả struct bằng kết quả tokenizer_next_token, hàm này luôn trả token đầy đủ (src/tokenizer.rs:423-498). Không có lần đọc token trước dòng 379, token.line chỉ được đọc ở src/analyzer.rs:388 sau khi đã gán đè, và sau loop token không được dùng (s…
- Lượt 3 (EQ): Mutant đổi trường line của giá trị khởi tạo biến token trong find_patterns từ 0 thành 1 (src/analyzer.rs:375). Lệnh đầu tiên của loop gán nguyên struct token = next_token() (src/analyzer.rs:379) trước mọi lần đọc token.line (src/analyzer.rs:388); giữa khởi tạo và dòng 379 không có lệnh đọc token hay nhánh thoát, sau vòng lặp chỉ in count (src/analyzer.rs:394). Giá trị khởi tạo không bao giờ được quan sát với mọi inp…

### exe #6: codex-gpt54 / static_vars_fpts / m0: **NE** (cao/cao/cao)

- Vị trí `src/main.rs:591`, `let limit = len.min(10);` → `let limit = len.min(11);`; vào mẫu vì: NE
- Lượt 1 (NE): main.rs:591 trong print_token_distribution đổi limit = len.min(10) thành len.min(11). Khi có ít nhất 11 từ phân biệt, mutant in thêm dòng '11. <word>: <n> times', trong khi C (analyzer.c print_token_distribution, giới hạn 10) và bản gốc in 10 dòng. Input chứng cứ: menu 1 với 11 identifier a..k, rồi menu 3: C và bản gốc khớp, mutant khác ở stdout, ổn định, sanitizer C không báo.
  - witness `{"argv": [], "stdin": "1\na b c d e f g h i j k\n\n3\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Mutant đổi giới hạn số từ in ra trong print_token_distribution (src/main.rs:591) từ len.min(10) thành len.min(11). Khi có ít nhất 11 từ khác nhau, mutant in thêm dòng '11. <từ>: <n> times' (src/main.rs:592-598), trong khi C chỉ in tối đa 10 (test_case/src/analyzer.c, print_token_distribution, limit = min(num_common_words, 10)). Input chứng cứ: menu 1, text 'a b c d e f g h i j k' (11 identifier), dòng trống, menu 3,…
  - witness `{"argv": [], "stdin": "1\na b c d e f g h i j k\n\n3\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi giới hạn in danh sách từ phổ biến từ len.min(10) thành len.min(11) trong print_token_distribution (src/main.rs:591). Khi bảng common_words có từ 11 từ phân biệt trở lên, mutant in thêm dòng thứ 11 (src/main.rs:592-599). C giới hạn 10 (test_case/src/analyzer.c:148). Input chứng cứ: menu 1 với dòng 'a b c d e f g h i j k a' (11 identifier phân biệt), dòng trống, rồi 3, 7: bản gốc khớp C, mutant khác ở stdou…
  - witness `{"argv": [], "stdin": "1\na b c d e f g h i j k a\n\n3\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### exe #8: codex-gpt54 / tu_linkage / m2: **NE** (cao/cao/cao)

- Vị trí `src/main.rs:423`, `return 1;` → `return 2;`; vào mẫu vì: NE
- Lượt 1 (NE): main.rs:423 trong run_engine: opcode 0 (push) thiếu immediate thì trả 2 thay vì 1. Ở mức gọi trên cùng (main.rs:572-574), rc được in thẳng ra dòng 'RC:A=.. B=.. EXT=..' (main.rs:577). Vector gốc chỉ chạm dòng này qua lời gọi lồng của opcode 7, nơi mọi rc khác 0 xử lý như nhau (main.rs:500). Input chứng cứ argv ['0']: C (engine.c:45 return 1) và bản gốc in RC:A=1 B=1 EXT=1, mutant in RC:A=2 B=2 EXT=2; khác ở stdout, …
  - witness `{"argv": ["0"], "stdin": ""}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Mutant đổi mã trả về của run_engine khi lệnh 0 (push) thiếu immediate (src/main.rs:423) từ 1 thành 2. Mã trả về của cả ba engine được in ra stdout dạng 'RC:A=.. B=.. EXT=..' (src/main.rs:572-577). Input chứng cứ argv ['0']: bản gốc in RC:A=1 B=1 EXT=1, khớp C; mutant in RC:A=2 B=2 EXT=2. Khác ở stdout, ổn định, sanitizer C không báo.
  - witness `{"argv": ["0"], "stdin": ""}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi mã trả về khi opcode 0 (push) thiếu toán hạng từ 1 thành 2 (src/main.rs:423). Mã trả về của run_engine cấp ngoài được in ở dòng RC:A=.. B=.. EXT=.. (src/main.rs:572-577). Input chứng cứ: argv ['0'] (chương trình một opcode 0 không có immediate): C và bản gốc in RC:A=1 B=1 EXT=1, mutant in RC:A=2 B=2 EXT=2; khác ở stdout, ổn định, sanitizer C không báo.
  - witness `{"argv": ["0"]}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### exe #9: codex-gpt54 / tu_linkage / m3: **EQ** (cao/cao/cao)

- Vị trí `src/main.rs:430`, `let mut b = 0;` → `let mut b = 1;`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): main.rs:430 đổi khởi tạo b từ 0 thành 1 trong nhánh opcode 1 (add). b chỉ được đọc ở main.rs:434, sau khi cả hai lần pop ở main.rs:431 thành công; IntVec::pop với Some(slot) luôn ghi *slot khi pop thành công (main.rs:25-29). Nếu pop thất bại, hàm return 2 trước khi đọc b. Vậy giá trị khởi tạo của b không bao giờ được đọc, với mọi argv và stdin.
- Lượt 2 (EQ): Mutant đổi giá trị khởi tạo của b trong nhánh opcode 1 của run_engine (src/main.rs:430) từ 0 thành 1. IntVec::pop chỉ ghi *slot khi pop thành công và trả true (src/main.rs:25-34). Nếu pop b thất bại, hoặc pop b thành công nhưng pop a thất bại (short-circuit), hàm return 2 (src/main.rs:431-432) mà không đọc b. b chỉ được đọc ở src/main.rs:434 khi cả hai pop thành công, lúc đó b đã bị gán đè. Đã thử 3 input (1; 0 5 1;…
- Lượt 3 (EQ): Mutant đổi khởi tạo b từ 0 thành 1 trong nhánh opcode 1 (src/main.rs:430). Ngay sau đó vm.stack.pop(Some(&mut b)) (src/main.rs:431): nếu pop thất bại thì hàm return 2 ngay, b không được đọc; nếu thành công thì *slot = value ghi đè b (src/main.rs:25-31). b chỉ được đọc ở src/main.rs:434 sau khi cả hai pop thành công. Vậy giá trị khởi tạo không bao giờ được quan sát với mọi input. Ba input (cộng hai số, stack chỉ có m…

### exe #13: laertes / static_vars_fpts / m4: **NE** (cao/cao/cao)

- Vị trí `src/analyzer.rs:198`, `if num_common_words < 100 as libc::c_int {` → `if num_common_words <= 100 as libc::c_int {`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): track_word (src/analyzer.rs:184-207) chỉ thêm từ mới khi num_common_words < 100; C cũng vậy (test_case/src/analyzer.c, track_word). Mutant đổi thành <= 100 nên khi đã có 100 từ phân biệt và gặp từ thứ 101, strncpy ghi vào common_words[100] (ngoài mảng) rồi phép index common_words[100][255] ở src/analyzer.rs:205 bị bounds check làm panic; panic trong extern "C" fn dẫn tới abort (signal). Input chứng cứ: menu 1 với 10…
  - witness `{"argv": [], "stdin": "1\nw0 w1 w2 w3 w4 w5 w6 w7 w8 w9 w10 w11 w12 w13 w14 w15 w16 w17 w18 w19\nw20 w21 w22 w23 w24 w25 w26 w27 w28 w29 w30 w31 w32 w33 w34 w35 w36 w37 w38 w39\nw40 w41 w42 w43 w44 w…`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi điều kiện num_common_words < 100 thành <= 100 trong track_word (src/analyzer.rs:198). num_common_words là static, chỉ reset ở analyzer_init, tăng mỗi khi gặp identifier mới (src/analyzer.rs:206). Khi đã có 100 từ khác nhau và gặp từ thứ 101, mutant vào nhánh, strncpy ghi ngoài common_words rồi truy cập common_words[100] bị bounds check, panic 'index out of bounds' (src/analyzer.rs:205), kết thúc bằng SI…
  - witness `{"argv": [], "stdin": "1\nw0 w1 w2 w3 w4 w5 w6 w7 w8 w9 w10 w11 w12 w13 w14 w15 w16 w17 w18 w19\nw20 w21 w22 w23 w24 w25 w26 w27 w28 w29 w30 w31 w32 w33 w34 w35 w36 w37 w38 w39\nw40 w41 w42 w43 w44 w…`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi điều kiện trong track_word thành num_common_words <= 100 (src/analyzer.rs:198). Khi đã có 100 từ phân biệt và gặp từ thứ 101 chưa có, bản gốc (và C, src/analyzer.c:38) bỏ qua; mutant đi vào nhánh, strncpy ra ngoài mảng rồi chỉ số common_words[100] ở src/analyzer.rs:205 bị kiểm biên và panic trong hàm extern "C", tiến trình bị abort. Input chứng cứ: menu 1 với 101 identifier phân biệt w0..w100. C và bản gố…
  - witness `{"argv": [], "stdin": "1\nw0 w1 w2 w3 w4 w5 w6 w7 w8 w9 w10 w11 w12 w13 w14 w15 w16 w17 w18 w19\nw20 w21 w22 w23 w24 w25 w26 w27 w28 w29 w30 w31 w32 w33 w34 w35 w36 w37 w38 w39\nw40 w41 w42 w43 w44 w…`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### exe #15: laertes / static_vars_fpts / m9: **NE** (cao/cao/cao)

- Vị trí `src/tokenizer.rs:331`, `length = length.wrapping_add(1);` → `length = length.wrapping_add(2);`; vào mẫu vì: NE
- Lượt 1 (NE): Trong scan_comment, nhánh block comment ghi ký tự khác '*' vào buffer[fresh9] rồi tăng length (src/tokenizer.rs:329-333). Mutant tăng 2 nên để lại byte 0 xen giữa buffer, chuỗi value bị cắt sau ký tự đầu, đồng thời token.length lớn hơn làm column = current_column - length sai (src/tokenizer.rs:192). Menu 6 in value và column của từng token (src/main.rs:279). Input chứng cứ: menu 6 với '/* abc */ x'. C và bản gốc in …
  - witness `{"argv": [], "stdin": "6\n/* abc */ x\n\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi bước tăng length từ 1 thành 2 ở nhánh ký tự thường bên trong block comment của scan_comment (src/tokenizer.rs:331). Mỗi ký tự không phải '*' để lại một ô 0 trong buffer, nên value của token COMMENT bị cắt và length lớn hơn, kéo theo token.column = current_column - length (src/tokenizer.rs create_token) khác. Menu 6 (interactive_tokenizer, src/main.rs:279-285) in value, dòng và cột của từng token, nên st…
  - witness `{"argv": [], "stdin": "6\nx /* ab */ y\n\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant tăng length thêm 2 thay vì 1 cho mỗi ký tự không phải '*' trong thân block comment (src/tokenizer.rs:331), để lại byte 0 xen giữa buffer. create_token (src/tokenizer.rs:185-192) chép value bằng strncpy nên value bị cắt ở byte 0 đầu tiên, và column = current_column - length bị lệch. find_patterns in Line/Column/value của token khớp (src/analyzer.rs:412-418). Input chứng cứ: menu 1 với "/*abc*/", rồi menu 5 tìm…
  - witness `{"argv": [], "stdin": "1\n/*abc*/\n\n5\n/*\n7\n"}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

## lib

### lib #1: c2saferrust / aabb_lib / m0: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:494`, `p: c2v { x: 0., y: 0. },` → `p: c2v { x: 1., y: 0. },`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo ax.p.x (0 thành 1) tại src/lib.rs:494. Giá trị này luôn bị ghi đè trước khi đọc: src/lib.rs:501-505 gán ax = c2xIdentity() hoặc ax = *ax_ptr ở cả hai nhánh. Hàm runner gọi là aabb (src/lib.rs:858), chỉ tới c2GJK qua c2AABBtoCapsule (src/lib.rs:739) với ax_ptr null, nên ax luôn là c2xIdentity(). Không có đường đọc ax giữa dòng 496 và 501. Hai input chạm c2GJK (nhánh capsule) cho mutant t…
- Lượt 2 (EQ): Đột biến đổi giá trị khởi tạo ax.p.x thành 1 (lib.rs:494). c2GJK chỉ được gọi từ c2AABBtoCapsule (lib.rs:739) và c2CapsuletoCapsule (lib.rs:762), cả hai truyền ax_ptr null (lib.rs:742, 765), nên lib.rs:501-502 luôn gán ax = c2xIdentity() trước mọi lần đọc ax. Giá trị khởi tạo bị ghi đè trước khi đọc với mọi input. Hai input thử (khoảng cách đúng 10 và trường hợp hit) cho bản gốc và mutant trùng nhau.
- Lượt 3 (EQ): Mutant đổi giá trị khởi tạo ax.p.x (0 thành 1) ở src/lib.rs:494. Ngay sau đó ax bị ghi đè toàn bộ ở mọi nhánh: c2xIdentity() khi ax_ptr null (src/lib.rs:502) hoặc *ax_ptr (src/lib.rs:504), trước mọi lần đọc ax. Runner chỉ gọi aabb, aabb tới c2GJK qua c2AABBtoCapsule (src/lib.rs:739) với ax_ptr null. Giá trị khởi tạo không bao giờ được đọc. Thêm: build.sha256 của mutant trùng orig_sha256 (cdylib giống hệt byte). 3 in…

### lib #5: c2saferrust / aabb_lib / m4: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:550`, `sB: c2v { x: 0., y: 0. },` → `sB: c2v { x: 1., y: 0. },`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đột biến đổi s.d.sB.x khởi tạo (0 thành 1) tại src/lib.rs:550. Trường s.d không bao giờ được đọc: vòng lặp chỉ ghi verts.offset(s.count) khi s.count là 1 hoặc 2 (s.count == 3 thì break ở src/lib.rs:632-634), nên s.count tối đa 3 và chỉ a, b, c được dùng. c2Witness, c2L, c2D, c2GJKSimplexMetric, c22, c23 (src/lib.rs:193-474) chỉ đọc a, b, c; phép gán struct chỉ giữa a, b, c. cache null nên khối cache không chạy. Ba i…
- Lượt 2 (EQ): Đổi giá trị khởi tạo s.d.sB.x thành 1 (lib.rs:550). s.d là phần tử thứ 4 (chỉ số 3) của verts. Chỉ số ghi duy nhất là v_0 = verts.offset(s.count) ở lib.rs:658 với s.count thuộc {1,2} (count 3 đã break ở lib.rs:632-634); nhánh cache (lib.rs:570) không chạy vì cache null. Không hàm nào đọc s.d: c2Witness, c2L, c22, c23 chỉ đọc a, b, c; c2GJKSimplexMetric chỉ gọi khi có cache. Hai input thử trùng nhau.
- Lượt 3 (EQ): Mutant đổi giá trị khởi tạo s.d.sB.x (0 thành 1) ở src/lib.rs:550. Đỉnh thứ tư s.d không bao giờ được đọc: c22, c23, c2L, c2D, c2Witness, c2GJKSimplexMetric chỉ dùng a, b, c (src/lib.rs:193-473); truy cập qua verts.offset chỉ ở 570/711 (nhánh cache, cache null trên đường runner, src/lib.rs:750), 619-620 (chỉ đọc iA/iB với i_0 < s.count <= 3) và 658 (ghi, s.count thuộc {1,2} vì count 3 đã break ở 632). Không có sao c…

### lib #6: c2saferrust / aabb_lib / m5: **EQ** (trung bình/trung bình/trung bình)

- Vị trí `src/lib.rs:236`, `(*s).a.u = 1.0f32;` → `(*s).a.u = 2.0f32;`; vào mẫu vì: tin cậy khác cao
- Lượt 1 (EQ): Đột biến đặt s.a.u = 2 thay vì 1 ở nhánh u <= 0 của c22 (src/lib.rs:236), nhánh này đặt count = 1. Với count 1, c2L, c2D, c2Witness, c2GJKSimplexMetric không đọc a.u (src/lib.rs:193, 337, 372, 456). Nếu vòng lặp tiếp tục, đỉnh mới ghi vào b, count = 2 và lần c22 kế tiếp ghi lại a.u ở mọi nhánh (src/lib.rs:231, 235-236, 240) trước khi đọc. a.u = 2 chỉ bị đọc khi vòng lặp thoát do iter == 20 (src/lib.rs:615) ngay sau …
- Lượt 2 (EQ): Đổi a.u = 1 thành 2 ở nhánh u <= 0 của c22 (lib.rs:236), sau đó count = 1. Với count 1, c2L, c2D, c2Witness không đọc u (lib.rs:459, 339, 376). Ở vòng sau, c22 hoặc c23 ghi lại a.u ở mọi nhánh trước khi đọc (lib.rs:231-243, 265-315). a.u = 2 chỉ được đọc nếu vòng lặp thoát do iter đạt 20 (lib.rs:615) ngay sau khi thêm đỉnh, khi đó c2Witness count 2 dùng a.u. Bước chưa kiểm chặt: không chứng minh được vòng GJK không …
- Lượt 3 (EQ): Mutant gán s.a.u=2 thay vì 1 trong nhánh u<=0 của c22 (src/lib.rs:236), nhánh này đặt count=1. Với count=1, c2L (459), c2D (339), c2Witness (375-378), c2GJKSimplexMetric không đọc u. Khi vòng lặp thêm đỉnh (count=2), lần lặp sau c22/c23 gán lại a.u ở mọi nhánh (src/lib.rs:230-244, 262-316). a.u cũ chỉ được đọc nếu vòng thoát do iter đạt 20 ngay sau lần thêm đỉnh đó (src/lib.rs:615, 677-678). Bước chưa chứng minh chặ…

### lib #7: c2saferrust / aabb_lib / m7: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:144`, `x.p = c2V(0.0f32, 0.0f32);` → `x.p = c2V(0.0f32, 1.0f32);`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi c2xIdentity thành tịnh tiến (0, 1) (src/lib.rs:144). c2GJK dùng c2xIdentity cho cả ax và bx (src/lib.rs:502, 507) vì c2AABBtoCapsule truyền null. Tịnh tiến bằng nhau hai phía lẽ ra triệt tiêu, nhưng phép cộng float và tổ hợp trọng số trong c2Witness (src/lib.rs:372-446) làm tròn khác, nên dist quanh biên rA + rB = 10 đổi phía (src/lib.rs:691), đổi bit 4 của kết quả. Input chứng cứ: AABB suy biến y = 30,…
  - witness `{"lib_state_in": {"min_x": -95.1112518, "min_y": 30.0, "max_x": -20.4244061, "max_y": 30.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2xIdentity (lib.rs:144) cho phép tịnh tiến p = (0,1) thay vì (0,0); c2GJK dùng nó cho cả ax và bx (lib.rs:502, 507) vì con trỏ null. Tịnh tiến cả hai hình làm đổi làm tròn số thực trong c2Mulxv (lib.rs:222), nên khoảng cách sát ngưỡng 10 (rB) có thể đổi phía của phép so lib.rs:691. Witness: bản gốc và C trả 5, mutant trả 1 (bit va chạm capsule mất), ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -72.0, "min_y": -2.3923869e-12, "max_x": -29.999998, "max_y": 30.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi c2xIdentity thành tịnh tiến (0,1) (src/lib.rs:144). c2GJK dùng nó cho cả ax và bx (src/lib.rs:502, 507) khi gọi từ c2AABBtoCapsule. Về toán, tịnh tiến chung triệt tiêu, nhưng trong float các toạ độ cộng 1 rồi trừ và tổ hợp trọng số ở c2Witness (src/lib.rs:380-395) làm tròn khác, nên dist ở biên đúng 10 (cạnh trên hộp y=30 dưới đầu capsule (-40,40)) lệch qua 10 và đổi bit va chạm capsule. Input chứng cứ: C…
  - witness `{"lib_state_in": {"min_x": -48.61948776245117, "min_y": -95.38496398925781, "max_x": 120.0827407836914, "max_y": 30.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #8: c2saferrust / aabb_lib / m8: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:144`, `x.p = c2V(0.0f32, 0.0f32);` → `x.p = c2V(1.0f32, 0.0f32);`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi c2xIdentity thành tịnh tiến (1, 0) (src/lib.rs:144). c2GJK dùng c2xIdentity cho cả ax và bx (src/lib.rs:502, 507). Tịnh tiến bằng nhau hai phía làm thay đổi làm tròn trong c2Mulxv và tổ hợp c2Witness (src/lib.rs:372-446), nên dist quanh biên rA + rB = 10 đổi phía ở src/lib.rs:691, đổi bit 4 của kết quả. Input chứng cứ: AABB suy biến x = -50, cách đầu capsule (-40, 40) đúng 10; C và bản gốc trả 4, mutant…
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": -55.0, "max_x": -50.0, "max_y": 72.946991, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2xIdentity (lib.rs:144) cho phép tịnh tiến p = (1,0); c2GJK dùng cho cả ax và bx (lib.rs:502, 507). Tịnh tiến làm đổi làm tròn trong c2Mulxv (lib.rs:222), khoảng cách sát ngưỡng 10 đổi phía phép so lib.rs:691. Witness: bản gốc và C trả 1, mutant trả 5 (thêm bit va chạm capsule), ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -105.217224, "min_y": -136.17024, "max_x": -50.0, "max_y": 54.427628, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi c2xIdentity thành tịnh tiến (1,0) (src/lib.rs:144), dùng cho cả ax và bx trong c2GJK (src/lib.rs:502, 507). Tịnh tiến chung triệt tiêu về toán nhưng tổ hợp trọng số trong c2Witness (src/lib.rs:380-395) làm tròn khác, nên dist ở biên đúng 10 (cạnh phải hộp x=-50 cạnh đầu capsule (-40,40)) lệch và đổi bit va chạm capsule. Input chứng cứ: C và bản gốc trả returns=1, mutant trả 5; ổn định, sanitizer C không b…
  - witness `{"lib_state_in": {"min_x": -118.0, "min_y": -27.3602294921875, "max_x": -50.0, "max_y": 48.29133224487305, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #9: c2saferrust / aabb_lib / m10: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:667`, `if iA_0 == saveA[i_1 as usize] && iB_0 == saveB[i_1 as usize] {` → `if iA_0 != saveA[i_1 as usize] && iB_0 == saveB[i_1 as usize] {`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Đột biến đổi iA_0 == saveA[i] thành != trong kiểm tra đỉnh trùng (src/lib.rs:667). Mutant coi đỉnh mới là trùng khi khác chỉ số AABB nhưng cùng chỉ số capsule, nên dừng GJK sớm với simplex 1 đỉnh (src/lib.rs:674-675) và tính dist giữa đỉnh (min_x, min_y) và đầu capsule (-40, 40). Input AABB (-100,30)-(-45,50): cạnh phải cách đầu capsule 5 < 10 nên C và bản gốc trả 4; mutant dừng ở vòng đầu (support chọn iA = 2, iB =…
  - witness `{"lib_state_in": {"min_x": -100.0, "min_y": 30.0, "max_x": -45.0, "max_y": 50.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi iA_0 == saveA thành != trong kiểm tra đỉnh trùng của GJK (lib.rs:667). Mutant break sớm khi đỉnh mới cùng iB nhưng khác iA, và không phát hiện đỉnh trùng thật, nên simplex cuối và dist khác. Witness (AABB đảo min_y > max_y): bản gốc và C trả 4 (va chạm capsule), mutant trả 0, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -42.0, "min_y": 100.0, "max_x": 44.14685, "max_y": -117.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi iA_0 == saveA thành != trong kiểm tra đỉnh trùng của c2GJK (src/lib.rs:667). Mutant coi đỉnh mới là trùng khi chỉ số AABB khác và chỉ số capsule bằng một đỉnh đã lưu, nên vòng lặp GJK dừng sớm (src/lib.rs:674-675) trước khi simplex đủ 3 đỉnh để báo hit, dist khác 0 và c2AABBtoCapsule báo không va chạm. Input chứng cứ: hộp [-100,-50,0,128] chứa capsule; C và bản gốc trả returns=7, mutant trả 3; ổn định, sa…
  - witness `{"lib_state_in": {"min_x": -100.0, "min_y": -50.0, "max_x": 0.0, "max_y": 128.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #10: c2saferrust / aabb_lib / m11: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:876`, `circle.r = 20.0f32;` → `circle.r = 21.0f32;`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi bán kính hình tròn từ 20 thành 21 (src/lib.rs:876). Bán kính này dùng trực tiếp trong c2CircletoAABB (src/lib.rs:793-794: d2 < r*r) cho bit 1 của kết quả. Input AABB (-49.5,-1)-(-40,1) cách tâm (-70, 0) đúng 20.5: C và bản gốc 420.25 < 400 sai, trả 0; mutant 420.25 < 441 đúng, trả 1. Hai bit còn lại bằng 0 ở cả hai bên. Khác biệt ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -49.5, "min_y": -1.0, "max_x": -40.0, "max_y": 1.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi bán kính hình tròn 20 thành 21 (lib.rs:876). c2CircletoAABB (lib.rs:789-794) so d2 < r2; AABB cách tâm (-70,0) đúng 20.5 cho kết quả khác. Witness: bản gốc và C trả 0, mutant trả 1, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -49.5, "min_y": -1.0, "max_x": -40.0, "max_y": 1.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi bán kính hình tròn (-70,0) từ 20 thành 21 (src/lib.rs:876). c2CircletoAABB so d2 < r*r (src/lib.rs:789-795), nên hộp có điểm gần nhất cách tâm trong khoảng [20,21) đổi bit va chạm hình tròn (bit 0, src/lib.rs:891-896). Input chứng cứ: hộp [-49.5,-1,-40,1], điểm gần nhất (-49.5,0) cách tâm 20,5; C và bản gốc trả returns=0, mutant trả 1; ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -49.5, "min_y": -1.0, "max_x": -40.0, "max_y": 1.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #13: c2saferrust / memchra2_lib / m8: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:84`, `if arr.is_null() \|\| size == 0 as size_t {` → `if arr.is_null() \|\| size == 1 as size_t {`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): safe_sum_array là hàm static, chỉ được gọi ở src/lib.rs:156 với arr = mảng values cục bộ (không null) và size hằng 4 (khớp test_case/src/lib.c:118). size == 0 và size == 1 (src/lib.rs:84) đều sai với size = 4, nên guard không đổi nhánh với mọi input. Đã thử 2 input, orig và mutant trùng nhau, khớp C.
- Lượt 2 (EQ): safe_sum_array chỉ có một chỗ gọi, với size là hằng 4 và arr là mảng cục bộ values (src/lib.rs:155-156). size == 0 và size == 1 đều sai khi size = 4, nên luôn chạy vòng cộng như nhau (src/lib.rs:84-93). Không input nào của runner (a, b, c, d) đổi được size. Ba input (0, INT_MIN x4, giá trị hỗn hợp) cho orig = mutant = C.
- Lượt 3 (EQ): safe_sum_array chỉ có một chỗ gọi, với arr = &values (không null) và size = 4 hằng (src/lib.rs:155-156); hàm không #[no_mangle] nên runner không gọi trực tiếp. Điều kiện size == 0 (gốc) và size == 1 (mutant) ở src/lib.rs:84 đều sai với size = 4, nên luôn tính tổng 4 phần tử như nhau. Đã thử 2 input (giá trị thường và biên INT_MIN/INT_MAX): bản gốc và mutant trùng, cùng khớp C.

### lib #15: codex-gpt54 / gaussian_kernel_lib / m1: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:38`, `if sum > 0.0_f32 {` → `if sum >= 0.0_f32 {`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi sum > 0 thành sum >= 0 (src/lib.rs:38). Với radius = 0.0, rs = 1.6/0 = inf (src/lib.rs:18), x = r*rs là NaN (r=0) hoặc ±inf, nên mọi v bị kẹp về 0 (src/lib.rs:27) và sum = 0. Bản gốc và C (test_case/src/lib.c:23) bỏ qua chuẩn hoá, dest toàn 0.0; mutant vào nhánh, isum = 1/0 = inf, dest[r] = 0*inf = NaN (src/lib.rs:44). Công cụ: orig khớp C, mutant khác C ở state, ổn định, sanitizer phía C no_report.
  - witness `{"lib_state_in": {"dest": [], "size": 9, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): sum là tổng các v đã kẹp về >= 0 nên sum > 0 và sum >= 0 chỉ khác khi sum == 0, tức mọi v bằng 0. Với radius = 0, rs = sigma/0 = inf (src/lib.rs:18); tại r = 0, x = 0*inf = NaN nên v kẹp về 0 (src/lib.rs:25-27). Bản gốc bỏ qua chuẩn hoá (src/lib.rs:38), giống C (test_case/src/lib.c:23); mutant vào nhánh, isum = 1/0 = inf, dest[0] = 0*inf = NaN (src/lib.rs:39-44). Input size=1, radius=0: C và bản gốc trả dest=[0.0], …
  - witness `{"lib_state_in": {"dest": [], "size": 1, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi sum > 0 thành sum >= 0 (src/lib.rs:38). sum = 0 khi radius = 0: rs = 1.6/0 = inf (src/lib.rs:18), r = 0 cho x = 0*inf = NaN nên v = 0 qua dòng 27, r khác 0 cho expf(inf) = inf, v = -s2 nên cũng thành 0. Bản gốc và C (test_case/src/lib.c:23) bỏ qua chuẩn hoá, dest toàn 0; mutant vào nhánh, isum = 1/0 = inf, dest[r] = 0*inf = NaN (src/lib.rs:39-44). Input chứng cứ size=9, radius=0.0: bản gốc khớp C, mutant …
  - witness `{"lib_state_in": {"dest": [], "size": 9, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #17: codex-gpt54 / aabb_lib / m0: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:103`, `count: 0,` → `count: 1,`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Mutant đổi count mặc định của C2Simplex từ 0 thành 1 (src/lib.rs:103). C2Simplex::default chỉ được gọi ở src/lib.rs:422 trong c2_gjk. Mọi lời gọi c2_gjk (src/lib.rs:590, 611) truyền cache = None nên cache_was_read luôn 0 và nhánh src/lib.rs:454-463 ghi đè s.count = 1 (cùng verts[0], div) trước mọi lần đọc s.count. Giá trị bị đổi không bao giờ được đọc, nên state/stdout không đổi với mọi input.
- Lượt 2 (EQ): C2Simplex::default() chỉ được gọi ở src/lib.rs:422 trong c2_gjk. c2_gjk chỉ được gọi từ c2_aabb_to_capsule (src/lib.rs:590-601) và c2_capsule_to_capsule, cả hai truyền cache = None, nên khối đọc cache (425-453) không chạy, cache_was_read = 0 và src/lib.rs:462 luôn ghi s.count = 1 trước mọi lần đọc s.count (473 trở đi). Giá trị count khởi tạo (0 hay 1) bị ghi đè trước khi đọc với mọi input; div cũng bị ghi đè ở 461. …
- Lượt 3 (EQ): Đột biến đổi giá trị khởi tạo count của C2Simplex::default (src/lib.rs:103) từ 0 thành 1. Default chỉ được gọi ở src/lib.rs:422 trong c2_gjk. c2_gjk chỉ được gọi từ c2_aabb_to_capsule (src/lib.rs:590) với cache = None, nên khối đọc cache (src/lib.rs:425-453) không chạy, cache_was_read = 0 và src/lib.rs:462 gán s.count = 1 trước mọi lần đọc s.count. Giá trị khởi tạo bị ghi đè trước khi đọc với mọi input; các trường k…

### lib #18: codex-gpt54 / aabb_lib / m1: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:141`, `C2r { c: 1.0, s: 0.0 }` → `C2r { c: 1.0, s: 1.0 }`; vào mẫu vì: NE
- Lượt 1 (NE): Mutant đổi rotation identity thành c=1, s=1 (src/lib.rs:141), nên c2x_identity (src/lib.rs:147) trong c2_gjk áp phép quay 45 độ kèm co giãn sqrt(2) cho cả hai shape (c2_mulxv, src/lib.rs:204). Khoảng cách GJK bị nhân sqrt(2) nhưng bán kính capsule 10 không đổi (src/lib.rs:534-537). Khi khoảng cách thật từ aabb_in tới đoạn capsule nằm trong (7.07, 10], bản gốc và C (test_case/src/lib.c:484) coi là chạm, mutant không.…
  - witness `{"lib_state_in": {"min_x": -48.5, "min_y": 40.0, "max_x": -48.5, "max_y": 40.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2_rot_identity (src/lib.rs:141) cho phép quay của ax, bx trong c2_gjk (405-406, gọi với ax_ptr = None). Với s = 1, c2_mulxv biến mọi đỉnh thành phép quay 45 độ nhân sqrt(2), nên khoảng cách GJK giữa aabb_in và capsule bị nhân sqrt(2) trong khi bán kính capsule 10 giữ nguyên (so ở 536). Hộp có góc (-48,40) cách đỉnh capsule (-40,40) đúng 8: bản gốc và C trả 4 (va chạm capsule), mutant: 8*sqrt(2) > 10 nên trả 0. Khác…
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": 38.0, "max_x": -48.0, "max_y": 40.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): c2_rot_identity (src/lib.rs:141) thành {c:1, s:1}: phép quay đơn vị trở thành quay 45 độ kèm co giãn sqrt(2), áp lên mọi đỉnh qua c2x_identity/c2_mulxv (src/lib.rs:405-406, 457-458, 501-503). Khoảng cách GJK bị nhân sqrt(2) nhưng bán kính capsule 10 thì không (src/lib.rs:534-536). AABB [-60,-48]x[30,40] cách đầu mút capsule (-40,40) đúng 8: bản gốc và C coi là va chạm (returns 4), mutant tính 8*sqrt(2) > 10 nên retu…
  - witness `{"lib_state_in": {"min_x": -60.0, "min_y": 30.0, "max_x": -48.0, "max_y": 40.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #19: codex-gpt54 / aabb_lib / m3: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:793`, `b: c2_v(-20.0, 100.0),` → `b: c2_v(-21.0, 100.0),`; vào mẫu vì: NE
- Lượt 1 (NE): Mutant dời đầu mút b của capsule cố định từ (-20, 100) sang (-21, 100) (src/lib.rs:793; C giữ (-20, 100) ở test_case/src/lib.c:635). Capsule chỉ dùng trong phép thử capsule với aabb_in qua GJK (src/lib.rs:811 -> 731 -> 590). Điểm aabb_in (-10.5, 100) cách b gốc 9.5 < r = 10 nên C và bản gốc báo chạm (bit 2, trả 4); với b đột biến khoảng cách là 10.5 > 10 nên mutant trả 0. Khác biệt ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -10.5, "min_y": 100.0, "max_x": -10.5, "max_y": 100.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Hằng ở src/lib.rs:793 là đầu b của capsule cố định trong aabb() (C: test_case/src/lib.c:635 là (-20,100)). Mutant dời đầu b sang (-21,100). Hộp có cạnh trái x = -10.5, y trong [99,101]: cách (-20,100) là 9.5 < 10 nên bản gốc và C trả 4; cách (-21,100) là 10.5 > 10 nên mutant trả 0. Khác biệt ở state returns, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -10.5, "min_y": 99.0, "max_x": -8.0, "max_y": 101.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đột biến dời đầu mút b của capsule cố định từ (-20,100) sang (-21,100) (src/lib.rs:793; C ở test_case/src/lib.c:635). AABB [-10.5,0]x[100,110] cách b gốc 9.5 (< bán kính 10, bản gốc và C returns 4) nhưng cách b mới 10.5 nên mutant thấy không va chạm, returns 0. Đã chạy: bản gốc khớp C, mutant khác C ở state, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -10.5, "min_y": 100.0, "max_x": 0.0, "max_y": 110.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #21: codex-gpt54 / aabb_lib / m6: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:783`, `r: 20.0,` → `r: 21.0,`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Mutant tăng bán kính circle cố định từ 20 lên 21 (src/lib.rs:783; C dùng 20 ở test_case/src/lib.c:627). Circle dùng ở phép thử circle với aabb_in (src/lib.rs:797 -> 698 -> 639), so d2 < r*r (src/lib.rs:643-644). Điểm aabb_in (-49.5, 0) cách tâm (-70, 0) đúng 20.5: d2 = 420.25 không nhỏ hơn 400 nên C và bản gốc trả 0, nhưng nhỏ hơn 441 nên mutant đặt bit 0 và trả 1. Khác biệt ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -49.5, "min_y": 0.0, "max_x": -49.5, "max_y": 0.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Bán kính circle cố định trong aabb() (src/lib.rs:783; C: test_case/src/lib.c:627 là 20) đổi thành 21, dùng ở c2_circle_to_aabb (643-644). Hộp có cạnh trái x = -49.5 cách tâm (-70,0) đúng 20.5: d2 = 420.25 >= 400 nên bản gốc và C trả 0, mutant 420.25 < 441 trả 1. Khác biệt ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -49.5, "min_y": -5.0, "max_x": -45.0, "max_y": 5.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đột biến tăng bán kính circle cố định từ 20 lên 21 (src/lib.rs:783; C ở test_case/src/lib.c:627). AABB [-49.5,-45]x[-5,5] cách tâm circle (-70,0) đúng 20.5: bản gốc và C có d2 = 420.25 không nhỏ hơn r2 = 400 nên returns 0; mutant có r2 = 441 nên c2_circle_to_aabb (src/lib.rs:644) trả 1, returns 1. Đã chạy: bản gốc khớp C, mutant khác C ở state, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -49.5, "min_y": -5.0, "max_x": -45.0, "max_y": 5.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #22: codex-gpt54 / aabb_lib / m7: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:146`, `p: c2_v(0.0, 0.0),` → `p: c2_v(1.0, 0.0),`; vào mẫu vì: NE
- Lượt 1 (NE): Mutant đổi tịnh tiến của c2x_identity từ (0, 0) thành (1, 0) (src/lib.rs:146), áp cho cả hai shape trong c2_gjk (src/lib.rs:405-406, 432, 457, 501, 503). Về số học thực, tịnh tiến chung không đổi khoảng cách, nhưng với f32 phép x + 1 làm tròn khi đỉnh aabb_in có x dương hoặc nhỏ, nên điểm witness và dist lệch vài ulp quanh ngưỡng r = 10 (src/lib.rs:536). Tìm bằng mô phỏng f32 rồi chạy công cụ: aabb_in (-10, 98.891, …
  - witness `{"lib_state_in": {"min_x": -10.0, "min_y": 98.89099884033203, "max_x": 6.448756217956543, "max_y": 143.2404022216797, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2x_identity (src/lib.rs:146) cho ax, bx trong c2_gjk (405-406). Mutant tịnh tiến cả hai hình theo (1,0). Về toán GJK bất biến với phép tịnh tiến chung, nhưng điểm witness a, b (c2_witness, 335-343) tính từ s_a, s_b đã cộng 1 nên làm tròn f32 khác, dist ở 529 lệch vài ulp; sát biên dist = 10 (536) phép so đổi chiều. Mô phỏng C trong thư mục làm việc tìm được hộp có góc cách đoạn capsule xấp xỉ 10; chạy thật: C và bả…
  - witness `{"lib_state_in": {"min_x": -45.2000427, "min_y": 71.8060989, "max_x": -39.9388962, "max_y": 77.0672455, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): c2x_identity (src/lib.rs:146) thành tịnh tiến (1,0). Về hình học tịnh tiến chung hai hình triệt tiêu, nhưng điểm witness a, b được tính bằng tổ hợp lồi các đỉnh đã tịnh tiến (c2_witness, src/lib.rs:335-343) nên sai số làm tròn f32 đổi, dist (src/lib.rs:529) lệch cỡ 1e-6. Khi AABB cách capsule đúng 10 thì phép so dist > r_a + r_b (src/lib.rs:536) đổi kết quả. Input AABB [-10,13.25]x[99.75,120.75] (cạnh x = -10 cách đ…
  - witness `{"lib_state_in": {"min_x": -10.0, "min_y": 99.75, "max_x": 13.25, "max_y": 120.75, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #24: codex-gpt54 / aabb_lib / m10: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:644`, `if d2 < r2 { 1 } else { 0 }` → `if d2 <= r2 { 1 } else { 0 }`; vào mẫu vì: NE
- Lượt 1 (NE): Mutant đổi d2 < r2 thành d2 <= r2 trong c2_circle_to_aabb (src/lib.rs:644; C dùng d2 < r2 ở test_case/src/lib.c:551). Circle cố định tâm (-70, 0), r = 20 nên r2 = 400. Điểm aabb_in (-50, 0) cho điểm kẹp l = (-50, 0), d2 = 400 đúng biên: C và bản gốc trả 0, mutant đặt bit 0 và trả 1. Các bit khác bằng 0 ở cả hai phía. Khác biệt ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": 0.0, "max_x": -50.0, "max_y": 0.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2_circle_to_aabb (src/lib.rs:644) đổi < thành <=; C dùng < (test_case/src/lib.c:551). Hộp có cạnh trái x = -50 chạm đúng biên circle tâm (-70,0) bán kính 20: d2 = 400 = r2. C và bản gốc trả 0, mutant trả 1 (bit 0). Khác biệt ổn định, sanitizer C không báo. Input thử đầu (min_x = -60) chứa điểm trong circle nên cả hai trả 1.
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": -5.0, "max_x": -45.0, "max_y": 5.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đột biến đổi d2 < r2 thành d2 <= r2 trong c2_circle_to_aabb (src/lib.rs:644; C dùng < ở test_case/src/lib.c:551). Circle cố định tâm (-70,0), r = 20 nên r2 = 400. AABB [-50,-45]x[-5,5] có điểm gần nhất (-50,0), d2 = 400 đúng biên: bản gốc và C trả 0 (returns 0), mutant trả 1 (returns 1). Đã chạy hai lần: bản gốc khớp C, mutant khác C ở state, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": -5.0, "max_x": -45.0, "max_y": 5.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #25: codex-gpt54 / encode_base64_lib / m7: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:43`, `let mut b2: u8 = 0;` → `let mut b2: u8 = 1;`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Giá trị khởi tạo b2 (src/lib.rs:43) chỉ còn sống khi điều kiện i + 1 < size ở dòng 48 sai; khi đúng b2 bị ghi đè ở dòng 49. Lúc điều kiện sai, b2 chỉ đi vào b5 qua b2 >> 4 (dòng 57), mà 1 >> 4 = 0 = 0 >> 4; b6 (dòng 58) có đổi nhưng chỉ được ghi ra khi i + 1 < size (dòng 66), cùng biểu thức, cùng i, size với dòng 48, nên lúc đó luôn ghi '='. Vậy returns không đổi với mọi input. Đã thử size 1, size 4 (nhóm cuối 1 byt…
- Lượt 2 (EQ): b2 khởi tạo 1 thay vì 0 (src/lib.rs:43). Khi i+1<size, b2 bị ghi đè ở lib.rs:49 trước khi đọc. Khi i+1>=size, b2=1 chỉ ảnh hưởng b5 qua b2>>4 = 0 (giống 0>>4) ở lib.rs:57, còn b6 (lib.rs:58, chứa b2&0xf) chỉ được ghi ra khi i+1<size (lib.rs:66), nhánh còn lại ghi '='. Vậy output và state không đổi với mọi size, src. size<=0 sau strlen thì vòng lặp không chạy. Đã thử size 1, 2, 4 (gồm byte âm): gốc và mutant trùng.
- Lượt 3 (EQ): b2 khởi tạo 1 thay vì 0 (src/lib.rs:43). Nếu i+1<size thì b2 bị ghi đè ở dòng 49 trước khi đọc. Nếu i+1>=size thì b2=1 chỉ được đọc ở dòng 57 dưới dạng b2>>4 = 0, giống b2=0; b6 (dòng 58) chỉ được ghi ra ở dòng 67 khi i+1<size, ngược lại ghi '='. b2 không dùng ở chỗ nào khác. Vậy output trùng với mọi input. Khớp C (test_case/src/lib.c:49-72).

### lib #26: codex-gpt54 / memchra2_lib / m1: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:133`, `if f > 0.0_f32 && f < 1000.0_f32 {` → `if f > 0.0_f32 && f <= 1000.0_f32 {`; vào mẫu vì: NE
- Lượt 1 (NE): Mutant đổi f < 1000.0 thành f <= 1000.0 ở src/lib.rs:133, f là float có bit pattern bằng a (dòng 32-34). Với a = 1148846080 (0x447A0000, tức 1000.0f), bản gốc và C (test_case/src/lib.c:132) không cộng, mutant cộng thêm 1000 vào returns (1148846348 so với 1148847348). Bản gốc khớp C, mutant khác C ở kênh state, ổn định, sanitizer phía C không báo. Input sát biên a = 1148846079 cho cả ba trùng nhau.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi f < 1000.0 thành f <= 1000.0 (src/lib.rs:133). f là bit pattern của a (lib.rs:34). Với a = 1148846080 (0x447A0000, tức 1000.0f), mutant cộng thêm 1000 vào result (lib.rs:134), C (test_case/src/lib.c:132) và bản gốc không cộng. Đã chạy: bản gốc khớp C (returns 1148846348), mutant khác C ở state (1148847348), ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Điều kiện f < 1000.0 đổi thành f <= 1000.0 (src/lib.rs:133), f là bit pattern của a diễn giải thành f32 (dòng 34). Với a = 0x447A0000 = 1148846080 (f = 1000.0), bản gốc không cộng, mutant cộng 1000 vào result (dòng 134). C (test_case/src/lib.c:132) dùng f < 1000.0f nên khớp bản gốc. Chạy: bản gốc khớp C (returns 1148846348), mutant trả 1148847348, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #29: gemini-3.1-pro-preview / gaussian_kernel_lib / m0: **EQ-UB** (cao/cao/cao)

- Vị trí `src/lib.rs:16`, `let len = (hsize * 2 + 1).max(size) as usize;` → `let len = (hsize * 3 + 1).max(size) as usize;`; vào mẫu vì: hệ thống
- Lượt 1 (EQ-UB): len (src/lib.rs:16) chỉ là độ dài slice tạo ở dòng 17; các truy cập là dest_slice[k] với k <= 2*hsize (dòng 20-24) và dest_slice[r] với r < size (dòng 31-32). Mutant len = max(3h+1, size) >= len bản gốc nên không bounds check nào đổi kết quả, giá trị ghi và state không đổi. Nhưng với size lẻ >= 3, 3h+1 > size trong khi runner chỉ cấp size phần tử, nên from_raw_parts_mut tạo slice vượt vùng cấp phát (UB phía Rust) mà…
- Lượt 2 (EQ-UB): len thành max(hsize*3+1, size) (src/lib.rs:16). len chỉ dùng làm độ dài slice (lib.rs:17); các chỉ số truy cập là k <= 2*hsize (lib.rs:24) và r < size (lib.rs:32), đều nhỏ hơn len gốc, nên không panic và giá trị ghi giống hệt. Runner cấp dest đúng size phần tử; với size lẻ >= 3 mutant tạo slice vượt vùng cấp phát (UB tạo slice ngoài vùng) mà bản gốc không tạo; size chẵn bản gốc đã vượt. hsize*3 tràn (size rất lớn) q…
- Lượt 3 (EQ-UB): len = max(hsize*3+1, size) thay cho max(hsize*2+1, size) (src/lib.rs:16). len chỉ dùng để tạo dest_slice (dòng 17); các truy cập là dest_slice[k] với k <= 2*hsize (dòng 20-27) và dest_slice[r] với r < size (dòng 31-33), giống hệt bản gốc, đều nhỏ hơn len ở cả hai bản nên không đổi panic, giá trị hay vị trí ghi. Với size lẻ >= 3, mutant tạo slice dài hơn vùng dest runner cấp (size phần tử) là UB nhưng không đọc/ghi t…

### lib #33: gemini-3.1-pro-preview / encode_base64_lib / m5: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:27`, `} else if size < 0 {` → `} else if size <= 0 {`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Mutant đổi size < 0 thành size <= 0 ở src/lib.rs:27. Đây là vế else if sau if size == 0 (dòng 25), nên chỉ được đánh giá khi size != 0; với size != 0 hai điều kiện size < 0 và size <= 0 cho cùng kết quả. size == 0 vẫn đi nhánh strlen như bản gốc. Ba input thử: size 0 (strlen), size -1, size 1; bản gốc và mutant trùng nhau ở cả ba. Với size -1 cả hai cùng khác C (returns null so với chuỗi rỗng), khác biệt có sẵn ở bả…
- Lượt 2 (EQ): Đổi size < 0 thành size <= 0 (src/lib.rs:27). Nhánh này chỉ được xét khi size != 0, vì size == 0 đã bị bắt ở lib.rs:25. Với size != 0, size <= 0 tương đương size < 0, nên luồng điều khiển không đổi với mọi input. Thử size 0 (hai dạng src) và size -1: gốc và mutant trùng (size -1 cả hai cùng khác C, không liên quan mutant).
- Lượt 3 (EQ): Điều kiện size < 0 đổi thành size <= 0 (src/lib.rs:27). Đây là nhánh else if sau if size == 0 (dòng 25), nên chỉ được xét khi size != 0; trên miền đó size <= 0 tương đương size < 0. Kết quả actual_size và đường đi không đổi với mọi input. Thử size=-1 (bản gốc đã khác C, mutant trùng bản gốc), size=0 và size=1 đều trùng.

### lib #35: gemini-3.1-pro-preview / encode_base64_lib / m11: **bất đồng EQ-ENV/UNKNOWN/EQ-ENV** (trung bình/trung bình/cao)

- Vị trí `src/lib.rs:38`, `let out_ptr = unsafe { calloc(out_len, 1) as *mut u8 };` → `let out_ptr = unsafe { calloc(out_len, 2) as *mut u8 };`; vào mẫu vì: tin cậy khác cao
- Lượt 1 (EQ-ENV): Mutant đổi calloc(out_len, 1) thành calloc(out_len, 2) ở src/lib.rs:38: vùng trả về lớn gấp đôi, vẫn toàn 0. Chỉ out.len() = 4*ceil(n/3) byte được chép vào (dòng 76), nhỏ hơn out_len = 4n/3 + 4 (dòng 34), nên chuỗi kết thúc NUL ở cùng vị trí; runner đọc bằng CString::from_raw và giải phóng bằng free, không phụ thuộc kích thước. Khác biệt duy nhất: calloc của mutant thất bại (dòng 39, trả null) khi bản gốc cấp được, …
- Lượt 2 (UNKNOWN): calloc(out_len, 1) thành calloc(out_len, 2) (src/lib.rs:38): vùng trả về gấp đôi, vẫn toàn 0. Chỉ out.len() <= out_len - 1 byte được chép vào (lib.rs:76), nên chuỗi NUL-terminated runner đọc qua CString::from_raw không đổi. Khác biệt chỉ có thể đến từ cấp phát thất bại (lib.rs:39 trả null). Harness đặt trần bộ nhớ ảo 2 GB, nên về lý thuyết input src cỡ 10^8 byte có thể làm mutant chạm trần còn bản gốc thì không; chư…
- Lượt 3 (EQ-ENV): calloc(out_len, 1) đổi thành calloc(out_len, 2) (src/lib.rs:38): cấp gấp đôi, vẫn toàn số 0. Chỉ out.len() = 4*ceil(n/3) < out_len byte đầu được ghi (dòng 76), nên byte NUL kết thúc luôn nằm trong out_len byte đầu ở cả hai bản; runner đọc bằng CString::from_raw (dừng ở NUL đầu tiên) và giải phóng bằng free, không phụ thuộc kích thước cấp. Hai bản chỉ khác khi calloc của mutant thất bại còn bản gốc thành công (trả NU…

### lib #37: gemini-3.1-pro-preview / memchra2_lib / m2: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:87`, `let mut buffer = [0u8; 64];` → `let mut buffer = [0u8; 65];`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đổi kích thước buffer 64 thành 65 (src/lib.rs:87). Mọi lần dùng buffer chỉ phụ thuộc phần trước byte 0 đầu tiên: write! vào buffer[..63] (src/lib.rs:88-89) ghi tối đa 51 byte ("test" + 4 số i32 tối đa 11 ký tự + 3 dấu '-'), nên byte 0 đầu tiên luôn ở vị trí <= 51 trong cả hai bản; count_occurrences (src/lib.rs:63-68) và position (src/lib.rs:112) dừng ở byte 0 đó. Byte thừa thứ 65 không bao giờ được đọc tới, nên dash…
- Lượt 2 (EQ): Mutant đổi buffer [0u8; 64] thành [0u8; 65] (src/lib.rs:87). Cursor vẫn chỉ ghi vào buffer[..63] (src/lib.rs:88), chuỗi tối đa 51 byte nên phần còn lại là 0. count_occurrences (src/lib.rs:63-69) và buf_len (src/lib.rs:112) đều cắt tại byte 0 đầu tiên, nằm trong 52 byte đầu ở cả hai bản; byte thêm ở cuối luôn là 0 và không được đọc tới. buffer là biến cục bộ, không ra state. Mọi giá trị trả về trùng.
- Lượt 3 (EQ): buffer chỉ được ghi qua Cursor trên buffer[..63] (src/lib.rs:88-89), không phụ thuộc độ dài mảng; chuỗi dài nhất là 51 byte nên luôn có byte 0 trong 63 byte đầu. Hai chỗ đọc buffer (count_occurrences tại src/lib.rs:63-68 và buf_len tại src/lib.rs:112) đều dừng ở byte 0 đầu tiên, nên mảng 64 hay 65 byte cho cùng slice; byte thêm (luôn 0) không bao giờ được đọc làm dữ liệu. buffer không dùng ở đâu khác. Đã thử 3 input…

### lib #40: gpt-5.4 / gaussian_kernel_lib / m0: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:29`, `if sum > 0.0f32 {` → `if sum >= 0.0f32 {`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi sum > 0 thành sum >= 0 (src/lib.rs:29). Với radius = 0: rs = 1.6/0 = inf (src/lib.rs:14); r = 0 cho x = 0*inf = NaN, v = NaN, v.max(0) = 0; r khác 0 cho x² = inf, v = -s2, max về 0. Vậy sum = 0: bản gốc giữ dest toàn 0 như C (test_case/src/lib.c:17-23, NaN > 0 sai nên v = 0), mutant nhân 0 * (1/0 = inf) = NaN cho mọi phần tử. Dùng size lẻ (9) để C không ghi tràn dest (vòng lặp C ghi 2*hsize+1 phần tử).
  - witness `{"lib_state_in": {"dest": [], "size": 9, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Mutant đổi sum > 0.0 thành sum >= 0.0 (src/lib.rs:29). Với radius = 0, rs = 1.6/0 = +inf (src/lib.rs:14); r=0 cho x = 0*inf = NaN, v.max(0) = 0; r khác 0 cho exp(inf) = inf, v = -s2, kẹp về 0. Vậy sum = 0: bản gốc và C (test_case/src/lib.c:23) bỏ chuẩn hoá, dest toàn 0; mutant tính isum = inf và 0*inf = NaN cho mọi phần tử dest. Runner so state dest: giá trị không hữu hạn phải trùng nên khác. Chạy hai lần, ổn định, …
  - witness `{"lib_state_in": {"dest": [], "size": 9, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mọi v >= 0 sau v.max(0) (src/lib.rs:24) nên sum >= 0; khác biệt chỉ khi sum == 0. Với radius = 0, rs = inf (src/lib.rs:14): r = 0 cho x = 0*inf = NaN, v = NaN, max về 0; r khác 0 cho v = -s2, max về 0, nên sum = 0. Gốc bỏ qua chuẩn hoá, dest toàn 0, khớp C (test_case/src/lib.c:18, 23). Mutant vào nhánh, isum = 1/0 = inf, 0*inf = NaN, dest toàn NaN. size lẻ (9) để C không ghi tràn (vòng C ghi size+1 phần tử khi size …
  - witness `{"lib_state_in": {"dest": [], "size": 9, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #41: gpt-5.4 / aabb_lib / m0: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:684`, `a: c2_v(-40.0, 40.0),` → `a: c2_v(-40.0, 41.0),`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Đột biến dời đầu mút a của capsule cố định từ (-40,40) sang (-40,41) (src/lib.rs:684; C: test_case/src/lib.c:634). Bit 4 của kết quả là c2_aabb_to_capsule(aabb_in, capsule) (src/lib.rs:707-714, 565-582). Chọn aabb_in [-41,-39]x[29,30.5]: khoảng cách tới đầu mút a là 9.5 < r=10 ở bản gốc nên va chạm (returns 4, khớp C), mutant khoảng cách 10.5 nên không va chạm (returns 0). Khác biệt ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -41.0, "min_y": 29.0, "max_x": -39.0, "max_y": 30.5, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến dời đầu mút a của capsule cố định từ (-40,40) lên (-40,41) (src/lib.rs:684; C test_case/src/lib.c:634 dùng 40). Bit 2 của kết quả là c2_collided(capsule, aabb_in) (src/lib.rs:707-714) qua GJK có bán kính 10. Hộp [-41,-39]x[29,30.5] cách đầu mút gốc 9.5 (chạm, returns 4) nhưng cách đầu mút đột biến 10.5 (không chạm, returns 0). C cho 4, bản gốc khớp C, mutant khác, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -41.0, "min_y": 29.0, "max_x": -39.0, "max_y": 30.5, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant dời đầu capsule a từ (-40,40) thành (-40,41) (src/lib.rs:684; C test_case/src/lib.c:634 giữ 40). Bit 2 của kết quả là va chạm capsule với aabb_in qua c2_gjk (src/lib.rs:707-714, 565-582). Hộp [-40.5,-39.5]x[30,30.5] cách a gốc 9.5 < r=10 nên chạm (returns 4, khớp C), còn với a mutant khoảng cách 10.5 nên không chạm (returns 0). Khác biệt ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -40.5, "min_y": 30.0, "max_x": -39.5, "max_y": 30.5, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #43: gpt-5.4 / aabb_lib / m2: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:558`, `let d0 = (b.max.x < a.min.x) as c_int;` → `let d0 = (b.max.x <= a.min.x) as c_int;`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi d0 = (b.max.x < a.min.x) thành <= trong c2_aabb_to_aabb (src/lib.rs:558; C: test_case/src/lib.c:519). Hàm được gọi với a là aabb cố định (min.x=-40) và b là aabb_in (src/lib.rs:698-705). Input max_x = -40 đúng biên, y chồng lên [-40,-15]: [-50,-40]x[-30,-20]. Bản gốc chạm cạnh nên va chạm (returns 2, khớp C); mutant coi là tách rời (returns 0). Hình tròn và capsule đều xa nên các bit khác bằng 0. Ổn địn…
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": -30.0, "max_x": -40.0, "max_y": -20.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi d0 trong c2_aabb_to_aabb từ b.max.x < a.min.x thành <= (src/lib.rs:558; C test_case/src/lib.c:519 dùng <). Bit 1 của kết quả là phép thử hộp cố định [-40,-15]^2 với aabb_in (src/lib.rs:698-705). Với max_x = -40 đúng bằng a.min.x, hai hộp chạm biên: C và bản gốc cho returns 2, mutant coi là tách rời và cho 0. Ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": -50.0, "max_x": -40.0, "max_y": -20.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi d0 = b.max.x < a.min.x thành <= trong c2_aabb_to_aabb (src/lib.rs:558; C test_case/src/lib.c:519). Lời gọi thứ hai truyền a là hộp cố định [-40,-15]^2, b là aabb_in (src/lib.rs:698-705). Với max_x = -40 đúng bằng a.min.x và khoảng y giao nhau, bản gốc và C cho chạm (returns 2), mutant cho không chạm (returns 0). Khác biệt ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": -30.0, "max_x": -40.0, "max_y": -20.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #45: gpt-5.4 / aabb_lib / m8: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:142`, `p: c2_v(0.0, 0.0),` → `p: c2_v(1.0, 0.0),`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Đột biến đổi c2x_identity().p từ (0,0) thành (1,0) (src/lib.rs:142). c2_gjk luôn nhận con trỏ transform null nên cả hai hình bị tịnh tiến (1,0) (src/lib.rs:389-390, 406, 434-435, 479-481). Về hình học tương đương, nhưng làm tròn f32 khác: điểm witness a, b được tính riêng bằng tổng có trọng số (src/lib.rs:335-336) rồi mới trừ, nên dist lệch vài ulp quanh biên dist = r = 10 (src/lib.rs:515). Input [-10,9.850868]x[97.…
  - witness `{"lib_state_in": {"min_x": -10.0, "min_y": 97.19892883300781, "max_x": 9.850868225097656, "max_y": 102.41780090332031, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi tịnh tiến của c2x_identity từ (0,0) thành (1,0) (src/lib.rs:142). c2_aabb_to_capsule gọi c2_gjk với ax_ptr, bx_ptr null (src/lib.rs:570, 573) nên cả hai hình bị dời 1 theo x qua c2_mulxv (src/lib.rs:206). Về hình học hiệu không đổi, nhưng số học f32 làm tròn khác ở ca khoảng cách sát ngưỡng bán kính 10 (src/lib.rs:515). Hộp [-10,108]x[10,104] cách đầu mút b=(-20,100) đúng 10: C và bản gốc cho returns 0,…
  - witness `{"lib_state_in": {"min_x": -10.0, "min_y": 10.0, "max_x": 108.0, "max_y": 104.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi c2x_identity().p từ (0,0) thành (1,0) (src/lib.rs:142; C c2xIdentity giữ 0). c2_gjk luôn nhận ax_ptr, bx_ptr null (src/lib.rs:570, 573) nên cả hai hình bị tịnh tiến (1,0) qua c2_mulxv (src/lib.rs:205-207, 434-435, 479-481). Về hình học không đổi, nhưng sai số làm tròn f32 ở c2_witness và c2_len làm dist lệch vài ulp quanh ngưỡng r=10 (src/lib.rs:515). Hộp có min_x=-10 cách đầu capsule b=(-20,100) đúng 10:…
  - witness `{"lib_state_in": {"min_x": -10.0, "min_y": 23.0, "max_x": 12.295616, "max_y": 125.23786, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #46: gpt-5.4 / aabb_lib / m9: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:470`, `if d1 > d0 {` → `if d1 >= d0 {`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi điều kiện dừng if d1 > d0 thành >= trong c2_gjk (src/lib.rs:470; C: test_case/src/lib.c:443). Ở vòng đầu d0 = f32::MAX (src/lib.rs:443); nếu \|p\|^2 làm tròn đúng bằng f32::MAX thì mutant dừng ngay với simplex một đỉnh còn bản gốc tiếp tục. Chọn min = (-(2^64-2^40), -2^52) để p = (2^64-2^40, 2^52), d1 = MAX đúng. Với aabb_in rất lớn chứa capsule: bản gốc tìm được hit (bit 4, returns 7 khớp C), mutant trả …
  - witness `{"lib_state_in": {"min_x": -1.8446742974197924e+19, "min_y": -4503599627370496.0, "max_x": 1000000.0, "max_y": 1000000.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi điều kiện dừng GJK từ d1 > d0 thành d1 >= d0 (src/lib.rs:470; C test_case/src/lib.c:446 dùng >). Khi khoảng cách bình phương không giảm đúng bằng nhau, bản gốc lặp tiếp còn mutant dừng với simplex hiện tại; ở ca khoảng cách sát ngưỡng bán kính 10 (src/lib.rs:515) kết quả làm tròn khác nhau. Hộp mảnh [-40,-35]x[29.999994,30] có cạnh trên cách đầu mút capsule (-40,40) đúng 10: C và bản gốc cho returns 4, …
  - witness `{"lib_state_in": {"min_x": -40.0, "min_y": 29.999994, "max_x": -35.0, "max_y": 30.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi điều kiện dừng của vòng GJK từ d1 > d0 thành d1 >= d0 (src/lib.rs:470; C test_case/src/lib.c:446). Khi d1 bằng đúng d0 mutant dừng sớm, bản gốc đi tiếp một bước, thêm đỉnh mới và có thể tới simplex 3 đỉnh (hit). Với hộp có toạ độ rất lớn (min_y khoảng -1.1e8) và góc min nằm sát mặt capsule ở khoảng cách 10, làm tròn f32 tạo hoà d1 == d0: bản gốc và C trả 6 (chạm capsule), mutant trả 2. Tìm bằng fuzz nhắm …
  - witness `{"lib_state_in": {"min_x": -28.728113, "min_y": -112136130.0, "max_x": 4743.624, "max_y": 43.94299, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #48: gpt-5.4 / aabb_lib / m11: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:494`, `if i_a == save_a[i] && i_b == save_b[i] {` → `if i_a != save_a[i] && i_b == save_b[i] {`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi kiểm tra trùng đỉnh i_a == save_a[i] thành != trong c2_gjk (src/lib.rs:494; C: test_case/src/lib.c:462). Với aabb_in [-41,-39]x[29,30.5]: simplex đầu là (đỉnh aabb 0, đầu capsule 0), p = (1,11); support cho i_a = 2, i_b = 0. Mutant coi là trùng (i_a khác, i_b bằng) nên dừng với một đỉnh, dist = sqrt(122) ≈ 11.05 > 10, không va chạm (returns 0). Bản gốc tiếp tục, khoảng cách thật 9.5 nên va chạm (returns…
  - witness `{"lib_state_in": {"min_x": -41.0, "min_y": 29.0, "max_x": -39.0, "max_y": 30.5, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi phép thử đỉnh trùng của GJK từ i_a == save_a[i] thành != (src/lib.rs:494; C test_case/src/lib.c:465 dùng ==). Mutant coi đỉnh hỗ trợ mới có i_a khác và i_b trùng là trùng lặp nên dừng GJK sớm với simplex một đỉnh, cho khoảng cách lớn hơn bán kính dù hai hình chồng nhau. Hộp [-74.49627,166.17224]x[-5.592087,75.39218] chồng lên capsule: C và bản gốc cho returns 5, mutant cho 1. Ổn định, sanitizer không bá…
  - witness `{"lib_state_in": {"min_x": -74.49627, "min_y": -5.592087, "max_x": 166.17224, "max_y": 75.39218, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi kiểm tra đỉnh trùng của GJK từ i_a == save_a[i] thành i_a != save_a[i] (src/lib.rs:494; C test_case/src/lib.c:465). Với hộp [-100,-35]x[41,50], vòng đầu simplex là cặp đỉnh (0,0) (min của hộp, đầu a của capsule); điểm support mới là (i_a=1, i_b=0), mutant coi là trùng nên dừng với một đỉnh, dist khoảng 60 > r=10 nên không chạm (returns 0), trong khi bản gốc và C đi tiếp, thấy hộp giao capsule (returns 4).…
  - witness `{"lib_state_in": {"min_x": -100.0, "min_y": 41.0, "max_x": -35.0, "max_y": 50.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #49: gpt-5.4 / aabb_lib / m12: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:432`, `s.a.i_a = 0;` → `s.a.i_a = 1;`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Đột biến đổi s.a.i_a = 0 thành 1 khi khởi tạo simplex không có cache (src/lib.rs:432; C: test_case/src/lib.c:409), trong khi s.a.s_a vẫn lấy từ đỉnh 0 (dòng 434). Nhãn sai làm kiểm tra trùng (dòng 494) so với (1,0). Với aabb_in [-100,-45]x[40,50]: p = (60,0), support cho i_a = 1, i_b = 0; mutant coi là trùng nên dừng với dist = 60, không va chạm (returns 0). Bản gốc thêm đỉnh mới, khoảng cách thật 5 < 10 nên va chạm…
  - witness `{"lib_state_in": {"min_x": -100.0, "min_y": 40.0, "max_x": -45.0, "max_y": 50.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến gán nhãn chỉ số i_a = 1 cho đỉnh khởi đầu của simplex, trong khi s_a vẫn lấy từ verts[0] (src/lib.rs:432, 434; C test_case/src/lib.c:409 gán 0). Cache null nên nhánh này luôn chạy. Nhãn sai đi vào save_a (src/lib.rs:455) nên khi đỉnh hỗ trợ đầu tiên là (i_a=1, i_b=0) mutant coi là trùng và dừng GJK ở simplex một đỉnh (src/lib.rs:494-500). Hộp [-35.77467,-34.505764]x[86.28436,89.09185] chạm capsule: C và bản…
  - witness `{"lib_state_in": {"min_x": -35.77467, "min_y": 86.28436, "max_x": -34.505764, "max_y": 89.09185, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Mutant đổi nhãn chỉ số s.a.i_a khi khởi tạo simplex từ 0 thành 1 (src/lib.rs:432; C test_case/src/lib.c:409), trong khi s.a.s_a vẫn lấy từ verts[0] (src/lib.rs:434). Nhãn sai được lưu vào save_a (src/lib.rs:455) và dùng ở kiểm tra trùng (src/lib.rs:494). Với hộp [-100,-35]x[41,50], support vòng đầu là (i_a=1, i_b=0), mutant coi là trùng nên dừng với một đỉnh, dist khoảng 60 > 10, trả 0; bản gốc và C trả 4. Khác biệt…
  - witness `{"lib_state_in": {"min_x": -100.0, "min_y": 41.0, "max_x": -35.0, "max_y": 50.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #53: gpt-5.4 / memchra2_lib / m3: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:111`, `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 && f <= 1000.0 {`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Mutant đổi f < 1000.0 thành f <= 1000.0 (src/lib.rs:111). f là bit pattern của a đọc thành f32 (src/lib.rs:110, src/lib.rs:25). Với a = 1148846080 (bit của 1000.0f), bản gốc và C (test_case/src/lib.c:132) không cộng, mutant cộng thêm 1000 vào result. Input chứng cứ: bản gốc khớp C, mutant khác C ở state returns (1148846348 so với 1148847348), ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): src/lib.rs:111: f là bit pattern của a hiểu như f32 (dòng 24-26). Chọn a = 0x447A0000 = 1148846080 thì f = 1000.0: bản gốc `f < 1000.0` sai, không cộng; mutant `f <= 1000.0` đúng, cộng 1000 vào result (dòng 112). C (test_case/src/lib.c:132) dùng `<` như bản gốc. Kết quả: bản gốc khớp C (returns 1148846348), mutant trả 1148847348, khác ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): f là float có bit pattern bằng a (src/lib.rs:24-26, 110). Với a = 1148846080 (bit của 1000.0f), bản gốc f < 1000.0 sai nên không cộng, khớp C (test_case/src/lib.c:132); mutant f <= 1000.0 đúng nên cộng thêm 1000 vào result. Công cụ: orig khớp C (returns 1148846348), mutant trả 1148847348, ổn định, sanitizer C không báo, harness_would_catch true.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #55: gpt-5.4 / memchra2_lib / m6: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:111`, `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 \|\| f < 1000.0 {`; vào mẫu vì: NE
- Lượt 1 (NE): Mutant đổi f > 0.0 && f < 1000.0 thành \|\| (src/lib.rs:111), nên mọi f âm hữu hạn đều làm result += f as c_int (src/lib.rs:112). Với a = -1063256064 (bit của -5.0f), bản gốc và C (test_case/src/lib.c:132) không cộng, mutant cộng -5. Input chứng cứ: bản gốc khớp C, mutant khác C ở state returns (-1063256004 so với -1063256009), ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": -1063256064, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): src/lib.rs:111 đổi `f > 0.0 && f < 1000.0` thành `\|\|`. Với f âm hữu hạn, bản gốc bỏ qua, mutant cộng `f as c_int` (dòng 112). Chọn a = -1063256064 (bit pattern của -5.0f, dòng 24-26): mutant cộng thêm -5. C (test_case/src/lib.c:132) dùng && như bản gốc. Bản gốc khớp C (returns -1063256004), mutant trả -1063256009, khác ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": -1063256064, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đổi && thành \|\| ở src/lib.rs:111. Với a = 1157234688 (bit của 2000.0f), bản gốc: f < 1000.0 sai nên không cộng, khớp C (test_case/src/lib.c:132); mutant: f > 0.0 đúng nên cộng 2000. Công cụ: orig khớp C (returns 1157234961), mutant 1157236961, ổn định, sanitizer C không báo, harness_would_catch true. Input thứ hai a = bit của -1.0f cũng bị bắt (mutant cộng -1).
  - witness `{"lib_state_in": {"a": 1157234688, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #57: gpt-5.4 / memchra2_lib / m9: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:111`, `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 && f < 1001.0 {`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Mutant đổi cận f < 1000.0 thành f < 1001.0 (src/lib.rs:111). Với a = 1148846080 (bit của 1000.0f), bản gốc và C (test_case/src/lib.c:132) không cộng, mutant cộng 1000 vào result (src/lib.rs:112). Input chứng cứ: bản gốc khớp C, mutant khác C ở state returns (1148846348 so với 1148847348), ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): src/lib.rs:111 đổi cận trên 1000.0 thành 1001.0. Chọn a = 1148854272 (bit pattern của 1000.5f, dòng 24-26): bản gốc `f < 1000.0` sai, không cộng; mutant `f < 1001.0` đúng, cộng `f as c_int` = 1000 (dòng 112). C (test_case/src/lib.c:132) dùng 1000.0f như bản gốc. Bản gốc khớp C (returns 1148854542), mutant trả 1148855542, khác ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1148854272, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Hằng 1000.0 -> 1001.0 ở src/lib.rs:111. Với a = 1148846080 (bit của 1000.0f), f nằm trong [1000, 1001): bản gốc không cộng, khớp C (test_case/src/lib.c:132, returns 1148846348); mutant cộng thêm 1000 (returns 1148847348). Khác biệt ổn định, sanitizer C không báo, harness_would_catch true.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #58: gpt-5.4 / memchra2_lib / m10: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:111`, `if f > 0.0 && f < 1000.0 {` → `if f > 1.0 && f < 1000.0 {`; vào mẫu vì: NE
- Lượt 1 (NE): Mutant đổi f > 0.0 thành f > 1.0 (src/lib.rs:111). Với f thuộc (0, 1) cả hai đều cộng 0, nhưng với f = 1.0 (a = 1065353216) bản gốc và C (test_case/src/lib.c:132-133) cộng 1, mutant không cộng. Input chứng cứ: bản gốc khớp C, mutant khác C ở state returns (1065353477 so với 1065353476), ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": 1065353216, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): src/lib.rs:111 đổi cận dưới `f > 0.0` thành `f > 1.0`. Với f trong (0,1) phần cộng là `f as c_int` = 0 nên không lộ; cần f = 1.0. Chọn a = 1065353216 (bit pattern của 1.0f, dòng 24-26): bản gốc cộng 1 (dòng 112), mutant `1.0 > 1.0` sai nên không cộng. C (test_case/src/lib.c:132) dùng 0.0f như bản gốc. Bản gốc khớp C (returns 1065353477), mutant trả 1065353476, khác ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1065353216, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Hằng 0.0 -> 1.0 trong f > 0.0 (src/lib.rs:111). Với f trong (0, 1) thì f as c_int = 0 nên không đổi (đã thử 0.5f, trùng). Với a = 1065353216 (bit của 1.0f): bản gốc cộng 1, khớp C (test_case/src/lib.c:132-133, returns 1065353477); mutant 1.0 > 1.0 sai nên không cộng (returns 1065353476). Ổn định, sanitizer C không báo, harness_would_catch true.
  - witness `{"lib_state_in": {"a": 1065353216, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #60: kimi / gaussian_kernel_lib / m0: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:26`, `if sum > 0.0f32 {` → `if sum >= 0.0f32 {`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi sum > 0 thành sum >= 0 (src/lib.rs:26). Khi radius=0, rs=1.6/0=inf; r=0 cho x=NaN, r khác 0 cho x=±inf, mọi v bị kẹp về 0 (lib.rs:19-20, lib.c:17-18) nên sum=0. Bản gốc và C bỏ qua bước chuẩn hoá, dest toàn 0; mutant tính isum=1/0=inf và dest[r]*=inf cho NaN (lib.rs:27-29). Đã chạy: orig khớp C, mutant khác C ở kênh state, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"dest": [], "size": 9, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi sum > 0 thành sum >= 0 (src/lib.rs:26). Với radius cực nhỏ (1e-45) thì rs = 1.6/radius = inf; r=0 cho x = 0*inf = NaN, v.max(0) = 0; r khác 0 cho x*x = inf, v = -s2 < 0 nên v = 0. Vậy sum = 0: bản gốc và C (lib.c:23) bỏ qua chuẩn hoá, dest toàn 0; mutant vào nhánh, isum = inf, 0*inf = NaN nên dest toàn NaN. Khác ở state, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"dest": [], "size": 3, "radius": 1e-45}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): sum là tổng các v = max(v,0) nên sum >= 0; mutant chỉ khác khi sum == 0. Với radius = 0, rs = inf, x = NaN tại r=0 và ±inf ở r khác, mọi v bị kẹp về 0, sum = 0. Bản gốc và C (lib.c:23) bỏ qua bước chuẩn hoá, dest toàn 0; mutant tính isum = 1/0 = inf, dest[r] = 0*inf = NaN (src/lib.rs:26-29). Khác ở state, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"dest": [], "size": 9, "radius": 0.0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #61: kimi / 029_strcspn_lib / m2: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:16`, `let mut len = 0;` → `let mut len = 1;`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Đổi giá trị khởi tạo len từ 0 thành 1 (src/lib.rs:16). Giá trị khởi tạo chỉ được in khi vòng lặp không chạy lần nào, tức s1 rỗng (lib.rs:17-25); mọi lần lặp đều ghi đè len. Với s1 rỗng, C in strcspn=0 (test_case/src/driver.c:10), bản gốc in 0, mutant in 1. Đã chạy: orig khớp C, mutant khác C ở stdout, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"s1": "", "s2": "abcd"}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi giá trị khởi tạo len từ 0 thành 1 (src/lib.rs:16). Khi s1 rỗng, vòng lặp dòng 17-23 không chạy nên len giữ nguyên giá trị khởi tạo: bản gốc in 0 (khớp strcspn ở driver.c:10), mutant in 1. Khi s1 không rỗng, len luôn bị gán lại ở dòng 19 hoặc 22. Witness s1 rỗng cho khác stdout, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"s1": "", "s2": "abc"}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): len khởi tạo ở src/lib.rs:16 chỉ còn sống khi vòng lặp dòng 17 không chạy lần nào, tức s1 rỗng. Khi đó bản gốc in 0 (khớp strcspn trong driver.c:10), mutant in 1. Khác ở stdout, ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"s1": "", "s2": "abcd"}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #62: kimi / aabb_lib / m1: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:144`, `p: c2_v(0.0, 0.0),` → `p: c2_v(0.0, 1.0),`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi c2_x_identity thành p=(0,1) (src/lib.rs:144). c2_gjk luôn nhận ax_ptr, bx_ptr null (lib.rs:657-668) nên cả hai shape bị tịnh tiến (0,1) qua c2_mulxv (lib.rs:237). Về toán học khoảng cách bất biến, nhưng làm tròn f32 thay đổi và lật được phép so dist > r_a + r_b (lib.rs:603) tại biên khoảng cách 10 tới capsule. Input tìm bằng fuzz trên bản chép C có cùng thay đổi (scratchpad), rồi chạy công cụ: orig khớp C (retur…
  - witness `{"lib_state_in": {"min_x": 3.0, "min_y": 14.5, "max_x": -119.532448, "max_y": 30.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2_x_identity trả p = (0,1) thay vì (0,0) (src/lib.rs:144); aabb_to_capsule gọi c2_gjk với ax, bx null (lib.rs:657-668) nên cả hai hình bị tịnh tiến y+1. Hiệu Minkowski gần như bất biến, nhưng c2_witness (lib.rs:358-392) cộng có trọng số den*u, nên phép tịnh tiến không triệt tiêu chính xác về số thực; ở biên dist = r = 10 (cạnh trên AABB y=30 cách đầu capsule (-40,40) đúng 10), kết quả va chạm capsule đổi. Witness: …
  - witness `{"lib_state_in": {"min_x": -74.0, "min_y": -14.0, "max_x": 63.0, "max_y": 30.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): c2_x_identity (src/lib.rs:144) được c2_gjk dùng cho cả ax và bx vì lời gọi từ c2_aabb_to_capsule truyền null (src/lib.rs:657-668). Đổi tịnh tiến thành (0,1) làm mọi s_a, s_b cộng 1 vào y (c2_mulxv, dòng 236), khác làm tròn f32 ở toạ độ y của aabb_in và ở trọng số witness (dòng 593-594), nên dist sát ngưỡng r_a + r_b = 10 (dòng 603) đổi phía. Tìm bằng mô phỏng C rồi chạy thật: bản gốc khớp C (returns 0), mutant cho r…
  - witness `{"lib_state_in": {"min_x": -29.7121639251709, "min_y": 102.48628234863281, "max_x": -29.7121639251709, "max_y": 102.48628234863281, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #64: kimi / aabb_lib / m3: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:130`, `y: a.y + b.y,` → `y: a.y - b.y,`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi c2_add thành y: a.y - b.y (src/lib.rs:130). c2_add dùng trong c2_witness khi simplex có 2 hoặc 3 đỉnh (lib.rs:363-387) và c2_l (lib.rs:406), nên điểm witness sai lệch, dist ở lib.rs:594 đổi và kết quả va chạm capsule-AABB (bit 2) đổi. Input tìm bằng fuzz trên bản chép C có cùng thay đổi, chạy công cụ: AABB (-76,-87)-(-44.5,136.5) chạm capsule, orig và C trả 5, mutant trả 1, ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -76.0, "min_y": -87.0, "max_x": -44.5, "max_y": 136.5, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2_add tính y = a.y - b.y (src/lib.rs:130). c2_add dùng trong c2_witness (lib.rs:363-387) và c2_l nên điểm witness phía y bị sai, làm sai khoảng cách GJK giữa AABB vào và capsule; c2_circle_to_aabb không dùng c2_add. Witness [-68,-36,-7,-33]: bản gốc trả 2 khớp C, mutant trả 6 (bit capsule bật sai). Ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -68.0, "min_y": -36.0, "max_x": -7.0, "max_y": -33.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): c2_add (src/lib.rs:130) đổi y thành a.y - b.y. Hàm dùng trong c2_witness khi simplex có 2 hoặc 3 điểm (dòng 363-388) và c2_l (dòng 406), nên witness và dist của GJK aabb_in/capsule sai, đổi kết quả va chạm bit 2. Với aabb_in = [-10,0]x[80,100], bản gốc và C trả 4, mutant trả 0. Ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -10.0, "min_y": 80.0, "max_x": 0.0, "max_y": 100.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #65: kimi / aabb_lib / m4: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:580`, `if i_a == save_a[i] && i_b == save_b[i] {` → `if i_a != save_a[i] && i_b == save_b[i] {`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): Đổi điều kiện phát hiện đỉnh trùng thành i_a != save_a[i] && i_b == save_b[i] (src/lib.rs:580). Vòng GJK dừng sớm khi đỉnh support mới khác chỉ số A nhưng trùng chỉ số B với đỉnh đã lưu, nên simplex không lên 3 đỉnh (hit) và dist khác 0 dù AABB chứa capsule. Input tìm bằng fuzz trên bản chép C có cùng thay đổi, chạy công cụ: AABB (-129,-81)-(98.5,116) bao capsule, orig và C trả 7, mutant trả 3, ổn định, sanitizer kh…
  - witness `{"lib_state_in": {"min_x": -129.0, "min_y": -81.0, "max_x": 98.5, "max_y": 116.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Kiểm tra trùng đỉnh trong GJK đổi i_a == save_a[i] thành i_a != save_a[i] (src/lib.rs:580), nên vòng lặp dừng sai khi gặp đỉnh mới cùng i_b và tiếp tục khi gặp đỉnh trùng; simplex cuối khác, khoảng cách và kết quả va chạm capsule đổi. Witness [-141,-116,62,54]: bản gốc trả 7 khớp C, mutant trả 3. Ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -141.0, "min_y": -116.0, "max_x": 62.0, "max_y": 54.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Điều kiện phát hiện đỉnh trùng (src/lib.rs:580) đổi i_a == save_a[i] thành !=, làm vòng GJK dừng sớm hoặc thêm đỉnh trùng, simplex cuối và dist khác. Với aabb_in = [-10,0]x[80,100], bản gốc và C (lib.c:465) trả 4, mutant trả 0. Ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -10.0, "min_y": 80.0, "max_x": 0.0, "max_y": 100.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #66: kimi / aabb_lib / m5: **EQ** (trung bình/trung bình/trung bình)

- Vị trí `src/lib.rs:251`, `s.a.u = 1.0;` → `s.a.u = 2.0;`; vào mẫu vì: tin cậy khác cao
- Lượt 1 (EQ): Đổi s.a.u = 1.0 thành 2.0 ở nhánh u <= 0 của c2_2 (src/lib.rs:251), nhánh này đặt count = 1. Với count 1, c2_l, c2_witness, c2_gjk_simplex_metric không đọc u (lib.rs:216, 361, 405). Nếu vòng lặp tiếp tục, đỉnh mới được thêm, count thành 2 và c2_2 ghi đè s.a.u ở mọi nhánh (lib.rs:246, 251, 255) trước khi đọc. Cache luôn null. Khe hở duy nhất: vòng thoát vì iter đạt 20 ngay sau s.count += 1 (lib.rs:535, 589-590). Chưa…
- Lượt 2 (EQ): Nhánh u <= 0 của c2_2 gán s.a.u = 2.0 thay vì 1.0 (src/lib.rs:251) rồi đặt count = 1. Với count 1, c2_l, c2_d, c2_witness (lib.rs:330-332, 358-361, 402-405) không đọc u. Lần sau count lên 2 hoặc 3, c2_2/c2_3 (lib.rs:240-316) gán lại u ở mọi nhánh trước khi c2_l/c2_witness đọc. Đường duy nhất đọc u cũ là vòng thoát vì iter == 20 ngay sau s.count += 1 (lib.rs:535, 589-590). Chưa chứng minh chặt GJK không bao giờ chạy …
- Lượt 3 (EQ): s.a.u = 2.0 ở nhánh u <= 0 của c2_2 (src/lib.rs:251) đặt count = 1, div = 1. Với count 1, c2_l (dòng 405), c2_d (dòng 332) và c2_witness (dòng 361) không đọc u. Lần lặp kế, c2_2 ghi lại s.a.u ở cả ba nhánh (dòng 246, 250-251, 255) trước khi đọc. Chỉ khi vòng thoát vì iter đạt 20 ngay sau nhánh này thì c2_witness count 2 mới đọc a.u (dòng 364). Bước chưa chứng minh chặt: số vòng không tới 20; mô phỏng C trung thành t…

### lib #68: kimi / aabb_lib / m7: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:177`, `radius: 0.0,` → `radius: 1.0,`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi bán kính proxy AABB từ 0 thành 1 (src/lib.rs:177). Proxy AABB chỉ dùng trong c2_gjk cho aabb_in (lib.rs:438), ngưỡng va chạm thành dist > r_a + r_b = 11 thay vì 10 (lib.rs:603). AABB có cạnh trái x=-9.5 phủ y=100 cách đầu capsule (-20,100) đúng 10,5: orig và C trả 0 (không chạm), mutant trả 4. Đã chạy công cụ: ổn định, sanitizer C không báo (C dùng radius 0, test_case/src/lib.c:122).
  - witness `{"lib_state_in": {"min_x": -9.5, "min_y": 90.0, "max_x": 0.0, "max_y": 110.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Proxy AABB nhận radius 1.0 thay vì 0.0 (src/lib.rs:177); trong c2_gjk use_radius = 1 nên ngưỡng va chạm capsule thành dist <= r_a + r_b = 11 thay vì 10 (lib.rs:599-616). AABB cách capsule trong khoảng (10, 11] bị tính là va chạm. Witness [-17,-55,38,77]: bản gốc trả 2 khớp C, mutant trả 6. Ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -17.0, "min_y": -55.0, "max_x": 38.0, "max_y": 77.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Bán kính proxy AABB thành 1.0 (src/lib.rs:177) làm ngưỡng ở dòng 603 thành dist > 11. Với aabb_in = [-50,-40]x[0,29.5], góc (-40,29.5) cách đầu capsule (-40,40) đúng 10.5: bản gốc và C (lib.c:122) trả 0, mutant coi là va chạm, trả 4. Ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": 0.0, "max_x": -40.0, "max_y": 29.5, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #69: kimi / aabb_lib / m8: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:604`, `dist -= r_a + r_b;` → `dist -= r_a - r_b;`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đổi dist -= r_a + r_b thành dist -= r_a - r_b (src/lib.rs:604). Ở đây r_a = 0 (proxy AABB, lib.rs:177), r_b = 10 (capsule cố định, lib.rs:817), nên bản gốc trả dist - 10, mutant dist + 10. Nhánh chỉ chạy khi dist > 10 (lib.rs:603), nên dist - 10 > 0 (phép trừ số thực x > y cho kết quả dương, có subnormal) và dist + 10 > 0, inf cho inf ở cả hai. Lệnh đặt dist = 0 ở lib.rs:608-609 không phụ thuộc dist. Kết quả chỉ dùn…
- Lượt 2 (EQ): dist -= r_a + r_b thành dist -= r_a - r_b (src/lib.rs:604). Ở đây A là AABB (r_a = 0, lib.rs:177) và B là capsule (r_b = 10, lib.rs:817), nên bản gốc cho dist - 10, mutant cho dist + 10. Nhánh chỉ chạy khi dist > 10 (lib.rs:603) nên dist - 10 >= 1 ulp > 0 và dist + 10 > 0 (inf giữ inf); dòng 608-610 không phụ thuộc dist. Kết quả chỉ dùng dưới dạng dist != 0.0 (lib.rs:669), out_a/out_b null, nên không quan sát được k…
- Lượt 3 (EQ): Dòng 604 đổi dist -= r_a + r_b thành dist -= r_a - r_b; r_a = 0 (AABB, dòng 177), r_b = 10 nên mutant cho dist + 10 thay vì dist - 10. Nhánh chỉ chạy khi dist > 10, nên cả hai giá trị đều dương khác 0 (kể cả dist = inf). a_out, b_out và phép gán dist = 0 ở dòng 608-609 không phụ thuộc dist. Người gọi chỉ xét kết quả != 0.0 (dòng 669), nên quan sát không đổi.

### lib #70: kimi / aabb_lib / m10: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:805`, `p: c2_v(-70.0, 0.0),` → `p: c2_v(-71.0, 0.0),`; vào mẫu vì: NE
- Lượt 1 (NE): Đổi tâm circle cố định từ (-70,0) thành (-71,0) (src/lib.rs:805). Circle bán kính 20 được so với aabb_in qua c2_circle_to_aabb (lib.rs:708-713, 820-825), bit 0 của kết quả. AABB có cạnh trái x=-50.5: bản gốc và C cách tâm 19,5 < 20 nên chạm (trả 1), mutant cách 20,5 nên không chạm (trả 0); AABB không giao AABB cố định và capsule. Đã chạy công cụ: ổn định, sanitizer không báo. Input thử đầu (min_x=-60) không phân biệ…
  - witness `{"lib_state_in": {"min_x": -50.5, "min_y": -1.0, "max_x": -45.0, "max_y": 1.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Tâm hình tròn cố định đổi từ (-70,0) thành (-71,0) (src/lib.rs:805). c2_circle_to_aabb (lib.rs:708-714) so d2 < r*r = 400. Với AABB min_x = -51 chứa y = 0, bản gốc có khoảng cách 19 (chạm), mutant 20 (400 < 400 sai). Witness [-51,-27,140,130]: bản gốc trả 7 khớp C, mutant trả 6. Ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"min_x": -51.0, "min_y": -27.0, "max_x": 140.0, "max_y": 130.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Tâm circle đổi từ (-70,0) thành (-71,0) (src/lib.rs:805), làm đổi kết quả c2_circle_to_aabb ở bit 0 (dòng 820-825). Với aabb_in = [-50.5,-50.2]x[0,0], khoảng cách tới tâm gốc 19.5 < 20 nên bản gốc và C (lib.c:626) trả 1; mutant cách 20.5, trả 0. Ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -50.5, "min_y": 0.0, "max_x": -50.2, "max_y": 0.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #72: kimi / memchra2_lib / m2: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:76`, `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 \|\| f < 1000.0 {`; vào mẫu vì: NE
- Lượt 1 (NE): src/lib.rs:76 đổi && thành \|\|: điều kiện f > 0.0 \|\| f < 1000.0 đúng với mọi f không NaN, nên khi bit pattern của a cho f ngoài (0,1000) mutant vẫn cộng f as i32 vào result. Với a = 1149239296 (bit của 1024.0f), C (lib.c:132) và bản gốc không cộng, mutant cộng 1024: returns 1149240594 so với 1149239570. Khác ở state, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1149239296, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi && thành \|\| ở src/lib.rs:76 làm điều kiện đúng với mọi f không NaN. Với a = bit pattern của 2000.0f (1157234688), bản gốc và C (test_case/src/lib.c:132) bỏ qua nhánh, mutant cộng thêm 2000 vào result. Đã chạy: bản gốc khớp C (returns 1157234961), mutant trả 1157236961, khác ở kênh state, ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": 1157234688, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): src/lib.rs:76 đổi && thành \|\|: với f không NaN, f > 0.0 \|\| f < 1000.0 luôn đúng nên mutant cộng f as i32 cả khi f ngoài (0, 1000). C (lib.c:132) chỉ cộng khi 0 < f < 1000. Input a = bit pattern của 2000.0f (1157234688), b=c=d=0: C và bản gốc trả 1157234961, mutant trả 1157236961 (cộng thêm 2000). Khác ở state returns, ổn định, sanitizer C không báo; tổng các số hạng không tràn int phía C.
  - witness `{"lib_state_in": {"a": 1157234688, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #73: kimi / memchra2_lib / m4: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:16`, `.take_while(\|&&b\| b != 0)` → `.take_while(\|&&b\| b != 1)`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): src/lib.rs:16 đổi take_while(b != 0) thành b != 1. process_buffer chỉ được gọi ở src/lib.rs:80 với buffer_bytes là bytes của format!("test{}-{}-{}-{}") (src/lib.rs:61): chỉ gồm 't','e','s','t', chữ số, '-'. Không có byte 0 lẫn byte 1, nên take_while không dừng sớm ở cả hai bản, tổng bằng nhau với mọi a,b,c,d. Kiểm 2 input (gồm số âm, INT_MIN, INT_MAX): gốc và mutant cùng khớp C.
- Lượt 2 (EQ): process_buffer (src/lib.rs:10-19) chỉ được gọi với buffer_bytes của chuỗi format!("test{}-{}-{}-{}") ở src/lib.rs:61. Chuỗi này chỉ gồm 't','e','s', chữ số '0'-'9' (0x30-0x39) và '-' (0x2D), không bao giờ chứa byte 0 hay byte 1. Vì vậy take_while(b != 0) và take_while(b != 1) đều lấy hết chuỗi, tổng byte như nhau với mọi a,b,c,d. Hai input thử (gồm i32::MIN, i32::MAX, chữ số 1) cho bản gốc và mutant trùng nhau, khớp…
- Lượt 3 (EQ): src/lib.rs:16 đổi take_while(b != 0) thành b != 1. process_buffer chỉ được gọi tại src/lib.rs:80 với buffer_bytes = format!("test{}-{}-{}-{}") của bốn i32 (lib.rs:61): mọi byte thuộc tập ASCII in được 't','e','s','-','0'..'9', không bao giờ có byte 0 hay byte 1. Vì vậy cả hai điều kiện take_while luôn đúng trên mọi byte, tổng buf_sum giống nhau với mọi input. Thử 2 input (có số âm, INT_MAX/INT_MIN): bản gốc và mutan…

### lib #75: kimi / memchra2_lib / m7: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:76`, `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 && f < 1001.0 {`; vào mẫu vì: NE
- Lượt 1 (NE): src/lib.rs:76 đổi cận trên 1000.0 thành 1001.0: f trong [1000, 1001) được mutant cộng f as i32 = 1000, còn C (lib.c:132) và bản gốc thì không. Với a = 1148846080 (bit của 1000.0f), C và bản gốc trả 1148846348, mutant trả 1148847348. Khác ở state, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi cận 1000.0 thành 1001.0 ở src/lib.rs:76. Với a = bit pattern của 1000.0f (1148846080), C (test_case/src/lib.c:132) và bản gốc không vào nhánh vì 1000 < 1000 sai; mutant vào nhánh và cộng 1000. Đã chạy: bản gốc khớp C (returns 1148846348), mutant trả 1148847348, khác ở kênh state, ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": 1148846080, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): src/lib.rs:76 đổi f < 1000.0 thành f < 1001.0: với f trong [1000, 1001) mutant cộng thêm f as i32 = 1000, C (lib.c:132) thì không. Input a = bit pattern của 1000.5f (1148854272), b=c=d=0: C và bản gốc trả 1148854542, mutant trả 1148855542. Khác ở state returns, ổn định, sanitizer C không báo, không có tràn int phía C.
  - witness `{"lib_state_in": {"a": 1148854272, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #77: kimi / memchra2_lib / m12: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:76`, `if f > 0.0 && f < 1000.0 {` → `if f > 1.0 && f < 1000.0 {`; vào mẫu vì: hệ thống, NE
- Lượt 1 (NE): src/lib.rs:76 đổi f > 0.0 thành f > 1.0. Với f trong (0,1) phần cộng f as i32 = 0 nên không đổi, nhưng tại f = 1.0 bản gốc và C (lib.c:132-133) cộng 1, mutant không cộng. Với a = 1065353216 (bit của 1.0f), C và bản gốc trả 1065353477, mutant trả 1065353476. Khác ở state, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1065353216, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đổi cận dưới 0.0 thành 1.0 ở src/lib.rs:76. Với f trong (0,1) nhánh chỉ cộng 0, nhưng f = 1.0 (a = 1065353216) thì C (test_case/src/lib.c:132-133) và bản gốc cộng (int)1.0 = 1, còn mutant bỏ qua vì 1.0 > 1.0 sai. Đã chạy: bản gốc khớp C (returns 1065353477), mutant trả 1065353476, khác ở kênh state, ổn định, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"a": 1065353216, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): src/lib.rs:76 đổi f > 0.0 thành f > 1.0: với f trong (0, 1) phần cộng f as i32 là 0 nên không lộ, nhưng tại f = 1.0 bản gốc và C (lib.c:132-133) cộng 1, mutant bỏ qua. Input a = bit pattern của 1.0f (1065353216), b=c=d=0: C và bản gốc trả 1065353477, mutant trả 1065353476. Khác ở state returns, ổn định, sanitizer C không báo.
  - witness `{"lib_state_in": {"a": 1065353216, "b": 0, "c": 0, "d": 0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #81: laertes / aabb_lib / m3: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:822`, `max: c2v { x: 0., y: 0. },` → `max: c2v { x: 1., y: 0. },`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo aabb_in.max (src/lib.rs:822) từ (0,0) thành (1,0). Trường này bị ghi đè ở src/lib.rs:825 (aabb_in.max = c2V(max_x, max_y)) trước mọi lần đọc; giữa 822 và 825 chỉ có gán aabb_in.min (824), không đọc max. Các lần đọc aabb_in đều ở c2Collided (src/lib.rs:846-863), sau dòng 825. Vì vậy returns không đổi với mọi input. C: test_case/src/lib.c:621-623 khai báo rồi gán thẳng.
- Lượt 2 (EQ): Đột biến đổi giá trị khởi tạo aabb_in.max.x (src/lib.rs:822) thành 1; aabb_in.max bị ghi đè toàn bộ ở src/lib.rs:825 bằng c2V(max_x, max_y) trước mọi lần đọc. Quan sát không đổi với mọi input.
- Lượt 3 (EQ): Đột biến đổi giá trị khởi tạo aabb_in.max.x từ 0 thành 1 (src/lib.rs:822). aabb_in.max bị ghi đè ở src/lib.rs:825 bằng c2V(max_x, max_y) trước mọi lần đọc (c2Collided ở src/lib.rs:846 trở đi). Không có lệnh nào đọc aabb_in giữa 822 và 825, nên với mọi input giá trị khởi tạo không ảnh hưởng returns. Hai input thử khớp nhau ở cả ba phía.

### lib #83: laertes / aabb_lib / m5: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:196`, `return c2V(a.c * b.x - a.s * b.y, a.s * b.x + a.c * b.y);` → `return c2V(a.c * b.x - a.s * b.y, a.s * b.x - a.c * b.y);`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi + thành - trong thành phần y của c2Mulrv (src/lib.rs:196). c2GJK được gọi với ax, bx null (src/lib.rs:697, 700) nên dùng c2xIdentity (r = (1,0)); mọi điểm world qua c2Mulxv (src/lib.rs:206) bị lật dấu y, trong khi hướng support vẫn tính trong không gian local bằng c2MulrvT (src/lib.rs:607, 611), nên GJK chọn sai đỉnh và tính sai khoảng cách AABB với capsule. Input chứng cứ: AABB (-50,30)-(-30,60) chồng …
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": 30.0, "max_x": -30.0, "max_y": 60.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2Mulrv (src/lib.rs:196) đổi dấu thành phần y: với phép quay đơn vị (ax, bx = c2xIdentity vì con trỏ null, src/lib.rs:457-462) mutant cho (x, -y), nên c2Mulxv phản chiếu mọi đỉnh trong GJK trong khi c2Support vẫn dùng hướng chưa phản chiếu; kết quả va chạm capsule-vs-AABB đổi. Input [-30,-10]x[50,60]: C và bản gốc trả returns=4, mutant trả 0; ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -30.0, "min_y": 50.0, "max_x": -10.0, "max_y": 60.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đột biến đổi dấu thành phần y của c2Mulrv (src/lib.rs:196): với rotation identity, c2Mulxv (src/lib.rs:205-207) lật y của mọi đỉnh sA, sB trong c2GJK (src/lib.rs:556-557, 609-612), trong khi c2Support vẫn tìm đỉnh theo hướng chưa lật (src/lib.rs:604-611). GJK chọn sai support point, kết thúc sớm với khoảng cách lớn hơn thật. Input min_x=-32, min_y=65, max_x=-27, max_y=76 (box chứa một đoạn của trục capsule): C và bả…
  - witness `{"lib_state_in": {"min_x": -32.0, "min_y": 65.0, "max_x": -27.0, "max_y": 76.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #84: laertes / aabb_lib / m6: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:136`, `0 as libc::c_int as libc::c_float,` → `1 as libc::c_int as libc::c_float,`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi x.p.x của c2xIdentity từ 0 thành 1 (src/lib.rs:136). c2GJK gọi với ax, bx null (src/lib.rs:697, 700) nên cả AABB và capsule bị tịnh tiến +1 theo x qua c2Mulxv (src/lib.rs:206). Về hình học khoảng cách không đổi, nhưng với toạ độ AABB rất lớn, phép cộng 1 làm thay đổi làm tròn float32 trong support, witness và dist (src/lib.rs:609-618, 638-639), đổi kết quả va chạm capsule. Input chứng cứ: min (-16825768…
  - witness `{"lib_state_in": {"min_x": -168257680.0, "min_y": -0.5600413680076599, "max_x": 92566584.0, "max_y": 31.427722930908203, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi x.p.x của c2xIdentity (src/lib.rs:136, đối số đầu của c2V) thành 1, nên trong c2GJK cả hai hình bị tịnh tiến (1,0) (src/lib.rs:457-462, 609). Hiệu sB - sA bị làm tròn khác float32, nên khoảng cách sát ngưỡng 10 (rA+rB) bị đổi phía. Tìm input bằng mô phỏng float32 trong thư mục làm việc rồi chạy công cụ: AABB [-25.68325,24.31675]x[1.3274689,51.32747] cho C và bản gốc returns=0, mutant returns=4; ổn định,…
  - witness `{"lib_state_in": {"min_x": -25.683250427246094, "min_y": 1.3274688720703125, "max_x": 24.316749572753906, "max_y": 51.32746887207031, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đột biến đổi x.p.x của c2xIdentity thành 1 (src/lib.rs:136; đây là giá trị thật, không phải initializer). c2GJK dùng c2xIdentity cho cả ax và bx (src/lib.rs:456-465), nên mọi đỉnh bị tịnh tiến (1,0) trước khi trừ và nội suy witness (src/lib.rs:556-558, 609-618, 638-639). Về hình học khoảng cách không đổi, nhưng sai số làm tròn float32 đổi, làm lật phép so dist > rA + rB (src/lib.rs:646) ở biên khoảng cách đúng 10. I…
  - witness `{"lib_state_in": {"min_x": -56.0, "min_y": 34.0, "max_x": -50.0, "max_y": 81.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #85: laertes / aabb_lib / m7: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:132`, `p: c2v { x: 0., y: 0. },` → `p: c2v { x: 0., y: 1. },`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo x.p của c2xIdentity (src/lib.rs:132, thành phần p.y) từ (0,0) thành (0,1). x.p bị ghi đè toàn bộ ở src/lib.rs:135-138 (x.p = c2V(0, 0)) trước khi x được trả về ở 140; giữa 132 và 135 không có lệnh đọc x. Vì vậy giá trị trả về của c2xIdentity, và mọi quan sát của aabb, không đổi với mọi input. Đã thử cả input mà mutant m6 (đổi x.p thật ở dòng 136) làm returns khác: mutant này vẫn khớp. C…
- Lượt 2 (EQ): Đột biến đổi khởi tạo x.p.y trong c2xIdentity (src/lib.rs:132) thành 1; x.p bị ghi đè toàn bộ ngay ở src/lib.rs:135-138 bằng c2V(0, 0) trước khi đọc. Hàm luôn trả cùng giá trị với mọi input.
- Lượt 3 (EQ): Đột biến đổi giá trị khởi tạo x.p.y từ 0 thành 1 trong initializer của c2xIdentity (src/lib.rs:132). x.p bị ghi đè toàn bộ ở src/lib.rs:135-138 bằng c2V(0, 0) trước khi hàm trả x (src/lib.rs:140); không có lệnh đọc x.p ở giữa. Giá trị trả về của c2xIdentity không đổi với mọi input, nên c2GJK và returns không đổi. Hai input thử khớp.

### lib #87: laertes / aabb_lib / m9: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:837`, `aabb_0.max = c2V(-15.0f32, -15.0f32);` → `aabb_0.max = c2V(-15.0f32, -16.0f32);`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi aabb_0.max.y từ -15 thành -16 (src/lib.rs:837). aabb_0 được so với aabb_in trong c2AABBtoAABB (src/lib.rs:852-857 -> 795 -> 685-690), d3 = (A.max.y < B.min.y). Với min_y = -15.5: bản gốc -15 < -15.5 sai (chồng lấn, bit 2 bật), mutant -16 < -15.5 đúng (không chồng lấn). Input chứng cứ: min (-20, -15.5), max (-10, -10): C và bản gốc trả returns = 2, mutant trả 0; khác ổn định, sanitizer C không báo, harne…
  - witness `{"lib_state_in": {"min_x": -20.0, "min_y": -15.5, "max_x": -10.0, "max_y": -10.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): Đột biến đổi aabb_0.max.y từ -15 thành -16 (src/lib.rs:837). c2AABBtoAABB(aabb_0, aabb_in) (src/lib.rs:689) có d3 = A.max.y < B.min.y; với min_y = -15.5 bản gốc cho d3 = 0 (va chạm, bit 1), mutant cho d3 = 1. Input min_x=-20, min_y=-15.5, max_x=0, max_y=0: C và bản gốc returns=2, mutant returns=0; ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -20.0, "min_y": -15.5, "max_x": 0.0, "max_y": 0.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đột biến đổi aabb_0.max.y từ -15 thành -16 (src/lib.rs:837). Giá trị này vào c2AABBtoAABB(aabb_0, aabb_in) qua bit 1 của returns (src/lib.rs:852-857, 685-691): d3 = A.max.y < B.min.y. Với min_y trong (-16, -15], bản gốc cho d3 = 0 còn mutant d3 = 1. Input min_x=-20, min_y=-15.5, max_x=0, max_y=0: C và bản gốc trả 2, mutant trả 0; chạy lại cho cùng kết quả, sanitizer phía C không báo.
  - witness `{"lib_state_in": {"min_x": -20.0, "min_y": -15.5, "max_x": 0.0, "max_y": 0.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #88: laertes / aabb_lib / m10: **NE** (cao/cao/cao)

- Vị trí `src/lib.rs:405`, `return c2Mulvs(a, 1.0f32 / b);` → `return c2Mulvs(a, 2.0f32 / b);`; vào mẫu vì: NE
- Lượt 1 (NE): Đột biến đổi 1/b thành 2/b trong c2Div (src/lib.rs:405), làm c2Norm (409) trả vector dài 2. c2Norm chỉ dùng ở c2GJK khi dist > rA + rB = 10 (src/lib.rs:646-653): b dịch 2*rB = 20 về phía a thay vì 10, rồi nếu a == b thì dist = 0 (va chạm). Chọn AABB có đỉnh gần nhất (-40,20) nằm thẳng dưới đầu capsule (-40,40), khoảng cách đúng 20: mutant có b == a nên dist = 0, bản gốc giữ dist = 10. Input chứng cứ: min (-50,10), m…
  - witness `{"lib_state_in": {"min_x": -50.0, "min_y": 10.0, "max_x": -40.0, "max_y": 20.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 2 (NE): c2Div (src/lib.rs:405) trả a*2/b, nên c2Norm cho vector dài gấp đôi; trong c2GJK (src/lib.rs:648-650) b dịch 20 thay vì 10 và phép so a == b (src/lib.rs:651) đúng khi khoảng cách đúng 20, đặt dist = 0 (va chạm). AABB [-60,-40]x[0,20]: góc (-40,20) cách đầu capsule (-40,40) đúng 20; C và bản gốc returns=1, mutant returns=5; ổn định, sanitizer không báo.
  - witness `{"lib_state_in": {"min_x": -60.0, "min_y": 0.0, "max_x": -40.0, "max_y": 20.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)
- Lượt 3 (NE): Đột biến đổi c2Div thành nhân với 2/b (src/lib.rs:405), nên c2Norm (src/lib.rs:408-410) trả vector dài 2. Trong c2GJK, khi dist > 10, b bị dời rB*n = 20 đơn vị thay vì 10 (src/lib.rs:648-653); nếu khoảng cách đúng 20 thì b trùng a và dist bị đặt 0, làm c2AABBtoCapsule báo va chạm. Input min_x=-60, min_y=0, max_x=-40, max_y=20: góc (-40,20) cách capsule.a (-40,40) đúng 20. C và bản gốc trả 1, mutant trả 5 (bit 2 bật)…
  - witness `{"lib_state_in": {"min_x": -60.0, "min_y": 0.0, "max_x": -40.0, "max_y": 20.0, "returns": 0}}`, người gán: `{"orig_vs_mutant_equal": false, "harness_would_catch": true}`; phát lại: bắt (khớp)

### lib #89: laertes / aabb_lib / m11: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:488`, `sA: c2v { x: 0., y: 0. },` → `sA: c2v { x: 1., y: 0. },`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đột biến đổi khởi tạo s.b.sA (verts[1].sA, src/lib.rs:488) từ (0,0) thành (1,0). cache null (src/lib.rs:705) nên nhánh 516-552 không chạy. s.b chỉ được đọc khi s.count >= 2 (c22 dòng 219, c23 dòng 231-299, c2Witness 366-389, c2L 417-420). count chỉ lên 2 qua dòng 632 khi count == 1, ngay sau khi 613-618 ghi verts[1] (sA ở 615); các nhánh c23 giữ count 2 chỉ chép b từ a hoặc c đã ghi. Giá trị khởi tạo luôn bị ghi đè …
- Lượt 2 (EQ): Đột biến đổi khởi tạo s.b.sA (src/lib.rs:488) trong c2GJK thành (1,0). s.b chỉ được đọc khi s.count >= 2 (c22 src/lib.rs:209, c2L/c2D/c2Witness theo count, phép chép s.a = s.b) và count chỉ thành 2 ở src/lib.rs:632 sau khi verts[1] = s.b được ghi đủ sA, sB, p ở src/lib.rs:613-618; cache null nên nhánh cache (src/lib.rs:516) không chạy. Giá trị khởi tạo luôn bị ghi đè trước khi đọc.
- Lượt 3 (EQ): Đột biến đổi giá trị khởi tạo s.b.sA.x từ 0 thành 1 (src/lib.rs:488). cache luôn null (src/lib.rs:705) nên nhánh 516-552 không chạy. s.b (verts[1]) chỉ được đọc khi s.count >= 2: c22, c23, c2L, c2D, c2Witness (src/lib.rs:209-229, 231-300, 320-337, 358-402, 412-429). s.count chỉ lên 2 qua src/lib.rs:632 sau khi verts[1] đã được ghi sA, sB, p, iA, iB ở src/lib.rs:613-618. Khi count = 1, các hàm trên chỉ đọc s.a. Vậy g…

### lib #93: laertes / memchra2_lib / m10: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:49`, `while i < buffer.offset(len as isize) && *i as libc::c_int != '\0' as i32 {` → `while i <= buffer.offset(len as isize) && *i as libc::c_int != '\0' as i32 {`; vào mẫu vì: hệ thống
- Lượt 1 (EQ): Đổi < thành <= ở vòng process_buffer (src/lib.rs:49). Lời gọi duy nhất tại src/lib.rs:174-177 truyền len = strlen(buffer), buffer 64 byte do snprintf ghi "test%d-%d-%d-%d" (src/lib.rs:140-148), dài tối đa 4+4*11+3 = 51 < 64 nên luôn kết thúc NUL tại buffer[len]. Bản gốc dừng khi i == buffer+len; mutant thêm một lần kiểm i == buffer+len nhưng vế *i != '\0' sai vì buffer[len] = 0, nên dừng mà không cộng thêm. Byte đọc…
- Lượt 2 (EQ): Mutant đổi i < buffer+len thành i <= buffer+len ở process_buffer (src/lib.rs:49). Chỗ gọi duy nhất truyền len = strlen(buffer) (src/lib.rs:174-177), buffer 64 byte do snprintf ghi và kết thúc NUL, nên len<=63 và buffer[len]=='\0'. Bản gốc dừng tại i=buffer+len; mutant thêm một lần kiểm tra tại đúng vị trí đó, đọc buffer[len] (trong vùng, không UB) thấy '\0' và dừng. Các vị trí trước len đều khác NUL theo định nghĩa …
- Lượt 3 (EQ): Vòng lặp process_buffer đổi i < buffer+len thành i <= buffer+len (src/lib.rs:49). Chỗ gọi duy nhất truyền len = strlen(buffer) (src/lib.rs:174-177), buffer 64 byte do snprintf ghi, chuỗi dài tối đa 51 ký tự nên luôn có NUL ở buffer[len] trong mảng. Khi i = buffer+len, bản gốc dừng do điều kiện thứ nhất, mutant đọc *i = '\0' (trong vùng mảng, không UB) và dừng do điều kiện thứ hai; result không đổi. Với i < buffer+le…

## Tổng phát lại

- witness phát lại khớp: 126; không khớp hoặc lỗi: 0

