---
name: work-as-orca-worker
description: >-
  Cách làm việc của một worker (Codex, Claude hay công cụ khác) được điều phối
  giao task examx qua Orca: ai quyết, hỏi thế nào, không gọi agent con, dùng
  chung máy, đẩy nhánh, báo xong. Dùng khi đề bài có Task ID và Dispatch ID.
  Trigger: "Task ID", "Dispatch ID", "worker_done", "coordinator".
---

# work-as-orca-worker

Áp dụng cho mọi công cụ và model. `AGENTS.md`, `docs/standards/` và ADR thắng thói quen của công cụ. Cách làm chính task: skill `implement-task`. Cú pháp lệnh Orca: skill `orchestration` của máy.

## 1. Ai quyết

- **Bạn tự quyết** điểm đổi lại được và nằm trọn trong task. Liệt kê ở cuối báo cáo.
- **Hỏi điều phối** qua Orca khi: spec mâu thuẫn hoặc thiếu; cần sửa file ngoài danh sách; cần quyền database, migration hay hợp đồng mà đề bài không nói; đề bài có vẻ sai. Một câu hỏi gồm: điều bạn thấy (`file:line`), phương án bạn đề nghị, hệ quả nếu không làm.
- **Dừng hẳn**, chờ founder qua điều phối: các việc ở `AGENTS.md` mục 4 (gói mới, gọi model thật, database ngoài PG17 tạm, deploy, tag, force-push).
- NEVER tự merge, tự gọi reviewer, tự sửa `docs/plan/p0-backlog.md` hay sửa lời một quy tắc MUST. Điều phối làm.

## 2. Không nhân bản

Không tạo agent con, không mở phiên Codex hay Claude khác, không `codex exec`. Mỗi phiên tính vào giới hạn cửa sổ chung.

## 3. Dùng chung máy (WSL2, 6 GB)

Cách chia lượt hiện nay (2026-12-30). Điều phối cho từng PR có code chạy CI, mỗi lúc một PR. Khi điều phối báo “quiet machine”, mỗi worker chỉ chạy tối đa một file spec nhỏ. Máy chạy từng việc nặng một. Worker xem cột `available` của `free -m` trước mỗi lần chạy test, build, kiểm kiểu, bật database hoặc Chrome và chờ nếu còn dưới 2.200 MB.

Reviewer làm việc trong thư mục mới của riêng mình (`mktemp -d`), chỉ dọn đúng thư mục đó bằng đường dẫn đầy đủ. Khi cài lỗi để thử test, reviewer chép cả lockfile vào bản sao và cài riêng ở đó bằng `pnpm install --frozen-lockfile --offline` hoặc `uv sync --frozen --offline` theo dự án.

- `free -m` trước việc nặng; còn dưới 1,5 GB thì chờ. Không chạy bộ test đầy đủ khi CI đang chạy (`gh run list -L 3`).
- Trong lúc làm chỉ chạy test có mục tiêu. Trước khi push: `biome`, lint, typecheck và mọi test của package đã sửa. CI đang bận thì **không đứng chờ**: Q0 và Q1 đầy đủ do CI của PR chứng minh, PR ghi rõ phần nào chạy ở máy, phần nào ở CI. Lỗi cố ý thì thử lần lượt.
- PostgreSQL: một PG17 tạm của riêng bạn, cổng trống, `shared_buffers` 64 MB, tắt khi xong. NEVER dùng cổng 54317, 54318 hay cổng mà đề bài cấm: đó là dữ liệu của người khác.
- Không `ulimit -v` với Node. Không tìm kiếm cả ổ đĩa. Chỉ xóa file bạn tạo, bằng đường dẫn đầy đủ.
- Không để dev server hay watcher chạy lâu.

## 4. Đẩy nhánh

Với PR rủi ro vừa và cao, điều phối tổ chức review trước lần push đầu tiên. Worker gửi SHA để điều phối đọc và nhận lượt push qua Orca.

1. Commit theo GIT-10, footer `Refs: T-…`. Không ghi công AI (ADR-0038).
2. Mở PR hoặc sửa chữ của PR **trước** khi push lần cuối, để CI không chạy hai lượt.
3. Đẩy nhánh của task và mở PR của nó là việc được giao (ADR-0039). Câu của Orca về việc không đăng gì lên GitHub chỉ nói tới bình luận và tin nhắn. `git push` và `gh pr create` là **hai lệnh riêng**. Không push `main`, không tag, không force. Lệnh bị chặn thì dừng và hỏi, không tìm đường vòng.
4. Mỗi lượt sửa theo review: một lần push.

## 5. Sửa theo review

Sửa đủ danh sách, test đỏ trước. Thấy góp ý sai, hoặc làm theo thì hỏng ca đang đúng: **hỏi lại**, không làm theo máy móc. Chạy lại ví dụ cũ cùng ví dụ mới. PR thêm mục "Sau review".

## 6. Báo xong

`worker_done` từ ba đến sáu câu, gồm: link PR, SHA cuối, từng cổng kèm số test, bằng chứng đỏ rồi xanh, điều bạn tự quyết, và **điều chưa kiểm được**. Chưa kiểm thì nói là chưa kiểm. Không ghi secret, DSN hay nội dung đề.
