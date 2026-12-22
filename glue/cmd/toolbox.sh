#!/usr/bin/env bash
if [ -s state/toolbox.json ]; then
  echo "🧰 Languages and tools I can use right now"
  jq -r 'to_entries | map(select(.value != null) | "  \(.key): \(.value)") | .[]' state/toolbox.json
  missing=$(jq -r 'to_entries | map(select(.value == null) | .key) | join(", ")' state/toolbox.json)
  [ -n "$missing" ] && echo "Not available yet: $missing"
else
  echo "I have not checked my toolbox yet. It happens in the hourly brain run."
fi
