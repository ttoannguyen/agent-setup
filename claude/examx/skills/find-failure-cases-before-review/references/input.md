# Lỗi hay sót: chữ, công thức và số

Quy tắc đầy đủ: spec M08 (dạng chuẩn của câu), [testing.md](../../../../docs/standards/testing.md) §4.

## Chữ tiếng Việt và chữ dán từ Word

- **Một chữ có nhiều cách mã hóa.** `𝐴` (chữ toán), `Ａ` (toàn khổ), `A`: NFC không gộp, NFKC mới gộp. Đổi NFKC thành NFC đã làm hỏng một ca đang đúng (#150). Trước khi đổi bước chuẩn hóa, chạy bộ ví dụ cũ và mới.
- Dấu tiếng Việt dạng tách rời, khoảng trắng không ngắt, ký tự ẩn, ngoặc kép cong.
- Hơn 30 dấu kết hợp liền nhau làm bước chuẩn hóa rất chậm (#82). Chặn trước khi chuẩn hóa.
- Chữ nằm trong lệnh LaTeX: `\text{A}`, `\mathrm{A}`, `\textbf{A}`, `\(A\)`, `$A$`.

## Nhận biết bằng mẫu chữ

- Viết **hai** bảng ví dụ: phải nhận và không được nhận. Mỗi bảng có cách viết mà tác giả không nghĩ ra ngay: hỏi "giáo viên còn viết câu này thế nào?".
- Chọn trước hướng nhầm ít hại hơn, và ghi vào spec. Trộn nhầm "Cả A và B" thì in ra câu sai; giữ nhầm thì chỉ bớt trộn (#150).

## Số và đáp án

- Điểm và phần trăm tính trên số nguyên rồi chia một lần: `0.7 / 10` ra `0.06999999999999999` (#150). Kiểm mọi mức hợp lệ, không kiểm vài mức.
- `0,30` và `0,3` là một đáp án. So theo giá trị (#145).
- Đổi thứ tự phương án thì mọi thứ gọi tên phương án đổi theo: khóa, lời giải "Chọn C", `misconception_id`, dạng chuẩn dùng để so trùng (#73, #145, #150).
- Tử và mẫu đổi chỗ, dấu ngược, hai đầu khoảng: kiểm cả biểu thức, không kiểm từng phần (#118).
