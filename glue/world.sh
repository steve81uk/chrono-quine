#!/usr/bin/env bash
set -uo pipefail
[ -s state/world.json ] || { echo "No world data yet."; exit 0; }
jq -r '
  "Kp index: \(.kp.kp // "n/a")",
  (if .quakes then "Quakes M4.5+ in 24h: \(.quakes.n)" + (if .quakes.n > 0 then ", strongest \(.quakes.max) near \(.quakes.where)" else "" end) else empty end),
  (if .nature then "Open natural events (NASA): \(.nature | length)" else empty end),
  (if .wx then "Home: \(.wx.temp) C, pressure \(.wx.pressure) hPa (change \(.dp // "n/a")), wind \(.wx.wind) km/h, UV max \(.wx.uv)" else "Set a home with /home <place> for local data." end),
  (if .air then "Air quality (EU AQI): \(.air.aqi), PM2.5 \(.air.pm25)" else empty end),
  (if .flood then "Flood warnings near you: \(.flood.warnings)" else empty end),
  (if .carbon then "UK grid carbon: \(.carbon.now // "n/a") gCO2/kWh (\(.carbon.idx))" else empty end)
' state/world.json 2>/dev/null || echo "World data unreadable."
