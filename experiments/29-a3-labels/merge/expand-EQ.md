# Mở rộng duyệt nhãn EQ (plan mục 3.3)

Sinh bởi `scripts/annotate_expand.py`. Mọi dòng có nhãn EQ ở ít nhất một lượt, KHÔNG nằm trong mẫu `review-sample.md`
(mẫu: dòng 1, 5, 9, ..., mọi NE, mọi dòng tin cậy khác cao). Lý do: tác giả đổi aabb c2saferrust m5 và kimi m5 từ EQ thành UNKNOWN
(#6, #66). Lập luận trích nguyên văn từ file nhãn, cắt bớt. 

## exe (6 dòng)

### exe #2: c2saferrust / static_vars_fpts / m0: **EQ** (cao/cao/cao)

- Vị trí `src/analyzer.rs:215`, `length: 0,` → `length: 1,`
- Lượt 1 (EQ): Dòng analyzer.rs:215 đổi trường length của biến token khởi tạo trong analyze_text từ 0 thành 1. Biến token không được đọc trước khi bị gán nguyên struct ở analyzer.rs:220 (token = next_token()), câu lệnh đầu tiên của vòng loop, chạy ít nhất một lần mỗi khi qua dòng 212. Sau đó mọi lần đọc (type_0, value ở 221-230) đều là giá trị mới; token.length không được đọc trong hàm. Các nhánh return sớm (197-211) nằm trước khở…
- Lượt 2 (EQ): Mutant đổi trường length trong giá trị khởi tạo của biến cục bộ token trong analyze_text (src/analyzer.rs:215) từ 0 thành 1. Lệnh đầu tiên của loop (src/analyzer.rs:220) gán đè cả struct bằng giá trị trả về của tokenizer_next_token, mọi nhánh của hàm này trả về token đầy đủ (create_token hoặc lookahead_token, src/tokenizer.rs:423-498). Không có lần đọc token nào trước dòng 220, và sau loop (src/analyzer.rs:253-263) …
- Lượt 3 (EQ): Mutant đổi trường length của giá trị khởi tạo biến token trong analyze_text từ 0 thành 1 (src/analyzer.rs:215). Lệnh đầu tiên trong loop là gán nguyên struct token = next_token() (src/analyzer.rs:220), trước mọi lần đọc token; giữa khởi tạo và dòng 220 không có lệnh nào đọc token, không có nhánh thoát. Sau vòng lặp token không được dùng nữa (src/analyzer.rs:251-262). Vì vậy giá trị khởi tạo không bao giờ được quan s…

### exe #7: codex-gpt54 / static_vars_fpts / m4: **EQ** (cao/cao/cao)

- Vị trí `src/main.rs:540`, `let mut lines = 0;` → `let mut lines = 1;`
- Lượt 1 (EQ): main.rs:540 đổi khởi tạo lines từ 0 thành 1 trong analyze_text. Ngay sau đó main.rs:543 gọi ops.get_stats; ops duy nhất là get_tokenizer_ops (main.rs:443-449, gán ở 465 từ 878), tức tokenizer_get_stats, hàm này ghi vô điều kiện *lines = total_lines_processed (main.rs:437). lines không được đọc giữa 540 và 543. Giá trị khởi tạo vì vậy không bao giờ được đọc, với mọi stdin.
- Lượt 2 (EQ): Mutant đổi giá trị khởi tạo của lines trong analyze_text (src/main.rs:540) từ 0 thành 1. Ngay sau đó (src/main.rs:543) ops.get_stats được gọi; con trỏ hàm duy nhất được gán là tokenizer_get_stats (src/main.rs:449), hàm này gán vô điều kiện *lines = total_lines_processed (src/main.rs:434-439). lines chỉ được đọc ở src/main.rs:544 sau lần gán đè. Giá trị khởi tạo không bao giờ quan sát được với mọi input. Đã thử 2 inp…
- Lượt 3 (EQ): Mutant đổi khởi tạo lines từ 0 thành 1 trong analyze_text (src/main.rs:540). Ngay sau đó (ops.get_stats)(&mut lines, ...) ở src/main.rs:543 ghi đè vô điều kiện *lines = total_lines_processed (src/main.rs:434-439). ops chỉ có thể là get_tokenizer_ops() (src/main.rs:878, gán qua analyzer_init src/main.rs:465), nên get_stats luôn là tokenizer_get_stats. lines không được đọc trước dòng 543, nên giá trị khởi tạo không ản…

### exe #10: codex-gpt54 / tu_linkage / m10: **EQ** (cao/cao/cao)

- Vị trí `src/main.rs:501`, `p.ip = saved_ip + 1;` → `p.ip = saved_ip - 1;`
- Lượt 1 (EQ): main.rs:501 (opcode 7, lời gọi lồng trả rc khác 0) gán p.ip = saved_ip - 1 thay vì + 1. Sau đó chỉ có vm.trace(12) và break (502-503), không đọc p.ip; ngay sau vòng for, main.rs:506 gán lại vô điều kiện p.ip = saved_ip + 1. saved_ip >= 2 (đã fetch opcode và times) nên phép trừ usize không tràn và không panic. Giá trị ghi ở 501 luôn bị ghi đè trước khi đọc, với mọi argv và stdin.
- Lượt 2 (EQ): Mutant đổi p.ip = saved_ip + 1 thành saved_ip - 1 trong nhánh rc != 0 của opcode 7 (src/main.rs:501). Ngay sau đó là break (src/main.rs:503), thoát vòng for, rồi src/main.rs:506 gán vô điều kiện p.ip = saved_ip + 1 trước mọi lần đọc p.ip. Phép trừ không panic: saved_ip >= 2 vì đã fetch opcode và times, và overflow-checks = false trong Cargo.toml. Giá trị gán ở dòng 501 không bao giờ được đọc. Đã thử 2 input (7 2 1; …
- Lượt 3 (EQ): Mutant đổi p.ip = saved_ip + 1 thành saved_ip - 1 trong nhánh lỗi của vòng lặp opcode 7 (src/main.rs:501). Sau đó chỉ có vm.trace(12) (không đọc p) và break, rồi src/main.rs:506 gán vô điều kiện p.ip = saved_ip + 1, ghi đè trước lần đọc p.ip tiếp theo ở p.fetch(). saved_ip >= 2 (sau khi fetch opcode và times) nên saved_ip - 1 không tràn; Cargo.toml còn tắt overflow-checks. Vậy mọi input cho cùng quan sát. Input argv…

### exe #11: laertes / qmath / m9: **EQ** (cao/cao/cao)

- Vị trí `src/q_math.rs:913`, `let mut i: uint32_t = 0;` → `let mut i: uint32_t = 1;`
- Lượt 1 (EQ): Giá trị khởi tạo của i (0 thành 1) ở src/q_math.rs:913 bị ghi đè hoàn toàn trước mọi lần đọc: memcpy tại src/q_math.rs:919-923 chép đủ size_of::<c_float>() = 4 byte, bằng đúng kích thước uint32_t, từ y vào i; lần đọc đầu tiên của i là ở dòng 924. Không có nhánh nào giữa 913 và 919, memcpy là libc (khai báo extern ở src/q_math.rs:7) nên luôn chạy. Vì vậy với mọi số thực từ argv, kết quả Q_rsqrt và output không đổi. B…
- Lượt 2 (EQ): Đột biến đổi giá trị khởi tạo của i (0 thành 1) tại src/q_math.rs:913. Giá trị này không bao giờ được đọc: memcpy ở src/q_math.rs:919-923 ghi đè toàn bộ 4 byte của i (size_of::<c_float>() = 4 = size_of::<u32>(), memcpy là libc khai báo ở q_math.rs:7) trước lần đọc đầu tiên ở dòng 924. Không có nhánh hay return nào giữa 913 và 919. Vì vậy mọi lời gọi Q_rsqrt (từ VectorNormalizeFast, src/main.rs:74, với mọi argv) cho …
- Lượt 3 (EQ): Mutant đổi giá trị khởi tạo của i trong Q_rsqrt từ 0 thành 1 (src/q_math.rs:913). Trước lần đọc đầu tiên ở dòng 924, memcpy ở src/q_math.rs:919-923 chép đủ size_of::<c_float>() = 4 byte từ y vào i (uint32_t, 4 byte), ghi đè toàn bộ giá trị khởi tạo. Không có nhánh nào giữa 913 và 919, nên với mọi input (mọi argv đi qua atof ở src/main.rs:102-107 và VectorNormalizeFast) giá trị khởi tạo không bao giờ được đọc. Đã chạ…

### exe #12: laertes / static_vars_fpts / m0: **EQ** (cao/cao/cao)

- Vị trí `src/analyzer.rs:242`, `length: 0,` → `length: 1,`
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo trường length của biến cục bộ token trong analyze_text (src/analyzer.rs:239-245). Câu lệnh đầu tiên của vòng loop là token = next_token() (src/analyzer.rs:247), gán đè toàn bộ struct token_t trước mọi lần đọc; giữa khởi tạo và vòng lặp không có lệnh nào đọc token, và các nhánh return sớm (initialized == 0, load_text lỗi) đứng trước khởi tạo. Vì vậy giá trị khởi tạo không bao giờ được qu…
- Lượt 2 (EQ): Đột biến đổi trường length của biến cục bộ token trong analyze_text từ 0 thành 1 (src/analyzer.rs:242). Giữa khởi tạo (239-245) và lần dùng đầu, không có lệnh nào đọc token: vòng lặp bắt đầu bằng phép gán toàn bộ struct token = next_token() ở src/analyzer.rs:247 (tokenizer_next_token trả về struct mới tạo, src/tokenizer.rs create_token). Mọi lần đọc token (type_0, value) đều sau phép gán này, và trường length không …
- Lượt 3 (EQ): Mutant đổi trường length trong giá trị khởi tạo của biến cục bộ token trong analyze_text từ 0 thành 1 (src/analyzer.rs:242). Câu lệnh đầu tiên của vòng loop ở src/analyzer.rs:247 gán nguyên struct token = next_token() trước mọi lần đọc token, và từ 239 tới 247 không có nhánh nào. Địa chỉ token không bị lấy ra trước đó. Sau vòng lặp token không được đọc nữa (src/analyzer.rs:280-290). Vậy với mọi input, giá trị khởi t…

### exe #16: laertes / static_vars_fpts / m12: **EQ** (cao/cao/cao)

- Vị trí `src/analyzer.rs:402`, `line: 0,` → `line: 1,`
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo trường line của biến cục bộ token trong find_patterns (src/analyzer.rs:398-404). Câu lệnh đầu tiên của vòng loop là token = next_token() (src/analyzer.rs:406), gán đè toàn bộ struct trước mọi lần đọc token.line (printf ở dòng 413-418); giữa khởi tạo và vòng lặp không có lệnh nào đọc token. Vì vậy giá trị khởi tạo không bao giờ được quan sát, với mọi stdin. Hai input thử (menu 5 trước kh…
- Lượt 2 (EQ): Đột biến đổi trường line của biến cục bộ token trong find_patterns từ 0 thành 1 (src/analyzer.rs:402). Lệnh return sớm ở 389-391 nằm trước khởi tạo; sau khởi tạo (398-404) vòng lặp bắt đầu ngay bằng phép gán toàn bộ struct token = next_token() ở src/analyzer.rs:406, và mọi lần đọc token.line, column, value (412-417) đều sau phép gán này. Giá trị khởi tạo không bao giờ được đọc, với mọi input. Đã thử 2 input (pattern…
- Lượt 3 (EQ): Mutant đổi trường line trong giá trị khởi tạo của biến cục bộ token trong find_patterns từ 0 thành 1 (src/analyzer.rs:402). Câu lệnh đầu tiên của loop ở src/analyzer.rs:406 gán nguyên struct token = next_token() trước mọi lần đọc token.line (dòng 415); từ 398 tới 406 không có nhánh, địa chỉ token không bị lấy, sau vòng lặp token không được đọc (dòng 422-425). Vậy giá trị khởi tạo không bao giờ được quan sát với mọi …

## lib (38 dòng)

### lib #2: c2saferrust / aabb_lib / m1: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:691`, `if dist > rA + rB && dist > 1.19209289550781250000000000000000000e-7f32 {` → `if dist >= rA + rB && dist > 1.19209289550781250000000000000000000e-7f32 {`
- Lượt 1 (EQ): Đổi dist > rA + rB thành >= tại src/lib.rs:691; chỉ khác khi dist == rA + rB đúng bằng nhau (số thực). Khi đó bản gốc vào nhánh else (src/lib.rs:700-703) đặt dist = 0; mutant vào nhánh trên, dist -= rA + rB cho đúng +0 (hiệu hai float bằng nhau), dòng 696-697 chỉ có thể đặt lại 0. outA, outB, iterations, cache đều null (src/lib.rs:746-750) nên a, b không được quan sát. Giá trị trả về chỉ dùng qua phép so != 0. (src/…
- Lượt 2 (EQ): Đổi dist > rA + rB thành >= (lib.rs:691). rA = 0 (AABB, lib.rs:170), rB = 10. Hai điều kiện chỉ khác khi dist == rA + rB đúng bằng 10. Khi đó bản gốc vào nhánh else, dist = 0 (lib.rs:703); mutant vào nhánh trên, dist -= 10 cho đúng 0.0 (x - x = 0 với x hữu hạn, lib.rs:692). outA, outB null nên a, b không quan sát được; c2AABBtoCapsule chỉ xét dist != 0 (lib.rs:751). NaN hay inf cho cùng kết quả ở cả hai phép so. Thử…
- Lượt 3 (EQ): Đổi > thành >= ở src/lib.rs:691 chỉ khác khi dist == rA+rB. Trên đường runner, c2GJK chỉ được gọi từ c2AABBtoCapsule (src/lib.rs:739) với A là AABB (rA=0, src/lib.rs:170) và B là capsule (rB=10, src/lib.rs:890), nên rA+rB=10 cố định. Khi dist==10: bản gốc vào else, dist=0 (src/lib.rs:703); mutant vào nhánh trừ, dist=10-10=0 chính xác (src/lib.rs:692), dòng 696 chỉ có thể gán lại 0. outA/outB/cache/iterations đều nul…

### lib #3: c2saferrust / aabb_lib / m2: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:527`, `p: c2v { x: 0., y: 0. },` → `p: c2v { x: 0., y: 1. },`
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo s.a.p.y (0 thành 1) tại src/lib.rs:527. cache luôn null (c2AABBtoCapsule truyền null_mut, src/lib.rs:750) nên khối đọc cache src/lib.rs:561-597 bị bỏ, cache_was_read = 0 và src/lib.rs:603 luôn ghi đè s.a.p = c2Sub(s.a.sB, s.a.sA) trước mọi lần đọc s.a.p (c2L, c2D, c22/c23 trong vòng lặp từ dòng 615). Giữa 527 và 603 không có lệnh nào đọc s.a.p. Ba input chạm c2GJK (khoảng cách xa, hit, …
- Lượt 2 (EQ): Đổi giá trị khởi tạo s.a.p.y thành 1 (lib.rs:527). cache luôn null (lib.rs:750), nên nhánh đọc cache lib.rs:561-597 không chạy, cache_was_read = 0 và lib.rs:603 luôn gán lại s.a.p trước mọi lần đọc (c2L, c22, c23 chỉ chạy sau đó). Giá trị khởi tạo bị ghi đè trước khi đọc với mọi input. Hai input thử trùng nhau.
- Lượt 3 (EQ): Mutant đổi giá trị khởi tạo s.a.p.y (0 thành 1) ở src/lib.rs:527. Trên đường runner, c2GJK chỉ được gọi từ c2AABBtoCapsule với cache null (src/lib.rs:750), nên khối đọc cache (src/lib.rs:561-597) không chạy, cache_was_read=0 và s.a.p bị gán lại ở src/lib.rs:603 trước mọi lần đọc s.a.p (c22/c23/c2L/c2D/c2GJKSimplexMetric đều sau dòng 615). sha cdylib khác bản gốc là do nhánh cache khác null (không tới được từ aabb). …

### lib #4: c2saferrust / aabb_lib / m3: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:681`, `let mut a: c2v = c2v { x: 0., y: 0. };` → `let mut a: c2v = c2v { x: 1., y: 0. };`
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo a.x (0 thành 1) tại src/lib.rs:681. Ngay sau đó c2Witness(&s, &a, &b) (src/lib.rs:683) ghi *a ở mọi nhánh của match trên s.count: nhánh 1 (dòng 376), 2 (dòng 380), 3 (dòng 398) và mặc định (dòng 442). c2Witness không đọc *a trước khi ghi. Vì vậy giá trị khởi tạo không bao giờ được đọc. Ba input chạm c2GJK cho mutant trùng gốc và C.
- Lượt 2 (EQ): Đổi giá trị khởi tạo a.x thành 1 (lib.rs:681). Ngay sau đó c2Witness (lib.rs:683) ghi *a ở mọi nhánh của match count: 376, 380-387, 398-418, 442. a chỉ được đọc sau lời gọi này. Giá trị khởi tạo bị ghi đè trước khi đọc với mọi input. Hai input thử trùng nhau.
- Lượt 3 (EQ): Mutant đổi giá trị khởi tạo a.x (0 thành 1) ở src/lib.rs:681. Dòng 683 gọi c2Witness, hàm này ghi *a ở mọi nhánh của match theo s.count (1: src/lib.rs:376; 2: 380/384; 3: 398-412; mặc định: 442) mà không đọc *a trước, nên giá trị khởi tạo luôn bị ghi đè trước khi dùng ở dòng 684. build.sha256 của mutant trùng orig_sha256 (cdylib giống hệt byte). 3 input thử cho mutant bằng bản gốc.

### lib #11: c2saferrust / encode_base64_lib / m0: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:43`, `let b3 = if i + 2 < input.len() { input[i + 2] } else { 0 };` → `let b3 = if i + 2 < input.len() { input[i + 2] } else { 1 };`
- Lượt 1 (EQ): Hằng mặc định của b3 (src/lib.rs:43) chỉ dùng khi i+2 >= len. Khi đó b3 vào b6 qua b3>>6 (src/lib.rs:47): 0>>6 = 1>>6 = 0, nên b6 không đổi. b7 = b3&0x3f (src/lib.rs:48) đổi từ 0 thành 1 nhưng chỉ được encode khi i+2 < len (src/lib.rs:59-60), trái điều kiện dùng hằng; nhánh else đẩy '='. Mọi input: output, state không đổi. Đã thử len 1, 2, 4, 5 (đuôi 1 và 2 byte), cả bốn orig và mutant trùng nhau và khớp C.
- Lượt 2 (EQ): Hằng 0 thành 1 chỉ có tác dụng khi i+2 >= len (src/lib.rs:43). b3 chỉ được đọc ở hai chỗ: b6 dùng b3 >> 6 (src/lib.rs:47), với b3 là u8 thì 0>>6 = 1>>6 = 0; b7 = b3 & 0x3f (src/lib.rs:48) chỉ được đẩy ra khi i+2 < len (src/lib.rs:59-60), đúng lúc b3 lấy input[i+2] chứ không phải hằng. Nhánh i+2 >= len luôn đẩy '=' (src/lib.rs:62). Vậy returns không đổi với mọi input; hàm không in gì. Ba input (len 4, len 2 với byte …
- Lượt 3 (EQ): Giá trị else của b3 (0 thành 1) chỉ dùng khi i+2 >= input.len() (src/lib.rs:43). Khi đó b6 dùng b3>>6 (src/lib.rs:47), 1>>6 = 0>>6 = 0, nên b6 không đổi; b7 = b3 & 0x3f đổi 0 thành 1 (src/lib.rs:48) nhưng chỉ được đẩy ra khi i+2 < input.len() (src/lib.rs:59-63), trái với điều kiện của nhánh else, nên ký tự '=' được đẩy thay. b3 không dùng ở chỗ nào khác; return và state không đổi với mọi input. Đã thử độ dài 1, 2, 5…

### lib #12: c2saferrust / memchra2_lib / m1: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:119`, `if data.is_null() \|\| count == 0 as size_t {` → `if data.is_null() \|\| count == 1 as size_t {`
- Lượt 1 (EQ): complex_iteration là hàm static, chỉ được gọi ở src/lib.rs:193 với data = mảng values cục bộ (không null) và count hằng 4 (khớp test_case/src/lib.c:150). Điều kiện count == 0 và count == 1 (src/lib.rs:119) đều sai với count = 4, nên guard luôn đi cùng nhánh như bản gốc với mọi a, b, c, d. Đã thử 2 input, orig và mutant trùng nhau, khớp C.
- Lượt 2 (EQ): complex_iteration chỉ có một chỗ gọi, với count là hằng 4 (src/lib.rs:192-193), data là mảng cục bộ khác null. Điều kiện gốc count == 0 và điều kiện đột biến count == 1 đều sai khi count = 4, nên luôn đi tiếp vòng lặp như nhau (src/lib.rs:119-129). Hàm static, runner chỉ gọi memchra2 với 4 số nguyên nên không input nào đổi được count. Ba input (0, INT_MIN x4, giá trị hỗn hợp) cho orig = mutant = C.
- Lượt 3 (EQ): complex_iteration chỉ có một chỗ gọi, với data = &values (không null) và count = 4 hằng (src/lib.rs:192-193); hàm là unsafe extern "C" không #[no_mangle] nên runner không gọi được trực tiếp. Điều kiện count == 0 (gốc) và count == 1 (mutant) ở src/lib.rs:119 đều sai với count = 4, nên luôn đi vào vòng lặp như nhau; kết quả trả về không phụ thuộc a, b, c, d qua nhánh này. Đã thử 2 input (giá trị thường và biên INT_MIN…

### lib #14: c2saferrust / memchra2_lib / m10: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:49`, `while i < buffer.offset(len as isize) && *i as ::core::ffi::c_int != '\0' as i32 {` → `while i <= buffer.offset(len as isize) && *i as ::core::ffi::c_int != '\0' as i32 {`
- Lượt 1 (EQ): process_buffer chỉ được gọi ở src/lib.rs:174-177 với len = strlen(buffer), buffer[64] do snprintf ghi (luôn kết thúc NUL, len <= 63). Với < thì vòng (src/lib.rs:49) dừng tại i = buffer+len; với <= thì tại đó đánh giá thêm *i, chính là byte NUL kết thúc nằm trong mảng, nên vế thứ hai sai và vòng dừng ở cùng điểm, result không đổi. Không đọc ngoài vùng. Đã thử 2 input, orig và mutant trùng nhau, khớp C.
- Lượt 2 (EQ): process_buffer chỉ được gọi với len = strlen(buffer) (src/lib.rs:174-177), buffer 64 byte do snprintf ghi luôn kết thúc NUL nên len <= 63 và buffer[len] = 0 nằm trong mảng. Đổi < thành <= chỉ thêm một lần kiểm tại i = buffer+len; tại đó *i == 0 nên vế thứ hai sai, vòng dừng mà không cộng thêm (src/lib.rs:49-52). Thực tế vòng gốc cũng dừng ở NUL trước đó. Không đọc ngoài vùng, không đổi result. Ba input, gồm chuỗi dà…
- Lượt 3 (EQ): process_buffer chỉ được gọi với len = strlen(buffer) (src/lib.rs:174-177). Vòng lặp dừng khi gặp '\0' (src/lib.rs:49); mọi byte trước buffer+len khác 0 nên cả hai bản cộng đúng các byte đó. Mutant (<=) chỉ thêm lần xét i == buffer+len, tại đó *i == '\0' theo định nghĩa strlen nên vòng dừng, không cộng thêm. Byte này nằm trong mảng 64 byte: chuỗi "test%d-%d-%d-%d" dài tối đa 51 ký tự, và snprintf luôn kết thúc NUL tr…

### lib #16: codex-gpt54 / gaussian_kernel_lib / m2: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:27`, `v = if v > 0.0_f32 { v } else { 0.0_f32 };` → `v = if v >= 0.0_f32 { v } else { 0.0_f32 };`
- Lượt 1 (EQ): Đổi v > 0 thành v >= 0 (src/lib.rs:27) chỉ khác khi v bằng 0. v = 1/expf(x*x) - s2 (src/lib.rs:26) với s2 > 0 hữu hạn; phép trừ hai số không âm trong IEEE round-to-nearest không cho -0.0 (a - a = +0.0), nên khi v == 0 thì v là +0.0 và cả hai nhánh đều cho +0.0 cùng bit. v NaN: cả > và >= đều sai, cùng cho 0. Mọi input: dest, sum không đổi. Đã thử radius 2.0 (x chạm biên 2.4), 0.0 (NaN, inf), 1.0; orig và mutant trùn…
- Lượt 2 (EQ): v > 0 và v >= 0 chỉ khác khi v là +0 hoặc -0; với NaN cả hai đều sai, cùng cho 0 (src/lib.rs:27). v = +0: gốc trả hằng 0.0, mutant trả v = +0, cùng bit. v = -0 không xảy ra: v = 1/expf(x*x) - s2 (src/lib.rs:26) với s2 = 1/expf(5.76) là hằng dương hữu hạn (src/lib.rs:17); theo IEEE làm tròn gần nhất, a - b chỉ ra -0 khi a = -0 và b = +0, còn triệt tiêu chính xác cho +0; 1/expf(.) không bao giờ là -0. Vậy dest, sum và…
- Lượt 3 (EQ): Đổi v > 0 thành v >= 0 (src/lib.rs:27) chỉ khác khi v bằng 0 đúng (NaN làm cả hai phép so sai, cùng ra 0.0). v = a - s2 với a = 1/expf(x*x) >= 0 và s2 > 0 hữu hạn (src/lib.rs:17, 26). v = 0 chỉ khi a == s2, và hiệu hai số hữu hạn bằng nhau theo IEEE là +0.0, trùng hằng 0.0 mà bản gốc gán; v = -0.0 không xảy ra vì a = +0 cho v = -s2. Vậy v, *k và sum giống hệt ở mọi input. Đã thử radius=2.0, size=7 (x*x = 5.76f đúng …

### lib #20: codex-gpt54 / aabb_lib / m5: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:537`, `dist -= r_a + r_b;` → `dist -= r_a - r_b;`
- Lượt 1 (EQ): c2_gjk chỉ được gọi từ c2_aabb_to_capsule với A = aabb_in (r_a = 0, src/lib.rs:159) và B = capsule (r_b = 10, src/lib.rs:794); c2_capsule_to_capsule không tới được từ aabb(). Dòng src/lib.rs:537 chỉ chạy khi dist > 10. Bản gốc cho dist - 10 > 0 (khác 0 với mọi dist hữu hạn > 10, hoặc inf), mutant cho dist + 10 > 0; NaN không vào nhánh. a, b ở src/lib.rs:538-543 không phụ thuộc dist, nên lệnh gán dist = 0 xảy ra như …
- Lượt 2 (EQ): src/lib.rs:537 chỉ chạy khi dist > r_a + r_b (536), nên dist hữu hạn hoặc +inf và lớn hơn 10 (r_a = 0 từ proxy AABB, 159; r_b = 10). Bản gốc dist - 10 > 0, mutant dist + 10 > 0: cả hai khác 0; a, b ở 538-540 không phụ thuộc dist, nên nhánh a == b (541-543) đặt 0 như nhau. Giá trị trả về chỉ được dùng ở phép so != 0.0 (src/lib.rs:602; capsule_to_capsule không được aabb() gọi). Vậy kết quả c_int không đổi với mọi inpu…
- Lượt 3 (EQ): Đột biến đổi dist -= r_a + r_b thành dist -= r_a - r_b (src/lib.rs:537). c2_gjk chỉ được gọi từ c2_aabb_to_capsule (src/lib.rs:590) với A là AABB (radius 0, src/lib.rs:159) và B là capsule r = 10, nên bản gốc cho dist - 10, mutant cho dist + 10. Nhánh chỉ chạy khi dist > 10 nên dist - 10 > 0 (trừ hai số thực khác nhau không ra 0) và dist + 10 > 0; dist vô cùng cho inf ở cả hai. Dòng 541-542 đặt 0 theo a, b không phụ…

### lib #23: codex-gpt54 / aabb_lib / m9: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:389`, `c2_v(a.c * b.x + a.s * b.y, -a.s * b.x + a.c * b.y)` → `c2_v(a.c * b.x - a.s * b.y, -a.s * b.x + a.c * b.y)`
- Lượt 1 (EQ): c2_mulrv_t chỉ được gọi ở src/lib.rs:500 và 502 với ax.r, bx.r = rotation identity (c = 1, s = 0, src/lib.rs:141, 405-406). Thành phần x đổi từ 1*x + 0*y thành 1*x - 0*y: với y hữu hạn hai biểu thức chỉ có thể khác dấu của số 0 (khi x = ±0), với y vô hạn hoặc NaN cả hai đều NaN. Kết quả chỉ vào c2_support (src/lib.rs:313-326), nơi tích với ±0 cho ±0 hoặc NaN như nhau và phép so dot > dmax coi -0 bằng +0, nên chỉ số …
- Lượt 2 (EQ): c2_mulrv_t chỉ được gọi với a = ax.r hoặc bx.r, luôn là c2_rot_identity() (src/lib.rs:141, 405-406, ax_ptr = None) nên a.s = 0.0. Khi b.y hữu hạn, a.s*b.y = ±0 và x + ±0 so với x - ±0 chỉ khác nhau ở dấu của số 0; khi b.y không hữu hạn cả hai cho NaN. Kết quả chỉ dùng làm hướng cho c2_support (500, 502), nơi chỉ so dot > dmax (319): dấu số 0 không đổi giá trị so sánh, NaN so sánh luôn sai ở cả hai. Chỉ số imax giống…
- Lượt 3 (EQ): Đột biến đổi a.c*b.x + a.s*b.y thành dấu trừ trong c2_mulrv_t (src/lib.rs:389). Hàm chỉ được gọi ở src/lib.rs:500 và 502 với ax.r, bx.r luôn là c2_rot_identity {c:1, s:0} (ax_ptr, bx_ptr = None, src/lib.rs:405-406, 590-601). Khi đó a.s*b.y là ±0 hoặc NaN (b.y vô cùng/NaN), nên x + (±0) và x - (±0) chỉ khác dấu của số 0, còn NaN cho NaN ở cả hai. Kết quả chỉ vào c2_support (src/lib.rs:313-326), nơi tích vô hướng chỉ …

### lib #27: codex-gpt54 / memchra2_lib / m3: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:152`, `let complex_result = complex_iteration(&values, 4);` → `let complex_result = complex_iteration(&values, 5);`
- Lượt 1 (EQ): Mutant đổi count từ 4 thành 5 trong lời gọi complex_iteration(&values, 5) ở src/lib.rs:152. values là mảng cố định 4 phần tử (dòng 118). Trong complex_iteration (dòng 94-107), count chỉ dùng ở phép so count == 0 (dòng 95, cả 4 và 5 đều khác 0) và ở data.iter().take(count) (dòng 101): take(5) trên slice 4 phần tử cho đúng 4 phần tử như take(4), không đọc ngoài vùng. Kết quả complex_result vì vậy trùng với mọi a, b, c…
- Lượt 2 (EQ): Đổi count 4 thành 5 trong complex_iteration(&values, 5) (src/lib.rs:152). values là mảng 4 phần tử (lib.rs:118); complex_iteration chỉ dùng count ở count==0 (lib.rs:95, 5 vẫn khác 0) và data.iter().take(count) (lib.rs:101), take(5) trên slice 4 phần tử vẫn duyệt đúng 4 phần tử, không đọc ngoài vùng. Kết quả XOR giống hệt với mọi a,b,c,d. Đã thử 2 input (gồm số âm, byte cao): gốc và mutant trùng.
- Lượt 3 (EQ): Đối số count đổi 4 thành 5 (src/lib.rs:152). Trong complex_iteration (dòng 94-107), count chỉ dùng ở phép so count == 0 (dòng 95, 4 và 5 đều khác 0) và ở data.iter().take(count) (dòng 101); data là mảng values 4 phần tử (dòng 118) nên take(5) và take(4) cùng duyệt đúng 4 phần tử, không truy cập ngoài slice. Kết quả trùng với mọi (a,b,c,d).

### lib #28: codex-gpt54 / memchra2_lib / m5: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:138`, `if buf_sum > 0 {` → `if buf_sum >= 0 {`
- Lượt 1 (EQ): Mutant đổi buf_sum > 0 thành buf_sum >= 0 ở src/lib.rs:138; hai điều kiện chỉ khác khi buf_sum == 0, lúc đó nhánh cộng buf_sum % 256 = 0 nên result không đổi. Thêm nữa buf_sum không thể bằng 0: buffer là format "test{}-{}-{}-{}" (dòng 113), chỉ gồm ASCII dương ('t','e','s', chữ số, '-'), dài tối đa 51 byte, process_buffer (dòng 16-31) cộng byte as i8 nên buf_sum nằm trong khoảng 448 đến khoảng 3000. Hai input thử (t…
- Lượt 2 (EQ): Đổi buf_sum > 0 thành >= 0 (src/lib.rs:138). Hai điều kiện chỉ khác khi buf_sum == 0, và khi đó nhánh cộng buf_sum % 256 = 0 vào result (lib.rs:139), không đổi gì. Thêm nữa buffer luôn là chuỗi ASCII 'test...' (lib.rs:113) nên process_buffer (lib.rs:16-31) trả tổng dương, không bao giờ bằng 0. Đúng với mọi a,b,c,d. Đã thử 2 input (INT_MIN cả bốn, toàn 0): gốc và mutant trùng.
- Lượt 3 (EQ): buf_sum > 0 đổi thành buf_sum >= 0 (src/lib.rs:138). Hai điều kiện chỉ khác khi buf_sum == 0, khi đó thân nhánh cộng 0 % 256 = 0 vào result (dòng 139), không đổi gì. Thực tế buffer luôn bắt đầu bằng "test" và chỉ chứa ASCII (dòng 113), nên buf_sum (dòng 16-31) luôn dương và lớn hơn 0 ở cả hai bản. Không có input nào làm khác.

### lib #32: gemini-3.1-pro-preview / encode_base64_lib / m3: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:50`, `let b3 = if i + 2 < actual_size { src_slice[i + 2] } else { 0 };` → `let b3 = if i + 2 < actual_size { src_slice[i + 2] } else { 1 };`
- Lượt 1 (EQ): Mutant đổi giá trị mặc định của b3 từ 0 thành 1 ở nhánh else của src/lib.rs:50, chỉ chạy khi i + 2 >= actual_size. Khi đó b3 vào b6 qua b3 >> 6 (dòng 54), mà 1 >> 6 = 0 = 0 >> 6; b7 = b3 & 0x3f đổi thành 1 (dòng 55) nhưng chỉ được đẩy ra khi i + 2 < actual_size (dòng 66), cùng biểu thức, cùng i, actual_size với dòng 50, nên lúc đó luôn đẩy '='. returns không đổi với mọi input. Ba input thử (size 1, 2, 4, gồm nhóm cu…
- Lượt 2 (EQ): Giá trị mặc định của b3 đổi 0 thành 1 khi i+2 >= actual_size (src/lib.rs:50). b3 chỉ đi vào b6 qua b3>>6 (lib.rs:54), 1>>6 = 0 như 0>>6, và vào b7 = b3&0x3f (lib.rs:55); b7 chỉ được push khi i+2 < actual_size (lib.rs:66-67), nhánh còn lại push '='. Vậy chuỗi trả về không đổi với mọi size, src. Thử size 1, 2, 4 (byte âm): gốc và mutant trùng, cùng khớp C.
- Lượt 3 (EQ): Giá trị mặc định của b3 đổi 0 thành 1 (src/lib.rs:50), chỉ dùng khi i+2 >= actual_size. Khi đó b3 chỉ ảnh hưởng b6 qua b3 >> 6 (dòng 54), mà 1 >> 6 = 0 = 0 >> 6; còn b7 = b3 & 0x3f (dòng 55) chỉ được push khi i+2 < actual_size (dòng 66-70), ngược lại push '='. Không có đường nào khác đọc b3, nên chuỗi trả về trùng với mọi input. Khớp logic C (test_case/src/lib.c:57-79).

### lib #34: gemini-3.1-pro-preview / encode_base64_lib / m9: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:49`, `let b2 = if i + 1 < actual_size { src_slice[i + 1] } else { 0 };` → `let b2 = if i + 1 < actual_size { src_slice[i + 1] } else { 1 };`
- Lượt 1 (EQ): Mutant đổi giá trị mặc định của b2 từ 0 thành 1 ở nhánh else của src/lib.rs:49, chỉ chạy khi i + 1 >= actual_size (nhóm cuối 1 byte). Khi đó b2 vào b5 qua b2 >> 4 (dòng 53), mà 1 >> 4 = 0 = 0 >> 4; b6 (dòng 54) đổi nhưng chỉ được đẩy ra khi i + 1 < actual_size (dòng 60), cùng biểu thức với dòng 49, nên lúc đó luôn đẩy '='. b2 không dùng ở chỗ khác. returns không đổi với mọi input. Hai input thử (size 1, size 4 với b…
- Lượt 2 (EQ): Giá trị mặc định của b2 đổi 0 thành 1 khi i+1 >= actual_size (src/lib.rs:49). b2 đi vào b5 qua b2>>4 (lib.rs:53), 1>>4 = 0 như 0>>4, và vào b6 qua b2&0xf (lib.rs:54); b6 chỉ được push khi i+1 < actual_size (lib.rs:60-61), nhánh còn lại push '='. Vậy chuỗi trả về không đổi với mọi size, src. Thử size 1, 2, 4 (byte âm): gốc và mutant trùng, cùng khớp C.
- Lượt 3 (EQ): Giá trị mặc định của b2 đổi 0 thành 1 (src/lib.rs:49), chỉ dùng khi i+1 >= actual_size. Khi đó b5 dùng b2 >> 4 (dòng 53), 1 >> 4 = 0 nên b5 không đổi; b6 (dòng 54) có đổi nhưng chỉ được push khi i+1 < actual_size (dòng 60-64), ngược lại push '='. b2 không được đọc ở chỗ khác, nên chuỗi trả về trùng với mọi input. Khớp C (test_case/src/lib.c:53-73).

### lib #36: gemini-3.1-pro-preview / memchra2_lib / m1: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:114`, `if buf_sum > 0 {` → `if buf_sum >= 0 {`
- Lượt 1 (EQ): Đổi buf_sum > 0 thành >= 0 (src/lib.rs:114). Khác biệt chỉ khi buf_sum == 0, nhưng khi đó nhánh cộng buf_sum % 256 = 0 vào result, không đổi gì. Thêm nữa buffer luôn bắt đầu bằng "test" (src/lib.rs:89, chuỗi dài tối đa 51 byte < 63 nên không bị cắt), process_buffer (src/lib.rs:14-26) cộng các byte ASCII dương 't','e','s','t', chữ số, '-' nên buf_sum >= 448 > 0 với mọi a,b,c,d. Hai lý do độc lập đều cho cùng result.
- Lượt 2 (EQ): Mutant đổi buf_sum > 0 thành >= 0 (src/lib.rs:114); chỉ khác khi buf_sum == 0. buffer luôn được write! ghi chuỗi "test{a}-{b}-{c}-{d}" (src/lib.rs:89), dài tối đa 4+4*11+3=51 byte < 63 nên luôn đủ, byte đầu là 't'. process_buffer (src/lib.rs:14-26) nhận slice khác rỗng, buffer[0]='t' nên không trả -1, cộng các byte ASCII dương ('t','e','s','-', chữ số), tổng tối thiểu > 400 và tối đa 51*127 không tràn. Vậy buf_sum >…
- Lượt 3 (EQ): Buffer luôn bắt đầu bằng "test" (src/lib.rs:89, write! vào Cursor 63 byte; chuỗi dài nhất 4+3+4*11=51 ký tự nên không bị cắt), các byte còn lại là chữ số và '-', đều ASCII dương. process_buffer (src/lib.rs:14-26) nhận slice khác rỗng, buffer[0]='t' nên không trả -1, kết quả là tổng byte >= 116+101+115+116=448, không tràn. Vậy buf_sum > 0 luôn đúng, buf_sum >= 0 cũng luôn đúng; buf_sum == 0 không xảy ra với mọi a,b,c…

### lib #38: gemini-3.1-pro-preview / memchra2_lib / m7: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:15`, `if buffer.is_empty() \|\| buffer[0] == 0 {` → `if buffer.is_empty() \|\| buffer[0] == 1 {`
- Lượt 1 (EQ): Đổi buffer[0] == 0 thành == 1 trong process_buffer (src/lib.rs:15). Hàm chỉ được gọi ở src/lib.rs:113 với &buffer[..buf_len], buffer do write! ghi "test..." (src/lib.rs:89) nên slice không rỗng và buffer[0] luôn là 't' (116) với mọi a,b,c,d. Cả buffer[0] == 0 lẫn buffer[0] == 1 đều sai, nhánh return -1 không chạy ở cả hai bản; vế đột biến có được đánh giá nhưng luôn cho false.
- Lượt 2 (EQ): Mutant đổi buffer[0] == 0 thành buffer[0] == 1 trong process_buffer (src/lib.rs:15). Hàm chỉ được gọi từ src/lib.rs:113 với buffer[..buf_len], mà buffer luôn bắt đầu bằng "test" do write! (src/lib.rs:89, chuỗi tối đa 51 byte < 63 nên không bị cắt). Vậy slice khác rỗng, buffer[0] = 't' (116), khác cả 0 và 1; vế phải sai ở cả hai bản, nhánh return -1 không bao giờ chạy. Kết quả trùng với mọi input.
- Lượt 3 (EQ): process_buffer chỉ được gọi tại src/lib.rs:113 với buffer[..buf_len], buffer luôn bắt đầu bằng "test" (src/lib.rs:89) nên buf_len >= 4 và buffer[0] = 't' (116). Cả buffer[0] == 0 (gốc) và buffer[0] == 1 (mutant) đều sai với mọi input, is_empty() cũng sai, nên điều kiện tại src/lib.rs:15 luôn false ở cả hai bản và luồng đi tiếp giống nhau. Thử 3 input, orig = mutant.

### lib #39: gemini-3.1-pro-preview / memchra2_lib / m9: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:20`, `if byte == 0 {` → `if byte == 1 {`
- Lượt 1 (EQ): Đổi byte == 0 thành byte == 1 trong vòng lặp process_buffer (src/lib.rs:20). Slice truyền vào là buffer[..buf_len] với buf_len là vị trí byte 0 đầu tiên (src/lib.rs:112-113), nên slice không chứa byte 0; nội dung chỉ gồm 't','e','s','t', chữ số và '-' (src/lib.rs:89, định dạng "test{}-{}-{}-{}" của i32), không có byte 1. Cả hai điều kiện luôn sai, vòng lặp cộng đủ mọi byte ở cả hai bản.
- Lượt 2 (EQ): Mutant đổi byte == 0 thành byte == 1 trong vòng lặp process_buffer (src/lib.rs:20). Slice truyền vào là buffer[..buf_len] với buf_len là vị trí byte 0 đầu tiên (src/lib.rs:112), nên không byte nào bằng 0; các byte chỉ gồm 't','e','s','-' và chữ số ASCII từ write! (src/lib.rs:89), không byte nào bằng 1. Điều kiện break sai ở cả hai bản cho mọi byte, tổng trả về trùng.
- Lượt 3 (EQ): Vòng lặp src/lib.rs:19-24 duyệt buffer[..buf_len], với buf_len là vị trí byte 0 đầu tiên (src/lib.rs:112), nên slice không chứa byte 0; các byte là 't','e','s', chữ số và '-' (src/lib.rs:89, định dạng "test{}-{}-{}-{}" của i32), không có byte 1. Do đó cả byte == 0 (gốc) lẫn byte == 1 (mutant) luôn sai, break không bao giờ chạy và tổng như nhau. Thử 3 input, orig = mutant.

### lib #42: gpt-5.4 / aabb_lib / m1: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:75`, `radius: 0.0,` → `radius: 1.0,`
- Lượt 1 (EQ): Đột biến đổi giá trị mặc định radius của C2Proxy::default từ 0.0 sang 1.0 (src/lib.rs:75). Default chỉ dùng ở c2_gjk (src/lib.rs:391-392), ngay sau đó c2_make_proxy ghi đè radius cho mọi biến thể C2Type: Circle (dòng 158), Aabb (dòng 164, 0.0), Capsule (dòng 170). match trên enum là đầy đủ, nên giá trị mặc định không bao giờ được đọc. Không có chỗ dùng C2Proxy::default nào khác. 3 input (va chạm sát biên, va chạm qu…
- Lượt 2 (EQ): Đột biến đổi radius mặc định của C2Proxy::default() từ 0.0 thành 1.0 (src/lib.rs:75). Default chỉ được dùng ở c2_gjk (src/lib.rs:391-392), ngay sau đó c2_make_proxy ghi đè radius cho cả ba nhánh Circle/Aabb/Capsule của match vét cạn (src/lib.rs:158, 164, 170) trước mọi lần đọc (src/lib.rs:513-514). Không có đường nào khác tạo C2Proxy. Giá trị bị ghi đè trước khi đọc với mọi input. Ba input chạy thử (gồm vector capsu…
- Lượt 3 (EQ): Mutant đổi giá trị mặc định radius của C2Proxy::default (src/lib.rs:75) từ 0.0 thành 1.0. C2Proxy chỉ được tạo mặc định ở c2_gjk (src/lib.rs:391-392) rồi c2_make_proxy (src/lib.rs:154-176) ghi đè radius ở cả ba nhánh của match (Circle: c.r, Aabb: 0.0, Capsule: c.r) trước khi radius được đọc ở src/lib.rs:513-514. C2Type chỉ có ba biến thể và mọi lời gọi truyền hằng hợp lệ, nên giá trị mặc định không bao giờ được đọc.…

### lib #44: gpt-5.4 / aabb_lib / m5: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:76`, `count: 0,` → `count: 1,`
- Lượt 1 (EQ): Đột biến đổi count mặc định của C2Proxy::default từ 0 sang 1 (src/lib.rs:76). Default chỉ dùng ở c2_gjk (src/lib.rs:391-392), sau đó c2_make_proxy ghi đè count cho mọi biến thể C2Type: Circle 1 (dòng 159), Aabb 4 (dòng 165), Capsule 2 (dòng 171); match đầy đủ nên giá trị mặc định không bao giờ được đọc. 3 input cho kết quả trùng.
- Lượt 2 (EQ): Đột biến đổi count mặc định của C2Proxy::default() từ 0 thành 1 (src/lib.rs:76). Default chỉ dùng ở c2_gjk (src/lib.rs:391-392); c2_make_proxy ghi đè count ở cả ba nhánh của match vét cạn (src/lib.rs:159, 165, 171) trước khi count được đọc ở c2_support (src/lib.rs:478, 480). Không có đường nào khác tạo C2Proxy, nên giá trị bị ghi đè trước khi đọc với mọi input. Ba input chạy thử cho bản gốc và mutant trùng nhau.
- Lượt 3 (EQ): Mutant đổi count mặc định của C2Proxy::default (src/lib.rs:76) từ 0 thành 1. C2Proxy chỉ được tạo mặc định ở c2_gjk (src/lib.rs:391-392) và c2_make_proxy ghi đè count ở cả ba nhánh (1, 4, 2; src/lib.rs:159, 165, 171) trước lần đọc đầu tiên ở c2_support (src/lib.rs:478, 480). C2Type chỉ có ba biến thể, mọi lời gọi truyền hằng hợp lệ, nên giá trị mặc định không bao giờ được đọc. Ba input thử cho kết quả trùng.

### lib #47: gpt-5.4 / aabb_lib / m10: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:196`, `c2_v(a.c * b.x - a.s * b.y, a.s * b.x + a.c * b.y)` → `c2_v(a.c * b.x + a.s * b.y, a.s * b.x + a.c * b.y)`
- Lượt 1 (EQ): Đột biến đổi a.c*b.x - a.s*b.y thành + trong c2_mulrv (src/lib.rs:196). Hàm chỉ được gọi qua c2_mulxv (dòng 206), mà c2_mulxv chỉ nhận ax, bx = c2x_identity() vì c2_gjk luôn được gọi với con trỏ transform null (dòng 389-390, 567-579), nên c=1, s=0. Khi đó a.s*b.y là ±0 (hoặc NaN nếu b.y vô hạn, NaN ở cả hai bản). b.x ± 0 bằng b.x với b.x khác 0; với b.x = ±0 chỉ khác dấu của 0, rồi c2_add cộng p.x = +0.0 (dòng 142, …
- Lượt 2 (EQ): Đột biến đổi a.c*b.x - a.s*b.y thành + trong c2_mulrv (src/lib.rs:196). c2_mulrv chỉ được gọi từ c2_mulxv (src/lib.rs:206) với rotation từ c2x_identity vì ax_ptr, bx_ptr luôn null (src/lib.rs:570, 573, 389-390): c=1, s=0. Khi đó a.s*b.y là +0, -0 hoặc NaN; x-z và x+z chỉ khác ở dấu của số 0 (hoặc payload NaN). Dấu 0 không đổi phép so sánh nào (src/lib.rs:214-283, 319, 470, 475, 515), các phép chia dùng s.div dương h…
- Lượt 3 (EQ): Mutant đổi a.c*b.x - a.s*b.y thành + trong c2_mulrv (src/lib.rs:196). c2_mulrv chỉ được gọi từ c2_mulxv (src/lib.rs:206), mà c2_mulxv chỉ nhận ax, bx từ c2x_identity vì mọi lời gọi c2_gjk truyền ax_ptr, bx_ptr null (src/lib.rs:389-390, 570, 573), nên a.s = 0.0, a.c = 1.0. Khi đó b.x - 0*b.y và b.x + 0*b.y bằng nhau từng bit trừ dấu của số 0 khi b.x = ±0; kết quả cộng tiếp a.p.x = +0.0 (src/lib.rs:206) nên mọi số 0 t…

### lib #50: gpt-5.4 / encode_base64_lib / m5: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:28`, `} else if size < 0 {` → `} else if size <= 0 {`
- Lượt 1 (EQ): Dòng 28 (src/lib.rs:28) chỉ được xét khi size != 0 vì nhánh size == 0 ở src/lib.rs:26 đã bắt trước. Với size khác 0, `size <= 0` và `size < 0` cho cùng giá trị chân lý với mọi c_int, nên đường đi và kết quả không đổi. Đã thử size=-1, 0, 1: bản gốc và mutant cho state giống nhau. (Với size âm bản gốc đã khác C: C trả chuỗi rỗng, Rust trả null; mutant giữ y hệt bản gốc.)
- Lượt 2 (EQ): src/lib.rs:26-28: nhánh else-if chỉ được xét khi size != 0 (size == 0 đã bị nhánh đầu bắt). Với size != 0, `size <= 0` tương đương `size < 0`, nên hai bản đi cùng nhánh với mọi giá trị c_int. Chạy thử size=0, -1, 1 đều cho orig và mutant giống nhau (size=-1 thì cả hai cùng trả null, khác C ở test_case/src/lib.c:37-41, là khác biệt sẵn có của bản gốc).
- Lượt 3 (EQ): Dòng 28 chỉ chạy khi nhánh size == 0 ở src/lib.rs:26 sai, tức size != 0. Với size != 0 thì size < 0 và size <= 0 cho cùng giá trị chân lý, nên mutant đi cùng nhánh với bản gốc cho mọi input. Đã chạy size=-1, 0, 1: orig và mutant trùng nhau (size=-1 cả hai khác C vì trả null, C trả chuỗi rỗng, không liên quan mutant).

### lib #51: gpt-5.4 / encode_base64_lib / m10: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:42`, `let b3 = if i + 2 < len { input[i + 2] } else { 0 };` → `let b3 = if i + 2 < len { input[i + 2] } else { 1 };`
- Lượt 1 (EQ): Mutant đổi giá trị mặc định của b3 từ 0 thành 1 khi i + 2 >= len (src/lib.rs:42). b3 chỉ được đọc ở hai chỗ: b6 dùng b3 >> 6 (src/lib.rs:46), với 1 hay 0 đều ra 0; b7 = b3 & 0x3f (src/lib.rs:47) bằng 1 thay vì 0, nhưng b7 chỉ được push khi i + 2 < len (src/lib.rs:58), đúng điều kiện nhánh then của dòng 42, nên trong nhánh else b7 bị bỏ và push '='. Mọi input đều cho output giống hệt. Đã thử len 1, 2 và size=0 với ch…
- Lượt 2 (EQ): src/lib.rs:42: giá trị mặc định của b3 đổi 0 thành 1, chỉ khi i+2 >= len. b3 chỉ được đọc ở dòng 46 (b3 >> 6, với 1 vẫn bằng 0 nên b6 không đổi) và dòng 47 (b7 = b3 & 0x3f = 1), nhưng b7 chỉ được đẩy ra ở dòng 58-59 khi i+2 < len; trường hợp này dòng 61 đẩy '='. Vậy output không đổi với mọi input. Chạy thử len=1, 2, 4 (phần dư 1 và 2) cho kết quả trùng nhau và khớp C.
- Lượt 3 (EQ): Hằng 0 -> 1 chỉ dùng khi i + 2 >= len (src/lib.rs:42). b3 đi vào b6 qua b3 >> 6 (dòng 46): 1 >> 6 = 0 = 0 >> 6, nên b6 không đổi. b7 = b3 & 0x3f (dòng 47) đổi thành 1, nhưng b7 chỉ được push khi i + 2 < len (dòng 58), đúng lúc b3 lấy input[i+2] chứ không lấy hằng; nhánh else push '='. Vậy output không đổi với mọi input. Đã chạy len=1,2,5 với byte 0xff và len 4 qua size=0: orig = mutant = C (2 input đầu dạng 255 bị r…

### lib #52: gpt-5.4 / memchra2_lib / m2: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:131`, `let complex_result = complex_iteration(&values, 4);` → `let complex_result = complex_iteration(&values, 5);`
- Lượt 1 (EQ): Mutant đổi count truyền vào complex_iteration từ 4 thành 5 (src/lib.rs:131). Trong complex_iteration, count chỉ dùng ở điều kiện count == 0 (src/lib.rs:75, 4 và 5 đều khác 0) và ở data.iter().take(count) (src/lib.rs:80); data là mảng values có đúng 4 phần tử (src/lib.rs:102), nên take(5) và take(4) đều duyệt đủ 4 phần tử. Kết quả giống hệt với mọi a, b, c, d. Đã thử 2 input gồm giá trị âm và INT_MAX: state trùng.
- Lượt 2 (EQ): src/lib.rs:131 đổi count 4 thành 5 khi gọi complex_iteration(&values, ...). values là mảng cố định 4 phần tử (dòng 102). Trong complex_iteration (dòng 74-85), count chỉ dùng ở `count == 0` (4 và 5 đều khác 0) và `data.iter().take(count)`: take(5) trên slice 4 phần tử cho đúng 4 phần tử như take(4). Kết quả XOR không đổi với mọi a,b,c,d. Chạy thử 2 input cho orig và mutant trùng nhau.
- Lượt 3 (EQ): Đối số count 4 -> 5 của complex_iteration (src/lib.rs:131). values là mảng cố định 4 phần tử (dòng 102); trong hàm, count chỉ dùng ở count == 0 (dòng 75, 4 và 5 đều khác 0) và data.iter().take(count) (dòng 80): take(5) trên slice 4 phần tử vẫn duyệt đúng 4 phần tử. Kết quả trả về giống hệt với mọi a, b, c, d. Đã chạy 2 input (gồm giá trị âm và INT_MAX): orig = mutant = C.

### lib #54: gpt-5.4 / memchra2_lib / m4: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:117`, `if buf_sum > 0 {` → `if buf_sum >= 0 {`
- Lượt 1 (EQ): Mutant đổi buf_sum > 0 thành buf_sum >= 0 (src/lib.rs:117). buffer luôn bắt đầu bằng "test" (src/lib.rs:91), nên process_buffer không vào nhánh trả -1 (src/lib.rs:10) và trả tổng các byte ASCII dương trước NUL (src/lib.rs:15-19), tối thiểu 116+101+115+116 = 448, tối đa khoảng 63*57, không tràn. Vậy buf_sum >= 448 với mọi a, b, c, d, hai điều kiện luôn cùng đúng. Đã thử a=b=c=d=0 và INT_MIN: state trùng.
- Lượt 2 (EQ): src/lib.rs:117 đổi `buf_sum > 0` thành `>= 0`; chỉ khác khi buf_sum == 0. buffer luôn bắt đầu bằng "test" (dòng 91-97), nên process_buffer (dòng 9-22) không trả -1 và cộng mã byte ASCII dương của chuỗi "test<a>-<b>-<c>-<d>" dài 11 đến 51 byte (không bị cắt ở dòng 94-95). Tổng nhỏ nhất là "test0-0-0-0" = 775, lớn nhất dưới 51*127, không tràn. Vậy buf_sum >= 775 với mọi a,b,c,d, hai điều kiện luôn cùng đúng. Chạy thử …
- Lượt 3 (EQ): buffer luôn bắt đầu bằng "test" (src/lib.rs:91-97), nên process_buffer không trả -1 (dòng 10) và cộng các byte ASCII dương (chữ, số, '-') tới NUL: buf_sum >= 116+101+115+116 = 448, tối đa 63*127 không tràn. Vậy buf_sum > 0 và buf_sum >= 0 (dòng 117) luôn cùng đúng. Đã chạy (0,0,0,0) và bốn INT_MIN: orig = mutant = C.

### lib #56: gpt-5.4 / memchra2_lib / m8: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:117`, `if buf_sum > 0 {` → `if buf_sum > 1 {`
- Lượt 1 (EQ): Mutant đổi buf_sum > 0 thành buf_sum > 1 (src/lib.rs:117). buffer luôn bắt đầu bằng "test" (src/lib.rs:91), nên process_buffer không trả -1 (src/lib.rs:10) và trả tổng các byte ASCII dương trước NUL (src/lib.rs:15-19), tối thiểu 116+101+115+116 = 448, không tràn. Vậy buf_sum >= 448 với mọi input, hai điều kiện luôn cùng đúng. Đã thử a=b=c=d=0 và INT_MIN: state trùng.
- Lượt 2 (EQ): src/lib.rs:117 đổi `buf_sum > 0` thành `> 1`; chỉ khác khi buf_sum == 1. buffer luôn bắt đầu bằng "test" (dòng 91-97), process_buffer (dòng 9-22) cộng mã byte ASCII dương của chuỗi dài 11 đến 51 byte, không tràn. Giá trị nhỏ nhất là "test0-0-0-0" = 775, nên buf_sum >= 775 với mọi a,b,c,d và hai điều kiện luôn cùng đúng. Chạy thử 3 input khớp nhau.
- Lượt 3 (EQ): Hằng 0 -> 1 trong buf_sum > 0 (src/lib.rs:117). buffer luôn bắt đầu bằng "test" (dòng 91-97), process_buffer cộng byte ASCII dương tới NUL (dòng 9-22) nên buf_sum >= 448 và không tràn (tối đa 63 byte). buf_sum > 0 và buf_sum > 1 luôn cùng đúng với mọi input. Đã chạy (0,0,0,0) và bốn INT_MIN: orig = mutant = C.

### lib #59: gpt-5.4 / memchra2_lib / m11: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:103`, `let sum = safe_sum_array(&values, 4);` → `let sum = safe_sum_array(&values, 5);`
- Lượt 1 (EQ): Mutant đổi size truyền vào safe_sum_array từ 4 thành 5 (src/lib.rs:103). Trong safe_sum_array, size chỉ dùng ở điều kiện size == 0 (src/lib.rs:49, 4 và 5 đều khác 0) và ở arr.iter().take(size) (src/lib.rs:53); arr là mảng values có đúng 4 phần tử (src/lib.rs:102), nên take(5) và take(4) cộng cùng 4 phần tử, kể cả khi tràn (quấn vòng như nhau). Đã thử 2 input: state trùng.
- Lượt 2 (EQ): src/lib.rs:103 đổi size 4 thành 5 khi gọi safe_sum_array(&values, ...). values là mảng cố định 4 phần tử (dòng 102). Trong safe_sum_array (dòng 48-54), size chỉ dùng ở `size == 0` (4 và 5 đều khác 0) và `arr.iter().take(size)`: take(5) trên slice 4 phần tử cho đúng 4 phần tử như take(4), phép cộng (quấn vòng ở release) không đổi. Kết quả giống nhau với mọi a,b,c,d. Chạy thử 2 input cho orig và mutant trùng nhau.
- Lượt 3 (EQ): Đối số size 4 -> 5 của safe_sum_array (src/lib.rs:103). values là mảng cố định 4 phần tử (dòng 102); trong hàm size chỉ dùng ở size == 0 (dòng 49, 4 và 5 đều khác 0) và arr.iter().take(size) (dòng 53): take(5) trên slice 4 phần tử vẫn cộng đúng 4 phần tử, cùng phép cộng quấn vòng ở bản release. Kết quả không đổi với mọi input. Đã chạy 2 input (gồm số âm, INT_MAX): orig = mutant = C.

### lib #63: kimi / aabb_lib / m2: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:447`, `i_a: 0,` → `i_a: 1,`
- Lượt 1 (EQ): Đổi giá trị khởi tạo s.a.i_a từ 0 thành 1 (src/lib.rs:447). c2_gjk chỉ được gọi với cache null (lib.rs:657-668, 680-691), nên cache_was_read luôn false (lib.rs:484-485) và nhánh lib.rs:516-518 luôn ghi đè s.a.i_a = 0 trước mọi lần đọc (lần đọc đầu ở lib.rs:538). Giá trị khởi tạo không bao giờ được đọc với mọi input. Ba input chạy thử (biên capsule, AABB đảo, va chạm capsule) đều cho mutant bằng bản gốc.
- Lượt 2 (EQ): Đổi giá trị khởi tạo s.a.i_a từ 0 thành 1 (src/lib.rs:447). c2_gjk chỉ được gọi từ c2_aabb_to_capsule (lib.rs:657-668) với cache = null_mut, nên khối đọc cache (lib.rs:485) không chạy, cache_was_read luôn false và lib.rs:517 ghi đè s.a.i_a = 0 trước mọi lần đọc (save_a ở lib.rs:538, verts[i].i_a, dup check). Không có đường nào đọc giá trị khởi tạo. Mô phỏng cục bộ 500k input và 2 input qua công cụ đều không khác.
- Lượt 3 (EQ): Giá trị khởi tạo s.a.i_a (src/lib.rs:447) bị ghi đè ở dòng 517 trước mọi lần đọc: cache luôn null vì c2_aabb_to_capsule truyền null_mut (dòng 667), nên khối đọc cache (dòng 485-514) không chạy, cache_was_read = false và nhánh dòng 516-525 luôn gán s.a.i_a = 0. Không có lần đọc nào giữa dòng 447 và 517.

### lib #67: kimi / aabb_lib / m6: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:612`, `let p = c2_mulvs(c2_add(a_out, b_out), 0.5);` → `let p = c2_mulvs(c2_add(a_out, b_out), 1.5);`
- Lượt 1 (EQ): Đổi hệ số trung điểm 0.5 thành 1.5 (src/lib.rs:612). p chỉ gán cho a_out, b_out (lib.rs:613-614), còn dist bị đặt 0 ở lib.rs:615 bất kể p. a_out, b_out chỉ được ghi ra out_a/out_b, mà c2_aabb_to_capsule truyền null cho cả hai (lib.rs:664-665, 633-638); cache cũng null. Giá trị trả về chỉ phụ thuộc dist != 0 (lib.rs:669). Không input nào đổi được quan sát. Hai input vào nhánh else (khoảng cách 5 và 10 tới capsule) ch…
- Lượt 2 (EQ): Hệ số trung điểm 0.5 thành 1.5 (src/lib.rs:612) chỉ đổi a_out, b_out trong nhánh va chạm; dòng 615 đặt dist = 0.0 bất kể p. c2_aabb_to_capsule truyền out_a, out_b, iterations, cache đều null (lib.rs:664-668) nên a_out, b_out không được ghi ra (lib.rs:633-638) và hàm chỉ dùng dist != 0.0 (lib.rs:669). Giá trị trả về và state không đổi với mọi input. Hai input đi vào nhánh này qua công cụ đều không khác; mô phỏng 500k…
- Lượt 3 (EQ): Dòng 612 chỉ đổi điểm giữa p gán cho a_out, b_out ở nhánh va chạm theo bán kính; dist vẫn gán 0 (dòng 615). a_out, b_out chỉ được đọc ở dòng 634, 637, có điều kiện out_a, out_b khác null, nhưng c2_aabb_to_capsule truyền null_mut cho cả hai (dòng 664-665); cache cũng null nên không ghi gì khác. Giá trị trả về của c2_gjk không đổi.

### lib #71: kimi / aabb_lib / m11: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:448`, `i_b: 0,` → `i_b: 1,`
- Lượt 1 (EQ): Đổi giá trị khởi tạo s.a.i_b từ 0 thành 1 (src/lib.rs:448). c2_gjk chỉ được gọi với cache null (lib.rs:667, 690), nên cache_was_read luôn false (lib.rs:484-485) và lib.rs:518 luôn ghi đè s.a.i_b = 0 trước lần đọc đầu tiên (lib.rs:539). Giá trị khởi tạo không bao giờ được đọc với mọi input. Ba input chạy thử (AABB đảo sát biên, AABB bao capsule, khoảng cách 10,5) cho mutant bằng bản gốc.
- Lượt 2 (EQ): Đổi giá trị khởi tạo s.a.i_b từ 0 thành 1 (src/lib.rs:448). c2_gjk chỉ được gọi từ c2_aabb_to_capsule với cache = null_mut (lib.rs:667), nên khối cache (lib.rs:485) không chạy, cache_was_read luôn false và lib.rs:518 ghi đè s.a.i_b = 0 trước mọi lần đọc (save_b ở lib.rs:539, dup check lib.rs:580). Không có đường nào đọc giá trị khởi tạo. Mô phỏng cục bộ 500k input và 2 input qua công cụ không khác.
- Lượt 3 (EQ): Giá trị khởi tạo s.a.i_b (src/lib.rs:448) bị ghi đè ở dòng 518 trước mọi lần đọc: cache luôn null (c2_aabb_to_capsule truyền null_mut, dòng 667), nên khối đọc cache dòng 485-514 không chạy, cache_was_read = false và dòng 518 luôn gán s.a.i_b = 0.

### lib #74: kimi / memchra2_lib / m5: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:81`, `if buf_sum > 0 {` → `if buf_sum > 1 {`
- Lượt 1 (EQ): src/lib.rs:81 đổi buf_sum > 0 thành > 1. buf_sum là tổng byte của chuỗi format!("test{}-{}-{}-{}") (src/lib.rs:61, 80): luôn có 'test' (448) cộng ít nhất 4 chữ số và 3 dấu '-', nhỏ nhất là 775 với "test0-0-0-0", lớn nhất dưới 51*127 nên không tràn. buf_sum không bao giờ thuộc {1}, hai điều kiện cho cùng kết quả với mọi input. Kiểm 2 input (0,0,0,0 và INT_MIN,-INT_MAX): gốc, mutant cùng khớp C.
- Lượt 2 (EQ): buf_sum ở src/lib.rs:80 là tổng byte của chuỗi "test{a}-{b}-{c}-{d}" (src/lib.rs:61, 10-19). Chuỗi luôn bắt đầu bằng "test" (tổng 448) và mọi byte còn lại dương, độ dài tối đa khoảng 51 byte nên tổng nằm trong [448+..., ~6000], không tràn i32. Do đó buf_sum > 0 và buf_sum > 1 luôn cùng đúng; chỉ khác khi buf_sum == 1, không xảy ra. Hai input thử (toàn 0, các giá trị biên) cho kết quả trùng nhau.
- Lượt 3 (EQ): src/lib.rs:81 đổi buf_sum > 0 thành buf_sum > 1. buf_sum = process_buffer(buffer_bytes) (lib.rs:80, 10-19): buffer luôn bắt đầu bằng "test" nên không rỗng, byte đầu khác 0, không trả -1; tổng byte tối thiểu là "test" (448) cộng các chữ số và dấu '-', tối đa khoảng 51 byte x 57 nên không tràn i32. Vậy buf_sum >= 448 với mọi input, hai điều kiện luôn cùng đúng. Thử 2 input (toàn 0 cho buffer ngắn nhất, có INT_MIN): kế…

### lib #76: kimi / memchra2_lib / m10: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:76`, `if f > 0.0 && f < 1000.0 {` → `if f >= 0.0 && f < 1000.0 {`
- Lượt 1 (EQ): src/lib.rs:76 đổi f > 0.0 thành f >= 0.0. Hai điều kiện chỉ khác khi f == 0.0, tức a = 0 (+0.0) hoặc a = INT_MIN (-0.0, vì -0.0 >= 0.0 đúng). Khi đó mutant chạy result += f as i32 = 0 (src/lib.rs:77), cộng 0 không đổi result; mọi f khác cho cùng giá trị điều kiện. Kiểm 3 input (a = 0, a = INT_MIN, a = 1 denormal): gốc, mutant cùng khớp C.
- Lượt 2 (EQ): Đổi f > 0.0 thành f >= 0.0 ở src/lib.rs:76 chỉ đổi kết quả điều kiện khi f bằng 0.0 hoặc -0.0 (a = 0 hoặc a = i32::MIN); NaN cho cả hai phép so là sai. Khi đó mutant vào nhánh nhưng chỉ thực hiện result += f as i32 = 0 (src/lib.rs:77), không đổi result. Mọi f khác cho cùng kết quả điều kiện. Ba input thử (a = 0, a = i32::MIN, a = 1 subnormal) cho bản gốc và mutant trùng nhau, khớp C.
- Lượt 3 (EQ): src/lib.rs:76 đổi f > 0.0 thành f >= 0.0. Hai điều kiện chỉ khác khi f == 0.0, tức a = 0 (+0.0) hoặc a = INT_MIN (-0.0); NaN cho false ở cả hai. Khi đó nhánh mutant chạy result += f as i32 (lib.rs:77) với f as i32 = 0, result không đổi. Mọi f khác cho cùng giá trị điều kiện. Thử a = 0, a = -2147483648 (-0.0) và a = 1 (denormal dương nhỏ nhất): bản gốc và mutant trùng.

### lib #78: laertes / gaussian_kernel_lib / m11: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:11`, `let mut rs: libc::c_float = 0.;` → `let mut rs: libc::c_float = 1.;`
- Lượt 1 (EQ): src/lib.rs:11 đổi giá trị khởi tạo rs từ 0. thành 1. Giá trị này bị ghi đè vô điều kiện ở src/lib.rs:19 (rs = sigma / radius) trước lần đọc đầu tiên ở src/lib.rs:24; dòng 12-18 không đọc rs và không có nhánh hay return nào trước dòng 19. Mọi input đi qua dòng 19 nên quan sát không đổi. Kiểm 3 input (size 9 radius 2.5; radius 0.0; size 1 radius âm): gốc, mutant cùng khớp C.
- Lượt 2 (EQ): Giá trị khởi tạo rs (src/lib.rs:11, 0. thành 1.) bị ghi đè vô điều kiện ở src/lib.rs:19 (rs = sigma / radius) trước lần đọc đầu tiên ở src/lib.rs:24. Các dòng 12-18 chạy tuần tự, không rẽ nhánh, không đọc rs. Cùng mẫu với C (test_case/src/lib.c:7,12, rs không khởi tạo rồi gán). Ba input thử (size 9 radius 2.5, radius 0.0, size 0 làm cả hai bên SegmentationFault như C) cho bản gốc và mutant trùng nhau.
- Lượt 3 (EQ): src/lib.rs:11 đổi giá trị khởi tạo let mut rs = 0. thành 1. Giá trị này không bao giờ được đọc: các dòng 12-18 không dùng rs, và dòng 19 gán đè rs = sigma / radius trên mọi đường (hàm không có nhánh hay return trước dòng 19). Mọi lần đọc rs (lib.rs:24) đều sau phép gán đè. Thử 3 input (vector mẫu size 9 radius 2.5, radius 0.0, radius âm): bản gốc và mutant trùng.

### lib #79: laertes / aabb_lib / m0: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:834`, `max: c2v { x: 0., y: 0. },` → `max: c2v { x: 1., y: 0. },`
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo aabb_0.max (src/lib.rs:834) từ (0,0) thành (1,0). Trường này bị ghi đè ngay ở src/lib.rs:837 (aabb_0.max = c2V(-15,-15)) trước mọi lần đọc (lần đọc đầu là c2Collided ở src/lib.rs:852-857). Giữa 834 và 837 không có lệnh nào đọc aabb_0. Vì vậy giá trị khởi tạo không ảnh hưởng tới returns với mọi input. Tương ứng C: test_case/src/lib.c:629-631 không khởi tạo, gán thẳng.
- Lượt 2 (EQ): Đột biến chỉ đổi giá trị khởi tạo aabb_0.max.x (src/lib.rs:834) thành 1. Trường max bị ghi đè toàn bộ ở src/lib.rs:837 (aabb_0.max = c2V(-15,-15)) trước mọi lần đọc; giữa 832 và 837 không có lệnh nào đọc aabb_0. Với mọi input, aabb_0 khi truyền vào c2Collided (src/lib.rs:852) giống bản gốc.
- Lượt 3 (EQ): Đột biến đổi giá trị khởi tạo aabb_0.max.x từ 0 thành 1 trong initializer struct (src/lib.rs:834). Trường max của aabb_0 bị ghi đè toàn bộ ở src/lib.rs:837 (aabb_0.max = c2V(-15,-15)) trước mọi lần đọc (lần đọc đầu là c2Collided ở src/lib.rs:852). Giữa 834 và 837 không có lời gọi nào đọc aabb_0. Vì vậy giá trị khởi tạo không bao giờ được quan sát với mọi input. Ba input thử đều cho bản gốc, mutant và C cùng returns.

### lib #80: laertes / aabb_lib / m2: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:646`, `if dist > rA + rB && dist > 1.19209289550781250000000000000000000e-7f32 {` → `if dist > rA + rB && dist > 2.19209289550781250000000000000000000e-7f32 {`
- Lượt 1 (EQ): Đột biến đổi ngưỡng FLT_EPSILON thành 2.19e-7 trong điều kiện dist > rA + rB && dist > eps (src/lib.rs:646). Hàm runner gọi là aabb; c2GJK chỉ được gọi qua c2AABBtoCapsule(aabb_in, capsule) (src/lib.rs:858-863 -> 803 -> 694), nên rA = 0 (AABB, src/lib.rs:164) và rB = capsule.r = 10 (src/lib.rs:845, 170) cố định. Khi dist > 10 thì dist > 2.19e-7 và dist > 1.19e-7 đều đúng; khi dist <= 10 hoặc NaN vế đầu đã sai. Vế th…
- Lượt 2 (EQ): Điều kiện src/lib.rs:646 là dist > rA+rB && dist > eps. Runner chỉ gọi aabb(), đường duy nhất tới c2GJK là c2AABBtoCapsule(aabb_in, capsule) (src/lib.rs:858, 693) với use_radius=1; rA = 0 (proxy AABB, src/lib.rs:164), rB = capsule.r = 10 (src/lib.rs:845, 170). dist > 10 kéo theo dist > 2.19e-7 và dist > 1.19e-7, nên vế hai luôn đúng khi vế một đúng, ở cả gốc và mutant; NaN làm vế một sai ở cả hai. Kết quả nhánh giốn…
- Lượt 3 (EQ): Đột biến đổi ngưỡng FLT_EPSILON (1.19e-7) thành 2.19e-7 ở vế thứ hai của điều kiện src/lib.rs:646. Trong runner, c2GJK chỉ được gọi từ c2AABBtoCapsule (src/lib.rs:693-711, qua c2Collided src/lib.rs:803) với use_radius=1; rA = pA.radius = 0 cho AABB (src/lib.rs:164) và rB = capsule.r = 10 cố định (src/lib.rs:845, 170). Vế đầu dist > 10 kéo theo dist > 2.19e-7, nên điều kiện tương đương với vế đầu ở cả hai phiên bản; …

### lib #82: laertes / aabb_lib / m4: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:501`, `iB: 0,` → `iB: 1,`
- Lượt 1 (EQ): Đột biến đổi khởi tạo s.c.iB (verts[2].iB, src/lib.rs:501) từ 0 thành 1. cache luôn null (src/lib.rs:705) nên nhánh đọc cache 516-552 và ghi cache 661-672 không chạy. s.c chỉ được đọc khi s.count == 3 (saveB ở 575, c23 ở 231-299, c2Witness 375-389). count chỉ lên 3 qua dòng 632 khi count == 2, ngay sau khi 613-617 ghi verts[2] (gồm iB ở 616). Vậy giá trị khởi tạo luôn bị ghi đè trước khi đọc, returns không đổi với m…
- Lượt 2 (EQ): Đột biến đổi khởi tạo s.c.iB (src/lib.rs:501) trong c2GJK thành 1. s.c chỉ được đọc khi s.count = 3 (c23 src/lib.rs:231, c2Witness nhánh 3 src/lib.rs:375, vòng saveB src/lib.rs:575 với i < count) hoặc qua phép chép trong c23 khi count = 3. count chỉ thành 3 ở src/lib.rs:632 sau khi verts[2] = s.c đã được ghi đủ iA, sA, iB, sB, p ở src/lib.rs:613-618; cache null nên nhánh đọc cache (src/lib.rs:516) không chạy. Giá tr…
- Lượt 3 (EQ): Đột biến đổi giá trị khởi tạo s.c.iB từ 0 thành 1 (src/lib.rs:501). cache luôn null trong runner (src/lib.rs:705), nên nhánh đọc cache 516-552 không chạy. s.c (verts[2]) chỉ được đọc khi s.count = 3: ở vòng lưu saveB (src/lib.rs:573-577), trong c23 (src/lib.rs:231-300) và c2Witness. s.count chỉ lên 3 qua src/lib.rs:632 sau khi verts[2] đã được ghi đủ iA, sA, iB, sB, p ở src/lib.rs:613-618. Vậy giá trị khởi tạo iB củ…

### lib #86: laertes / aabb_lib / m8: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:132`, `p: c2v { x: 0., y: 0. },` → `p: c2v { x: 1., y: 0. },`
- Lượt 1 (EQ): Đột biến đổi giá trị khởi tạo x.p của c2xIdentity (src/lib.rs:132, thành phần p.x) từ (0,0) thành (1,0). x.p bị ghi đè toàn bộ ở src/lib.rs:135-138 (x.p = c2V(0, 0)) trước khi x được trả về ở 140; giữa 132 và 135 không có lệnh đọc x. Vì vậy giá trị trả về của c2xIdentity, và mọi quan sát của aabb, không đổi với mọi input. Đã thử cả input mà mutant m6 (đổi x.p thật ở dòng 136) làm returns khác: mutant này vẫn khớp. C…
- Lượt 2 (EQ): Đột biến đổi khởi tạo x.p.x trong c2xIdentity (src/lib.rs:132) thành 1; x.p bị ghi đè toàn bộ ở src/lib.rs:135-138 bằng c2V(0, 0) trước khi đọc. Hàm luôn trả cùng giá trị với mọi input.
- Lượt 3 (EQ): Đột biến đổi giá trị khởi tạo x.p.x từ 0 thành 1 trong initializer của c2xIdentity (src/lib.rs:132). x.p bị ghi đè toàn bộ ở src/lib.rs:135-138 bằng c2V(0, 0) trước khi hàm trả x (src/lib.rs:140); không có lệnh đọc x.p ở giữa. Giá trị trả về của c2xIdentity không đổi với mọi input. Hai input thử khớp.

### lib #90: laertes / encode_base64_lib / m7: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:51`, `let mut b3: libc::c_uchar = 0 as libc::c_uchar;` → `let mut b3: libc::c_uchar = 1 as libc::c_uchar;`
- Lượt 1 (EQ): b3 khởi tạo 1 thay vì 0 (src/lib.rs:51). Nếu i+2<size thì b3 bị ghi đè ở src/lib.rs:61 trước khi đọc. Nếu i+2>=size, b3 chỉ được đọc ở b6 qua b3>>6 (src/lib.rs:67-68): 1>>6 = 0>>6 = 0, nên b6 không đổi; b7 = b3&0x3f = 1 (src/lib.rs:70) khác nhưng b7 chỉ được ghi ra khi i+2<size (src/lib.rs:86-89), ngược lại ghi '='. b3 không dùng ở chỗ nào khác, nên chuỗi trả về không đổi với mọi input. Đã chạy size 1, 2 (khối cuối …
- Lượt 2 (EQ): Mutant đổi giá trị khởi tạo b3 từ 0 thành 1 (src/lib.rs:51). b3 chỉ được đọc ở b6 (dòng 67-68, qua b3>>6) và b7 (dòng 70, b3&0x3f). Khi i+2<size, b3 bị ghi đè ở dòng 61 trước khi đọc. Khi i+2>=size, b3 giữ 1: 1>>6=0 nên b6 không đổi; b7=1 nhưng b7 chỉ được ghi ra khi i+2<size (dòng 86-89), nhánh else ghi '='. Vậy output và state không đổi với mọi input; tương ứng C lib.c:57-79.
- Lượt 3 (EQ): b3 khởi tạo 1 thay vì 0 (src/lib.rs:51). Khi i+2<size, b3 bị ghi đè ở src/lib.rs:61 trước khi đọc. Khi i+2>=size, b3 giữ 1 và chỉ được đọc ở hai chỗ: b6 dùng b3>>6 (src/lib.rs:68), 1>>6 = 0 như 0>>6 nên b6 không đổi; b7 = b3&0x3f = 1 (src/lib.rs:70) nhưng b7 chỉ được ghi ra khi i+2<size (src/lib.rs:86-89), nhánh else ghi '='. Không quan sát nào đổi với mọi size, src (size âm thì vòng lặp không chạy). Đã thử size 1, …

### lib #91: laertes / memchra2_lib / m1: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:119`, `if data.is_null() \|\| count == 0 as size_t {` → `if data.is_null() \|\| count == 1 as size_t {`
- Lượt 1 (EQ): Điều kiện đổi từ count == 0 thành count == 1 ở complex_iteration (src/lib.rs:119). Hàm này static, chỉ có một lời gọi duy nhất tại src/lib.rs:193 với data = mảng cục bộ values (khác null) và count là hằng 4, không phụ thuộc input. Cả count == 0 và count == 1 đều sai với count = 4, nên nhánh return -1 không bao giờ được chọn ở cả hai bản và kết quả XOR (src/lib.rs:122-129) không đổi với mọi a, b, c, d. C tương ứng: t…
- Lượt 2 (EQ): Mutant đổi điều kiện count == 0 thành count == 1 ở complex_iteration (src/lib.rs:119). Hàm static này chỉ có một chỗ gọi, memchra2 truyền con trỏ mảng cục bộ values (khác null) và count hằng 4 (src/lib.rs:192-193). Với count=4, cả 4==0 và 4==1 đều false, nên luồng giống hệt bản gốc với mọi a,b,c,d. C tương ứng lib.c:94, lib.c:150.
- Lượt 3 (EQ): Điều kiện count == 0 đổi thành count == 1 ở complex_iteration (src/lib.rs:119). Hàm này chỉ có một chỗ gọi, với count là hằng 4 (src/lib.rs:192-193, ứng với test_case/src/lib.c:150); data là &values, khác null. Cả count==0 lẫn count==1 đều sai với 4, nên nhánh return -1 không bao giờ được chọn ở cả hai bản, vòng lặp và giá trị trả về không đổi với mọi a, b, c, d. Đã thử 3 input (0, INT_MIN, giá trị hỗn hợp): orig và…

### lib #92: laertes / memchra2_lib / m8: **EQ** (cao/cao/cao)

- Vị trí `src/lib.rs:84`, `if arr.is_null() \|\| size == 0 as size_t {` → `if arr.is_null() \|\| size == 1 as size_t {`
- Lượt 1 (EQ): Điều kiện đổi từ size == 0 thành size == 1 ở safe_sum_array (src/lib.rs:84). Hàm static, chỉ được gọi một lần tại src/lib.rs:156 với arr = mảng cục bộ values (khác null) và size là hằng 4. Với size = 4 cả hai điều kiện đều sai, nhánh return 0 không bao giờ được chọn, vòng cộng (src/lib.rs:87-93) chạy như nhau với mọi a, b, c, d. C tương ứng: test_case/src/lib.c:62, :118. Đã chạy 2 input (a=1; INT_MIN/INT_MAX/-1/255)…
- Lượt 2 (EQ): Mutant đổi size == 0 thành size == 1 ở safe_sum_array (src/lib.rs:84). Chỉ có một chỗ gọi: memchra2 truyền mảng cục bộ values (khác null) và size hằng 4 (src/lib.rs:155-156). Với size=4 cả hai điều kiện đều false, nên kết quả không đổi với mọi a,b,c,d. C tương ứng lib.c:62, lib.c:118.
- Lượt 3 (EQ): Điều kiện size == 0 đổi thành size == 1 ở safe_sum_array (src/lib.rs:84). Hàm chỉ được gọi một lần, với size là hằng 4 và arr là &values khác null (src/lib.rs:155-156, ứng với test_case/src/lib.c:118). Với size 4 cả hai điều kiện đều sai, nên luôn đi vào vòng cộng như bản gốc, kết quả không đổi với mọi a, b, c, d. Đã thử 3 input (0, INT_MIN, giá trị hỗn hợp): orig và mutant trùng nhau và khớp C.

Tổng: 44 dòng.

