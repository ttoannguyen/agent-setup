# AGENTS.md – examx

Hướng dẫn cho mọi coding agent (không phụ thuộc công cụ). Mỗi app/worker có `AGENTS.md` riêng; đọc file này trước, rồi file của thư mục mình sửa.

examx là nền tảng AI soạn đề Toán THPT (lớp 10-12, CT GDPT 2018), bắt đầu với Toán 12, cho giáo viên và trung tâm. Luồng P0: nhập đề cũ (DOCX/PDF) → gán nhãn YCCĐ → sinh biến thể từ template tham số đã qua gate kiểm chứng → ghép đề theo spec định dạng → xuất DOCX tương thích McMix/Azota, phiếu OMR, chia sẻ qua Zalo có watermark, thanh toán VietQR. Dữ liệu người dùng ở Việt Nam.

**Trạng thái (2026-12-30)** Giáo viên đăng ký, đăng nhập bằng email và mật khẩu, sửa tài khoản, xem và duyệt chương trình Toán 12. Có thể nhập đề Word kèm ảnh, sửa câu và vị trí ảnh trước khi đưa vào kho, tạo câu bằng tay, gắn nhãn từng ý, tìm, sửa, duyệt, gộp, báo lỗi và xử lý nhiều câu. Danh sách kho, câu và đề tự làm mới mỗi phút khi đang xem. Màn hình đề có ma trận, ghép và thay câu, mã đề, đáp án, khóa, đổi giờ mở, nhân bản, xóa và xuất đề cùng đáp án Word. Có API tổ chức và đăng nhập Google, chưa có màn hình cho hai việc này. Mời thành viên, nhập PDF và sinh câu cho giáo viên còn chờ. Có 7 template Toán 12 qua cổng kiểm ngoại tuyến. Xem [backlog](docs/plan/p0-backlog.md) và [cách chạy trên máy](docs/runbooks/dev-machine.md).

## 1. Bản đồ repo

| Thư mục | Nội dung | Module |
|---|---|---|
| `apps/web/` | Vite + React, **chỉ UI**: không DB, không secret, không server Better Auth; gọi `apps/api` qua typed client `src/lib/api/`; TanStack Query | M01 khung, UI của M02-M12 |
| `apps/api/` | NestJS: HTTP API `/api/v1/…`, Better Auth (Google + OTP số VN), webhook payOS/SePay, share link, ngữ cảnh org cho RLS, enqueue job. Role DB `app_web` | M01, M02, M03-M13 |
| `workers/py/` | Python 3.13 (uv): job runner, ingest, `ai.run`, classify, template engine + gate, kho câu | M01, M03-M08, M12 |
| `workers/export/` | Node 22: DOCX/PDF, LaTeX→OMML, SVG, watermark. Role `app_export` | M10 |
| `sandbox/` | Container không mạng chạy code SymPy do LLM viết | M01, M07 |
| `packages/db/` | Schema Drizzle + `migrations/NNNN_slug.sql` (nguồn migration duy nhất), `grants.yaml`, test DB | M01 + module sở hữu bảng |
| `packages/contracts/` | JSON Schema, OpenAPI của `apps/api`, kiểu TS/Python sinh tự động | M01 + mọi module |
| `agents/` | `<agent_id>/v<N>/{prompt.md,schema.json,examples/}`, `routes.yaml` | M06 (+ M04, M05, M07) |
| `content/curriculum/`, `content/templates/` | Dữ liệu chương trình; template tham số + check độc lập | M03; M07 |
| `eval/` | Golden set, `agreement`, eval run, mutant set | M14 |
| `ops/` | `compose.yml`, `deploy/`, `backup/`, `monitor/`, `migrate/` | M01, M13 |
| `docs/` | Chuẩn, spec, ADR, runbook, known issues. Mục lục: [docs/README.md](docs/README.md) | – |
| `de-toan/` | Nghiên cứu và prototype P0. **CHỈ ĐỌC** | – |

## 2. Lệnh

Các lệnh `pnpm` chạy ở gốc repo. Các lệnh `uv` chạy trong từng dự án (`workers/py`, `sandbox`, `ops`, `packages/db/tests`, `content/curriculum`). Chạy lần lượt từng bộ test DB trên PG17 dùng một lần, đặt `PGHOST`, `PGPORT`, `PGUSER`, `PGPASSWORD`. Chỉ founder chạy `pnpm db:migrate` (DB-90). Repo cài trước T-M01-30 chạy `pnpm run prepare` một lần để bật hook `commit-msg`. Kiểm bằng `node scripts/check-ai-attribution.mjs --range origin/main..HEAD` và `node --test scripts/check-ai-attribution.test.mjs`.

| Việc | Lệnh |
|---|---|
| Cài đặt | `pnpm install --frozen-lockfile`; `uv sync --frozen` (mỗi project uv) |
| Cổng Q0 | `pnpm biome ci .`, `pnpm -r lint`, `pnpm -r typecheck`, `pnpm -r test`, `node scripts/check-arch.mjs` (tự kiểm riêng bằng `--self-check`) |
| Python riêng lẻ | `uv run ruff check .`, `uv run ruff format --check .`, `uv run pyright`, `uv run pytest` |
| Cổng Q1 (DB) | `pnpm --filter db-tests test:db`, `pnpm --filter worker-py test:db`, `pnpm --filter @examx/api test:db`, `pnpm --filter @examx/export test:db` |
| Cổng Q2 (template, export) | `uv run pytest -m gate`; golden export trong `workers/export` |
| Chạy worker | Trong `workers/py`: `uv run python -m examx.worker`, với `DATABASE_URL` (role `app_worker`, PostgreSQL trên cùng máy). Khi có `INGEST_STORE_DIR` dùng chung với API, worker nhận `ingest_job` để đọc đề Word tại máy. Reconciler trả job hết lease về hàng đợi |
| Chạy worker xuất đề | Trong `workers/export`, `pnpm build` rồi `pnpm start` với `DATABASE_URL` của `app_export` trên cùng máy |
| Nạp chương trình | Trong `workers/py`, sau migration: `uv run python -m examx.curriculum.load --release TOAN-2018r0 [--activate] [--dry-run]`. Trên database ngoài PG17 tạm thì **chỉ founder chạy** (DB-90), thêm `--env-file ../../ops/env/migrate.env` ngay sau `uv run` |
| Kiểm chương trình | `scripts/curriculum-check.sh` (build lại, so file sinh, validate, test) |
| Kiểm template | Trong `workers/py`: `uv run examx-templates lint` (so `version` với `origin/main`, nên cần `git fetch` trước). Khi đổi template, ghi lại golden bằng `uv run examx-templates record-goldens` |
| Hợp đồng | `pnpm contracts:gen`, `pnpm contracts:check` |
| E2E API | `pnpm --filter @examx/api test` chạy cả `test/*.e2e-spec.ts` |
| Compose (T-M01-22, T-M01-24) | `docker compose -f ops/compose.yml --env-file ops/env/compose.env.example config --quiet`; `pnpm ops:compose-lint` |
| Eval thật | `uv run python -m examx_eval run --ticket <file> --max-total-usd <X>`, `uv run pytest -m eval` – **TỐN TIỀN, chỉ chạy khi founder yêu cầu** |
| Gọi model thật khác | `workers/py/scripts/smoke_real_call.py`, `uv run python -m examx.ai.record_fixtures` – **TỐN TIỀN, chỉ chạy khi founder yêu cầu** |

Chạy test có mục tiêu (file hoặc `-k`) trong lúc làm; chạy đủ cổng trước khi báo xong.

## 3. Quy tắc không thương lượng

Mỗi quy tắc ghi kèm cơ chế cưỡng chế. Luật chỉ nằm trong tài liệu thì sẽ bị vi phạm; nếu cơ chế chưa có, task tạo cơ chế đó nằm trong backlog.

1. **`de-toan/` chỉ đọc.** Không sửa, chuyển, xóa gì trong đó. Code prototype được chép rồi sửa sang thư mục đích, không import từ `de-toan/`. Cưỡng chế: job CI `guard-readonly` (GIT-16).
2. **RLS trên mọi bảng tenant.** Bảng mới có `ENABLE` + `FORCE ROW LEVEL SECURITY`, policy, GRANT tường minh, test âm org A → org B và test leo quyền viewer/editor. `org_id` lấy từ session hoặc từ job, không bao giờ từ body/query/header. Cưỡng chế: `check-arch` luật 3, `db-test`, `packages/db/grants.yaml` so khớp tuyệt đối (DB-81, DB-97, ARCH-42).
3. **Không gửi PII cho vendor nước ngoài.** Mọi lời gọi LLM/OCR đi qua `ai.run` trong `workers/py/src/examx/ai/`; không email, tên, số điện thoại, IP, `user_id`/`org_id` thô trong prompt (SEC-30, SEC-31). Dữ liệu production không rời VN (SEC-42). Cưỡng chế: ruff `TID251`, Biome `noRestrictedImports`, `check-arch` luật 1, `ai_call.pii_check NOT NULL`.
4. **Solver khác vendor tác giả.** Solver V3 không cùng vendor với tác giả template (D1, ADR-0017). Cưỡng chế: `must_differ_from` được kiểm bằng code trong `agents-check` và lúc chạy (K-023).
5. **Phân loại chỉ chọn trong danh sách đóng.** Nhãn YCCĐ/dạng bài lấy từ danh sách của `content/curriculum`, gồm `OUT_OF_PROGRAM_2018` và `MOVED_TO_GRADE`; giáo viên xác nhận. Không dùng độ tự tin do LLM tự báo để ra quyết định. Output AI chỉ là đề xuất (ARCH-05, ADR-0019).
6. **Không lộ đề đang khóa.** Đề `locked` trước `release_at` chỉ người tạo và owner org thấy; mọi đường đọc trong SEC-50 có test âm (SEC-57). Không share link cho đề đang khóa.
7. **Test trước.** Sửa lỗi bắt đầu bằng test tái hiện lỗi đang đỏ. Test không bao giờ gọi model thật: `ALLOW_MODEL_REQUESTS=False` trong `conftest.py`, dùng `TestModel`/`FunctionModel` (TEST-13). Không `skip`/`xfail` nếu không có task hoặc `K-…` (GIT-33).
8. **Không secret trong code.** Không commit `.env`, key, DSN. Không in `DATABASE_URL`, connection string hay message lỗi gốc của driver; lỗi DB báo bằng tên test + SQLSTATE (SEC-17, GIT-51). `apps/web` không giữ secret nào (SEC-98). Cưỡng chế: `.gitignore`, `secrets-scan`, guard khởi động từng service (SEC-18), deny trong `.claude/settings.json`.
9. **Code không qua review của người chỉ chạy trong `sandbox/`.** Không `exec`/`eval`/`compile` trên chuỗi từ DB, YAML, upload hay output LLM (ARCH-30, ARCH-31). Ngoại lệ tạm cho template ở CI và máy dev: [ADR-0057](docs/adr/0057-template-code-outside-the-sandbox.md).
10. **Không ghi công AI** ở commit, PR, code, tài liệu (ADR-0038). Cưỡng chế: `attribution` rỗng trong `.claude/settings.json`, hook và job `commit-msg`.

## 4. Việc cần founder duyệt trước

Dừng và hỏi founder (GIT-50) trước khi: thêm/bỏ/đổi phiên bản dependency (`pnpm add`, `uv add`, sửa lockfile); gọi LLM/OCR thật (eval, thử prompt, script); áp migration lên DB nào ngoài container PG17 tạm; chạy `docker` trên VPS; tag, deploy, force-push hay push thẳng vào `main`. Agent được push nhánh làm việc của mình (ADR-0039) và tự merge khi CI xanh, đã qua review đúng mức rủi ro của PR, PR không nới rào kiểm tra và không chứa quyết định hay việc chưa duyệt (GIT-24, GIT-25; [ADR-0042](docs/adr/0042-agent-may-merge.md), [ADR-0046](docs/adr/0046-agent-may-merge-security.md), [ADR-0062](docs/adr/0062-review-by-risk.md)); PR khác thì dừng chờ founder. Điểm còn mở khác thì điều phối chốt phương án an toàn, đổi lại được, rồi báo founder ([ADR-0063](docs/adr/0063-coordinator-settles-open-points.md)). Eval thật cần phiếu chi phí (agent, version, model, split, n, chi phí kỳ vọng và worst-case, trần `--max-total-usd`) và chờ founder đồng ý (AI-120).

## 5. Nhận việc

1. Lấy task kế tiếp chưa làm của lát đang làm, theo mục "Thứ tự theo tính năng" trong [docs/plan/p0-backlog.md](docs/plan/p0-backlog.md).
2. Đọc spec module của task (`docs/specs/p0/Mxx-*.md`): mục 4 (R-…), 6, 7, 9 (AC-…), 11 (K-…), 12 (T-…). Đọc chuẩn mà spec trỏ tới; không nạp cả `de-toan/thiet-ke-he-thong.md` vào context, chỉ đọc mục được trích.
3. Làm theo skill `implement-task` (`.claude/skills/implement-task/`): nhánh `<type>/<mxx>-<slug>`, test đỏ trước, sửa nhỏ, chạy cổng, tự review theo [docs/standards/definition-of-done.md](docs/standards/definition-of-done.md).
4. Chỉ sửa file/thư mục mà task liệt kê. Việc phát hiện thêm thì ghi thành task mới hoặc `K-…`, không làm luôn (DOD-U-03).
5. Kết thúc bằng báo cáo cuối việc (mục 7). Mâu thuẫn giữa spec và chuẩn: dừng, ghi vào mục "Câu hỏi mở" của spec, hỏi founder.

### Skill của dự án

Bản gốc ở `.claude/skills/<tên>/SKILL.md`. `.agents/skills/` là liên kết tới đó, để Codex và công cụ khác tìm thấy. Codex chỉ được cho biết tên skill, nên trước khi sửa file hãy tra bảng này và đọc hết `SKILL.md` của mọi dòng khớp.

| Khi | Đọc skill |
|---|---|
| Được giao một task `T-…` | `implement-task` |
| Đề bài có Task ID và Dispatch ID (worker Orca) | `work-as-orca-worker` |
| Sửa `apps/api/src/modules/**`, `packages/contracts/openapi/**` | `add-api-endpoint` |
| Sửa thứ người dùng thấy ở `apps/web/src/**` | `build-web-screen` |
| Sửa bảng, policy, GRANT, trigger, hàm SQL | `db-migration` |
| Sửa `content/templates/**` | `add-question-template` |
| Sửa `agents/**`, route model | `add-or-change-agent` |
| Đổi nội dung file xuất: OMML, SVG, DOCX, PDF | `export-format-change` |
| Code đã xanh, sắp push | `find-failure-cases-before-review` |

Thêm skill: viết ở `.claude/skills/`, tạo liên kết cùng tên trong `.agents/skills/`, thêm một dòng vào bảng. Skill dựa vào lệnh riêng của Claude Code (`rls-pii-review`) không có liên kết.

## 6. Làm việc với worker

- Mọi worker, dùng công cụ hay model nào, làm dưới quyền điều phối và theo đủ file này, `docs/standards/` và các ADR; skill hay thói quen riêng của công cụ không thay được các quy tắc đó. Điểm còn mở, chưa rõ hay trái quy tắc thì hỏi điều phối, không tự chốt; worker không tự merge.
- Điều phối đọc cả diff của mọi PR và tự review PR mức thấp (tài liệu, test, chỉnh nhỏ màn hình). Với mức vừa và cao, điều phối giao một worker Codex khác tác giả review ở chế độ chỉ đọc, không dùng subagent Claude. Với mức cao (đăng nhập, quyền, đề khóa, thanh toán, cấu trúc database), điều phối còn tự review đầy đủ theo GIT-26 ([ADR-0062](docs/adr/0062-review-by-risk.md), [ADR-0069](docs/adr/0069-review-with-codex-workers.md)). Reviewer không chạy lại bộ test mà CI đã chạy.
- Mỗi task giao cho worker ghi rõ đường dẫn được sửa. Worker chỉ sửa trong danh sách đó.
- Một vòng review. Chỉ finding BLOCKING hay MAJOR mới được reviewer tìm ra nó xem lại phần sửa, tối đa 3 lần; vẫn còn thì dừng và báo founder (GIT-29).
- Từ tối 2026-12-28, founder cho chạy tối đa 4 worker Codex song song trên WSL2 (6 GB). Worker thứ ba và thứ tư chỉ làm việc nhẹ ở web hoặc tài liệu. Reviewer chỉ đọc tính riêng, mỗi lúc chỉ một reviewer chạy bộ test DB đầy đủ.
- Chạy test có mục tiêu, không chạy cả suite cho mỗi thay đổi nhỏ. Không để watcher hay dev server chạy lâu; không `docker build` song song; bench và mutation nhiều seed chạy lần lượt.
- Output dài (log test, diff lớn) thì ghi ra file tạm rồi đọc, để không bị cắt mất nội dung.

## 7. Báo cáo cuối việc

Mọi task kết thúc bằng đúng một mẫu `COMPLETION REPORT` / `INCOMPLETE REPORT`; review kết thúc bằng `REVIEW: PASS` / `REVIEW: CHANGES REQUESTED` với finding `BLOCKING` / `MAJOR` / `MINOR` kèm `file:line`. Mẫu đầy đủ và quy tắc ở [docs/standards/git-and-review.md §8](docs/standards/git-and-review.md); không chép lại ở đây. Các dòng bắt buộc: Task, Scope, Changes, Evidence (lệnh đã chạy + kết quả), Cổng (Q0-Q3), Findings, Không kiểm được, Rủi ro, **Chi phí AI** (USD thật từ `ai_call`, hoặc 0), **Dữ liệu ra ngoài VN** (không / có: vendor, loại dữ liệu). Báo cáo không chứa secret, DSN, PII hay nội dung đề thật.

## 8. Tài liệu cần đọc theo loại việc

| Việc | Đọc |
|---|---|
| Mọi việc | [docs/standards/architecture.md](docs/standards/architecture.md), [definition-of-done.md](docs/standards/definition-of-done.md), [git-and-review.md](docs/standards/git-and-review.md) |
| Code TS (`apps/*`, `workers/export`) | [coding-typescript.md](docs/standards/coding-typescript.md) |
| Màn hình (`apps/web`, trang `apps/api` render) | [ui-patterns.md](docs/standards/ui-patterns.md) |
| Code Python (`workers/py`, `sandbox`, `content`, `eval`, `ops`) | [coding-python.md](docs/standards/coding-python.md) |
| Migration, RLS, role | [database.md](docs/standards/database.md), [security-privacy.md](docs/standards/security-privacy.md) |
| Agent, prompt, route model, eval | [ai-llm.md](docs/standards/ai-llm.md), [testing.md](docs/standards/testing.md) |
| Log, cảnh báo, ops | [observability.md](docs/standards/observability.md), [docs/runbooks/](docs/runbooks/) |
| Thuật ngữ | [docs/glossary.md](docs/glossary.md) |

Mục lục đầy đủ và thứ tự đọc: [docs/README.md](docs/README.md). Thứ tự ưu tiên khi nguồn mâu thuẫn: ADR `accepted` > `de-toan/p0/dac-ta-p0.md` > `de-toan/thiet-ke-he-thong.md` > tài liệu khác trong `de-toan/` ([ADR-0001](docs/adr/0001-record-architecture-decisions.md)).

## 9. Khi nào viết ADR

Viết `docs/adr/NNNN-slug.md` theo [ADR-0001](docs/adr/0001-record-architecture-decisions.md) và cập nhật [docs/adr/README.md](docs/adr/README.md) trong cùng PR khi:

- đổi một quyết định đã `accepted` (ADR cũ chuyển `superseded`, hoặc ghi "một phần cập nhật bởi ADR-NNNN");
- đổi một quy tắc MUST/MUST NOT trong `docs/standards/` (ví dụ ARCH-01..ARCH-123);
- thêm thứ trong danh sách cấm ARCH-02 (broker, cache, microservice, LLM tự host…), thêm runtime, ngôn ngữ hay dịch vụ ngoài;
- thêm luồng dữ liệu ra nước ngoài hoặc vendor mới (kèm nhãn `legal`, SEC-100);
- chốt một mục "**Đề xuất – cần chốt**" có ảnh hưởng tới nhiều module.

Mục "Đề xuất – cần chốt": subagent và worker không tự chọn; điều phối chốt theo [ADR-0063](docs/adr/0063-coordinator-settles-open-points.md), còn các việc nêu ở mục 2 của ADR đó thì hỏi founder.

## 10. Known issues

- Sổ đăng ký: [docs/known-issues.md](docs/known-issues.md), ID `K-NNN`, trạng thái `open` / `resolved` / `wontfix`.
- Task sửa một K ghi ID đó trong mô tả task, commit (`Refs:`) và PR. K chỉ chuyển `resolved` trong PR có test hoặc lệnh kiểm chứng được nêu ở mục "Kiểm chứng" của K, và PR đó đã merge.
- Phát hiện lỗi mới ngoài phạm vi task: thêm `K-…` mới (mức, module, bằng chứng `file:line`, yêu cầu sửa, kiểm chứng), không sửa luôn.
- `wontfix` cần lý do và ADR. Test bị `skip`/`xfail` phải trỏ tới một `K-…` hoặc `T-…`.

## 11. Tài khoản test

Khi Better Auth chạy được (M02), script seed tạo 4 tài khoản ở 2 org: org A editor, org A viewer, org B editor, org B viewer (TEST-146). Credentials lưu ở `.git/agent-runtime/test-accounts.json`, quyền 0600, không bao giờ commit, không in ra log. Không có đường bypass auth trong code, kể cả cho test (SEC-99).
