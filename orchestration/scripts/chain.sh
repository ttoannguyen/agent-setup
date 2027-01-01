#!/usr/bin/env bash
# chain.sh: after the T-M01-34 PR merges, push each branch in turn (merge origin/main), open a PR, wait for its merge.
S=${SCRATCH}; cd $HOME/code/examx
while IFS='|' read -r br title note body; do
  [[ $body == @* ]] && body=$(cat "${body#@}")
  git fetch -q origin main; T=$S/wt-chain; git worktree prune; ref=$br; git rev-parse -q --verify "origin/$br" >/dev/null && ref=origin/$br; git worktree add -q --detach $T "$ref" || { echo "WT-FAIL $br"; exit 1; }
  ( cd $T && git merge -q --no-edit origin/main ) || { echo "CONFLICT $br"; git -C $T merge --abort; git worktree remove --force $T; exit 1; }
  H=$(git -C $T rev-parse HEAD); git -C $T push -q origin "HEAD:refs/heads/$br" 2>&1 | grep -vE "^remote:|^$" | tail -1; git worktree remove --force $T
  gh pr create -R ttoannguyen/examx --head "$br" --title "$title" --body "$body" >/dev/null 2>&1
  N=$(gh pr list -R ttoannguyen/examx --head "$br" --json number -q '.[0].number'); echo "PR $N $br ${H:0:8}"
  out=$(NOTE="$note" timeout 3000 bash $S/merge-loop.sh $N:$H); echo "$out" | grep -E "MERGED|CI-BAD|FAIL|left"
  echo "$out" | grep -q "MERGED $N" || exit 1
done < $S/chain.list
