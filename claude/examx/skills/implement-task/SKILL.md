---
name: implement-task
description: >-
  Quy trình đầu-cuối để làm MỘT task backlog T-Mxx-NN của examx: đọc spec và AC,
  xem known issue liên quan, viết test trước, code, chạy cổng Q0-Q3, cập nhật
  spec/backlog, commit đúng định dạng và kết thúc bằng COMPLETION REPORT. Dùng khi
  được giao một mã task. Trigger: "làm task T-M07-03", "implement T-…", "làm task
  tiếp theo trong backlog", "pick up the next task", "implement task", "code this
  backlog item", "bắt đầu task", "tiếp tục T-…".
---

# implement-task

Đường dẫn trong skill tính từ gốc repo. Skill này chỉ nói **thứ tự làm việc**. Quy tắc chi tiết nằm trong `docs/standards/` và spec module. Đọc các file đó, đừng làm theo trí nhớ.

## 0. Điều kiện trước

- Repo đã có git và CI (GIT-08 trong `docs/standards/git-and-review.md`). Nếu chưa có, và task không phải task dựng git/CI của M01, thì dừng lại và báo founder.
- Không sửa gì dưới `de-toan/` (GIT-16). Thư mục này chỉ để đọc.
- Không đọc nguyên `de-toan/thiet-ke-he-thong.md` hay `de-toan/p0/dac-ta-p0.md` vào context. Chỉ mở đúng mục mà spec trích (`§x.y`).

## 1. Xác định task

1. Tìm `T-Mxx-NN` trong `docs/plan/p0-backlog.md`. Đây là tracker duy nhất (thứ tự và trạng thái). Sau đó mở dòng của task ở mục 12 của `docs/specs/p0/Mxx-*.md`.
2. Ghi lại các cột: mô tả, phụ thuộc, thư mục/file dự kiến, DoD, số giờ.
3. Kiểm phụ thuộc. Mỗi `T-…` trong cột phụ thuộc phải đã merge. Task chia nhiều lát thì chỉ cần phần mà lát đang làm dùng tới đã merge (xem backlog). Nếu chưa, dừng và báo task nào đang chặn.
4. Phạm vi được sửa là cột "thư mục/file dự kiến", cộng test và tài liệu của chính task. Cần sửa ngoài phạm vi đó thì ghi vào báo cáo và hỏi founder, không tự mở rộng (DOD-U-03).
5. Task > 8 giờ hoặc mô tả không đủ để làm thì dừng. Đề xuất tách task bằng skill `spec-writing`.

## 2. Đọc đúng thứ cần đọc

Trong spec module, đọc:
- §1 (phạm vi);
- mọi `R-…` và `AC-…` mà task nhắm tới;
- §6 (bảng/cột, bất biến);
- §7 (hợp đồng);
- §8 (trường hợp biên);
- §11 (known issue);
- §13 (câu hỏi mở).

Sau đó đọc chuẩn theo loại thay đổi:

| Task chạm | Đọc thêm | Skill dự án |
|---|---|---|
| `packages/db/**`, policy, GRANT, trigger | `docs/standards/database.md` | `db-migration` |
| `content/templates/**`, engine, gate | `docs/standards/testing.md` §4, spec M07 | `add-question-template` |
| `agents/**`, `routes.yaml`, gateway `ai` | `docs/standards/ai-llm.md` | `add-or-change-agent` |
| `workers/export/**` | spec M10, `testing.md` §8 | `export-format-change` |
| Vùng bảo mật (DoD §2.5: auth, RLS, share link, webhook, secret, sandbox, upload, vendor) | `docs/standards/security-privacy.md` | `rls-pii-review` |
| Endpoint `apps/api` | `architecture.md` §2.2, §4.1; `coding-typescript.md` §7; DoD §2.8 | `add-api-endpoint` |
| Màn hình `apps/web` | `ui-patterns.md`; `architecture.md` §4.2; `coding-typescript.md` §8; DoD §2.8 | `build-web-screen` |
| Job type mới | `architecture.md` §5; DoD §2.6 | – |
| Code Python / TS | `coding-python.md` / `coding-typescript.md` | – |

Luôn đọc `docs/standards/definition-of-done.md` §0, §1 và mục §2 của từng loại thay đổi đang làm.

## 3. Known issue và quyết định còn mở

- Tìm `K-…` liên quan ở hai chỗ: spec §11, và `docs/known-issues.md` (tìm theo tên bảng, file hay hàm mà task chạm). Task sửa một K thì commit phải có footer `Fixes: K-NNN`.
- Gặp chỗ ghi **Đề xuất – cần chốt** mà task buộc phải chọn thì dừng và hỏi founder. Chỉ được làm theo phương án khuyến nghị khi spec module đã ghi là đã chốt (`security-privacy.md` §15).
- Task cần việc trong danh sách founder duyệt (GIT-50 ở `git-and-review.md` §7) thì dừng **trước** khi làm và xin duyệt. Danh sách gồm:
  - thêm, bỏ hay đổi bản dependency;
  - gọi LLM/OCR thật (TỐN TIỀN);
  - áp migration lên DB ngoài PG17 tạm;
  - chạy `docker` trên VPS;
  - tag, deploy, force-push, push thẳng vào `main`; merge PR chưa đủ điều kiện GIT-24.
- Không bao giờ in `DATABASE_URL`, connection string hay message lỗi gốc của driver. Lỗi DB thì báo bằng tên test + SQLSTATE (GIT-51, SEC-17).

## 4. Nhánh

Tạo nhánh `<type>/<mxx>-<slug>` từ `origin/main` mới nhất (GIT-03, GIT-05). Nếu chạy song song với agent khác thì dùng worktree riêng.

## 5. Test trước

1. Mỗi `AC-…` của task có cột "Kiểm bằng". Viết đúng test hay lệnh có tên ở cột đó: cùng file, cùng tên test.
2. Chạy test mới và **thấy nó đỏ** vì đúng lý do (TEST-11). Ghi lại lệnh và kết quả đỏ để đưa vào Evidence.
3. Test âm phải khẳng định đúng loại lỗi: SQLSTATE, tên constraint, mã lỗi ARCH-100. Không dùng `pytest.raises(Exception)` (TEST-05).
4. Test không gọi model thật. `ALLOW_MODEL_REQUESTS=False` đã đặt trong conftest; dùng `TestModel`/`FunctionModel` hoặc vendor giả (TEST-13). Fixture mô phỏng output code thật thì sinh bằng script đã commit, không sửa tay (TEST-15).
5. Test DB chạy trên PG17 tạm, dưới role LOGIN thật của service (TEST-61). Ma trận ca bắt buộc nằm ở `database.md` §13.3.

## 6. Code

- Làm theo lát mỏng. Mỗi lát xong thì chạy test của lát đó.
- Đặt code đúng thư mục module và đúng lớp: checklist cuối `docs/standards/architecture.md`. Import sang module khác chỉ qua `index.ts`/`api.py`.
- Better Auth, Drizzle, NestJS, Vite, Pydantic AI, TanStack Query có thể mới hơn dữ liệu huấn luyện của model. Đọc tài liệu chính thức của **bản đã pin trong lockfile** trước khi dùng API, rồi ghi link + phiên bản đã đọc vào PR.
- Không thêm dependency khi chưa có duyệt (§3). Không `exec`/`eval` dữ liệu (ARCH-31). Mọi lời gọi LLM/OCR đi qua `ai.run` (ARCH-32).
- Không nuốt lỗi. Không thêm `any`, `biome-ignore`, `# noqa`, `# type: ignore` khi không có lý do. Không `skip`/`xfail` khi không có `T-…`/`K-…` (GIT-28, GIT-33).

## 7. Chạy check

Chỉ chạy test liên quan trong lúc làm. Trước khi xin review, chạy đủ các cổng áp dụng cho task (DOD-Q-02):

```bash
# Q0, mọi task
pnpm biome ci . && pnpm -r lint && pnpm -r typecheck && pnpm -r test && node scripts/check-arch.mjs
# Q1, chạm DB (lệnh của project test DB theo M01)
uv run --project packages/db/tests pytest -m db
pnpm --filter api test:e2e          # khi chạm apps/api
# Q2, chạm template/engine/gate/export
uv run pytest -m gate               # trong workers/py
pnpm --filter @examx/export test    # khi chạm workers/export
# Q3, chạm agents: lint + contract; eval thật chỉ khi founder đã duyệt phiếu
uv run examx-ai lint-routes
```

- Lệnh nào chưa tồn tại (khung M01 chưa xong) thì ghi vào "Không kiểm được". Không được ghi là đã xanh.
- Golden sha256 đổi thì để trong **commit riêng**, message ghi lý do và ngày (TEST-126).
- Không chạy dev server hay watcher dài hạn. Không build docker song song. Bench và mutation nhiều seed thì chạy từng cái một.

## 8. Tài liệu

- Hành vi, endpoint, payload, bảng hay cột đổi thì sửa spec module trong cùng PR (DOD-U-30). Bảng mới ghi là "bảng mới".
- Có thuật ngữ mới thì thêm vào `docs/glossary.md`. Sửa xong một K thì đổi trạng thái K đó trong `docs/known-issues.md` (DOD-U-31, -32).
- Đi ngược một quy tắc trong `docs/standards/` hoặc một quyết định D… thì phải có ADR (DOD-U-33). Xem skill `spec-writing`.
- Cập nhật trạng thái task trong `docs/plan/p0-backlog.md` theo quy ước ở đầu file đó. Không đánh dấu xong khi PR chưa merge.

## 9. Review

0. Task có code: chạy skill `find-failure-cases-before-review` trước khi push.
1. Tự đi qua `definition-of-done.md` §1, §2 (các loại đã đánh dấu) và checklist `git-and-review.md` §4. Mục nào N/A thì ghi lý do.
2. Review theo mức rủi ro của PR (GIT-26, ADR-0062): thấp thì điều phối tự đọc cả diff; vừa thì một subagent chỉ đọc trong `.claude/agents/`; cao thì cả `code-quality-reviewer` và `security-reviewer`. Worker không tự gọi reviewer; worker Orca làm theo skill `work-as-orca-worker`.
3. **Một vòng** (GIT-29). Sửa xong thì đối chiếu từng finding. Có BLOCKING hay MAJOR thì reviewer đã tìm ra nó xem lại phần đổi, tối đa 3 lần; vẫn còn thì dừng và gửi INCOMPLETE REPORT.

## 10. Commit và kết thúc

- Tiêu đề commit theo GIT-10, ví dụ `feat(M07): port engine to examx.templates.engine`. Footer `Refs: T-…, R-…`, và `Fixes: K-NNN` nếu có.
- Không ghi công AI ở commit, PR, code hay tài liệu (GIT-18, ADR-0038). Hook `commit-msg` phải đang bật.
- Soạn mô tả PR theo mẫu `git-and-review.md` §3.1, trong đó có danh sách file đã đọc.
- Push nhánh làm việc lên `origin` (không force) và mở PR. Đủ điều kiện GIT-24 (CI xanh, review đúng mức, PR `security` thì thêm GIT-25, không có việc hay quyết định chưa duyệt) thì squash merge rồi kiểm CI trên `main`; nếu không thì dừng ở "đã push nhánh, sẵn sàng để founder review và merge". Không tag hay deploy (GIT-43, ADR-0039, ADR-0042).
- Kết thúc bằng **COMPLETION REPORT** hoặc **INCOMPLETE REPORT** theo mẫu `git-and-review.md` §8: nêu các AC đã pass, "Chi phí AI" (số thật từ `ai_call`, hoặc 0) và "Dữ liệu ra ngoài VN".

## Skill chung dùng kèm (nếu có trên máy)

| Skill | Dùng khi | Output phải có |
|---|---|---|
| `test-driven-development` | Bước 5 | Lệnh và kết quả đỏ trước khi sửa, ghi trong Evidence |
| `incremental-implementation` | Bước 6, task chạm > 1 file | Từng lát có test xanh trước khi sang lát sau |
| `debugging-and-error-recovery` | Test đỏ không rõ lý do, build hỏng | Nguyên nhân gốc ghi trong báo cáo, không sửa mò |
| `source-driven-development` | Dùng API của thư viện đã pin | Link tài liệu chính thức + phiên bản, ghi trong PR |
| `code-review-and-quality` | Bước 9, chạy trong subagent `code-quality-reviewer` | Báo cáo REVIEW theo §8 |
