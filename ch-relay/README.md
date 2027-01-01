# Codex qua ch-relay

ch-relay là proxy chạy trên máy (`~/.ch-relay/ch-relay`). Codex không gọi thẳng OpenAI mà gọi ch-relay, ch-relay chuyển tới tài khoản upstream.

```
Codex CLI ──HTTP──> 127.0.0.1:11500/v1 (ch-relay) ──> tài khoản upstream
                    127.0.0.1:11504     (API quản trị: license, số stream)
Worker VPS ──SSH tunnel──> 11500 trên laptop
```

## Các dòng ch-relay ghi vào Codex

`ch-relay sync` tự thêm các dòng có chú thích `# Managed by ch-relay`:

| File | Nội dung |
|---|---|
| `~/.codex/config.toml` | `openai_base_url = "http://127.0.0.1:11500/v1"`, `model_catalog_json = ~/.codex/ch-relay-catalog.json`, `model = "gpt-6.3-astra"`, `[desktop] show-context-window-usage` |
| `~/.codex/AGENTS.md` | Khối quy tắc chung giữa `BEGIN/END Managed by ch-relay` |
| `~/.codex/ch-relay-catalog.json` | Danh mục model (~900 KB), không chép vào đây, `sync` tạo lại |

Dòng `#CHR-OFF#` là cấu hình cũ bị ch-relay tắt, ví dụ `model_provider = "caveman"`. Khi `ch-relay unsync`, các dòng này được bật lại.

Bản đã làm sạch: [../codex/config.toml](../codex/config.toml).

## Lệnh

```bash
~/.ch-relay/ch-relay status            # đang chạy chưa
~/.ch-relay/ch-relay sync              # ghi cấu hình vào ~/.codex
~/.ch-relay/ch-relay unsync            # gỡ, trả lại cấu hình cũ
~/.ch-relay/ch-relay service install   # chạy nền khi khởi động
curl -s http://127.0.0.1:11504/api/license   # xem activeStreams1h / streamLimit
```

## Giới hạn và sự cố

- **8 stream mỗi giờ** (`streamLimit`). Mỗi `orca-ide orchestration worker-start` mở 1 stream. Kiểm `activeStreams1h` trước khi mở worker mới.
- **"usage limit… try again at HH:MM"** đến từ tài khoản upstream, không phải ch-relay. Sau giờ đó gõ `2` (giữ model hiện tại) vào terminal của worker, Codex tự chạy tiếp.
- Kiểm Codex có đi qua ch-relay: `grep openai_base_url ~/.codex/config.toml` phải ra `127.0.0.1:11500`, và dòng `model_provider` phải đang bị tắt.

## Cài lại trên máy mới

1. Cài Codex CLI, chạy `codex login` (tạo `auth.json`, không chép từ máy cũ).
2. Cài ch-relay, nhập license (không lưu trong repo này), `ch-relay service install`, rồi `ch-relay sync`.
3. Chép `codex/hooks.json` và `codex/skills/` vào `~/.codex/`. Sửa `$HOME` trong hooks nếu cần. Lần đầu Codex hỏi tin hook thì đồng ý.
4. Thêm `[projects."<repo>"] trust_level = "trusted"` cho các repo làm việc.
