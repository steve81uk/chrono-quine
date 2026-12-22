#!/usr/bin/env bash
set -uo pipefail
[ -n "${TG_TOKEN:-}" ] || { echo "no TG_TOKEN, skipping"; exit 0; }
api="https://api.telegram.org/bot${TG_TOKEN}"
off=$(cat state/tg_offset 2>/dev/null || echo 0)
resp=$(curl -sS "$api/getUpdates?offset=${off}&timeout=0") || { echo "getUpdates unreachable"; exit 0; }
echo "$resp" | jq -e '.ok' >/dev/null 2>&1 || { echo "getUpdates failed"; exit 0; }
[ "$(echo "$resp" | jq '.result | length')" -gt 0 ] || exit 0
mkdir -p inbox state
# only accept messages from the owner chat
echo "$resp" | jq -c --arg chat "${TG_CHAT:-}" '.result[] | select((.message.chat.id | tostring) == $chat)' | while read -r u; do
  id=$(echo "$u" | jq -r .update_id)
  date +%s > state/last_msg
  text=$(echo "$u" | jq -r '.message.text // empty')
  fid=$(echo "$u" | jq -r '.message.voice.file_id // empty')
  if [ -n "$text" ]; then
    jq -n --arg t "$text" '{kind:"text",text:$t}' > "inbox/${id}-tg.json"
  elif [ -n "$fid" ]; then
    fp=$(curl -sS "$api/getFile?file_id=${fid}" | jq -r '.result.file_path // empty')
    [ -n "$fp" ] && curl -sS -o "inbox/${id}-voice.oga" "https://api.telegram.org/file/bot${TG_TOKEN}/${fp}"
  fi
done
last=$(echo "$resp" | jq '[.result[].update_id] | max')
echo $((last + 1)) > state/tg_offset
exit 0
