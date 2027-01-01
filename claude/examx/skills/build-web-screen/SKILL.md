---
name: build-web-screen
description: >-
  Thứ tự làm khi thêm hoặc sửa một màn hình của apps/web: chọn loại trang theo
  ui-patterns, dựng bằng component có sẵn, đủ trạng thái và mã lỗi, test hành vi,
  chụp ảnh sáng tối ở 1366 và 360 px. Dùng cho mọi thay đổi thấy được ở
  apps/web/src/**. Trigger: "thêm màn hình", "sửa giao diện", "thêm nút", "làm UI
  cho", "build a screen", "change the UI", "add a dialog".
---

# build-web-screen

Dùng cùng `implement-task`. Quy tắc: [ui-patterns.md](../../../docs/standards/ui-patterns.md), [apps/web/AGENTS.md](../../../apps/web/AGENTS.md), [coding-typescript.md](../../../docs/standards/coding-typescript.md) §8. Quy tắc `UI-…` thắng mọi thói quen thiết kế khác.

## 1. Trước khi viết

1. Một câu: giáo viên nào, đang làm gì, xong thì thấy gì.
2. Loại trang ở mục 3 của ui-patterns, và dòng của màn hình ở mục 6.
3. Mở một màn hình đã có cùng loại rồi làm theo cấu trúc của nó. Trong `src/features/`: danh sách và chi tiết ở `bank`, bảng làm việc và bảng bên phải ở `exam`.
4. Đọc endpoint trong `packages/contracts/openapi/`: ghi ra **mọi** mã lỗi. API thiếu thứ gì thì dừng và hỏi, không tự sửa `apps/api`.

## 2. Dựng

- Chỉ component trong `src/components/ui/` và token theo nghĩa. Cần component mới: lấy từ shadcn theo `apps/web/AGENTS.md`. Cần package mới: dừng và hỏi.
- Màn hình mới là một mục trong `src/screens.tsx`. Địa chỉ chỉ có tên màn hình và tối đa một id ngẫu nhiên (UI-68).
- Dữ liệu: TanStack Query, khóa ở `src/lib/api/query-keys.ts`. Khóa **không** chứa tổ chức, nên câu trả lời của một lần ghi phải so lại người và tổ chức (`ownerOf`) trước khi vào cache; mẫu: `features/exam/use-assembly.ts`. Không giữ bản chép của dữ liệu máy chủ trong `useState`; giữ id.
- Không hiện kết quả trước khi máy chủ xác nhận, trừ khi spec cho phép.
- Chữ: từ của giáo viên, không ID, không mã lỗi, không tiếng Anh. Mỗi mã lỗi một câu có bước tiếp theo **làm được ngay trên màn hình này**.

## 3. Đủ trạng thái

| Phải có | Quy tắc |
|---|---|
| Đang tải, trống, lỗi, không có quyền | UI-64 |
| Đang lưu, đã lưu, không lưu được, **không rõ đã lưu chưa** | UI-63 |
| Người chỉ xem; đề đang khóa | ẩn nút, nói ai làm được |
| Dữ liệu đổi trong lúc đang xem hoặc đang sửa | báo một câu, không tự ghi đè |

## 4. Test

- Test theo điều người dùng thấy và bấm (`getByRole`, chữ trên màn hình), bằng `renderApp` và câu trả lời giả như các `*.spec.tsx` cùng thư mục.
- Có ca: hai lần liên tiếp mà lần hai lỗi, bấm đúp, đóng khi đang lưu, focus sau khi xong và sau khi nút biến mất.

## 5. Ảnh

Chụp bằng Chromium có sẵn trên máy, dữ liệu giả, không cần API: 1366 × 633 và 360 × 800, sáng và tối, ở mỗi trạng thái chính. Tự xem từng ảnh theo checklist mục 7 của ui-patterns trước khi mở PR. Ảnh để ngoài git, ở thư mục mà đề bài chỉ.

## 6. Trước khi push

Chạy skill `find-failure-cases-before-review` với `references/web.md`. PR chỉ đổi `apps/web` và tài liệu thì CI chạy bản ngắn; đừng sửa kèm file ở chỗ khác nếu không cần.
