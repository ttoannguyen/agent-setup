---
name: rls-pii-review
description: >-
  Review bảo mật riêng của examx trước khi merge: secret theo service, RLS và rò rỉ
  chéo org, lộ đề đang khóa (embargo), PII ra vendor nước ngoài, sandbox, webhook
  thanh toán, auth/OTP/share link/upload; cộng cách viết test âm chứng minh lỗ đã
  bịt. Dùng cho mọi PR có nhãn security hoặc chạm policy, GRANT, auth, share link,
  webhook, secret, sandbox, đường dữ liệu tới vendor. Tên khác với lệnh
  /security-review có sẵn (skill này chạy lệnh đó trước). Trigger: "review bảo mật",
  "kiểm RLS", "kiểm rò rỉ giữa org", "kiểm PII", "review PR security",
  "viết test âm", "RLS review", "cross-org leak check", "PII review",
  "pre-merge security checklist", "negative tests for RLS".
---

# rls-pii-review

Đường dẫn tính từ gốc repo. Quy tắc gốc nằm ở:
- `docs/standards/security-privacy.md` (`SEC-xx`, `LEG-xx`; checklist §14);
- `docs/standards/database.md` (`DB-xx`, anti-pattern AP-01..AP-19; checklist §16);
- `docs/standards/git-and-review.md` GIT-25..GIT-29.

Skill này gồm hai phần:
- **Phần A** là review, chỉ đọc. Kết quả là một báo cáo REVIEW.
- **Phần B** là cách viết test âm. Người viết code dùng phần này, hoặc reviewer dùng để chỉ ra test còn thiếu.

## Phần A: review trước merge

### A0. Chuẩn bị

1. Cần git để có diff (GIT-08). Lấy phạm vi review: `git diff origin/main...HEAD --stat` và diff đầy đủ.
2. Xác định các vùng bị chạm theo danh sách DoD §2.5:
   - policy, role, GRANT;
   - auth, session, OTP;
   - share link;
   - webhook, credit, ledger;
   - secret, env;
   - vendor ngoài;
   - sandbox;
   - parse upload;
   - `audit_log`;
   - backup/restore;
   - Caddy.
3. Không in secret, DSN hay message lỗi driver trong lúc review (SEC-17).

### A1. Ba lượt review, theo thứ tự (GIT-27)

1. Chạy lệnh có sẵn `/security-review` trên diff. Lượt này bắt lỗi chung kiểu OWASP.
2. Đi checklist examx ở A2 dưới đây, từng mục, ghi `ok`, `finding` hoặc `N/A`.
3. Gọi subagent chỉ đọc `security-reviewer` (`.claude/agents/`). Chỉ đưa cho nó diff và các chuẩn liên quan, không đưa lời giải thích của tác giả.

### A2. Checklist examx

**Secret và cấu hình**
- [ ] Biến mới chỉ cấp cho đúng service theo bảng SEC-11. `web` (`apps/web`) không có secret nào (SEC-98). Không có `env_file` dùng chung (SEC-10).
- [ ] Guard khởi động SEC-18 vẫn từ chối biến không thuộc service. Có unit test.
- [ ] Không có secret trong code, fixture, log, commit. Không có lệnh hay script nào in `DATABASE_URL` (SEC-13, SEC-17).

**RLS và chéo org**
- [ ] Mọi truy vấn domain chạy trong `OrgTxInterceptor`/`withOrgTx` (api) hoặc `org_tx` (worker). `org_id`/`user_id` lấy từ session hoặc từ dòng job, không từ body/query (DB-33, SEC-92).
- [ ] Bảng/policy mới:
  - [ ] FORCE RLS;
  - [ ] policy tách theo lệnh, `UPDATE` có `WITH CHECK`;
  - [ ] FK ghép `(id, org_id)`; cột chéo org có `EXISTS`;
  - [ ] không `USING (true)` cho `app_web`;
  - [ ] GRANT theo cột cho role hệ thống;
  - [ ] `grants.yaml` khớp (DB-12, DB-13, DB-30..DB-37, DB-97).
- [ ] Không có đường tự cộng credit, tự đánh dấu template qua gate, hay đổi trạng thái job tùy ý (SEC-22; AP-03..AP-07).
- [ ] Hàm SECURITY DEFINER đúng DB-45..DB-51. `set_config(..., false)` không xuất hiện (AP-13).

**Embargo đề chưa thi**
- [ ] Đường đọc mới (bảng, endpoint, tìm kiếm, thống kê, cache) không cho người khác ngoài người tạo và owner thấy thành phần hay file của đề `locked` trước `release_at` (SEC-50, DB-39).
- [ ] Share link: không tạo được cho đề đang khóa. Resolver kiểm hạn, thu hồi, cùng org và khóa **tại thời điểm truy cập**. Không trả `storage_key` (SEC-51, SEC-52).
- [ ] Token lưu `sha256`, ≥ 128 bit, không lọt vào log (SEC-53). File giao cho người dùng có watermark (SEC-54).

**PII và vendor**
- [ ] Mọi lời gọi LLM/OCR qua `ai.run`, có `pii_check`. Tôn trọng `confidential`, `confidential_mode`, `consent_shared` (SEC-30, SEC-34, SEC-35, AI-70..AI-75).
- [ ] Không đưa email, tên, SĐT, IP, cổng, user agent, header đề, tên file, `org_id` thô vào prompt hay metadata gửi vendor (SEC-31, SEC-32).
- [ ] Không thêm dịch vụ nước ngoài nhận PII. Nếu có thì phải có ADR và cập nhật bảng LEG (SEC-36, SEC-37, SEC-100).
- [ ] Log và GlitchTip không chứa PII hay nội dung đề (`observability.md`).

**Sandbox**
- [ ] Không có `exec`/`eval`/`compile` trên code do LLM hay người dùng viết ngoài `sandbox/` (SEC-60, ARCH-31).
- [ ] Cấu hình container không bị nới: `network_mode: none`, `read_only`, `cap_drop`, giới hạn CPU/RAM (SEC-61). AST lint không được coi là ranh giới bảo mật (SEC-62).

**Webhook, auth, upload**
- [ ] Webhook (ở `apps/api`):
  - [ ] kiểm chữ ký bằng so sánh thời gian hằng **trước mọi ghi DB**;
  - [ ] tìm `payment` theo `(provider, order_code)` và khớp `amount_vnd`;
  - [ ] idempotent;
  - [ ] cộng credit chỉ qua hàm SECURITY DEFINER gắn với `payment` đã `paid` (SEC-70..SEC-72, DB-67).
- [ ] Route `@Public()` có lý do. Không có đường bypass auth "cho test" (SEC-99). Production không bật CORS; request đổi trạng thái kiểm Origin/CSRF (SEC-90).
- [ ] Upload: kiểm magic bytes, giới hạn kích thước sau giải nén, XXE tắt; tên file không dùng làm `storage_key` (SEC-93).
- [ ] Endpoint tốn tiền hoặc dễ bị dò có rate limit (SEC-80..SEC-82). Hành động cần audit có ghi `audit_log` (DB-74, LEG-08).

**Pháp lý**
- [ ] Task chạm dòng LEG-xx nào thì PR ghi mã đó. Câu hỏi pháp lý ghi "hỏi luật sư", không tự kết luận.

### A3. Báo cáo

- Dùng mẫu **REVIEW: PASS | CHANGES REQUESTED** ở `git-and-review.md` §8.
- Mỗi finding gồm:
  - mức (BLOCKING/MAJOR/MINOR);
  - `file:line`;
  - **kịch bản khai thác cụ thể**: ai, làm gì, lấy được gì;
  - cách sửa;
  - tên test âm cần có.
- Mọi lỗ chéo org, lộ đề khóa, PII ra ngoài VN, secret sai service đều là BLOCKING (GIT-28: vi phạm MUST).
- Agent chỉ merge PR `security` khi review này `PASS`; commit sửa sau đó theo GIT-25 và GIT-29 (ADR-0046, ADR-0062).

## Phần B: viết test âm

Nguyên tắc chung:
- Test âm phải **đỏ trên code hoặc schema cũ** và xanh sau khi sửa.
- Bỏ thay đổi đi thì test phải đỏ lại (DOD-U-11, TEST-64).

**RLS và quyền (PG17 tạm, marker `db`)**
1. Seed: org P, A, B; `A_owner`, `A_editor`, `A_viewer`, `A_viewer_export`, `B_owner`, `outsider` (DB-92).
2. Kết nối bằng **role LOGIN thật** của service: `app_web` cho `apps/api`, `auth_rw`, `app_worker`, `app_export`, `app_ops`. Mở transaction, đặt ngữ cảnh bằng `set_config('app.org_id', …, true)` và `set_config('app.user_id', …, true)` qua helper chung của test DB. Không dùng superuser + `SET ROLE` (DB-93). Superuser chỉ dùng để dựng dữ liệu và kiểm lại trạng thái.
3. Phủ đủ 10 ca của `database.md` §13.3. Bốn ca hay bị quên:
   - org A insert dòng trỏ tới dòng của org B (FK ghép hoặc `WITH CHECK`);
   - transaction không có ngữ cảnh;
   - ngữ cảnh là org mà user không là thành viên;
   - role hệ thống update cột ngoài GRANT.
4. Khẳng định **SQLSTATE cụ thể** và trạng thái sau thao tác:
   - insert bị chặn → `42501`;
   - đọc → 0 dòng;
   - update/delete chéo org → 0 dòng bị ảnh hưởng, và kiểm lại bằng superuser rằng dữ liệu không đổi.

   Không assert luôn đúng (`n >= 0`). Không nhận `NotNullViolation`/`UniqueViolation` làm bằng chứng. Không để test pass nhờ trigger nghiệp vụ raise lỗi (DB-94, AP-15).
5. Tên test chứa mã anti-pattern hoặc K: `test_ap02_viewer_cannot_read_locked_item_usage`, `test_k005_editor_cannot_forge_gate` (DB-95).

**Embargo** (SEC-57)
- Dữ liệu: đề `locked`, `release_at` ở tương lai.
- `A_viewer`, `A_viewer_export`, `A_editor` (không phải người tạo) đọc 0 dòng ở mọi bảng trong bảng SEC-50.
- Resolver share link trả "không tìm thấy".
- Đặt `release_at` về quá khứ thì các đường đọc mở lại đúng theo quyền.

**Endpoint `apps/api`** (TEST-76, DOD-API-03)
- e2e trên PG17 có các ca: thiếu session → 401; thiếu quyền → 403; tài nguyên org khác → 404; input sai → 400; response khớp schema OpenAPI.

**Webhook**
- Chữ ký sai → 4xx, không có dòng nào được ghi.
- Cùng webhook gửi hai lần → đúng một dòng `usage_ledger`.
- Số tiền lệch hoặc `order_code` lạ → từ chối (testing.md §14).

**PII và vendor**
- Với vendor giả: input chứa PII mẫu (email, SĐT, "Họ tên:", "SBD:") thì `ai.run` cắt được hoặc trả `outcome='pii_blocked'`, không gửi request, có `pii_check` (DOD-AI-08, AI-71).
- `source_document.confidential=true` → 0 dòng `ai_call`.

**Sandbox** (R-M07-25, SEC-65)
- Trên container thật, các thử sau đều phải thất bại với lỗi có tên:
  - `sp.__builtins__['__import__']('os')`;
  - `open('/etc/passwd')`;
  - mở socket;
  - `__subclasses__`;
  - vòng lặp vô hạn;
  - cấp phát 1 GB.

**Secret**
- Unit test cho guard SEC-18: mỗi service từ chối khởi động khi có biến cấm.
- Script CI kiểm `docker compose config` theo SEC-12.

## Skill chung dùng kèm (nếu có trên máy)

| Skill | Dùng khi | Output phải có |
|---|---|---|
| `security-and-hardening` | Lượt OWASP chung, dependency, upload | Finding gộp vào báo cáo REVIEW, có `file:line` |
| `doubt-driven-development` | Policy, hàm SECURITY DEFINER hay guard mới | Bản review chéo: chỉ đưa ARTIFACT + CONTRACT. Dán vào PR |
