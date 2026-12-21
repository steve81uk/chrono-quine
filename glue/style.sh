#!/usr/bin/env bash
# Glyphwake's own look for Telegram: a small terminal-style card (HTML). Falls back to plain text if anything is missing.
set -uo pipefail
S=state/glyph_seq.txt; W=state/world.json; R=out/report.txt
esc() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }
short() { local m l h; IFS=_ read -r m l h <<< "$1"; case "$m" in still) m=still ;; walk) m=walk ;; shake) m=shake ;; esac; case "$l" in unk) l="light?" ;; dark) l=dark ;; dim) l=dim ;; bright) l=bright ;; esac; [ "$h" = "x" ] && h="no compass"; echo "$m · $l · $h"; }
jqv() { jq -r "$1 // empty" "$W" 2> /dev/null; }
total=0; [ -s "$S" ] && total=$(wc -w < "$S")
last=$(tr ' ' '\n' < "$S" 2> /dev/null | grep . | tail -n 1)
new=$(sed -n 's/.*tick: \([0-9]*\) new.*/\1/p' "$R" 2> /dev/null | head -n 1)
kp=$(jqv '.kp.kp'); temp=$(jqv '.wx.temp'); pres=$(jqv '.wx.pressure'); dp=$(jqv '.dp'); aqi=$(jqv '.air.aqi')
kpspark=$(jq -r '.kp.kp // empty' state/world_log.ndjson 2> /dev/null | tail -n 12 | awk -f glue/spark.awk 2> /dev/null)
mood=""; [ -n "$kp" ] && mood=$(awk -v k="$kp" 'BEGIN { print (k >= 5) ? "storm" : (k >= 4) ? "restless" : "calm" }')
arrow="→"; [ -n "$dp" ] && arrow=$(awk -v d="$dp" 'BEGIN { print (d <= -1.5) ? "↘" : (d >= 1.5) ? "↗" : "→" }')
band=""; [ -n "$aqi" ] && band=$(awk -v a="$aqi" 'BEGIN { print (a <= 20) ? "good" : (a <= 40) ? "fair" : (a <= 60) ? "moderate" : "poor" }')
nexttemp=$(jq -r '.hours | if length > 0 then "\(map(.temp) | min | floor) to \(map(.temp) | max | ceil) °C" else empty end' state/forecast.json 2> /dev/null)
rain=$(jq -r '.hours | max_by(.pop // 0) | select((.pop // 0) >= 30) | "\(.pop)% around \(.t[11:16])"' state/forecast.json 2> /dev/null)
habits=0; [ -s lang/ebb.eb ] && habits=$(grep -c '=>' lang/ebb.eb || true)
dream=$(grep -o 'Dream of the next 5 moments: .*' state/ebb_report.txt 2> /dev/null | sed 's/.*: //' | tr -d '\n')
conf=$(grep -o 'Confidence in this dream: .*' state/ebb_report.txt 2> /dev/null | sed 's/.*: //')
dshort=""; if [ -n "$dream" ]; then for g in $(echo "$dream" | sed 's/ -> / /g'); do IFS=_ read -r a b c <<< "$g"; dshort="$dshort${dshort:+ › }${a:0:2}${c:0:2}"; done; fi
greets=("signal received" "sky and soul, summarised" "tiny robot, large curiosity" "your moments, decoded")
g=${greets[$(( 10#$(date +%H) % 4 ))]}
{
  echo "<b>◈ G L Y P H W A K E ◈</b>"
  echo "<i>$g</i>"
  echo "<pre>"
  {
    echo "╭─ MOMENTS ──────────────"
    echo "│ noted   $total (+${new:-0})"
    [ -n "$last" ] && echo "│ latest  $(short "$last")"
    echo "├─ SKY ──────────────────"
    [ -n "$kp" ] && echo "│ space   Kp $kp $kpspark $mood"
    [ -n "$temp" ] && echo "│ here    ${temp}°C ${pres:+${pres}hPa }$arrow"
    [ -n "$aqi" ] && echo "│ air     $band ($aqi)"
    [ -n "$nexttemp" ] && echo "│ next    $nexttemp, 12h"
    [ -n "$rain" ] && echo "│ rain    $rain"
    echo "├─ MIND ─────────────────"
    echo "│ habits  $habits"
    [ -n "$dshort" ] && echo "│ dream   $dshort"
    [ -n "$conf" ] && echo "│ sure?   $conf"
    echo "╰────────────────────────"
  } | esc
  echo "</pre>"
  echo "<i>try /face · /dream · /dash · /more</i>"
} 2> /dev/null
