# Lỗi hay sót: màn hình

Quy tắc đầy đủ: [ui-patterns.md](../../../../docs/standards/ui-patterns.md) (UI-60 đến UI-68, checklist mục 7).

## Màn hình nói điều không đúng

- **Thông báo thành công của lần trước còn lại khi lần này lỗi.** Đổi câu được, đổi lần nữa rồi mất mạng: vẫn ghi "Đã đổi câu 2" (#151). Xóa thông báo cũ lúc **bắt đầu** việc mới.
- **Thông báo cũ hiện lại** sau khi một trạng thái khác được đặt về ban đầu (#151).
- **Mất câu trả lời không phải là thất bại.** Nói "không rõ đã lưu chưa", rồi tải lại.
- **Bản chụp lúc mở hộp thoại.** Đồng nghiệp sửa, trang tự tải lại, hộp thoại vẫn hiện bản cũ, và nút bấm tác động lên bản mới (#151). Giữ id, lấy dữ liệu từ nguồn hiện tại.
- **Câu trả lời đến muộn** ghi vào dữ liệu của đề khác, tổ chức khác hoặc người khác. So lại lúc nhận.
- **Tải ngầm phá việc đang làm:** ghi đè ô đang gõ, ghi đè bản của đồng nghiệp (#122), làm mất nút sau xung đột phiên bản (#143), hoặc ngừng hẳn khi còn chữ chưa gửi (#130).

## Lỗi hiện sai chỗ

- Lỗi và kết quả hiện **ngay tại chỗ vừa bấm**, không chỉ ở đầu trang (UI-63).
- Nút vừa bấm biến mất (đề có mã, mất quyền): focus tới thông báo, không rơi về `body` (#151).
- Lỗi của ô A không kéo focus về A khi người dùng đang gõ ở ô B (#145).
- Lời khuyên phải làm được **trên màn hình này, bởi người này**. "Hãy mở khóa đề" với người không có quyền mở khóa là sai (#151).

## Thử gì

- Hai lần liên tiếp, lần hai lỗi. Đóng hộp thoại lúc đang lưu. Bấm đúp. Đổi tổ chức khi đang chờ.
- Từng mã lỗi trong hợp đồng của endpoint: mỗi mã một câu tiếng Việt có bước tiếp theo.
- Danh sách dài nhất mà API trả, công thức dài, 360 px, sáng và tối, chỉ dùng bàn phím.
