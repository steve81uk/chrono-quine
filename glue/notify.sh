#!/usr/bin/env bash
set -uo pipefail
[ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ] || { echo "no telegram secrets, skipping"; exit 0; }
api="https://api.telegram.org/bot${TG_TOKEN}"
report="$1"; png="$2"; svg="$3"; ogg="$4"
curl -sS -o /dev/null "$api/sendMessage" -F chat_id="$TG_CHAT" -F text="<$(head -c 3500 "$report")"
[ -s "$png" ] && curl -sS -o /dev/null "$api/sendPhoto" -F chat_id="$TG_CHAT" -F photo=@"$png"
[ -s "$svg" ] && curl -sS -o /dev/null "$api/sendDocument" -F chat_id="$TG_CHAT" -F document=@"$svg"
[ -s "$ogg" ] && curl -sS -o /dev/null "$api/sendVoice" -F chat_id="$TG_CHAT" -F voice=@"$ogg"
exit 0
