#!/usr/bin/env bash
# Forecast helper. Usage: forecast.sh fetch | text
set -uo pipefail
F=state/forecast.json
mode=${1:-text}
if [ "$mode" = "fetch" ]; then
  lat=$(jq -r '.lat // empty' state/home.json 2>/dev/null)
  lon=$(jq -r '.lon // empty' state/home.json 2>/dev/null)
  [ -n "$lat" ] && [ -n "$lon" ] || exit 0
  if [ -s "$F" ]; then
    t=$(jq -r '.t // 0' "$F" 2>/dev/null)
    [ $(( $(date +%s) - ${t%.*} )) -lt 1500 ] && exit 0
  fi
  body=$(curl -sS --max-time 20 --retry 2 -A "chrono-quine/1.0 (github.com/steve81uk/chrono-quine)" "https://api.open-meteo.com/v1/forecast?latitude=${lat}&longitude=${lon}&current=temperature_2m&hourly=temperature_2m,precipitation_probability&forecast_days=2&timezone=auto" 2>/dev/null) || exit 0
  echo "$body" | jq -c '. as $d | ($d.current.time) as $n | {t: (now | floor), hours: ([range(0; ($d.hourly.time | length))] | map(select($d.hourly.time[.] > $n)) | .[0:12] | map({t: $d.hourly.time[.], temp: $d.hourly.temperature_2m[.], pop: $d.hourly.precipitation_probability[.]}))}' > state/forecast.tmp 2>/dev/null
  if [ -s state/forecast.tmp ] && [ "$(jq '.hours | length' state/forecast.tmp 2>/dev/null)" -gt 0 ]; then mv state/forecast.tmp "$F"; else rm -f state/forecast.tmp; fi
  exit 0
fi
if [ -s "$F" ]; then
  jq -r '.hours as $h | ($h | length) as $n | if $n == 0 then empty else
    "🔮 Next \($n) hours: \($h | map(.temp) | min | floor) to \($h | map(.temp) | max | ceil) °C" +
    (($h | max_by(.pop // 0)) as $p | if ($p.pop // 0) >= 30 then ", rain chance peaks at \($p.pop)% around \($p.t[11:16])" else ", looking dry" end) end' "$F" 2>/dev/null
else
  echo "🔮 No forecast yet. Set a home with /home <town> and I'll start forecasting."
fi
jq -s -r '[.[] | select(.wx.pressure != null) | {t: (.t | fromdateiso8601), p: .wx.pressure}] as $a
  | if ($a | length) < 2 then empty else $a[-1] as $l | ($a | map(select(.t <= $l.t - 9000)) | last) as $o
  | if $o == null then empty else (($l.p - $o.p) * 10800 / ($l.t - $o.t) * 10 | round / 10) as $d
  | if $d <= -1.6 then "📉 Air pressure fell \($d | -.) hPa in 3 hours, which often means unsettled weather is coming"
    elif $d >= 1.6 then "📈 Air pressure rose \($d) hPa in 3 hours, which often means things are settling"
    else "➡️ Air pressure is steady (\($d) hPa over 3 hours)" end end end' state/world_log.ndjson 2>/dev/null
exit 0
