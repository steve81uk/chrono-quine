#!/usr/bin/env bash
set -uo pipefail
mkdir -p state
now=$(date -u +%Y-%m-%dT%H:%M:%SZ)
lat=$(jq -r '.lat // empty' state/home.json 2>/dev/null)
lon=$(jq -r '.lon // empty' state/home.json 2>/dev/null)
cc=$(jq -r '.cc // empty' state/home.json 2>/dev/null)
if [ "${FORCE:-0}" != "1" ] && [ -s state/world.json ]; then
  last=$(jq -r '.t // empty' state/world.json 2>/dev/null)
  haswx=$(jq -r 'if .wx then 1 else 0 end' state/world.json 2>/dev/null)
  lim=1500
  [ -n "$lat" ] && [ "$haswx" != "1" ] && lim=300
  if [ -n "$last" ]; then
    age=$(( $(date +%s) - $(date -d "$last" +%s 2>/dev/null || echo 0) ))
    [ "$age" -lt "$lim" ] && { echo "world data is fresh, skipping fetch"; exit 0; }
  fi
fi
: > state/fetch_status.txt
g() {
  local out code
  out=$(curl -sS --max-time 20 --retry 2 --retry-delay 3 -A "chrono-quine/1.0 (github.com/steve81uk/chrono-quine)" -H "Accept: application/json" -w '\n%{http_code}' "$1" 2>/dev/null) || out=$'\n000'
  code=${out##*$'\n'}
  echo "$code ${1%%\?*}" >> state/fetch_status.txt
  [ "$code" = "200" ] && printf '%s' "${out%$'\n'*}"
}
n() { local v; v=$(cat); if [ -n "$v" ]; then printf '%s' "$v"; else printf 'null'; fi; }

# Space weather: Yggdrasil's 1 KB digest first (one request, the same numbers the observatory shows),
# NOAA directly if it is missing, malformed or more than three hours old.
space=$(g "${SPACE_URL:-https://steve81uk.github.io/yggdrasil-observatory/data/space.json}" | jq -c --argjson now "$(date +%s)" 'select(.schema == "yggdrasil.space/1" and (.made // 0) > ($now - 10800))' 2>/dev/null | n)
kp=$(printf '%s' "$space" | jq -c 'if . != null and .kp != null then {t: (.kp.nowcast_at // .kp.at), kp: (.kp.nowcast // .kp.now), src: (if .kp.nowcast != null then "yggdrasil-nowcast" else "yggdrasil" end)} else empty end' 2>/dev/null | n)
if [ "$kp" = "null" ]; then
  kp=$(g https://services.swpc.noaa.gov/products/noaa-planetary-k-index.json | jq -c '.[-1] | if type == "array" then {t: .[0], kp: (.[1] | tonumber)} else {t: .time_tag, kp: (.Kp | tonumber)} end | . + {src: "noaa"}' 2>/dev/null | n)
fi
sun=$(printf '%s' "$space" | jq -c 'if . == null then empty else {storm: .kp.storm, storm_next: .kp.storm_forecast, kp_max_24h: .kp.forecast_max_24h, wind: .wind.speed_kms, bz: .mag.bz_nt, flare: .xray.class, aurora_here: .aurora.here_pct, aurora_max: .aurora.max_pct, neo: .neo.name, neo_ld: .neo.lunar_distances} end' 2>/dev/null | n)
since=$(date -u -d '1 day ago' +%Y-%m-%dT%H:%M:%S)
quakes=$(g "https://earthquake.usgs.gov/fdsnws/event/1/query?format=geojson&minmagnitude=4.5&starttime=${since}" | jq -c '{n: (.features | length), max: ([.features[].properties.mag] | max), where: (.features | max_by(.properties.mag) | .properties.place)}' 2>/dev/null | n)
nature=$(g "https://eonet.gsfc.nasa.gov/api/v3/events?status=open&limit=5" | jq -c '[.events[].title]' 2>/dev/null | n)

wx=null; air=null; flood=null; carbon=null
if [ -n "$lat" ] && [ -n "$lon" ]; then
  wx=$(g "https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&current=temperature_2m,relative_humidity_2m,surface_pressure,wind_speed_10m,precipitation,weather_code,is_day&daily=sunrise,sunset,uv_index_max&timezone=auto&forecast_days=1" | jq -c '{temp: .current.temperature_2m, hum: .current.relative_humidity_2m, pressure: .current.surface_pressure, wind: .current.wind_speed_10m, rain: .current.precipitation, code: .current.weather_code, day: .current.is_day, sunrise: .daily.sunrise[0], sunset: .daily.sunset[0], uv: .daily.uv_index_max[0]}' 2>/dev/null | n)
  if [ "$wx" = "null" ]; then
    wx=$(g "https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&current=temperature_2m,surface_pressure,wind_speed_10m" | jq -c '{temp: .current.temperature_2m, pressure: .current.surface_pressure, wind: .current.wind_speed_10m, uv: null}' 2>/dev/null | n)
  fi
  air=$(g "https://air-quality-api.open-meteo.com/v1/air-quality?latitude=${lat}&longitude=${lon}&current=european_aqi,pm2_5" | jq -c '{aqi: .current.european_aqi, pm25: .current.pm2_5}' 2>/dev/null | n)
  if [ "$cc" = "GB" ]; then
    flood=$(g "https://environment.data.gov.uk/flood-monitoring/id/floods?lat=${lat}&long=${lon}&dist=25" | jq -c '{warnings: (.items | length), list: ([.items[] | ((.severity // "alert") + ": " + (.description // "area"))] | .[0:3])}' 2>/dev/null | n)
    carbon=$(g https://api.carbonintensity.org.uk/intensity | jq -c '.data[0].intensity | {now: .actual, idx: .index}' 2>/dev/null | n)
  fi
fi

prev=$(tail -n 1 state/world_log.ndjson 2>/dev/null | jq -r '.wx.pressure // empty' 2>/dev/null)
jq -nc --arg t "$now" --arg prev "$prev" --argjson kp "$kp" --argjson sun "$sun" --argjson quakes "$quakes" --argjson nature "$nature" --argjson wx "$wx" --argjson air "$air" --argjson flood "$flood" --argjson carbon "$carbon" \
  '{t: $t, kp: $kp, sun: $sun, quakes: $quakes, nature: $nature, wx: $wx, air: $air, flood: $flood, carbon: $carbon, dp: (if ($wx != null and $wx.pressure != null and $prev != "") then (($wx.pressure - ($prev | tonumber)) * 100 | round / 100) else null end)}' > state/world.tmp \
  && mv state/world.tmp state/world.json \
  && cat state/world.json >> state/world_log.ndjson \
  && tail -n 2000 state/world_log.ndjson > state/world_log.tmp && mv state/world_log.tmp state/world_log.ndjson
echo "world fetched at $now"
exit 0
