#!/usr/bin/env bash
# Draws the chart with gnuplot and sends it to Telegram when asked (/chart) or once a day.
set -uo pipefail
command -v gnuplot > /dev/null 2>&1 || { echo "gnuplot not installed, skipping chart"; exit 0; }
[ -s out/work/world.csv ] && [ "$(wc -l < out/work/world.csv)" -ge 3 ] || exit 0
gnuplot brain/plot.gp 2>&1 | head -n 3
[ -s out/chart.png ] || exit 0
now=$(date +%s)
last=$(cat state/last_chart 2>/dev/null || echo 0)
want=0
[ -e state/want_chart ] && want=1
[ $((now - last)) -ge 86400 ] && want=1
[ "$want" = 1 ] || exit 0
./glue/quiet.sh check && { echo "quiet hours: chart held"; exit 0; }
if [ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ]; then
  curl -sS -o /dev/null -w "sendPhoto: %{http_code}\n" "https://api.telegram.org/bot${TG_TOKEN}/sendPhoto" -F chat_id="$TG_CHAT" -F photo=@out/chart.png -F caption="Temperature and air pressure from your readings. Each line is one measurement over time."
  rm -f state/want_chart
  echo "$now" > state/last_chart
fi
exit 0
