# Lỗi hay sót: database

Quy tắc đầy đủ: [database.md](../../../../docs/standards/database.md), [security-privacy.md](../../../../docs/standards/security-privacy.md).

## Hai bên cùng lúc

- **Khóa dòng không đủ khi có người không khóa được dòng đó.** Người lưu ma trận khóa dòng đề, người tạo mã chỉ lấy lượt `inTurn`: hai bên không chờ nhau, mã sinh từ ma trận cũ (#150). Mọi đường ghi cùng một thứ phải lấy cùng một lượt, theo cùng thứ tự.
- **JOIN với kết quả của hàm có ghi.** Câu ngoài dùng ảnh chụp dữ liệu cũ hơn hàm bên trong, nên dòng vừa ghi không thấy: 17/1294 job bị nhận rồi bỏ rơi (#152). Gọi hàm riêng, đọc lại bằng câu lệnh thứ hai.
- **Đọc rồi mới khóa.** Sau khi chờ khóa phải đọc lại, bằng một câu lệnh mới.
- **Khóa nhiều dòng:** theo thứ tự `id`. Thử hai request giao nhau theo thứ tự ngược.

## Quyền và lộ thông tin

- **Mỗi vế của policy có test âm riêng.** `pin_shared OR EXISTS (…)`: bỏ một vế mà mọi test vẫn xanh (#150).
- **Khóa duy nhất thiếu `org_id`:** org B nhận lỗi trùng vì org A đã có, vừa bị chặn vừa biết có org khác (#126).
- **`INSERT` theo cột.** Cấp cả bảng thì `app_web` ghi được `id`, `status`, `locked_by` (#96, #126).
- **Quyền thừa của role định nghĩa hàm:** chỉ cấp đúng cột mà hàm đọc (DB-47, #135).
- **"Owner" có nhiều người.** Owner thứ hai của trung tâm không được thấy kho `private` của owner kia (#126).
- Dòng không đọc được bị policy làm biến mất **không có báo lỗi**. Nơi cần đủ dòng (xuất đề, tạo mã) phải tự đếm và dừng.

## Giới hạn và lỗi

- `CHECK` có giá trị `NULL` thì qua. Viết `(điều kiện) IS TRUE` hoặc thêm `NOT NULL`.
- Quá `statement_timeout` (57014), chờ khóa (55P03), hết kết nối (53300): mỗi mã trả gì cho người dùng, dữ liệu cũ có còn nguyên không?
- Số câu lệnh và số khóa có tăng theo số dòng không? Đo với lượng tối đa mà hợp đồng cho phép (200 câu, 50 ô), không đo với 3 dòng.
