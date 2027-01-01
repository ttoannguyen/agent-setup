---
name: add-api-endpoint
description: >-
  Thứ tự làm khi thêm hoặc đổi một endpoint của apps/api: hợp đồng OpenAPI trước,
  sinh client, test đỏ, controller, service, repo, rồi quyền, tranh nhau ghi và
  số đo. Dùng cho mọi thay đổi ở apps/api/src/modules/** hoặc
  packages/contracts/openapi/**. Trigger: "thêm endpoint", "sửa API", "thêm mã
  lỗi", "đổi response", "add an endpoint", "new route", "change the contract".
---

# add-api-endpoint

Dùng cùng `implement-task`: skill đó lo nhánh, cổng và PR. Skill này chỉ nói thứ tự làm một endpoint. Quy tắc: [apps/api/AGENTS.md](../../../apps/api/AGENTS.md), [coding-typescript.md](../../../docs/standards/coding-typescript.md) §5 đến §7, [database.md](../../../docs/standards/database.md).

## 1. Chốt hành vi trước khi viết

Viết vào mục 7 của spec module, cho từng endpoint:

- ai gọi được (vai trò), và người không được phép nhận gì;
- thứ không thấy được thì trả **giống hệt** id không tồn tại (thường là 404);
- mọi mã lỗi, kèm câu tiếng Việt và thứ tự ưu tiên khi có hai lỗi cùng lúc;
- giới hạn: số phần tử, độ dài, cỡ body (mặc định 16 KB);
- gọi lại lần hai thì sao; hai người gọi cùng lúc thì sao.

Điểm nào spec chưa nói: điểm đổi lại được thì hỏi điều phối trong một câu, kèm đề nghị của bạn. Cần quyền database mới hay migration thì dừng và hỏi (skill `db-migration`).

## 2. Hợp đồng

1. Sửa `packages/contracts/openapi/<module>.yaml`, và `$ref` trong `api-v1.yaml` nếu là đường dẫn mới. Mỗi mã lỗi có ví dụ.
2. `pnpm contracts:gen`, rồi `pnpm contracts:check`. NEVER sửa tay file trong `packages/contracts/gen/`.
3. Thêm dòng vào bảng `CONTRACT` và ca 401 trong `apps/api/test/app.e2e-spec.ts`.

## 3. Test đỏ

Trong `<việc>.db-spec.ts` của module, chạy với PG17 tạm. Ít nhất:

- đường đúng; viewer; tổ chức khác; kho riêng của đồng nghiệp; đề đang khóa (nếu chạm tới đề);
- từng mã lỗi trong hợp đồng;
- đúng giới hạn và quá giới hạn một đơn vị;
- hai request cùng lúc, theo cả hai thứ tự;
- một phần tử sai trong nhiều phần tử đúng: không ghi gì, hoặc ghi đúng như spec nói.

## 4. Code

- Đầu vào kiểm ở `<module>-input.ts`; luật nghiệp vụ thuần ở file riêng không chạm DB, có `*.spec.ts`; truy vấn ở `*.repo.ts`; service nối chúng lại.
- `org_id` và user lấy từ ngữ cảnh, NEVER từ request (ARCH-42).
- Ghi vào thứ có nhiều đường ghi: dùng lại cơ chế lấy lượt và khóa mà module đang có. Tìm mọi đường ghi khác vào cùng dữ liệu. Mẫu trong `apps/api/src/modules/exam/`: `turn.ts` (`takeTurn`: 404, 403, rồi lấy lượt) và `send-again.ts` (chờ lâu quá thì mời gửi lại).
- Endpoint gộp nhiều việc (hàng loạt) gọi lại đúng hàm của endpoint đơn. Không chép luật ra bản thứ hai.
- Truy vấn có thể chậm: trả 422 có câu nói rõ dữ liệu cũ còn nguyên, không trả 500. Mẫu: `too-slow.ts` cùng thư mục.
- Module khác chỉ gọi qua `index.ts`.

## 5. Đo

Endpoint danh sách, chọn câu, hoặc nhận nhiều phần tử: đo p95 với lượng tối đa mà hợp đồng cho phép. Ghi vào PR số đo, cỡ dữ liệu và máy. Số câu lệnh SQL không được tăng theo số phần tử nếu gộp được.

## 6. Trước khi push

Chạy skill `find-failure-cases-before-review` với `references/database.md`, và `references/input.md` nếu endpoint nhận chữ.
