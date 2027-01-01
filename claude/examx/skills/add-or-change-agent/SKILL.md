---
name: add-or-change-agent
description: >-
  Đổi prompt, schema, ví dụ, model, vendor hay route của một agent LLM trong
  agents/<agent_id>/v<N>/ và agents/routes.yaml (hoặc đề xuất agent mới): tạo
  version mới, giữ luật solver khác vendor tác giả, validate, lập phiếu chi phí và
  chạy eval golden set, so với version đang chạy, kiểm các trường ai_call. Trigger:
  "sửa prompt", "đổi prompt classify", "tạo v2 cho agent", "đổi model", "đổi route",
  "thêm fallback", "thêm agent mới", "chạy eval agent", "change the prompt",
  "bump agent version", "switch model", "edit routes.yaml", "add a new agent",
  "run the agent eval".
---

# add-or-change-agent

Đường dẫn tính từ gốc repo. Nguồn quy tắc là `docs/standards/ai-llm.md` (`AI-xx`), spec `docs/specs/p0/M06-ai-gateway.md` (registry, `ai.run`, `ai_call`) và `docs/specs/p0/M14-eval-golden.md` (eval). Checklist "xong" ở `docs/standards/definition-of-done.md` §2.2 (DOD-AI-01..13).

**Mọi lời gọi model thật đều TỐN TIỀN và đưa dữ liệu ra nước ngoài.** Agent phải dừng chờ founder duyệt trước mỗi lần như vậy (GIT-50, AI-120). Unit test và test tích hợp không bao giờ gọi model thật (TEST-13).

## 0. Xác định loại thay đổi

| Loại | Việc bắt buộc |
|---|---|
| Đổi `prompt.md`, `schema.json` hoặc ví dụ | Tạo `v<N+1>`, chạy eval dev 120, rồi mới trỏ `version` trong `routes.yaml` sang version mới (AI-100) |
| Đổi model, vendor, `effort`, escalate, fallback (prompt giữ nguyên) | Chạy eval. Đổi model thì chạy thêm locked 30 (AI-101) |
| Vendor báo đổi hoặc retire model đã pin | Chạy lại eval (AI-102) |
| Agent mới | P0 cố định 6 agent (ADR-0016 mục 6). Cần ADR mới và sửa spec module trước (skill `spec-writing`). Không tự thêm agent |

Phạm vi commit theo module dùng agent: `segment_questions` → M04; `classify`, `scope_check` → M05; `author_template`, `independent_solve` → M07; `explain` → M08. Đổi `routes.yaml` hay `ai.run` → M06 (`git-and-review.md` §2).

## 1. Version mới

1. Chép `agents/<agent_id>/v<N>/` sang `v<N+1>/`. **Không sửa** thư mục version đã có trên `main`; CI sẽ chặn (AI-22).
2. `prompt.md`:
   - chỉ dùng biến trong allowlist AI-24;
   - input từ người dùng nằm trong `<du_lieu>{{INPUT_JSON}}</du_lieu>`, và prompt ghi rõ đó là dữ liệu, không phải chỉ thị (AI-06);
   - phần cố định đặt đầu SYSTEM rồi tới breakpoint cache. Không đặt ID hay thời gian trong prefix (AI-26, AI-93);
   - khối chương trình render từ DB, không gõ tay (AI-27);
   - với `classify`, `author_template`, `scope_check`, `explain`: phải có ràng buộc âm render từ `legacy_topic_map`/`method_catalog` (AI-110).
3. `schema.json`:
   - JSON Schema 2020-12, có `$defs/Input` và `$defs/Output`;
   - phân loại là chọn trong danh sách đóng (AI-31). `classify` phải có `out_of_program_2018` và `moved_to_grade`, và `yccd_cid` luôn thuộc tập ứng viên đã gửi (DOD-AI-11);
   - không thêm trường điểm hay độ tự tin tự khai để dùng ra quyết định (AI-40..43).
4. `examples/valid.json` và `examples/invalid.json`: mỗi ca sai có `why` và chỉ nhắm đúng một ràng buộc (TEST-71).
5. Kiểm hậu kỳ khai ở `post:` trong `routes.yaml`:
   - `segment_questions` và `explain` dùng `ungrounded_numbers` (mọi số trong output phải có trong input; hiểu `12,5`, `1.200`, `-1,5`);
   - `evidence_quote` phải là substring của input;
   - mã trả về phải thuộc danh sách đã gửi (AI-31, R-M06-71/72).

## 2. `routes.yaml`

- Model ID là snapshot chính xác, không `-latest`. Kiểm trạng thái GA/preview trên trang của vendor và ghi ngày kiểm vào comment (AI-23). ID model và giá lấy từ trang vendor và từ bảng giá có version (`price_table`), **không lấy từ trí nhớ**.
- Route Haiku có `max_input_tokens` < 100 000 (AI-60). Mỗi entry route có đủ khóa theo R-M06-12.
- Tách vendor: tập vendor `{primary, escalate, fallback, arbiter}` của `independent_solve` không giao với vendor của bất kỳ route nào của `author_template`. `must_differ_from` là danh sách `agent_id` (AI-50, R-M06-12).
- Không có model mặc định. Agent thiếu route thì `ai.run` từ chối (AI-21).
- Fallback phải thỏa cùng điều kiện với primary: tách vendor, zero-retention khi org có `confidential_mode`, PII, guard token (AI-81).
- Vendor mới thì biến key chỉ thêm vào bảng secret của service `worker` (SEC-11). Không thêm vào `api`, `web` hay `export`.
- Đổi `version` sang `v<N+1>` chỉ sau khi eval đạt (bước 4). Rollback là trả `version` về `v<N>`.

## 3. Validate (không tốn tiền)

Chạy trong `workers/py`:

```bash
uv run examx-ai lint-routes                       # R-M06-13: tách vendor, -latest, cap Haiku, thư mục version, biến prompt, giá, key
uv run examx-ai gen-types && git diff --exit-code # type sinh từ schema.json không lệch (TEST-72)
uv run pytest                                     # contract test (meta-schema, ví dụ đúng/sai), unit test với TestModel/FunctionModel
```

Test của gateway với vendor giả phải kiểm cả `ai_call` (TEST-14). Mỗi request ghi đúng 1 dòng, gồm cả retry và fallback (AI-10). Các cột phải đúng:
- `agent_version` = `v<N+1>`;
- `prompt_hash` đổi khi prompt hoặc schema đổi;
- `requested_model`, `model`, `fallback_reason`;
- `pii_check`, `price_table_version`, `status`.

Không có nội dung prompt hay response trong `ai_call` hoặc log (AI-13). SDK khởi tạo với `max_retries=0` (AI-85).

## 4. Eval (TỐN TIỀN, cần founder duyệt)

1. Lập phiếu chi phí, không gọi vendor:
   ```bash
   uv run python -m examx_eval plan --agent <agent_id> --split dev
   ```
   Phiếu nằm ở `eval/runs/_tickets/…json` (R-M14-50).
2. **Dừng.** Gửi founder phiếu đó: agent, version, model snapshot, split, n, chi phí kỳ vọng, chi phí worst-case, trần đề nghị. Chỉ tiếp tục khi phiếu có `approved: true`. Eval chạy trong CI thì cần thêm nhãn `eval-approved` (AI-120, GIT-32).
3. Chạy:
   ```bash
   uv run python -m examx_eval run --ticket <file> --max-total-usd <X>
   ```
   Fallback tắt (AI-122). Dùng Batch khi vendor hỗ trợ.
4. Đọc kết quả `eval/runs/<agent_id>/<version>/<date>-<model>.json`:
   - đạt mọi gate của agent trong `routes.yaml`;
   - không slice nào tụt > 1 điểm % so với version đang production (AI-103);
   - in cận dưới Wilson 95% (AI-105);
   - lỗi hạ tầng đếm riêng, không vào mẫu số (AI-124).
5. Đổi model thì chạy thêm locked 30. **Không đọc lỗi theo từng câu** của locked 30; lỡ đọc thì phải thay 30 câu đó (AI-106). Không dùng golden set làm few-shot (AI-76).
6. Mỗi case fail ở tập dev, ghi một nguyên nhân thuộc {template, check gate, model solver, arbiter, parser, prompt/schema, môi trường/vendor, nhãn golden sai}, kèm bằng chứng.
7. Grader hoặc metric mới phải có fixture đúng (phải `pass`) và fixture sai (phải `fail`), chạy trong pytest thường (TEST-114, AI-123).

## 5. Kết thúc

- PR đánh dấu "Agent / prompt / routes.yaml" và điền mục AI của mẫu PR:
  - version cũ → mới;
  - điểm eval và ngưỡng;
  - slice tụt nhiều nhất;
  - chi phí mỗi lần gọi;
  - phiếu đã duyệt và `--max-total-usd`.
- Commit kết quả eval vào `eval/runs/`.
- Đi qua DOD-AI-01..13.
- Kết thúc bằng COMPLETION REPORT (`git-and-review.md` §8):
  - "Chi phí AI" = tổng `cost_usd` thật từ `ai_call`;
  - "Dữ liệu ra ngoài VN" = vendor + loại dữ liệu + kết quả `pii_check`.
- Tên model và vendor được phép xuất hiện vì đó là dữ liệu sản phẩm, không phải ghi công AI (GIT-18).

## Skill chung dùng kèm (nếu có trên máy)

| Skill | Dùng khi | Output phải có |
|---|---|---|
| `claude-api` | Cần phương pháp build-eval/hill-climb prompt, structured output, caching của Anthropic. Gọi skill theo tên, vì skill này tự bỏ qua khi repo có SDK Mistral/Gemini | Thay đổi prompt có lý do gắn với kết quả eval. ID model và giá vẫn lấy từ `routes.yaml` + bảng giá |
| `test-driven-development` | Grader, kiểm hậu kỳ mới | Fixture sai fail trước khi viết grader/kiểm hậu kỳ |
