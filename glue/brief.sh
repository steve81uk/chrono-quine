#!/usr/bin/env bash
set -uo pipefail
echo "📋 Your day at a glance"
./glue/forecast.sh text
./glue/world.sh | grep -E '^(🌌|🏠|🌫️|🌊)' 
if [ -s state/todo.json ] && [ "$(jq 'length' state/todo.json 2>/dev/null)" -gt 0 ]; then
  echo "📝 To-do:"
  jq -r '.[] | "   \(.id). \(.text)"' state/todo.json
fi
if [ -s state/reminders.ndjson ]; then
  now=$(date +%s)
  TZ=Europe/London jq -r --argjson n "$now" 'select(.due > $n and .due < ($n + 86400)) | "   \(.due | strflocaltime("%H:%M")) \(.text)"' state/reminders.ndjson 2>/dev/null | head -n 5 | { IFS= read -r first && { echo "⏰ Coming up in the next 24 hours:"; echo "$first"; cat; }; }
fi
exit 0
