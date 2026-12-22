#!/usr/bin/env bash
set -uo pipefail
W=state/world.json
[ -s "$W" ] || { echo "🌍 No world data yet. I'll fetch some on the next run."; exit 0; }
j() { jq -r "$1" "$W" 2>/dev/null; }
kp=$(j '.kp.kp // empty')
if [ -n "$kp" ]; then
  mood=$(awk -v k="$kp" 'BEGIN { print (k >= 5) ? "stormy, so keep an eye out for aurora" : (k >= 4) ? "a little unsettled" : "calm" }')
  steady=$(jq -r 'select(.level) | "\(.kp) (\(.level) since \(.since | strftime("%H:%M UTC")))"' state/steady.json 2>/dev/null)
  echo "🌌 Space weather: $mood (Kp $kp out of 9${steady:+; settled Kp $steady})"
fi
if [ -n "$(j '.sun.wind // empty')" ]; then
  bz=$(j '.sun.bz // empty')
  door=$(awk -v b="${bz:-0}" 'BEGIN { print (b <= -5) ? "pointing south, so the door to aurora is open" : (b < 0) ? "slightly south" : "pointing north, door shut" }')
  echo "☀️ Solar wind $(j '.sun.wind') km/s, magnetic field $door (Bz $bz nT), X-ray flare level $(j '.sun.flare // "n/a"')"
  nx=$(j '.sun.kp_max_24h // empty')
  [ -n "$nx" ] && echo "🔭 Next 24 hours: Kp up to $nx ($(j '.sun.storm_next // "G0"')), aurora odds overhead in Greenwich $(j '.sun.aurora_here // 0')%, best anywhere $(j '.sun.aurora_max // 0')%"
  [ -n "$(j '.sun.neo // empty')" ] && echo "☄️ Closest asteroid pass: $(j '.sun.neo') at $(j '.sun.neo_ld') times the Moon's distance"
fi
qn=$(j '.quakes.n // empty')
if [ -n "$qn" ]; then
  if [ "$qn" -gt 0 ]; then echo "🌋 Earthquakes: $qn strong ones worldwide in 24 hours, biggest was magnitude $(j '.quakes.max') near $(j '.quakes.where')"
  else echo "🌋 Earthquakes: no strong ones worldwide in the last 24 hours"; fi
fi
nat=$(j '.nature | length // empty')
[ -n "$nat" ] && [ "$nat" -gt 0 ] && echo "🔥 NASA is tracking $nat natural events right now, for example: $(j '.nature[0]')"
place=$(jq -r '.name // empty' state/home.json 2>/dev/null)
if [ -z "$place" ]; then
  echo "🏠 Tell me where you live and I'll add local weather: /home <town>"
else
  if [ "$(j '.wx // empty | length')" != "" ] && [ -n "$(j '.wx.temp // empty')" ]; then
    dp=$(j '.dp // empty')
    trend="steady"
    [ -n "$dp" ] && trend=$(awk -v d="$dp" 'BEGIN { print (d <= -1.5) ? "falling fast, so weather may change" : (d >= 1.5) ? "rising, so things may settle" : "steady" }')
    uv=$(j '.wx.uv // empty')
    echo "🏠 $place: $(j '.wx.temp') °C, wind $(j '.wx.wind') km/h, air pressure $trend${uv:+, UV peak $uv}"
  else
    st=$(grep 'open-meteo.com/v1/forecast' state/fetch_status.txt 2>/dev/null | head -n 1 | cut -d' ' -f1)
    echo "🏠 $place: the weather service did not answer this time (code ${st:-none}), I'll retry soon"
  fi
fi
aqi=$(j '.air.aqi // empty')
if [ -n "$aqi" ]; then
  band=$(awk -v a="$aqi" 'BEGIN { print (a <= 20) ? "good" : (a <= 40) ? "fair" : (a <= 60) ? "moderate" : (a <= 80) ? "poor" : (a <= 100) ? "very poor" : "extremely poor" }')
  echo "🌫️ Air quality: $band (score $aqi, lower is better)"
fi
fl=$(j '.flood.warnings // empty')
if [ -n "$fl" ]; then
  if [ "$fl" -gt 0 ]; then echo "🌊 Flood notices within 25 km: $fl ($(j '.flood.list | join("; ")'))"
  else echo "🌊 No flood warnings near you"; fi
fi
ci=$(j '.carbon.idx // empty')
[ -n "$ci" ] && echo "⚡ UK electricity is $ci on carbon right now ($(j '.carbon.now // "n/a"') gCO2 per kWh)"
exit 0
