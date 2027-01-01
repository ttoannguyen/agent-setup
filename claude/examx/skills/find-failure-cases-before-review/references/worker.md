# Lỗi hay sót: worker và tiến trình con

Quy tắc đầy đủ: [architecture.md](../../../../docs/standards/architecture.md) §5, spec M01 R-M01-22 đến R-M01-25. Mẫu hành vi: `workers/py/src/examx/runner/`.

## Chờ mãi

- **Lệnh dừng cũng có thể treo.** `await thread.terminate()` chờ mãi khi thread đang ở `execFileSync` (#152). Mọi lần chờ có giới hạn, và có việc làm tiếp khi hết giờ.
- **Heartbeat vẫn đều khi handler đã chết** thì không ai thu hồi job. Hết giờ thì ngừng heartbeat của lượt đó.
- **Mất kết nối không có tín hiệu.** Chặn gói tin mà không đóng socket: worker điếc, không có log (#152). Cần keepalive ngắn và giới hạn thời gian phía client; thử bằng proxy TCP ngừng chuyển tiếp.
- **SIGTERM khi có thứ đang kẹt:** tiến trình phải thật sự kết thúc. Thử bằng tiến trình thật.
- Chương trình ngoài (LibreOffice, solver) chạy bất đồng bộ, có thời gian tối đa riêng, và bị dừng cả cây tiến trình.

## Hai lượt của một job

- Lượt cũ trả lời muộn sau khi job đã bị hủy, quá giờ hoặc giao cho lượt khác: không được ghi. So `attempts`, không chỉ so tên worker (#152).
- Quá giờ xảy ra **sau** khi kết quả đã commit: log phải nói là đã xong, rồi lỗi muộn.
- Không báo được lỗi vì hết kết nối: thử lại có giãn cách, không bỏ job ở `running`.
- Nhận job đúng lúc nhận SIGTERM: trả lại, không làm rơi.

## Lộ thông tin

- Thread và tiến trình con chỉ nhận biến môi trường chúng cần, không có DSN (#152).
- stdout, stderr, message của driver và tên lỗi do thư viện sinh ra không vào log hay vào cột `error`.
- Lỗi không phải `Exception` thường (`SystemExit`, `BaseException`, promise bị bỏ) không làm worker chết im hay in nội dung (#107).

## Test

- Test tự khóa chính nó thì treo cả bộ: đặt `statement_timeout` cho kết nối của test (#107).
- Mỗi file test giữ thời gian ngắn bằng giới hạn do test truyền vào, không bằng `sleep` dài.
