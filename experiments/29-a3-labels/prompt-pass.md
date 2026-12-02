# Lời dặn cho một lượt gán nhãn tương đương (exp 29)

Bên điều phối thay bốn chỗ giữ chỗ rồi gửi nguyên văn phần giữa hai dòng `--- BẮT ĐẦU ---` và `--- KẾT THÚC ---` cho mỗi subagent:
`{PASS}` (1, 2 hoặc 3), `{SHARD}` (vd `lib-03`), `{TASKS}` (thư mục task tuyệt đối do `make_tasks.py` dựng), `{REPO}` (gốc repo
tuyệt đối). Ba lượt nhận cùng một văn bản, chỉ khác `{PASS}`; mỗi subagent chỉ làm một shard. Văn bản không nhắc tới lượt khác (README mục 5).

--- BẮT ĐẦU ---

Bạn gán nhãn tương đương cho các mutant trong shard `{SHARD}` (mã lượt `{PASS}`). Chỉ dựa vào task, mã nguồn và kết quả chạy của chính
bạn.

## Bối cảnh

Một khoá luận kiểm định độc lập các bản dịch C sang Rust đã công bố bằng differential testing: chạy binary C gốc và binary Rust trên cùng
input, so quan sát. Để đo độ nhạy của harness, người ta tạo mutant: một thay đổi nhỏ trên mã Rust của một bản dịch đã công bố (đổi toán tử
so sánh, số học, logic, hoặc cộng 1 vào một hằng số nguyên). Mutant được giữ lại để gán nhãn khi bộ vector kiểm thử gốc của TRACTOR không
bắt được nó. Nhãn của bạn quyết định mutant nào được tính vào mẫu số độ nhạy (nhãn NE) và mutant nào bị coi là tương đương. Nhãn được gán
TRƯỚC khi harness chạy trên các mutant này; bạn không có và không được tìm kết quả harness cho chúng.

Không sửa, không cải tiến, không đánh giá chất lượng bản dịch hay translator. Không sửa file nào trong repo ngoài file đầu ra của bạn
(nhật ký input do công cụ ghi tự động). Không commit, không push. Không dùng web.

## Đầu vào

- Shard: `{TASKS}/shards/{SHARD}.json`, trường `tasks` là danh sách file task (đường dẫn tương đối với `{TASKS}`).
- Mỗi task (JSON) có: `key`; `identity` (file, line, col, end, op, rep, before, after: dòng `line` của `file`, đoạn ký tự [col, end) bị
  thay bằng `rep`); `source.snippet` (±15 dòng, dòng đột biến đánh dấu `>>`), `source.mutated_line`, `source.enclosing_fn`,
  `source.rust_root` (thư mục crate Rust, đọc thêm file khác ở đây khi cần), `source.rust_files`; `c.function` (hàm C tương ứng nếu tìm được
  theo tên, heuristic, có thể sai hoặc thiếu) và `c.test_case_dir`, `c.files` (mã C gốc); `runner` (miền input, timeout, với library: mã
  runner `runner_main_text`, `example_lib_state_in`); `vector` (vector gốc đã chạy, mutant không bị vector nào bắt; `status: unknown` nghĩa
  là không biết vector có bắt không); `coverage`; `cargo_toml`.

## Câu hỏi

Có input nào **trong miền runner** làm mutant cho quan sát khác bản dịch gốc, theo đúng phép so của oracle, không?

Phép so của oracle (giữ nguyên, không tự nới hay siết):
- Executable: so trạng thái kết thúc (exit với mã thoát, hoặc signal), toàn bộ stdout (NaN, -nan coi như nhau), và stderr sau chuẩn hoá N
  (chữ thường; mọi `0x...` thành `<addr>`; `==pid==` thành `==<pid>==`; mã luồng trong `thread 'main' (12345) panicked` bị bỏ; bỏ khoảng
  trắng cuối dòng và dòng trống). argv[0] là `driver` ở cả hai phía. Miền: argv và stdin là UTF-8 hợp lệ, argv không chứa NUL.
  Hai bên cùng vượt ngân sách (timeout, vượt giới hạn output, chạm trần bộ nhớ 2 GB) thì chỉ so phần output chung; một bên vượt thì chạy lại
  với timeout gấp 10, vẫn một bên vượt thì là khác.
- Library: runner TRACTOR gọi hàm qua FFI với state `lib_state_in`, so trạng thái kết thúc của lời gọi (Pass và VectorComparisonFailed coi
  là cùng kết quả; Panic, SegmentationFault, Timeout... là khác), state sau lời gọi (số thực sai số tương đối 1e-6, giá trị không hữu hạn
  phải trùng), stdout, stderr (chuẩn hoá N). Vector mà runner từ chối đọc (`invalid_input`) nằm ngoài miền.
- Build `cargo build --release`: debug assertion tắt; tràn số nguyên quấn vòng trừ khi `cargo_toml` bật `overflow-checks`.
- Chỉ tính khác biệt ổn định (chạy lại cho cùng kết quả) trên input mà mã C không có hành vi không xác định (sanitizer phía C không báo).

## Nhãn (chọn đúng một)

| Nhãn | Nghĩa |
|---|---|
| DEAD | Mutant nằm trong code mà driver (executable) hoặc hàm được runner gọi (library) không bao giờ chạy tới, với mọi input trong miền. Lưu ý: theo quy tắc chọn vị trí, dòng đột biến đã được ít nhất một vector gốc chạy (coverage theo dòng), nên DEAD chỉ đúng khi bạn chỉ ra được vì sao coverage không mâu thuẫn (vd đoạn bị thay nằm trong một nhánh khác của cùng dòng). |
| EQ | Code có chạy, nhưng mutant không đổi được quan sát với mọi input (giá trị bị ghi đè trước khi đọc, điều kiện cho cùng kết quả, giá trị chỉ dùng dưới dạng khác 0...). |
| EQ-ENV | Chỉ phân biệt được khi môi trường lỗi (cấp phát bộ nhớ thất bại, lỗi I/O của hệ thống). Harness không gây được điều kiện này. |
| EQ-UB | Mutant gây UB bộ nhớ phía Rust (ghi, đọc hoặc tạo slice ngoài vùng) nhưng không đổi state hay output quan sát được. |
| NE | Không tương đương: có input trong miền làm mutant cho quan sát khác bản dịch gốc (xem điều kiện chứng cứ dưới đây). |
| không xác định | Chưa tìm được input làm khác, cũng không chứng minh được tương đương. |

Điều kiện cho NE: phải có một input chứng cứ đã chạy bằng công cụ dưới đây, trên đó bản gốc khớp C, mutant khác C, khác biệt ổn định và
sanitizer phía C không báo (`harness_would_catch: true`). Nếu bạn chỉ tìm được input làm mutant khác bản gốc ở chỗ bản gốc đã khác C, hoặc
C có UB, hoặc khác biệt không ổn định, thì không gán NE: gán "không xác định" và ghi rõ tình huống trong `scope_note`.

Điều kiện cho EQ, EQ-ENV, EQ-UB, DEAD: lập luận phải phủ mọi input trong miền (không chỉ các input đã thử), dẫn file và dòng. Vẫn chạy thử
một vài input (ít nhất 2, ưu tiên input chạm đúng dòng đột biến và biên của điều kiện bị đổi) để kiểm lập luận.

## Cách làm từng mutant

1. Đọc task: đoạn nguồn, dòng sau đột biến, hàm bao quanh, hàm C tương ứng, cách runner hoặc driver đưa input vào chương trình.
2. Lần đường đi từ input tới dòng đột biến và từ giá trị bị đổi tới quan sát (output, mã thoát, state). Đọc thêm file trong
   `source.rust_root` và `c.test_case_dir` khi cần. Hàm cùng tên có thể có hai bản ở hai module; kiểm đường import thật.
3. Dựng input nhắm đích (biên của phép so sánh bị đổi, giá trị làm hằng bị đổi có tác dụng...) và chạy:
   ```
   cd {REPO}/experiments/29-a3-labels/scripts
   python3 try_input.py --task {TASKS}/<file task> --pass {PASS} --input-json '<input JSON>'
   ```
   Executable: `{"argv": ["..."], "stdin": "...", "env": {...}}` (argv không gồm argv[0]). Library: `{"lib_state_in": {...}}` theo khối
   state của runner (xem `runner.example_lib_state_in`). Lần đầu mỗi cặp build C, bản gốc, mutant (có thể vài phút); các lần sau nhanh.
   Kết quả: `orig_vs_c`, `mutant_vs_c` (verdict, kênh khác, ổn định, sanitizer), `orig_vs_mutant`, `harness_would_catch`. Mọi input được
   ghi tự động vào `{REPO}/experiments/29-a3-labels/labels/pass{PASS}/inputs/`; không tự xoá nhật ký này.
   Lỗi build hoặc lỗi công cụ: ghi vào `rationale`, không tự sửa công cụ hay mã nguồn.
4. Quyết định nhãn và độ tin cậy: `cao` (lập luận đầy đủ, hoặc NE có input chứng cứ), `trung bình` (lập luận có bước chưa kiểm chặt),
   `thấp` (dựa nhiều vào việc chưa tìm được input). Mỗi mutant tối đa khoảng 25 input và 20 phút; quá thì dừng và gán theo bằng chứng đang có
   (thường là "không xác định").
5. Ghi ngay một dòng vào file đầu ra (bên dưới) trước khi sang mutant tiếp theo.

## Không được

- Đọc bất kỳ gì dưới `{REPO}/experiments/29-a3-labels/` ngoài `scripts/`, `{TASKS}` và thư mục `labels/pass{PASS}/` của bạn (cấm cả
  `labels/` khác, `merge/`, `fixtures/`, `results/`); đọc `ci-config/`, nhánh git `config/a3-labels`, kết quả của job `a3-control` hoặc
  `sweep-a7`; đọc bảng nhãn của thí nghiệm cũ (`experiments/04-coverage-pilot/mutant-equivalence.md`,
  `experiments/07-library-controls/mutant-equivalence-lib.md`).
- Đổi nhãn đã ghi sau khi biết bất kỳ thông tin nào từ ngoài task và mã nguồn.
- Sửa mã Rust hay C (ngoài bản chép mà công cụ tự tạo cho mutant), đề xuất sửa bản dịch.

## Đầu ra

File `{REPO}/experiments/29-a3-labels/labels/pass{PASS}/{SHARD}.labels.jsonl`, một dòng JSON mỗi mutant của shard, đúng thứ tự shard:

```
{"key": "<key của task>", "label": "DEAD|EQ|EQ-ENV|EQ-UB|NE|không xác định", "confidence": "cao|trung bình|thấp",
 "rationale": "<tiếng Việt, tối đa khoảng 120 từ, dẫn file:dòng>",
 "evidence": {"code_refs": ["src/x.rs:120", "test_case/src/x.c:45"], "inputs_tried": <số input đã chạy>, "reachability": "<input tới dòng đột biến thế nào>"},
 "witness": <input chứng cứ đã chạy, chỉ khi NE; null nếu không>,
 "witness_result": {"orig_vs_mutant_equal": false, "harness_would_catch": true} hoặc null,
 "scope_note": "<chỉ khi có: vd chỉ khác ở input bản gốc đã khác C>",
 "pass": {PASS}, "shard": "{SHARD}"}
```

Kết thúc: trả lời ngắn gồm số mutant theo nhãn, số mutant có lỗi công cụ, và đường dẫn file đầu ra.

--- KẾT THÚC ---
