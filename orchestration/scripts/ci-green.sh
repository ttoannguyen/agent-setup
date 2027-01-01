#!/usr/bin/env bash
# ci-green.sh PR SHA: exit 0 when the latest ci and pr-meta runs on SHA both succeeded.
pr=$1; h=$2
now=$(gh pr view $pr --json headRefOid -q .headRefOid) && [ -n "$now" ] || { echo "no answer"; exit 1; }
[ "$now" = "$h" ] || { echo "head moved"; exit 2; }
for wf in ci pr-meta; do
  s=$(gh run list --commit $h --workflow $wf --json status,conclusion,createdAt -q 'sort_by(.createdAt)|last|(.status+"/"+.conclusion)')
  echo "$wf $s"; [ "$s" = completed/success ] || exit 1
done
