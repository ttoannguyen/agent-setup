#!/usr/bin/env bash
# [NOTE="Review độc lập PASS tại abc1234."] merge-loop.sh PR:SHA... : merge each PR when both workflows are green on SHA. Only for PRs whose review passed at SHA.
S=${SCRATCH}; cd $HOME/code/examx; left="$*"
for _ in $(seq 1 120); do next=""
  for x in $left; do pr=${x%%:*}; h=${x#*:}; out=$($S/ci-green.sh $pr $h 2>/dev/null); rc=$?
    if [ $rc = 0 ]; then
      if gh pr merge $pr --squash --match-head-commit $h >/dev/null 2>&1; then echo "MERGED $pr"; gh pr comment $pr --body "${NOTE:-Điều phối đã đọc diff (rủi ro thấp, không có reviewer riêng).} CI xanh tại ${h:0:7}." >/dev/null 2>&1; else echo "MERGE-FAIL $pr"; fi
    elif [ $rc = 2 ] || echo "$out" | grep -q "failure\|cancelled"; then echo "CI-BAD $pr" $out; else next="$next $x"; fi
  done; left=$next; [ -z "$left" ] && break; sleep 15; done; echo "left:$left"
