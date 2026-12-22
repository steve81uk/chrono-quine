#!/usr/bin/env bash
# The daily sky drop: Constellation's bulletin as a Telegram voice note (the Sky Song) and photo (the punched card).
# Reads only the public bulletin (constellation.bulletin/2) at CONSTELLATION_URL, e.g. https://<you>.github.io/constellation/
# Once a day, never in quiet hours, and only for a bulletin it has not sent before. Nothing personal is sent out.
set -uo pipefail
base="${CONSTELLATION_URL:-}"
[ -n "$base" ] || exit 0
base="${base%/}"
./glue/quiet.sh check && exit 0
now=$(date +%s)
last=$(cat state/last_sky 2>/dev/null || echo 0)
[ -e state/want_sky ] || [ $((now - last)) -ge 72000 ] || exit 0
mkdir -p out/sky
get() { curl -sS --max-time 60 --retry 2 -A "chrono-quine/1.0" -o "$2" -w '%{http_code}' "$base/$1" 2>/dev/null; }
[ "$(get bulletin.json out/sky/bulletin.json)" = 200 ] || { echo "sky: no bulletin at $base"; exit 0; }
B=out/sky/bulletin.json
jq -e '.schema | startswith("constellation.bulletin/")' "$B" > /dev/null 2>&1 || { echo "sky: not a Constellation bulletin"; exit 0; }
made=$(jq -r '.made' "$B")
if [ ! -e state/want_sky ] && [ "$made" = "$(cat state/last_sky_made 2>/dev/null)" ]; then echo "sky: already sent this one"; exit 0; fi
cap=$(jq -r '
  def f1: (. * 10 | round) / 10;
  "🌌 Tonight\u0027s sky, " + (.made | strftime("%d %b")) + "\n" +
  "Kp \(.kp.now | f1) (\(.kp.storm)), next 24 h up to \((.kp.forecast_max_24h // 0) | f1)\n" +
  "🎵 Sky Song: \(.song.bpm | f1) BPM, \(.song.tonic) \(.song.mode)" +
  (if .song.round_trip.match then " (StemLab heard it exactly)" else " (StemLab heard something else!)" end) +
  (if .mood then "\n🧘 Mood: \(.mood.tier), calm \(.mood.drifted | round)/100" else "" end) +
  (if .city then "\n🧟 Cambridge: \(.city.survivors) of \(.city.population) still human after \(.city.ticks) ticks" else "" end)' "$B")
if [ -z "${TG_TOKEN:-}" ] || [ -z "${TG_CHAT:-}" ]; then printf '%s\n' "$cap"; exit 0; fi
api="${TG_API:-https://api.telegram.org}/bot${TG_TOKEN}"   # TG_API only for tests
sent=0
if [ "$(get card.svg out/sky/card.svg)" = 200 ] && rsvg-convert -w 1200 -b '#efdcae' out/sky/card.svg -o out/sky/card.png 2>/dev/null; then
  code=$(curl -sS -o /dev/null -w '%{http_code}' "$api/sendPhoto" -F chat_id="$TG_CHAT" -F photo=@out/sky/card.png -F caption="$cap")
  echo "sky sendPhoto: $code"; [ "$code" = 200 ] && sent=1
fi
if [ "$(get sky/sky.ogg out/sky/sky.ogg)" = 200 ]; then           # Opus in Ogg: Telegram plays it as a voice note
  code=$(curl -sS -o /dev/null -w '%{http_code}' "$api/sendVoice" -F chat_id="$TG_CHAT" -F voice=@out/sky/sky.ogg \
    -F caption="The Sky Song, made from the last 24 hours of solar wind and Kp")
  echo "sky sendVoice: $code"; [ "$code" = 200 ] && sent=1
fi
if [ "$sent" = 0 ]; then
  code=$(curl -sS -o /dev/null -w '%{http_code}' "$api/sendMessage" -F chat_id="$TG_CHAT" -F text="$cap")
  echo "sky sendMessage: $code"; [ "$code" = 200 ] && sent=1
fi
if [ "$sent" = 1 ]; then echo "$now" > state/last_sky; echo "$made" > state/last_sky_made; rm -f state/want_sky; fi
exit 0
