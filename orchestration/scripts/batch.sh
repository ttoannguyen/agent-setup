#!/usr/bin/env bash
# batch.sh OUT [DELIVERY]: gather worker messages. Return at once for a question, an escalation,
# worker_done or an opened PR, otherwise 15 minutes after the first message. Fewer wake-ups, fewer tokens.
W=${SCRATCH}/w; R=$(cat $W/run-id); ack=""; [ -n "${2:-}" ] && for _ in 1 2 3; do timeout 40 orca-ide orchestration check --run $R --ack $2 --json </dev/null 2>&1 | grep -q "\"ok\": *true" && break; sleep 3; done; all=$1.txt; : > "$all"; first=0
for _ in $(seq 1 2000); do
  t=3000000
  if [ $first -gt 0 ]; then
    left=$(( 900 - ($(date +%s) - first) ))
    [ $left -gt 0 ] || { echo "LAST ${id:-}"; exit 0; }
    t=$((left * 1000))
  fi
  orca-ide orchestration check --run $R $ack --wait --types "worker_done,escalation,question,status,heartbeat" --timeout-ms $t --json > $1 2>&1 </dev/null
  python3 $W/msgs.py $1 > $1.one
  new=$(grep -o "delivery_[0-9a-f]*" $1.one | tail -1)
  if [ -n "$new" ]; then id=$new; ack="--ack $id"; else ack=""; [ $first -gt 0 ] || sleep 20; fi
  if grep -q "^## " $1.one; then
    cat $1.one >> "$all"; [ $first -gt 0 ] || first=$(date +%s)
    grep -qE "^## (question|escalation|worker_done)|^## .*#[0-9]{3}|URGENT" $1.one && { echo "LAST $id"; exit 0; }
  fi
done
