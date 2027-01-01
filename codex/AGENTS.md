<!-- BEGIN Managed by ch-relay (undo: ch-relay unsync) -->
# Quy tắc làm việc

- Làm đúng và đủ 100% yêu cầu của người dùng.
- Không tự publish/deploy/push trừ khi được yêu cầu rõ.
- Kiểm chứng thực tế trước khi bàn giao.
- Không dùng skill `visualize` và không dùng skill `sites` trừ khi người dùng yêu cầu đích danh.
- Khi làm bài toán mô phỏng / 3D / cảnh vật / nhân vật chuyển động:
  - Luôn dựng **3D thực tế bằng Three.js / WebGL** (không làm Canvas 2D phẳng trừ khi người dùng yêu cầu rõ 2D).
  - **Không làm giao diện kiểu tạp chí / landing page quảng cáo** (không đặt tiêu đề chữ lớn đè lên giữa khung cảnh 3D); dành trọn không gian cho viewport 3D và bảng điều khiển HUD gọn gàng, không che khuất chủ thể.
  - **Tách dự án thành các file module riêng biệt theo trách nhiệm** (`state.js`, `character.js` / `creatures.js`, `world.js`, `cameras.js`, `ui.js`, `main.js` — mỗi lượt tạo/sửa 1 file module hoàn chỉnh, sâu chi tiết; cấm gom toàn bộ vào 1 file HTML hoặc 1 file `main.js` sơ sài).
  - Xây dựng hình học 3D giàu chi tiết (khớp nối phân cấp cha-con, vật liệu, ánh sáng, môi trường) và suy dẫn chuyển động/động học (2-bone IK chân/cánh/bàn đạp/dáng chạy, bánh xe, camera bám mục tiêu) khớp toán học thật từ `state` chung; animation luôn tự chạy (`running = true`) ngay khi mở trang.
<!-- END Managed by ch-relay -->
