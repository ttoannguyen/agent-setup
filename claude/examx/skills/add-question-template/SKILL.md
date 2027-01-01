---
name: add-question-template
description: >-
  Viết hoặc sửa một template tham số trong content/templates (YAML, property check
  độc lập đọc đề đã render, seed biên, gate_mutants), chạy gate offline và V3,
  rồi đưa template tới verification_run, giáo viên duyệt và kích hoạt. Dùng cho mọi
  thay đổi ở content/templates/** và mọi việc tạo dạng bài sinh tự động mới.
  Trigger: "thêm template", "viết template mới", "sửa template", "thêm dạng bài",
  "viết check cho template", "thêm mutant", "seed biên", "add a question template",
  "new parametric template", "write a property check", "add mutants",
  "boundary seeds", "run the gate".
---

# add-question-template

Đường dẫn tính từ gốc repo. Quy trình gốc ở `de-toan/p0/dac-ta-p0.md §2.5`. Yêu cầu chi tiết ở `docs/specs/p0/M07-templates-gate.md` (R-M07-01..R-M07-96). Luật test ở `docs/standards/testing.md` §4 (TEST-20..TEST-54). Checklist "xong" ở `docs/standards/definition-of-done.md` §2.3 (DOD-TPL-01..11).

Sai đáp án là lỗi nặng nhất của sản phẩm (G4: 0 đáp án sai đã xác nhận). Mỗi bước dưới đây tồn tại vì prototype đã từng để lọt lỗi ở đúng chỗ đó: K-013, K-019, K-020, K-021, K-022.

## 0. Điều kiện trước

- `problem_type_id` ở trạng thái `allowed` và đã được giáo viên duyệt. Mọi method trong lời giải là `allowed` trong `method_catalog` (DOD-TPL-01, AI-113). Hiện cả 54 `problem_type` còn `draft_needs_teacher_review`. Vì vậy vẫn viết và gate offline được, nhưng **chưa kích hoạt được**. Ghi rõ điều này trong báo cáo.
- Một YCCĐ hay `problem_type` chỉ tính là "đã phủ" khi có template đã qua gate kiểm nó.
- Không chép văn bản SGK, sách tham khảo hay đề chưa thi vào YAML hay fixture (TEST-142). Chỉ lưu mã bài (`textbook_lessons`) và diễn đạt lại.

## 1. YAML

File `content/templates/<grade>/<template_id_lower>.yaml`. Trường theo R-M07-01, schema ở `packages/contracts/templates/template.schema.json`.

- `author_vendor`: vendor của công cụ đã viết solver và lời đề. Template viết bằng Claude Code thì ghi `anthropic` (AI-52 (c); M07 §8). Giá trị này quyết định V3 phải dùng vendor nào khác.
- Đổi bất kỳ trường nào ảnh hưởng tới item sinh ra (`params`, `param_constraints`, `solver`, `constraints`, `answer`, `distractors`, `statements`, `stem`, `solution`, `figure`) thì phải **bump `version`** (R-M07-04).
- Bảng số liệu chỉ khai ở một chỗ: `figure.kind='freq_table'`, không lặp lại trong `stem` (R-M07-03 (f), K-048).
- Mcq có ≥ 3 distractor `MC.*`. Distractor học sinh loại được ngay thì gắn `when`.
- Câu tf4 có 1-3 ý đúng ở **mọi** seed. Engine cưỡng chế luật này; property check cũng phải kiểm (DOD-TPL-06).
- Câu short theo luật làm tròn và định dạng của `dac-ta-p0.md §2.1` (R-M07-12).

## 2. Seed biên (`boundary_cases`)

- ≥ 2 ca, trong đó có ≥ 1 ca `accept`. Câu short có làm tròn thì thêm ≥ 1 ca `reject` sát ngưỡng với `expect_reason: rounding_boundary` hoặc `intermediate_rounding` (TEST-40).
- Tham số của seed biên phải nằm **trong miền** đã khai báo (TEST-41).
- Mọi ca `reject` có `expect_reason` là `id` của một constraint, hoặc là lý do của engine trong danh sách ở R-M07-03 (b). **Không** dùng `domain`.
- Phủ các vùng có nghĩa với template: Δ = 0, tham số âm, nghiệm trùng, mẫu triệt tiêu, biên miền xác định (TEST-42).

## 3. Property check (độc lập)

File `content/templates/checks/<template_id_lower>.py`, chữ ký `def check(item: CheckInput) -> list[CheckResult]` (R-M07-30).

1. Viết **khi chưa nhìn solver**. Làm trong phiên hoặc subagent riêng: chỉ đưa cho nó `stem`, `figure`, `qtype` và định dạng đáp án, không đưa khối `solver`. Template do LLM viết thì check phải do vendor khác viết (TEST-20). Ở P0, founder viết tay.
2. Chỉ đọc phần **đã render**: `qtype`, `stem`, `options`, `statements`, `answer_key`, `answer_accept`, `figure`. **Không** đọc `params`, `given`, `value`, `claim`, `solution`, `misconception_id` (TEST-22).
3. Mọi lựa chọn ngữ nghĩa phải parse từ text bằng helper `_text.py`/`_num.py`: hỏi đối tượng nào, điều kiện gì, đại lượng gì, làm tròn tới hàng nào, khoảng nào, chiều so sánh. Parse không được thì trả `CheckResult(ok=false, id='stem_unparsed')` (R-M07-31).
4. Tính bằng `fractions.Fraction`, phương pháp số (Horner, sai phân, Simpson, quét lưới, đếm đổi dấu) hoặc vét cạn. **Không** `sympy`, `solve`, giải tượng trưng (TEST-24).
5. Chỉ import trong allowlist: `math`, `fractions`, `decimal`, `re`, `itertools`, `statistics`, `_num`, `_text`. Không `importlib`, `__import__`, `exec`, `eval`, `getattr` với tên động (R-M07-32).
6. V4-lite: số liệu trên figure phải khớp số liệu parse từ stem, không so với `given` (TEST-25).

## 4. Mutant (`gate_mutants`)

File `content/templates/mutants/<template_id_lower>.yaml`, định dạng R-M07-60 (`id`, `description`, `kind`, `replacements`, `expect`).

- Có ≥ 1 mutant đặc thù của template (TEST-50). Đề có lựa chọn ngữ nghĩa (đối tượng hỏi, điều kiện, chữ số làm tròn) thì mutant phải đổi **đúng** lựa chọn đó. Ba mutant từng lọt ở prototype là mẫu: Bayes I/II, Bayes điều kiện chính phẩm, Phương sai đổi chỗ làm tròn (K-013).
- Viết mutant trước, chạy, thấy nó `survived` với check còn thiếu. Sau đó mới hoàn thiện check cho tới khi mutant thành `killed_by_check`.
- Giữ một mutant `equivalent` làm đối chứng. Nó phải `survived` (TEST-52).
- `harness_error` (exception, không tìm thấy chuỗi `from`, lỗi sandbox) **không** tính là đã bắt (TEST-51).
- Mutant chỉ bị bắt ở ít seed thì thêm seed biên nhắm vào nó. Ngưỡng `min_kill_seeds` = 10 (R-M07-62).
- Không xóa hay làm yếu mutant, không nới assertion hay dung sai để gate xanh (BLOCKING theo GIT-28).

## 5. Gate offline (cổng Q2)

Chạy trong `workers/py`:

```bash
uv run examx-templates lint                      # R-M07-03: miền seed biên, expect_reason, bảng lặp, file check/mutant
uv run pytest -m gate                            # 30 seed: V1 + KaTeX, property, V4-lite, seed biên, mutant
uv run examx-templates gate --seeds 300          # theo DOD-TPL-07
```

- Điều kiện đạt ở DOD-TPL-07 và R-M07-43. Gate fail thì đọc `gate_report`, sửa template hoặc check. Không sửa assertion.
- Engine phải tất định: cùng `(template_id, version, seed)` cho cùng sha256 (TEST-120).
- Solver chạy local chỉ được phép với template nằm trong git hoặc trong PR đang review, ở CI hoặc máy dev không có secret (ADR-0057). Code do `author_template` sinh ra chỉ chạy trong `sandbox/` (R-M07-24, SEC-60).

## 6. Golden sha256

- Ghi golden của các seed đã chọn, seed biên và verdict mutant bằng `uv run examx-templates record-goldens` (M07 §7.3; TEST-124 ghi tên module `examx.templates.record_goldens`, dùng lệnh nào có trong repo).
- Cập nhật golden trong **commit riêng**, message ghi lý do và ngày. Bump `version` cũng là commit riêng (TEST-126, DOD-TPL-11).

## 7. Review và PR

1. Chạy review đối kháng trên file check mới (xem bảng skill chung). Dán bản review vào PR.
2. Subagent `code-quality-reviewer` review diff.
3. Mở PR, đánh dấu loại "Template" (`git-and-review.md` §3.1), commit `feat(M07): add <template_id> template`. CI `template-gate` phải xanh.

## 8. Sau khi merge (không phải việc agent tự làm)

Agent chỉ chuẩn bị. Founder làm hoặc duyệt từng bước:

1. Deploy chạy `examx-templates sync`: nạp vào org `platform`, gắn `source_commit`, tạo job `gate_template` (R-M07-76).
2. V3 thật qua `ai.run("independent_solve")`, Batch, vendor khác `author_vendor`, ≥ 20 seed, có ≥ 1 seed biên, khớp 100% (DOD-TPL-08). Việc này **TỐN TIỀN**: lập phiếu chi phí bằng `uv run python -m examx_eval plan …` (M14 R-M14-50) và chờ founder duyệt trước khi chạy.
3. Kết quả gate và các dòng `verification_run` do **`app_worker`** ghi. Không ai ghi tay cột gate hay `verification_run`. Trigger `template_version_gate_guard` sẽ chặn (R-M07-50..52, K-005).
4. Giáo viên duyệt trên màn duyệt template và xác nhận từng seed bất đồng. Người duyệt khác người tạo (R-M07-53).
5. Owner kích hoạt qua `template_activate`. Trigger `template_active_guard` là lớp chặn cuối.

## Kết thúc

COMPLETION REPORT theo `docs/standards/git-and-review.md` §8. Ghi rõ:
- gate offline: số seed, số seed biên, `killed_by_check`/tổng mutant, và lệnh đã chạy;
- những bước ở mục 8 còn chờ;
- "Chi phí AI" (0 nếu chưa chạy V3 thật).

## Skill chung dùng kèm (nếu có trên máy)

| Skill | Dùng khi | Output phải có |
|---|---|---|
| `doubt-driven-development` | Check mới hoặc check sửa | Bản review chéo: chỉ đưa ARTIFACT (file check, stem mẫu) + CONTRACT (TEST-20..25), không đưa lời giải thích của tác giả. Dán vào PR |
| `test-driven-development` (Prove-It) | Bước 4 | Mutant `survived` trước, `killed_by_check` sau, kèm lệnh |
