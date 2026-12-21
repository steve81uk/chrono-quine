#!/usr/bin/env bash
set -uo pipefail
api="https://api.telegram.org"

# webhook mode: voice notes arrive as a file_id inside a dispatch payload
for j in inbox/*.json; do
  [ -e "$j" ] || continue
  [ -n "${TG_TOKEN:-}" ] || break
  fid=$(jq -r 'select(.kind == "voice") | .file_id // empty' "$j" 2>/dev/null || true)
  [ -n "$fid" ] || continue
  fp=$(curl -sS "$api/bot${TG_TOKEN}/getFile?file_id=${fid}" | jq -r '.result.file_path // empty')
  [ -n "$fp" ] || continue
  curl -sS -o "${j%.json}.oga" "$api/file/bot${TG_TOKEN}/${fp}" && rm -f "$j"
done

for f in inbox/*.oga; do
  [ -e "$f" ] || exit 0
  base="${f%.oga}"
  txt="(voice note received, transcription unavailable)"
  if [ -x ./whisper-cache/whisper-cli ] && ffmpeg -loglevel error -y -i "$f" -ar 16000 -ac 1 "$base.wav"; then
    ./whisper-cache/whisper-cli -m "whisper-cache/${WHISPER_MODEL}" -f "$base.wav" -nt -otxt -of "$base" >/dev/null 2>&1 || true
    [ -s "$base.txt" ] && txt=$(cat "$base.txt")
  fi
  jq -n --arg t "$txt" '{kind:"voice",text:$t}' > "$base.json"
  rm -f "$f" "$base.wav" "$base.txt"
done
