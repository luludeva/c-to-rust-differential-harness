# Chạy nhiều máy EC2 song song (chuẩn bị cho lượt chạy chính)

chuẩn bị sẵn, chỉ tạo máy khi tới lượt chạy chính. Số máy quyết theo thời gian đo được ở budget sweep (memo W6).

## Ràng buộc đo lường
- Mọi máy cùng loại instance (c7i.2xlarge) và cùng AMI chụp từ `thesis-runner`: timeout và luật NT phụ thuộc tốc độ máy;
  mọi tập đo cùng một môi trường.
- Mỗi job ghi instance id và loại instance thật vào `ci-out/runner-env.txt` (đọc từ metadata EC2, xem workflow).
- Shard theo case (`python3 -m harness ... --shard i/n`): mọi bản dịch của một case chạy trên cùng một máy, nên phía C của case
  chỉ chạy một lần và mọi hệ được so trên cùng máy.

## Các bước (khi tới lượt chạy chính)
1. **Quota:** Service Quotas → Amazon EC2 → "Running On-Demand Standard (A, C, D, H, I, M, R, T, Z) instances". Cần ít nhất
   8 × số máy vCPU. Tài khoản đang xác minh có thể có hạn mức thấp; xin tăng sớm vì có thể mất 1 đến 2 ngày.
2. **AMI:** EC2 → Instances → `thesis-runner` → Actions → Image and templates → Create image (máy sẽ reboot, chọn lúc không có job).
3. **Token:** GitHub repo → Settings → Actions → Runners → New self-hosted runner → copy token (hết hạn sau 1 giờ).
4. **Launch:** từ AMI, c7i.2xlarge, cùng security group, Advanced details → User data: dán `ci/runner-bootstrap.sh` đã thay `<TOKEN>`.
5. **Kiểm:** GitHub → Runners thấy `thesis-i-...` online. Job đẩy lên nhánh `jobs/*` sẽ được máy rảnh nhận.
6. **Dọn:** terminate máy khi xong; xoá runner offline trong GitHub → Runners.

Chi phí: khoảng 0,357 USD/giờ mỗi máy.
