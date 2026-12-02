# Mẫu tác giả duyệt nhãn A3 (quy tắc exp 04 mục 2)

Mỗi loại một bảng, sắp theo (hệ, case, id). Mẫu: dòng 1, 5, 9, ... (không phụ thuộc nhãn), cộng mọi dòng có nhãn NE ở bất kỳ lượt
nào, cộng mọi dòng có độ tin cậy khác "cao" ở bất kỳ lượt nào. Dòng bất đồng đã chuyển tác giả ở `disagreements.md`, ghi "bất đồng".
Sai một dòng thì mở rộng duyệt toàn bộ dòng cùng nhãn (plan mục 3.3).

## exe

| # | Hệ | Case | id | Vị trí | Trước → sau | Nhãn | Tin cậy | Lý do vào mẫu |
|---|---|---|---|---|---|---|---|---|
| 1 | c2saferrust | qmath | 9 | `src/q_math.rs:913` | `let mut i: uint32_t = 0;` → `let mut i: uint32_t = 1;` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 3 | c2saferrust | static_vars_fpts | 4 | `src/analyzer.rs:171` | `if num_common_words < 100 as ::core::ffi::c_int {` → `if num_common_words <= 100 as ::core::ffi::c_int {` | NE | cao/cao/cao | NE |
| 4 | c2saferrust | static_vars_fpts | 8 | `src/tokenizer.rs:374` | `length = length.wrapping_add(1);` → `length = length.wrapping_add(2);` | NE | cao/cao/cao | NE |
| 5 | c2saferrust | static_vars_fpts | 10 | `src/analyzer.rs:375` | `line: 0,` → `line: 1,` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 6 | codex-gpt54 | static_vars_fpts | 0 | `src/main.rs:591` | `let limit = len.min(10);` → `let limit = len.min(11);` | NE | cao/cao/cao | NE |
| 8 | codex-gpt54 | tu_linkage | 2 | `src/main.rs:423` | `return 1;` → `return 2;` | NE | cao/cao/cao | NE |
| 9 | codex-gpt54 | tu_linkage | 3 | `src/main.rs:430` | `let mut b = 0;` → `let mut b = 1;` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 13 | laertes | static_vars_fpts | 4 | `src/analyzer.rs:198` | `if num_common_words < 100 as libc::c_int {` → `if num_common_words <= 100 as libc::c_int {` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 15 | laertes | static_vars_fpts | 9 | `src/tokenizer.rs:331` | `length = length.wrapping_add(1);` → `length = length.wrapping_add(2);` | NE | cao/cao/cao | NE |

Mẫu exe: 9/16 dòng.

## lib

| # | Hệ | Case | id | Vị trí | Trước → sau | Nhãn | Tin cậy | Lý do vào mẫu |
|---|---|---|---|---|---|---|---|---|
| 1 | c2saferrust | aabb_lib | 0 | `src/lib.rs:494` | `p: c2v { x: 0., y: 0. },` → `p: c2v { x: 1., y: 0. },` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 5 | c2saferrust | aabb_lib | 4 | `src/lib.rs:550` | `sB: c2v { x: 0., y: 0. },` → `sB: c2v { x: 1., y: 0. },` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 6 | c2saferrust | aabb_lib | 5 | `src/lib.rs:236` | `(*s).a.u = 1.0f32;` → `(*s).a.u = 2.0f32;` | EQ | trung bình/trung bình/trung bình | tin cậy khác cao |
| 7 | c2saferrust | aabb_lib | 7 | `src/lib.rs:144` | `x.p = c2V(0.0f32, 0.0f32);` → `x.p = c2V(0.0f32, 1.0f32);` | NE | cao/cao/cao | NE |
| 8 | c2saferrust | aabb_lib | 8 | `src/lib.rs:144` | `x.p = c2V(0.0f32, 0.0f32);` → `x.p = c2V(1.0f32, 0.0f32);` | NE | cao/cao/cao | NE |
| 9 | c2saferrust | aabb_lib | 10 | `src/lib.rs:667` | `if iA_0 == saveA[i_1 as usize] && iB_0 == saveB[i_1 as usize] {` → `if iA_0 != saveA[i_1 as usize] && iB_0 == saveB[i_1 as usize] {` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 10 | c2saferrust | aabb_lib | 11 | `src/lib.rs:876` | `circle.r = 20.0f32;` → `circle.r = 21.0f32;` | NE | cao/cao/cao | NE |
| 13 | c2saferrust | memchra2_lib | 8 | `src/lib.rs:84` | `if arr.is_null() \|\| size == 0 as size_t {` → `if arr.is_null() \|\| size == 1 as size_t {` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 15 | codex-gpt54 | gaussian_kernel_lib | 1 | `src/lib.rs:38` | `if sum > 0.0_f32 {` → `if sum >= 0.0_f32 {` | NE | cao/cao/cao | NE |
| 17 | codex-gpt54 | aabb_lib | 0 | `src/lib.rs:103` | `count: 0,` → `count: 1,` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 18 | codex-gpt54 | aabb_lib | 1 | `src/lib.rs:141` | `C2r { c: 1.0, s: 0.0 }` → `C2r { c: 1.0, s: 1.0 }` | NE | cao/cao/cao | NE |
| 19 | codex-gpt54 | aabb_lib | 3 | `src/lib.rs:793` | `b: c2_v(-20.0, 100.0),` → `b: c2_v(-21.0, 100.0),` | NE | cao/cao/cao | NE |
| 21 | codex-gpt54 | aabb_lib | 6 | `src/lib.rs:783` | `r: 20.0,` → `r: 21.0,` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 22 | codex-gpt54 | aabb_lib | 7 | `src/lib.rs:146` | `p: c2_v(0.0, 0.0),` → `p: c2_v(1.0, 0.0),` | NE | cao/cao/cao | NE |
| 24 | codex-gpt54 | aabb_lib | 10 | `src/lib.rs:644` | `if d2 < r2 { 1 } else { 0 }` → `if d2 <= r2 { 1 } else { 0 }` | NE | cao/cao/cao | NE |
| 25 | codex-gpt54 | encode_base64_lib | 7 | `src/lib.rs:43` | `let mut b2: u8 = 0;` → `let mut b2: u8 = 1;` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 26 | codex-gpt54 | memchra2_lib | 1 | `src/lib.rs:133` | `if f > 0.0_f32 && f < 1000.0_f32 {` → `if f > 0.0_f32 && f <= 1000.0_f32 {` | NE | cao/cao/cao | NE |
| 29 | gemini-3.1-pro-preview | gaussian_kernel_lib | 0 | `src/lib.rs:16` | `let len = (hsize * 2 + 1).max(size) as usize;` → `let len = (hsize * 3 + 1).max(size) as usize;` | EQ-UB | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 33 | gemini-3.1-pro-preview | encode_base64_lib | 5 | `src/lib.rs:27` | `} else if size < 0 {` → `} else if size <= 0 {` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 35 | gemini-3.1-pro-preview | encode_base64_lib | 11 | `src/lib.rs:38` | `let out_ptr = unsafe { calloc(out_len, 1) as *mut u8 };` → `let out_ptr = unsafe { calloc(out_len, 2) as *mut u8 };` | bất đồng: EQ-ENV/UNKNOWN/EQ-ENV | trung bình/trung bình/cao | tin cậy khác cao |
| 37 | gemini-3.1-pro-preview | memchra2_lib | 2 | `src/lib.rs:87` | `let mut buffer = [0u8; 64];` → `let mut buffer = [0u8; 65];` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 40 | gpt-5.4 | gaussian_kernel_lib | 0 | `src/lib.rs:29` | `if sum > 0.0f32 {` → `if sum >= 0.0f32 {` | NE | cao/cao/cao | NE |
| 41 | gpt-5.4 | aabb_lib | 0 | `src/lib.rs:684` | `a: c2_v(-40.0, 40.0),` → `a: c2_v(-40.0, 41.0),` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 43 | gpt-5.4 | aabb_lib | 2 | `src/lib.rs:558` | `let d0 = (b.max.x < a.min.x) as c_int;` → `let d0 = (b.max.x <= a.min.x) as c_int;` | NE | cao/cao/cao | NE |
| 45 | gpt-5.4 | aabb_lib | 8 | `src/lib.rs:142` | `p: c2_v(0.0, 0.0),` → `p: c2_v(1.0, 0.0),` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 46 | gpt-5.4 | aabb_lib | 9 | `src/lib.rs:470` | `if d1 > d0 {` → `if d1 >= d0 {` | NE | cao/cao/cao | NE |
| 48 | gpt-5.4 | aabb_lib | 11 | `src/lib.rs:494` | `if i_a == save_a[i] && i_b == save_b[i] {` → `if i_a != save_a[i] && i_b == save_b[i] {` | NE | cao/cao/cao | NE |
| 49 | gpt-5.4 | aabb_lib | 12 | `src/lib.rs:432` | `s.a.i_a = 0;` → `s.a.i_a = 1;` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 53 | gpt-5.4 | memchra2_lib | 3 | `src/lib.rs:111` | `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 && f <= 1000.0 {` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 55 | gpt-5.4 | memchra2_lib | 6 | `src/lib.rs:111` | `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 \|\| f < 1000.0 {` | NE | cao/cao/cao | NE |
| 57 | gpt-5.4 | memchra2_lib | 9 | `src/lib.rs:111` | `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 && f < 1001.0 {` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 58 | gpt-5.4 | memchra2_lib | 10 | `src/lib.rs:111` | `if f > 0.0 && f < 1000.0 {` → `if f > 1.0 && f < 1000.0 {` | NE | cao/cao/cao | NE |
| 60 | kimi | gaussian_kernel_lib | 0 | `src/lib.rs:26` | `if sum > 0.0f32 {` → `if sum >= 0.0f32 {` | NE | cao/cao/cao | NE |
| 61 | kimi | 029_strcspn_lib | 2 | `src/lib.rs:16` | `let mut len = 0;` → `let mut len = 1;` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 62 | kimi | aabb_lib | 1 | `src/lib.rs:144` | `p: c2_v(0.0, 0.0),` → `p: c2_v(0.0, 1.0),` | NE | cao/cao/cao | NE |
| 64 | kimi | aabb_lib | 3 | `src/lib.rs:130` | `y: a.y + b.y,` → `y: a.y - b.y,` | NE | cao/cao/cao | NE |
| 65 | kimi | aabb_lib | 4 | `src/lib.rs:580` | `if i_a == save_a[i] && i_b == save_b[i] {` → `if i_a != save_a[i] && i_b == save_b[i] {` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 66 | kimi | aabb_lib | 5 | `src/lib.rs:251` | `s.a.u = 1.0;` → `s.a.u = 2.0;` | EQ | trung bình/trung bình/trung bình | tin cậy khác cao |
| 68 | kimi | aabb_lib | 7 | `src/lib.rs:177` | `radius: 0.0,` → `radius: 1.0,` | NE | cao/cao/cao | NE |
| 69 | kimi | aabb_lib | 8 | `src/lib.rs:604` | `dist -= r_a + r_b;` → `dist -= r_a - r_b;` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 70 | kimi | aabb_lib | 10 | `src/lib.rs:805` | `p: c2_v(-70.0, 0.0),` → `p: c2_v(-71.0, 0.0),` | NE | cao/cao/cao | NE |
| 72 | kimi | memchra2_lib | 2 | `src/lib.rs:76` | `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 \|\| f < 1000.0 {` | NE | cao/cao/cao | NE |
| 73 | kimi | memchra2_lib | 4 | `src/lib.rs:16` | `.take_while(\|&&b\| b != 0)` → `.take_while(\|&&b\| b != 1)` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 75 | kimi | memchra2_lib | 7 | `src/lib.rs:76` | `if f > 0.0 && f < 1000.0 {` → `if f > 0.0 && f < 1001.0 {` | NE | cao/cao/cao | NE |
| 77 | kimi | memchra2_lib | 12 | `src/lib.rs:76` | `if f > 0.0 && f < 1000.0 {` → `if f > 1.0 && f < 1000.0 {` | NE | cao/cao/cao | hệ thống (mỗi 4 dòng 1), NE |
| 81 | laertes | aabb_lib | 3 | `src/lib.rs:822` | `max: c2v { x: 0., y: 0. },` → `max: c2v { x: 1., y: 0. },` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 83 | laertes | aabb_lib | 5 | `src/lib.rs:196` | `return c2V(a.c * b.x - a.s * b.y, a.s * b.x + a.c * b.y);` → `return c2V(a.c * b.x - a.s * b.y, a.s * b.x - a.c * b.y);` | NE | cao/cao/cao | NE |
| 84 | laertes | aabb_lib | 6 | `src/lib.rs:136` | `0 as libc::c_int as libc::c_float,` → `1 as libc::c_int as libc::c_float,` | NE | cao/cao/cao | NE |
| 85 | laertes | aabb_lib | 7 | `src/lib.rs:132` | `p: c2v { x: 0., y: 0. },` → `p: c2v { x: 0., y: 1. },` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 87 | laertes | aabb_lib | 9 | `src/lib.rs:837` | `aabb_0.max = c2V(-15.0f32, -15.0f32);` → `aabb_0.max = c2V(-15.0f32, -16.0f32);` | NE | cao/cao/cao | NE |
| 88 | laertes | aabb_lib | 10 | `src/lib.rs:405` | `return c2Mulvs(a, 1.0f32 / b);` → `return c2Mulvs(a, 2.0f32 / b);` | NE | cao/cao/cao | NE |
| 89 | laertes | aabb_lib | 11 | `src/lib.rs:488` | `sA: c2v { x: 0., y: 0. },` → `sA: c2v { x: 1., y: 0. },` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |
| 93 | laertes | memchra2_lib | 10 | `src/lib.rs:49` | `while i < buffer.offset(len as isize) && *i as libc::c_int != '\0' as i32 {` → `while i <= buffer.offset(len as isize) && *i as libc::c_int != '\0' as i32 {` | EQ | cao/cao/cao | hệ thống (mỗi 4 dòng 1) |

Mẫu lib: 53/93 dòng.

