#!/usr/bin/env bash
set -uo pipefail
for f in inbox/*.oga; do
  [ -e "$f" ] || exit 0
  base="${f%.oga}"
  ffmpeg -loglevel error -y -i "$f" -ar 16000 -ac 1 "$base.wav" || continue
  ./whisper-cache/whisper-cli -m "whisper-cache/${WHISPER_MODEL}" -f "$base.wav" -nt -otxt -of "$base" >/dev/null 2>&1 || true
  txt=$(cat "$base.txt" 2>/dev/null || true)
  jq -n --arg t "$txt" '{kind:"voice",text:$t}' > "$base.json"
  rm -f "$f" "$base.wav" "$base.txt"
done
