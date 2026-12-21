#!/usr/bin/env bash
set -uo pipefail
[ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ] || { echo "no telegram secrets, skipping"; exit 0; }
api="https://api.telegram.org/bot${TG_TOKEN}"
report="$1"; png="$2"; svg="$3"; ogg="$4"
head -c 3500 "$report" > out/_msg.txt
curl -sS -o /dev/null -w "sendMessage: %{http_code}\n" "$api/sendMessage" --data-urlencode "chat_id=${TG_CHAT}" --data-urlencode "text@out/_msg.txt"
[ -s "$png" ] && curl -sS -o /dev/null -w "sendPhoto: %{http_code}\n" "$api/sendPhoto" -F chat_id="$TG_CHAT" -F photo=@"$png"
[ -s "$svg" ] && curl -sS -o /dev/null -w "sendDocument: %{http_code}\n" "$api/sendDocument" -F chat_id="$TG_CHAT" -F document=@"$svg"
[ -s "$ogg" ] && curl -sS -o /dev/null -w "sendVoice: %{http_code}\n" "$api/sendVoice" -F chat_id="$TG_CHAT" -F voice=@"$ogg"
exit 0
