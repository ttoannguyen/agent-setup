---
name: find-failure-cases-before-review
description: >-
  Tự tìm tình huống làm hỏng code vừa viết, trước khi mở PR hoặc báo xong, bằng
  danh sách lỗi mà reviewer của examx đã thật sự tìm ra: hai người làm cùng lúc,
  mất mạng, chương trình con treo, màn hình giữ dữ liệu cũ, thông báo lộ thông
  tin, test vẫn xanh khi code hỏng. Dùng cho mọi task có code, sau khi test đã
  xanh và trước khi push. Trigger: "tự review", "sắp mở PR", "tìm ca lỗi", "ca
  biên", "self-review", "before opening the PR", "edge cases", "failure modes".
---

# find-failure-cases-before-review

Mục tiêu: reviewer không còn tìm ra lỗi quan trọng nào mà tác giả tự tìm được. Mỗi dòng trong `references/` là một lỗi đã có thật ở PR ghi kèm.

Làm **sau** khi test đã xanh, **trước** khi push. Không thay cho [definition-of-done.md](../../../docs/standards/definition-of-done.md) và review độc lập (GIT-26).

## 1. Chọn danh sách

| Diff chạm | Đọc |
|---|---|
| SQL, policy, quyền, repo, transaction | [references/database.md](references/database.md) |
| Runner, handler, tiến trình con, thread, kết nối dài | [references/worker.md](references/worker.md) |
| `apps/web` | [references/web.md](references/web.md) |
| Chữ, công thức, số do người dùng hay file đưa vào | [references/input.md](references/input.md) |

Chỉ đọc danh sách khớp với diff. Mục 2 và 3 dưới đây thì mọi task đều làm.

## 2. Hỏi năm câu với từng thao tác ghi

Lập bảng: mỗi thao tác ghi trong diff là một dòng. Mỗi ô trả lời bằng tên test, hoặc lý do không áp dụng.

1. **Hai bên cùng lúc:** một bên đang làm, bên kia làm cùng việc này, hoặc một việc khác trên cùng dữ liệu. Ai chờ ai? Tìm **mọi** đường ghi vào dữ liệu đó, không chỉ đường vừa viết.
2. **Đứt giữa chừng:** đã ghi xong nhưng câu trả lời bị mất. Người gọi thấy gì? Gửi lại thì sao?
3. **Chờ mãi:** thứ đang chờ không bao giờ trả lời. Giới hạn là bao lâu, và ai nhận ra?
4. **Người không có quyền:** mã lỗi, thứ tự, số đếm hay thời gian trả lời có cho họ biết điều họ không được biết không?
5. **Làm lần hai:** kết quả hay thông báo của lần trước còn lại gì khi lần này thất bại?

## 3. Làm hỏng code để thử test

1. Liệt kê các bảo đảm của task: khóa, điều kiện quyền, giới hạn thời gian, từng vế của một điều kiện `OR` hay `AND`, từng nhánh báo lỗi, bước dọn dẹp.
2. Bỏ **từng** bảo đảm, mỗi lần một cái, rồi chạy test liên quan. Test phải đỏ. Còn xanh thì viết thêm test trước khi đi tiếp.
3. Khôi phục, chạy lại cho xanh.
4. Ghi vào PR bảng "bỏ gì → test nào đỏ". Bảo đảm nào chưa thử thì ghi là chưa thử.

NEVER báo "mọi lỗi cố ý đều bị bắt" như bằng chứng là hết lỗi: nó chỉ nói về những lỗi bạn đã nghĩ ra. Mục 2 mới tìm lỗi bạn chưa nghĩ ra.

Test dễ xanh nhầm:
- Dữ liệu thử quá đều: 200 job trong một câu `INSERT` không lộ lỗi tranh nhau, 200 câu `INSERT` thì có (#152).
- Hai ô cùng điểm, hai câu cùng loại: đổi chỗ mà test không biết (#150).
- Đếm số lần gọi khi React StrictMode gọi hai lần (#151).
- Kết quả tùy số ngẫu nhiên: thử nhiều seed, không so một seed (#144).
- Chỉ kiểm người có quyền làm được, không kiểm người không có quyền bị chặn.

## 4. Kết quả

- Sửa mọi lỗi tìm được trong phạm vi task, test đỏ trước. Lỗi ngoài phạm vi thì ghi `K-…` (DOD-U-03).
- PR có bảng ở mục 2 và mục 3, viết gọn.
- Reviewer tìm ra một loại lỗi mới, lặp lại được ở chỗ khác: thêm **một dòng** vào đúng file trong `references/`, kèm số PR. Không thêm lỗi chỉ có ở một chỗ.
