#!/data/data/com.termux/files/usr/bin/bash
# Glyphwake sensor loop for Termux: one packet every 5 minutes, screen off is fine.
REPO="steve81uk/chrono-quine"
TOKF="$HOME/.glyph_token"
LOG="$HOME/glyph.log"
EVERY=300

if [ ! -s "$TOKF" ]; then
  printf 'Paste your GitHub token (github_pat_...), input is hidden: '
  read -rs t; echo
  case "$t" in
    github_pat_*|ghp_*) ;;
    *) echo "That does not look like a GitHub token. A Telegram bot token will not work here."; exit 1 ;;
  esac
  printf '%s' "$t" | tr -d ' \r\n' > "$TOKF"
  chmod 600 "$TOKF"
fi
TOK=$(cat "$TOKF")

sensors=$(termux-sensor -l 2>/dev/null | jq -r '.sensors[]')
ACC=$(printf '%s\n' "$sensors" | grep -i 'accelerometer' | grep -vi 'wakeup\|uncalib' | head -1)
LIGHT=$(printf '%s\n' "$sensors" | grep -iE 'light| als$' | grep -vi 'wakeup' | head -1)
[ -n "$ACC" ] || { echo "No accelerometer found. Is the Termux:API app installed, and did 'pkg install termux-api jq curl' finish?"; exit 1; }
echo "accelerometer: $ACC | light: ${LIGHT:-none}"

termux-wake-lock
while true; do
  acc=$(termux-sensor -s "$ACC" -d 200 -n 5 2>/dev/null | jq -rs '[.[] | to_entries[0].value.values[0:3]] | transpose | map(add/length*100|round/100) | join(",")' 2>/dev/null)
  lux=null
  if [ -n "$LIGHT" ]; then
    v=$(termux-sensor -s "$LIGHT" -n 1 2>/dev/null | jq -r 'to_entries[0].value.values[0]' 2>/dev/null)
    case "$v" in
      ''|null) ;;
      *) lux="$v" ;;
    esac
  fi
  if [ -n "$acc" ]; then
    body=$(jq -nc --arg a "$acc" --argjson l "$lux" '{event_type:"sensor",client_payload:{dev:"termux",accel:$a,hdg:null,lux:$l,n:5}}')
    code=$(curl -s -o /dev/null -w '%{http_code}' -X POST -H "Authorization: Bearer $TOK" -H "Accept: application/vnd.github+json" -H "X-GitHub-Api-Version: 2022-11-28" -d "$body" "https://api.github.com/repos/$REPO/dispatches")
  else
    code="no-reading"
  fi
  echo "$(date '+%H:%M:%S') accel=${acc:-?} lux=$lux http=$code" | tee -a "$LOG"
  sleep "$EVERY"
done
