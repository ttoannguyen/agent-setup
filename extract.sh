#!/usr/bin/env bash
# extract.sh: chép setup Claude Code + Codex (qua ch-relay) + Orca vào thư mục này.
# Không bao giờ chép: auth.json, .credentials.json, license.key, device.id, history, sqlite, .env.
# Đường dẫn nhà được thay bằng $HOME. Chạy lại bất cứ lúc nào để cập nhật.
set -euo pipefail
OUT=$(cd "$(dirname "$0")" && pwd)
EXAMX=${EXAMX:-$HOME/code/examx}
SCRATCH=${SCRATCH:-/tmp/claude-1000/s/864885220344/scratchpad}

clean() { # thay đường dẫn nhà và che giá trị trông như secret
  sed -E -e "s#$HOME#\$HOME#g" -e 's#/mnt/c/Users/[^/"]+#/mnt/c/Users/$WINUSER#g' \
    -e 's/((api_?key|secret|password|bearer)[A-Za-z_]*"?[[:space:]]*[:=][[:space:]]*)"[^"$]{8,}"/\1"<REDACTED>"/Ig'
}

rm -rf "$OUT/claude" "$OUT/codex" "$OUT/orchestration/scripts" "$OUT/skills/index.yml"
mkdir -p "$OUT"/claude/{global/agents,examx/agents,examx/skills} "$OUT"/codex/skills "$OUT"/orchestration/scripts "$OUT"/skills

# --- Claude Code, global ---
clean < "$HOME/.claude/settings.json" > "$OUT/claude/global/settings.json"
clean < "$HOME/.claude/CLAUDE.md"      > "$OUT/claude/global/CLAUDE.md"
cp "$HOME/.claude/keybindings.json" "$OUT/claude/global/"
cp "$HOME/.claude/agents/"*.md "$OUT/claude/global/agents/"

# --- Claude Code, dự án examx ---
cp "$EXAMX/.claude/settings.json" "$EXAMX/CLAUDE.md" "$EXAMX/AGENTS.md" "$OUT/claude/examx/"
cp "$EXAMX/.claude/agents/"*.md "$OUT/claude/examx/agents/"
cp -r "$EXAMX/.claude/skills/." "$OUT/claude/examx/skills/"

# --- Codex ---
python3 - "$HOME/.codex/config.toml" > "$OUT/codex/config.toml" <<'PY'
import re, sys
out, skip = [], False
for line in open(sys.argv[1]):
    if re.match(r'\[(hooks\.state|tui\.model_availability_nux)', line): skip = True; continue
    if skip and line.startswith('['): skip = False
    if skip: continue
    line = re.sub(r'(requires_openai_auth|api_key|token)\s*=.*', r'\1 = "<REDACTED>"', line)
    out.append(line)
print(''.join(out).rstrip())
PY
sed -i -e "s#$HOME#\$HOME#g" -e 's#/mnt/c/Users/[^/"]*#/mnt/c/Users/$WINUSER#g' "$OUT/codex/config.toml"
clean < "$HOME/.codex/AGENTS.md"  > "$OUT/codex/AGENTS.md"
clean < "$HOME/.codex/hooks.json" > "$OUT/codex/hooks.json"
cp -r "$HOME/.codex/skills/." "$OUT/codex/skills/"

# --- Script điều phối (Orca) ---
for f in w/batch.sh w/say.sh w/msgs.py w/dec.py merge-loop.sh chain.sh ci-green.sh; do
  [ -f "$SCRATCH/$f" ] && clean < "$SCRATCH/$f" | sed -e "s#$SCRATCH#\${SCRATCH}#g" > "$OUT/orchestration/scripts/$(basename "$f")"
done
chmod +x "$OUT"/orchestration/scripts/*.sh 2>/dev/null || true

# --- Danh mục skill ---
python3 - "$OUT/skills/index.yml" "$HOME" "$EXAMX" <<'PY'
import os, re, sys, glob, json
out, home, examx = sys.argv[1:4]
groups = [
  ("claude-global", f"{home}/.claude/skills/*/SKILL.md", "~/.claude/skills"),
  ("claude-synced", f"{home}/.claude/skills/synced/*/*/SKILL.md", "claude.ai đồng bộ"),
  ("examx-project", f"{examx}/.claude/skills/*/SKILL.md", "examx/.claude/skills (Codex thấy qua .agents/skills)"),
  ("codex-global", f"{home}/.codex/skills/*/SKILL.md", "~/.codex/skills"),
]
def meta(p):
    t = open(p, encoding="utf-8").read()
    m = re.match(r"---\n(.*?)\n---", t, re.S); fm = m.group(1) if m else ""
    name = (re.search(r"^name:\s*(.+)$", fm, re.M) or [None, os.path.basename(os.path.dirname(p))])[1].strip()
    d = re.search(r"^description:\s*(>-?|\|)?\s*(.*?)(?=^\S|\Z)", fm, re.M | re.S)
    desc = " ".join((d.group(2) if d else "").split())
    return name, desc[:240]
with open(out, "w", encoding="utf-8") as f:
    f.write("# Sinh bởi extract.sh. Không sửa tay.\n")
    for key, pat, where in groups:
        files = sorted(glob.glob(pat))
        f.write(f"{key}:\n  location: \"{where}\"\n  skills:\n")
        for p in files:
            n, d = meta(p)
            f.write(f"    - name: {json.dumps(n, ensure_ascii=False)}\n      description: {json.dumps(d, ensure_ascii=False)}\n")
PY

# --- Kiểm cuối: không lọt secret ---
if grep -rIlE 'sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|github_pat_|-----BEGIN|eyJ[A-Za-z0-9_-]{30,}' "$OUT" --exclude=extract.sh; then
  echo "CẢNH BÁO: có chuỗi trông như secret ở các file trên" >&2; exit 1
fi
echo "OK: đã trích xuất vào $OUT"
