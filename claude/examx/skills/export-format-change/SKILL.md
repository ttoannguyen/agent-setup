---
name: export-format-change
description: >-
  Đổi đầu ra file của examx trong workers/export: bố cục DOCX, chuyển LaTeX→OMML,
  hình SVG→PNG (figure DSL), file đáp án theo mã đề, PDF qua LibreOffice, phiếu OMR,
  profile McMix/Azota, watermark. Gồm corpus và golden file, hậu kiểm, kiểm mở bằng
  LibreOffice/Word/WPS và kiểm nhập McMix/Azota. Trigger: "sửa file DOCX xuất ra",
  "lỗi công thức trong Word", "thêm cấu trúc LaTeX cho OMML", "sửa hình vẽ",
  "đổi mẫu đáp án", "profile McMix", "Azota không nhận file", "change DOCX export",
  "OMML bug", "fix figure rendering", "update golden files", "answer key layout",
  "export format".
---

# export-format-change

Đường dẫn tính từ gốc repo. Yêu cầu gốc ở các nguồn sau:
- `docs/specs/p0/M10-export.md`: R-M10-08..R-M10-26, AC-M10-05..19;
- `docs/standards/testing.md` §8 (TEST-90..95) và TEST-125, TEST-126;
- `docs/standards/definition-of-done.md` §2.4 (DOD-EXP-01..08).

Sai thứ tự đáp án hay công thức hỏng trong file xuất cũng là đáp án sai tới tay học sinh. Vì vậy mọi thay đổi đều phải có golden và hậu kiểm tự động.

## 0. Điều kiện trước

- Đổi bản `docx`, thêm `@resvg/resvg-js` hay thư viện khác, hoặc đổi image (LibreOffice, font): cần founder duyệt trước, vì đó là đổi dependency (GIT-50, M10 mục 12).
- Profile `mcmix_v1`/`azota_v1`: quy ước nhập liệu **chưa được kiểm chứng**. Không đoán định dạng. Cần ít nhất một file mẫu thật do founder cung cấp và đã nhập thành công trước khi viết golden (R-M10-12, TEST-94). Chưa có mẫu thì dừng và hỏi.
- `workers/export` không import SDK LLM/OCR, không `eval`/`new Function`, không `mathjs` (AC-M10-06, TS-05).
- Corpus và fixture chỉ chứa nội dung tổng hợp hoặc nội dung đã có quyền dùng và đã gỡ thông tin nhận diện. Không có đề chưa thi hay đề thật của trung tâm khi chưa có văn bản đồng ý (TEST-140..TEST-143). Test không đọc trực tiếp từ `de-toan/`; chép mẫu vào `workers/export/test/corpus/` (R-M10-24).

## 1. Test trước

1. Thêm ca tái hiện vào chỗ tương ứng:
   - LaTeX mới, hoặc LaTeX đang ra OMML sai → `workers/export/test/corpus/`, kèm golden OMML mong đợi;
   - lỗi hình → `figures.spec.ts`, kèm golden PNG;
   - lỗi bố cục → `exam.spec.ts` hoặc `answer-key.ts`.
2. Chạy và thấy đỏ:
   ```bash
   pnpm --filter @examx/export test -- omml    # hoặc figures / golden / postcheck
   ```
3. Lệnh LaTeX chưa hỗ trợ phải ném `omml_unsupported`, kèm lệnh và `item_id`. Không được âm thầm in chữ thô (R-M10-08).

## 2. Sửa code

- Code nằm trong `workers/export/src/{omml,figures,docx,pdf,watermark,postcheck,profiles,handlers}/`.
- Thứ tự câu và đáp án lấy từ `exam_variant_item` và `option_permutation` của đúng mã đề. Câu Đ/S giữ thứ tự a→d (TEST-92).
- Bảng tần số là bảng Word thật (`w:tbl`) và chỉ xuất hiện một lần (K-048, AC-M10-08).
- Hình là PNG 300 dpi (DOD-EXP-03).
- Mọi file giao cho người dùng đều có watermark theo người nhận (SEC-54, DOD-EXP-05).
- Không chạm điều kiện khóa đề: đề `locked` trước `release_at` không xuất hay chia sẻ được cho người ngoài người tạo và owner (DOD-EXP-06).

## 3. Hậu kiểm và golden

1. Hậu kiểm tự động phải xanh trên mọi DOCX (TEST-91, AC-M10-10):
   - số `m:oMath` bằng số công thức trong nguồn;
   - không còn `$…$` thô;
   - bảng đúng số lượng;
   - có watermark.
2. Đáp án khớp mã đề trên ít nhất 4 mã (TEST-92, AC-M10-12).
3. Golden so trên **XML đã chuẩn hóa**: giải nén, format lại, bỏ timestamp và `docProps`, bỏ `w:rsid*`. Không so byte của file zip (TEST-90). Hash: `sha256(word/document.xml)` chuẩn hóa nằm trong `workers/export/test/golden/*.sha256` (R-M10-25, TEST-125).
4. Cập nhật golden và hash trong **commit riêng**, message ghi lý do và ngày (TEST-126, DOD-EXP-08). Đọc diff XML như đọc diff code. Mô tả PR có ảnh chụp trước/sau.

```bash
pnpm --filter @examx/export test               # unit + corpus + golden + postcheck
pnpm --filter @examx/export test -- golden     # AC-M10-09
```

## 4. Kiểm mở file

- **LibreOffice headless** (tự động, CI `export-golden`, TEST-93): mọi DOCX golden phải chuyển sang PDF với exit 0 và số trang > 0. Chạy tay:
  ```bash
  soffice --headless --convert-to pdf --outdir <tmp> <file>.docx
  ```
  Chạy trong image `workers/export` hoặc máy có LibreOffice. Chỉ dùng với file do hệ thống sinh, không dùng với file người dùng tải lên (SEC-94).
- **Word 2010, Word 2016+/365, WPS Office** (thủ công, DOD-EXP-01, R-M10-26):
  - agent không tự chạy được;
  - ghi bước này vào "Không kiểm được" và nhờ founder mở bộ mẫu;
  - kết quả có ngày và ảnh chụp ghi vào checklist `docs/runbooks/export-compat.md` (M10 tạo).

  Nơi ghi kết quả theo TEST-94 vẫn là **Đề xuất – cần chốt**. Theo spec M10 cho tới khi chốt.
- **McMix và Azota** (thủ công, DOD-EXP-02): founder nhập file mẫu của định dạng mới và chụp kết quả import. Thay đổi profile hay OMR chỉ được coi là xong khi có ảnh chụp này.

## 5. Kết thúc

- Định dạng file xuất đổi theo cách phá tương thích (phần mềm chấm không nhận bản cũ, đổi tên file, đổi cấu trúc đáp án) thì commit có `!` và footer `BREAKING CHANGE:` (GIT-12).
- PR đánh dấu "Định dạng file xuất". Cổng Q2 (`export-golden`) phải xanh. Đi qua DOD-EXP-01..08.
- Commit `fix(M10): …` hoặc `feat(M10): …`, footer `Refs: T-M10-…`. Không ghi công AI.
- Kết thúc bằng COMPLETION REPORT (`git-and-review.md` §8). Các bước mở bằng Word/WPS và nhập McMix/Azota chưa làm thì ghi rõ ở "Không kiểm được".

## Skill chung dùng kèm (nếu có trên máy)

| Skill | Dùng khi | Output phải có |
|---|---|---|
| `anthropic-skills:docx` | Kiểm DOCX bằng `validate.py` (có XSD cho OMML) khi đổi OMML/SVG | Kết quả validate của fixture ghi trong Evidence. Muốn chép script vào repo làm test CI thì phải đọc LICENSE và hỏi founder trước |
| `test-driven-development` | Bước 1 | Ca corpus hoặc golden đỏ trước khi sửa |
