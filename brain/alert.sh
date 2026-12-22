#!/usr/bin/env bash
# Sends a Telegram alert, at most once every 6 hours. Usage: alert.sh "message"
set -uo pipefail
[ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ] || { echo "no telegram secrets"; exit 0; }
now=$(date +%s)
last=$(cat state/last_alert 2>/dev/null || echo 0)
[ $((now - last)) -ge 21600 ] || { echo "alert suppressed (sent recently)"; exit 0; }
./glue/quiet.sh check && { echo "quiet hours: alert held"; exit 0; }
curl -sS -o /dev/null "https://api.telegram.org/bot${TG_TOKEN}/sendMessage" --data-urlencode "chat_id=${TG_CHAT}" --data-urlencode "text=⚠️ Glyphwake health alert: $1"
echo "$now" > state/last_alert
exit 0
