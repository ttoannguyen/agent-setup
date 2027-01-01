#!/usr/bin/env bash
# say.sh CTX SUBJECT BODYFILE [TERMINAL NUDGE]: send a message to a worker, retry until Orca says ok.
out=$(mktemp)
for i in 1 2 3 4 5; do timeout 30 orca-ide orchestration send --run run_964cb88d349f --to "dispatch:$1" --subject "$2" --body "$(cat "$3")" --json > "$out" 2>&1; grep -q '"ok": *true' "$out" && { echo "sent $1"; break; }; sleep 3; done
[ -n "$4" ] && for i in 1 2 3; do timeout 30 orca-ide terminal send --terminal "$4" --text "$5" --enter --json > "$out" 2>&1; grep -q '"ok": *true' "$out" && { echo nudged; break; }; sleep 3; done
exit 0
