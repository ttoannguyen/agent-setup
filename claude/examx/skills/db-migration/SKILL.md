---
name: db-migration
description: >-
  Thêm hoặc sửa bảng, cột, index, policy RLS, GRANT, trigger, hàm SECURITY DEFINER
  của examx bằng migration Drizzle + custom SQL trong packages/db/migrations: org_id,
  FK ghép (id, org_id), ENABLE + FORCE RLS, policy theo lệnh, GRANT theo role/cột,
  grants.yaml, test RLS dương và âm trên PG17, expand/migrate/contract, rollback.
  Trigger: "thêm bảng", "sửa bảng", "thêm cột", "viết migration", "sửa policy RLS",
  "cấp quyền cho role", "add a table", "alter table", "new migration", "add column",
  "change RLS policy", "grant", "drizzle migration", "schema change".
---

# db-migration

Đường dẫn tính từ gốc repo. Nguồn quy tắc là `docs/standards/database.md` (mã `DB-xx`). Skill này chỉ nêu thứ tự làm và những chỗ hay sai. Khi skill và chuẩn khác nhau, theo chuẩn.

## 0. Trước khi viết

1. Task (`T-…`) phải nêu migration, và mục 6 của spec module phải mô tả bảng/cột. Chưa có thì sửa spec trước (skill `spec-writing`).
2. Tên bảng và cột lấy theo `de-toan/p0/db/schema.sql`. Bảng chưa có ở đó thì spec phải ghi là "bảng mới".
3. Phân loại thay đổi:
   - **Không phá tương thích** (bảng mới, cột nullable, policy/GRANT chặt hơn): một migration.
   - **Phá tương thích** (đổi tên, đổi kiểu, bỏ cột, thêm `NOT NULL` cho cột đã có dữ liệu): chia **expand → migrate → verify → contract**, mỗi bước một PR và một deploy (`database.md` §12.4). Bước contract phải có backup thành công trong 24 giờ trước deploy (DB-85).
   - Chưa có dữ liệu thật (trước khách hàng đầu tiên) thì được gộp bước, và ghi `phase: expand+contract (pre-data)` (DB-87).
4. Chỉ áp migration lên **container PG17 tạm**. Áp lên staging, production hay DB trên VPS phải có founder duyệt trước (DB-90, GIT-50).
5. Không bao giờ in `DATABASE_URL`, DSN hay message lỗi gốc của driver. Báo lỗi bằng tên test + SQLSTATE (DB-99, SEC-17).

## 1. Tạo file

- Bảng, cột, index: sửa Drizzle schema ở `packages/db/src/schema/*.ts`, rồi chạy `pnpm --filter db generate`.
- RLS, policy, GRANT, trigger, hàm, partition: viết trong migration custom SQL (`drizzle-kit generate --custom`, gọi qua script của `packages/db`). Không dùng `pgPolicy`/`pgRole` của Drizzle (DB-75).
- Tên file `packages/db/migrations/NNNN_slug.sql`, slug kebab-case ASCII.
- **Không sửa migration đã merge vào `main`**. Muốn sửa sai thì viết migration mới (DB-83).

## 2. Nội dung bắt buộc

Theo thứ tự trong file:

1. **Header** DB-78: `purpose`, `task`, `phase`, `tables` (kèm `mutable|immutable|append-only`), `rollback`, `verify`.
2. `SET ROLE app_owner;` … `RESET ROLE;` (DB-80). Đặt `--> statement-breakpoint` giữa các câu lệnh, không đặt bên trong `$$…$$` (DB-82). Câu lệnh không chạy được trong transaction thì để ở file riêng, ghi `-- non-transactional` (DB-79).
3. **Tenant** (DB-10..DB-14):
   - `org_id uuid NOT NULL` (không tạo biến thể tên mới);
   - `UNIQUE (id, org_id)` nếu bảng có bảng con;
   - FK sang bảng tenant khác là **FK ghép** `(x_id, org_id)`;
   - `ON DELETE CASCADE` từ `org`;
   - có index cho mọi cột FK (DB-100).

   Tham chiếu chéo org chỉ được dùng cho các cột trong bảng DB-13. Mỗi cột như vậy có comment `-- cross-org: <lý do>`, và `WITH CHECK` phải có `EXISTS` để kiểm dòng đích nhìn thấy được.
4. **RLS** (DB-30..DB-41):
   - `ENABLE` **và** `FORCE ROW LEVEL SECURITY`;
   - policy tách theo lệnh; `FOR UPDATE` luôn có `WITH CHECK`;
   - helper bọc `(SELECT app.current_org_id())`;
   - không `USING (true)` cho `app_web` (role của `apps/api`);
   - `USING (true)` cho role hệ thống phải kèm GRANT theo cột và comment;
   - dòng gắn với đề phải xét đề `locked` (DB-39, `security-privacy.md` §7);
   - view dùng `security_invoker = true`.

   Mẫu policy ở `database.md` §5.2.
5. **GRANT** (DB-20..DB-25):
   - ghi tường minh cho từng role (`app_web`, `auth_rw`, `app_worker`, `app_export`, `app_ops`);
   - `UPDATE` cấp theo cột;
   - không dùng `ON ALL TABLES`/`ON ALL FUNCTIONS`;
   - với hàm: `REVOKE EXECUTE … FROM PUBLIC` rồi `GRANT` từng role.
6. **Hàm SECURITY DEFINER** chỉ dùng cho ba việc ở DB-45:
   - `SET search_path = pg_catalog, pg_temp`;
   - gọi tên đầy đủ `app.`;
   - owner là role NOLOGIN;
   - không nhận `org_id`/`user_id` làm tham số để quyết định quyền (DB-46..DB-49).
7. **Bảng `immutable`/`append-only`**: chặn bằng cả GRANT theo cột **và** trigger (DB-57). Cột suy diễn (`canon_hash`, `credit_balance`, …) không cho `app_web` ghi (DB-58).
8. **Bảng job**: theo khuôn DB-60..DB-64. Người dùng chỉ được chuyển job sang `cancelled`.
9. **Credit**: không thêm đường ghi `delta_credits > 0` nào ngoài hàm gắn với `payment` đã `paid` (DB-67).
10. Bảng mới hoặc bảng có partition: hàm tạo partition phải bật RLS cho partition mới. Nếu cần cron thì thêm vào `ops_check` (DoD DOD-DB-10).

## 3. Cùng PR

- Sửa `packages/db/grants.yaml` theo quyền mới. Test so khớp phải khớp **tuyệt đối**, thừa quyền cũng fail (DB-97).
- Sửa mục 6 của spec module. Không viết tay bảng cột vào tài liệu, vì bảng cột sinh từ `pg_catalog` (DB-98).
- Cột thuộc lớp PII thì ghi lớp dữ liệu vào comment cột (SEC-06).
- Allowlist của catalog test (bảng không policy, cột chéo org, hàm `prosecdef`) chỉ được đổi khi có lý do ghi trong PR.

## 4. Test (PG17 tạm, marker `db`)

1. Viết test **trước**, chạy trên schema hiện tại và thấy chúng đỏ.
2. Đủ 10 ca của `database.md` §13.3 cho mỗi bảng mới hoặc policy đổi:
   - dương: đọc, ghi;
   - âm vai trò: viewer ghi được → phải bị chặn;
   - âm chéo org: đọc, insert, update/delete, FK trỏ sang org khác;
   - không có ngữ cảnh, hoặc ngữ cảnh giả;
   - role hệ thống ghi ngoài cột được GRANT;
   - embargo nếu dòng làm lộ trạng thái đề.
3. Kết nối bằng **role LOGIN thật**. Đặt ngữ cảnh bằng `set_config('app.org_id', …, true)` trong transaction, dùng helper chung của test DB. Không test quyền bằng superuser + `SET ROLE` (DB-93).
4. Khẳng định SQLSTATE cụ thể (ví dụ `42501`, `23503`, `23514`) **và** trạng thái dữ liệu sau thao tác. Với ca update/delete chéo org, kiểm lại bằng superuser rằng dữ liệu không đổi. Không chấp nhận `NotNullViolation`/`UniqueViolation` làm bằng chứng chặn quyền (DB-94).
5. Sửa một anti-pattern AP-xx thì test hồi quy phải có mã AP trong tên, ví dụ `test_ap01_share_link_cross_org_fk` (DB-95).
6. Migration áp được lên DB trống **và** lên DB đang ở migration trước có dữ liệu mẫu. Sau khi áp, bộ RLS vẫn xanh (TEST-68).
7. Lệnh:
   ```bash
   uv run --project packages/db/tests pytest -m db      # RLS, trigger, catalog, grants.yaml
   pnpm --filter db generate                            # cây sạch: không được sinh file mới (migration-check)
   ```
   Thư mục test DB theo M01 là `packages/db/tests/` (DB-91, founder chốt 2026-12-20).
8. Truy vấn mới trên bảng nóng phải có `EXPLAIN (ANALYZE, BUFFERS)`, chạy **bằng role app có ngữ cảnh RLS**, và dán vào PR (DB-101).

## 5. Rollback

- Drizzle không có migration down. Cách lùi ghi trong header (DB-86):
  - expand: `DROP` object mới;
  - migrate: chạy lại được, hoặc bỏ qua;
  - contract: không đảo ngược được, khôi phục từ backup theo `docs/runbooks/backup-restore.md`.
- Ưu tiên migration sửa tiến (forward fix) hơn khôi phục.
- Role hoặc GRANT mới phải còn sau backup/restore. Restore drill kiểm bằng role app, không chỉ đếm dòng (DOD-DB-09).

## 6. Kết thúc

- PR đánh dấu "Migration DB", ghi bước `expand|migrate|contract`. Gắn nhãn `security` khi đổi policy, role hay GRANT (DoD §2.5), rồi chạy skill `rls-pii-review`.
- Tự đi qua checklist `database.md` §16 và DOD-DB-01..13.
- Commit `feat(Mxx): …` hoặc `fix(Mxx): …`, footer `Refs: T-…`, `Fixes: K-…`. Không ghi công AI.
- Kết thúc bằng COMPLETION REPORT (`git-and-review.md` §8).

## Skill chung dùng kèm (nếu có trên máy)

| Skill | Dùng khi | Output phải có |
|---|---|---|
| `deprecation-and-migration` | Thay đổi phá tương thích | Kế hoạch expand/migrate/verify/contract trong PR. Ghi đè của examx: không có down migration; rollback = restore drill + forward fix; bỏ cột/enum ở deploy riêng; `CREATE INDEX CONCURRENTLY` ở migration không-transaction |
| `test-driven-development` | Bước 4 | Test RLS đỏ trên schema cũ trước khi viết policy |
| `doubt-driven-development` | Policy hoặc hàm SECURITY DEFINER mới | Bản review chéo (chỉ đưa ARTIFACT + CONTRACT) dán vào PR |
