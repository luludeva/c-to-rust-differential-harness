# Exp 12: tác giả gán độc lập 20 nhãn stderr pilot

Nhãn stderr do language model gán; tác giả gán độc lập một mẫu (seed 20261025,
20 trong 64 mục pilot chưa có người xem). Tác giả gán trước khi xem nhãn model; nhãn model đọc từ `results/labels-c.jsonl` sau khi gán xong.

Kết quả: tác giả gán C2 cho cả 20 mục theo luật đăng ký trước (Rust in thêm một thông báo `skip ''` mà C không in); model gán C2 cho cả 20. Độ khớp
20/20.

Giới hạn: cả 20 mục thuộc một case (`tu_linkage`), hai hệ (claude 11, kiro 9) và một cơ chế (C `strtol` nhận token rỗng, Rust `parse::<i64>()`
từ chối và in `skip ''`; `findings.md` dòng 18-21). Độ khớp 20/20 vì vậy ít thông tin về độ đúng của nhãn model ở các loại khác biệt khác. Nhận
xét của tác giả khi gán: nhãn C2 không tự chứng minh lỗi có ý nghĩa; 20 mục không phải 20 lỗi độc lập; RQ1 đếm theo bản dịch (cả ba bản có khác
biệt stderr đã có divergence stdout trên case này, `findings.md` dòng 28-30). Phần chạy lại gán nhãn model hai lần (luật lặp ba lần) do phiên kỹ
thuật làm, báo riêng.

| # | Case | Hệ | Input | Tác giả | Model | |
|---|---|---|---|---|---|---|
| 1 | tu_linkage | claude | 785 | C2 | C2 | khớp |
| 2 | tu_linkage | claude | 939 | C2 | C2 | khớp |
| 3 | tu_linkage | claude | 1449 | C2 | C2 | khớp |
| 4 | tu_linkage | claude | 1593 | C2 | C2 | khớp |
| 5 | tu_linkage | claude | 1920 | C2 | C2 | khớp |
| 6 | tu_linkage | claude | 3300 | C2 | C2 | khớp |
| 7 | tu_linkage | claude | 3951 | C2 | C2 | khớp |
| 8 | tu_linkage | claude | 4141 | C2 | C2 | khớp |
| 9 | tu_linkage | claude | 4311 | C2 | C2 | khớp |
| 10 | tu_linkage | claude | 4466 | C2 | C2 | khớp |
| 11 | tu_linkage | claude | 4618 | C2 | C2 | khớp |
| 12 | tu_linkage | kiro | 785 | C2 | C2 | khớp |
| 13 | tu_linkage | kiro | 1742 | C2 | C2 | khớp |
| 14 | tu_linkage | kiro | 1920 | C2 | C2 | khớp |
| 15 | tu_linkage | kiro | 2090 | C2 | C2 | khớp |
| 16 | tu_linkage | kiro | 3503 | C2 | C2 | khớp |
| 17 | tu_linkage | kiro | 3701 | C2 | C2 | khớp |
| 18 | tu_linkage | kiro | 4069 | C2 | C2 | khớp |
| 19 | tu_linkage | kiro | 4141 | C2 | C2 | khớp |
| 20 | tu_linkage | kiro | 4729 | C2 | C2 | khớp |
