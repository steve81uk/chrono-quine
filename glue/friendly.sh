#!/usr/bin/env bash
set -uo pipefail
S=state/glyph_seq.txt
R=out/report.txt
decode() {
  local m l h
  IFS=_ read -r m l h <<< "$1"
  case "$m" in still) m="sitting still" ;; walk) m="on the move" ;; shake) m="being shaken about" ;; esac
  case "$l" in unk) l="no light reading" ;; dark) l="in the dark" ;; dim) l="in dim light" ;; bright) l="in bright light" ;; esac
  case "$h" in
    x) h="no compass reading" ;;
    N) h="facing north" ;; NE) h="facing north-east" ;; E) h="facing east" ;; SE) h="facing south-east" ;;
    S) h="facing south" ;; SW) h="facing south-west" ;; W) h="facing west" ;; NW) h="facing north-west" ;;
  esac
  echo "$m, $l, $h"
}
greets=("Hello you! Glyphwake reporting in." "Psst, it's me, Glyphwake, with news." "Fresh from the sensors, it's Glyphwake!" "Glyphwake here: tiny robot, big curiosity.")
echo "${greets[$(( 10#$(date +%H) % 4 ))]}"
echo
total=$(wc -w < "$S" 2>/dev/null || echo 0)
last=$(tr ' ' '\n' < "$S" 2>/dev/null | grep . | tail -n 1)
new=$(sed -n 's/.*tick: \([0-9]*\) new.*/\1/p' "$R" 2>/dev/null | head -n 1)
echo "📍 I have noted $total moments so far (${new:-0} new this time). A moment is one sensor reading boiled down to three things: movement, light and direction."
[ -n "$last" ] && echo "Latest moment: $(decode "$last")."
echo
v=$(grep -o 'verdict=.*' "$R" 2>/dev/null | head -n 1)
case "$v" in
  *noise*|"") echo "🔎 Pattern hunt: nothing to see yet. I need more moments before I can tell a real pattern from random noise." ;;
  *) echo "🔎 Pattern hunt: I think I've spotted something! (${v#verdict=})" ;;
esac
if grep -q 'mutation budget: open' "$R" 2>/dev/null; then echo "🛠️ Self-upgrades: I'm allowed to tweak myself today."; else echo "🛠️ Self-upgrades: I've used today's allowance."; fi
echo
./glue/world.sh
echo
if [ -s state/lexicon.tsv ]; then
  echo "🔤 Words I've invented so far:"
  head -n 3 state/lexicon.tsv | while IFS=$'\t' read -r w c g; do echo "   $w means \"$g\" (seen $c times)"; done
else
  echo "🔤 I start inventing my own words at 10 moments (I have $total)."
fi
if [ -s state/lang_log.ndjson ]; then
  l=$(tail -n 1 state/lang_log.ndjson)
  echo "🧬 My self-written rules: version $(echo "$l" | jq -r .gen), guessing your next moment right $(echo "$l" | jq -r '(.acc * 100 | round)')% of the time (just repeating the last one scores $(echo "$l" | jq -r '(.base * 100 | round)')%)."
else
  echo "🧬 My rule-writing brain wakes up at 30 moments (I have $total)."
fi
echo
echo "🖼️ About the picture: each yellow dot is a moment, arrows show what came next, and a loop means nothing changed."
seen=""
for g in $(tr ' ' '\n' < "$S" 2>/dev/null | grep . | tail -n 12 | awk '!s[$0]++' | head -n 4); do
  echo "   $g = $(decode "$g")"
done
echo
echo "Try: /world  /words  /lang  /art  /help"
exit 0
