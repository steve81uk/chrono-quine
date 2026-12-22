#!/usr/bin/env bash
# Glyphwake the dragonfly. Chooses a growth stage and a mood from your data, paints it, sends it to Telegram.
set -uo pipefail
# keep the steady Kp current every tick, even when nothing is drawn (Ronin-style drift + hysteresis)
node glue/steady.js state/world.json state/steady.json > /dev/null 2>&1 || true
./glue/quiet.sh check && exit 0
now=$(date +%s)
last=$(cat state/last_pet 2>/dev/null || echo 0)
want=0
[ -e state/want_pet ] && want=1
[ $((now - last)) -ge 86400 ] && want=1
[ "$want" = 1 ] || exit 0
moments=$(wc -w < state/glyph_seq.txt 2>/dev/null || echo 0)
moments=${moments//[^0-9]/}; moments=${moments:-0}
stage=0
[ "$moments" -ge 40 ] && stage=1
[ "$moments" -ge 200 ] && stage=2
[ "$moments" -ge 800 ] && stage=3
Wj=state/world.json
num() { jq -r "$1 // 0" "$Wj" 2>/dev/null | head -n 1; }
kp=$(num '.kp.kp'); dp=$(num '.dp'); aqi=$(num '.air.aqi')
# the mood follows the steady Kp and its storm level, not one live reading (the 1-minute nowcast is jumpy)
lvl=quiet
if [ -s state/steady.json ]; then
  kp=$(jq -r '.kp // 0' state/steady.json 2>/dev/null); lvl=$(jq -r '.level // "quiet"' state/steady.json 2>/dev/null)
fi
kp=${kp:-0}; dp=${dp:-0}; aqi=${aqi:-0}
hour=$((10#$(date +%H)))
age=0
[ -s state/last_msg ] && age=$((now - $(cat state/last_msg)))
test_f() { awk -v kp="$kp" -v dp="$dp" -v aqi="$aqi" "BEGIN{exit !($1)}"; }
mood=calm
if [ -s state/mood_force ]; then mood=$(head -n 1 state/mood_force); rm -f state/mood_force
elif [ "$hour" -ge 22 ] || [ "$hour" -lt 7 ]; then mood=sleepy
elif [ "$lvl" = storm ]; then mood=stormy
elif [ "$age" -ge 86400 ]; then mood=lonely
elif test_f 'dp <= -1.5'; then mood=rainy
elif [ "$lvl" = quiet ] && test_f 'aqi <= 40'; then mood=happy
fi
case "$mood" in calm|happy|sleepy|stormy|rainy|lonely) ;; *) mood=calm ;; esac
mkdir -p out/petf
art=""
for f in "art/dragonfly_${stage}_${mood}.png" "art/dragonfly_2_${mood}.png" "art/dragonfly_${stage}_calm.png" "art/dragonfly_2_calm.png"; do
  [ -s "$f" ] && { art="$f"; break; }
done
if [ -n "$art" ]; then
  cp "$art" out/pet.png
  ffmpeg -loglevel error -y -loop 1 -i "$art" -t 4 -vf "scale=1080:1080,zoompan=z='1.03+0.02*sin(on/12)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)+10*sin(on/16)':d=1:s=720x720:fps=24,format=yuv420p" out/pet.mp4 || rm -f out/pet.mp4
else
  node glue/dragonfly.js out/pet 640 "$stage" "$mood" 1 "$moments" || { echo "pet: render failed"; exit 0; }
  node glue/dragonfly.js out/petf/f 320 "$stage" "$mood" 12 "$moments" \
    && ffmpeg -loglevel error -y -framerate 12 -i out/petf/f%03d.png -vf "loop=loop=4:size=12:start=0,format=yuv420p" -movflags +faststart out/pet.mp4 || rm -f out/pet.mp4
fi
case "$stage" in 0) nm="water nymph" ;; 1) nm="fledgling" ;; 2) nm="dragonfly" ;; *) nm="elder dragonfly" ;; esac
case "$mood" in calm) ph="feeling calm" ;; happy) ph="feeling cheerful" ;; sleepy) ph="feeling sleepy" ;; stormy) ph="ruffled by space weather" ;; rainy) ph="sensing rain on the way" ;; *) ph="missing you" ;; esac
cap="Glyphwake the $nm, $ph. $moments moments recorded so far."
if [ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ]; then
  api="https://api.telegram.org/bot${TG_TOKEN}"
  curl -sS -o /dev/null -w "pet sendPhoto: %{http_code}\n" "$api/sendPhoto" -F chat_id="$TG_CHAT" -F photo=@out/pet.png -F caption="$cap"
  [ -s out/pet.mp4 ] && curl -sS -o /dev/null -w "pet sendVideo: %{http_code}\n" "$api/sendVideo" -F chat_id="$TG_CHAT" -F video=@out/pet.mp4 -F supports_streaming=true
fi
rm -f state/want_pet
echo "$now" > state/last_pet
exit 0
