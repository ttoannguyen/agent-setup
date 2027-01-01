@AGENTS.md

# Ghi chú riêng cho Claude Code

- Cấu hình dự án ở `.claude/settings.json`: `attribution` rỗng (không ghi công AI, ADR-0038); `deny` chặn đọc `.env*` và `ops/env/*.env`, chạy `pnpm db:migrate`, `pnpm add`/`uv add`, lệnh eval thật và force-push/xóa nhánh remote (push nhánh thường được phép, ADR-0039). Deny push chỉ khớp theo chữ của lệnh, không bắt được mọi dạng (xem ADR-0039): không push khi đang ở `main`, không push tag. Deny `Read` không chặn `cat .env` qua Bash: tự giữ quy tắc, không đọc file secret bằng bất kỳ cách nào.
- Sau khi tự review, gửi điều phối đọc cả diff. PR mức vừa và cao do một worker Codex khác tác giả review ở chế độ chỉ đọc. Điều phối tự review đầy đủ PR mức cao (GIT-26, ADR-0069). Không gọi subagent Claude để review.

## Skill trong `.claude/skills/`

| Skill | Khi dùng | Skill chung dùng kèm |
|---|---|---|
| `implement-task` | Làm một task `T-Mxx-NN` từ backlog | test-driven-development, incremental-implementation, debugging-and-error-recovery, source-driven-development |
| `add-api-endpoint` | Thêm/sửa endpoint `apps/api`, hợp đồng OpenAPI | api-and-interface-design |
| `build-web-screen` | Thêm/sửa màn hình `apps/web` | frontend-ui-engineering |
| `find-failure-cases-before-review` | Code đã xanh, trước khi push | doubt-driven-development |
| `work-as-orca-worker` | Đề bài có Task ID và Dispatch ID của Orca | orchestration (gọi theo tên) |
| `spec-writing` | Viết hoặc sửa spec module `docs/specs/p0/Mxx-*.md` | spec-driven-development, interview-me |
| `db-migration` | Thêm/sửa bảng, policy, GRANT, hàm SQL | deprecation-and-migration |
| `rls-pii-review` | PR nhãn `security`: chạy `/security-review` trên diff, rồi checklist examx, rồi worker Codex kiểm cả tính đúng đắn và bảo mật | security-and-hardening, doubt-driven-development |
| `add-question-template` | Thêm/sửa template trong `content/templates/` và check | doubt-driven-development, test-driven-development |
| `add-or-change-agent` | Thêm/sửa agent trong `agents/`, đổi route model | claude-api (gọi theo tên) |
| `export-format-change` | Đổi OMML, SVG, bố cục DOCX/PDF | anthropic-skills:docx |

Nếu một skill trong bảng chưa có trong `.claude/skills/`, làm theo chuẩn tương ứng trong `docs/standards/` và ghi vào báo cáo cuối việc là skill còn thiếu.

## Đọc gì cho việc gì

- Task code: spec module của task + [docs/standards/definition-of-done.md](docs/standards/definition-of-done.md) + chuẩn ngôn ngữ ([coding-typescript.md](docs/standards/coding-typescript.md) hoặc [coding-python.md](docs/standards/coding-python.md)) + `AGENTS.md` của thư mục đang sửa.
- Migration/RLS: [database.md](docs/standards/database.md), [security-privacy.md](docs/standards/security-privacy.md).
- Agent/prompt/eval: [ai-llm.md](docs/standards/ai-llm.md), [testing.md](docs/standards/testing.md), spec M06/M14.
- Ops/sự cố: [observability.md](docs/standards/observability.md), [docs/runbooks/](docs/runbooks/).
- Chỉ đọc đúng mục được trích trong `de-toan/`; không nạp nguyên file thiết kế 902 dòng.
