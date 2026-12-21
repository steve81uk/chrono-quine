#!/usr/bin/env bash
# Sends due reminders. Held during quiet hours or snooze. Never prints reminder text to the public log.
set -uo pipefail
R=state/reminders.ndjson
[ -s "$R" ] || exit 0
[ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ] || exit 0
./glue/quiet.sh check && { echo "quiet: reminders held"; exit 0; }
now=$(date +%s)
keep=$(mktemp)
sent=0
while IFS= read -r line; do
  due=$(echo "$line" | jq -r '.due // 0' 2>/dev/null)
  if [[ "$due" =~ ^[0-9]+$ ]] && [ "$due" -le "$now" ]; then
    txt=$(echo "$line" | jq -r '.text')
    curl -sS -o /dev/null "https://api.telegram.org/bot${TG_TOKEN}/sendMessage" --data-urlencode "chat_id=${TG_CHAT}" --data-urlencode "text=⏰ Reminder: $txt"
    sent=$((sent + 1))
  else
    echo "$line" >> "$keep"
  fi
done < "$R"
cat "$keep" > "$R"
rm -f "$keep"
echo "reminders sent: $sent"
exit 0
