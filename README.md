# agent-setup

Setup làm việc với AI của dự án examx: **Claude Code** điều phối, **Codex** (qua **ch-relay**) làm worker, **Orca** giao việc và giữ worktree.

```mermaid
flowchart LR
  F[Founder] --> C[Claude Code<br/>điều phối]
  C -- worker-start / reply / say.sh --> O[Orca]
  O --> W1[Codex worker 1-4<br/>laptop]
  O --> W5[Codex worker 5<br/>VPS]
  W1 & W5 -- 127.0.0.1:11500 --> R[ch-relay] --> U[Tài khoản upstream]
  W1 -- PR --> G[GitHub + CI]
  C -- review, merge-loop.sh --> G
```

## Đọc theo thứ tự

| File | Nội dung |
|---|---|
| [setup.yml](setup.yml) | Tổng quan: công cụ, model, giới hạn, review theo rủi ro, CI |
| [ch-relay/README.md](ch-relay/README.md) | Codex đi qua ch-relay thế nào, lệnh, giới hạn 8 stream/giờ, xử lý "usage limit" |
| [orchestration/workflow.yml](orchestration/workflow.yml) | Vòng giao việc 8 bước, lệnh Orca |
| [orchestration/scripts/](orchestration/scripts/) | `batch.sh`, `say.sh`, `msgs.py`, `dec.py`, `merge-loop.sh`, `chain.sh`, `ci-green.sh` |
| [skills/index.yml](skills/index.yml) | Danh mục mọi skill (global, đồng bộ claude.ai, examx, Codex) |
| [claude/global/](claude/global/) | `~/.claude`: settings (hook Orca, impeccable), CLAUDE.md, agent, phím tắt |
| [claude/examx/](claude/examx/) | `.claude` của repo: settings (deny), CLAUDE.md, AGENTS.md, agent reviewer, 10 skill dự án |
| [codex/](codex/) | `~/.codex`: config.toml (đã bỏ hooks.state), AGENTS.md, hooks.json, skill caveman |

## Cập nhật

```bash
bash extract.sh          # chép lại từ máy; EXAMX=… SCRATCH=… để đổi nguồn
```

Script thay đường dẫn nhà bằng `$HOME`, che giá trị giống secret, và dừng nếu còn chuỗi giống token.

## Cài lại trên máy mới

1. Cài Claude Code, Codex CLI, Orca, `gh`, ch-relay (xem [ch-relay/README.md](ch-relay/README.md)).
2. Đăng nhập lại từng công cụ. **Không chép** `auth.json`, `.credentials.json`, license.
3. Chép `claude/global/*` vào `~/.claude/`, `codex/hooks.json` + `codex/skills/` vào `~/.codex/`. Hook Orca do Orca tự cài khi mở terminal trong Orca.
4. Chạy `ch-relay sync` để ghi `openai_base_url`, model catalog và model vào Codex.
5. Skill bên thứ ba trong `skills/index.yml` (nhóm `claude-global`) cài lại từ nguồn gốc của chúng; thư mục này chỉ chép skill của examx và Codex.

## Không có trong thư mục này

Token, mật khẩu, license, lịch sử chat, log, database, file `.env`. Bộ nhớ riêng của Claude (`~/.claude/projects/*/memory`) cũng không chép; các quy tắc chính đã ghi vào `setup.yml` và `workflow.yml`.
