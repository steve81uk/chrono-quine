#!/usr/bin/env bash
# Watchdog: raises an alert if the main heartbeat has not succeeded for 3 hours, or failed 3 times in a row.
set -uo pipefail
command -v gh > /dev/null 2>&1 || exit 0
last=$(gh run list --workflow heartbeat.yml --status success --limit 1 --json createdAt --jq '.[0].createdAt // empty' 2> /dev/null)
if [ -n "$last" ]; then
  age=$(( $(date +%s) - $(date -d "$last" +%s 2> /dev/null || echo 0) ))
  if [ "$age" -gt 10800 ]; then ./brain/alert.sh "the main heartbeat has not succeeded for about $((age / 3600)) hours."; fi
fi
fails=$(gh run list --workflow heartbeat.yml --limit 3 --json conclusion --jq '[.[] | select(.conclusion == "failure")] | length' 2> /dev/null)
if [ "${fails:-0}" = "3" ]; then ./brain/alert.sh "the last 3 heartbeat runs all failed. Open the Actions tab and look at the first red step."; fi
exit 0
