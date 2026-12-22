#!/usr/bin/env bash
set -uo pipefail
./glue/pet.sh || true
./glue/sky.sh || true
./glue/quiet.sh check && exit 0
S=state/glyph_seq.txt
[ -s "$S" ] || exit 0
[ "$(wc -w < "$S")" -ge 10 ] || exit 0
now=$(date +%s)
last=$(cat state/last_art 2>/dev/null || echo 0)
want=0
[ -e state/want_art ] && want=1
[ $((now - last)) -ge 86400 ] && want=1
[ "$want" = 1 ] || exit 0
mkdir -p out/frames
tr ' ' '\n' < "$S" | grep . | tail -n 300 | paste -sd' ' > out/seq_tail.txt
node glue/art.js out/seq_tail.txt out/frames/f 24 || { echo "art: node failed"; exit 0; }
r() { rsvg-convert -w 720 "$1" -o "$2" 2>/dev/null || convert -background none -resize 720x720 "$1" "$2" 2>/dev/null; }
for s in out/frames/f*.svg; do r "$s" "${s%.svg}.png" || { echo "art: no svg converter"; exit 0; }; done
ffmpeg -loglevel error -y -framerate 6 -i out/frames/f%03d.png -pix_fmt yuv420p out/art.mp4 || { echo "art: ffmpeg failed"; exit 0; }
rm -f state/want_art
echo "$now" > state/last_art
if [ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ]; then
  api="https://api.telegram.org/bot${TG_TOKEN}"
  last_png=$(ls out/frames/f*.png | tail -n 1)
  curl -sS -o /dev/null -w "sendPhoto: %{http_code}\n" "$api/sendPhoto" -F chat_id="$TG_CHAT" -F photo=@"$last_png" -F caption="Glyph constellation"
  curl -sS -o /dev/null -w "sendVideo: %{http_code}\n" "$api/sendVideo" -F chat_id="$TG_CHAT" -F video=@out/art.mp4 -F supports_streaming=true -F caption="How the constellation grew"
fi
exit 0
