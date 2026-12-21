#!/usr/bin/env bash
set -uo pipefail
[ -n "${TG_TOKEN:-}" ] && [ -n "${TG_CHAT:-}" ] || exit 0
mkdir -p state out
[ -s state/vocab.json ] || echo '{}' > state/vocab.json
[ -s state/persona.json ] || echo '{"msgs":0,"style":"auto"}' > state/persona.json
say() { curl -sS -o /dev/null "https://api.telegram.org/bot${TG_TOKEN}/sendMessage" --data-urlencode "chat_id=${TG_CHAT}" --data-urlencode "text=$1"; }

HELP="Glyphwake commands:
/home <place> - set your home for local data
/world - sky, quakes, weather, air, grid
/status - glyph count and last tick
/mood <text> - log how you feel
/style oracle|deadpan|pirate|telegraph|auto
/words - the vocabulary I coined
/lang - what my rule language has learned
/art - draw the constellation on the next run
/quiet 23:00 08:30 - set quiet hours (/quiet off to stop)
/snooze 8 - stay quiet for 8 hours (/snooze off to cancel)
Anything else: just talk to me."

for f in inbox/*.json; do
  [ -e "$f" ] || continue
  text=$(jq -r 'select(.accel == null) | .text // empty' "$f" 2>/dev/null)
  [ -n "$text" ] || continue
  case "$text" in "(voice note"*) continue ;; esac
  cmd=""; args="$text"
  case "$text" in
    /*) cmd=${text%% *}; cmd=${cmd%%@*}; args=""; [ "$cmd" != "$text" ] && args=${text#* } ;;
  esac
  case "$cmd" in
    /start|/help) say "$HELP" ;;
    /home)
      if [ -z "$args" ]; then say "Tell me a place, for example: /home Leeds"; continue; fi
      q=$(jq -rn --arg s "$args" '$s | @uri')
      r=$(curl -fsS --max-time 15 "https://geocoding-api.open-meteo.com/v1/search?name=${q}&count=1" 2>/dev/null)
      name=$(echo "$r" | jq -r '.results[0].name // empty' 2>/dev/null)
      if [ -n "$name" ]; then
        echo "$r" | jq -c '.results[0] | {name: .name, region: .admin1, cc: .country_code, lat: .latitude, lon: .longitude}' > state/home.json
        FORCE=1 ./glue/fetch.sh > /dev/null 2>&1
        say "Home set to $name. Local data is flowing. Try /world."
      else
        say "I could not find '$args'. Try a nearby town."
      fi ;;
    /world) say "$(./glue/world.sh)" ;;
    /status)
      total=$(wc -w < state/glyph_seq.txt 2>/dev/null || echo 0)
      last=$(tail -n 1 state/ledger.ndjson 2>/dev/null)
      say "Glyphs recorded: ${total}. Last tick: ${last:-none yet}." ;;
    /mood|/note)
      jq -nc --arg t "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg m "$args" '{t: $t, note: $m}' >> state/checkins.ndjson
      say "Logged. I will remember." ;;
    /style)
      case "$args" in
        oracle|deadpan|pirate|telegraph|auto)
          jq -c --arg s "$args" '.style = $s' state/persona.json > state/persona.tmp && mv state/persona.tmp state/persona.json
          say "Style set to $args." ;;
        *) say "Styles: oracle, deadpan, pirate, telegraph, auto" ;;
      esac ;;
    /words)
      w=$(head -n 10 state/lexicon.tsv 2>/dev/null | awk -F'\t' '{printf "%s (x%s) = %s\n", $1, $2, $3}')
      say "${w:-No coined words yet. I need more glyphs.}" ;;
    /lang)
      l=$(head -n 12 lang/rules.gs 2>/dev/null)
      say "${l:-No rules yet.}" ;;
    /art)
      touch state/want_art
      say "Noted. The constellation gets drawn on the next run." ;;
    /quiet)
      [ -s state/quiet.json ] || echo '{}' > state/quiet.json
      if [ "$args" = "off" ]; then
        jq -c '.on = false' state/quiet.json > state/quiet.tmp && mv state/quiet.tmp state/quiet.json
        say "Quiet hours are off. I may message you at any time."
      elif [ -z "$args" ]; then
        say "Quiet hours: $(jq -r 'if .on == false then "off" else "on, from \(.start // "?") to \(.end // "?")" end' state/quiet.json). Change them with /quiet 23:00 08:30"
      else
        read -r qa qb <<< "$args"
        if [[ "$qa" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ && "$qb" =~ ^([01][0-9]|2[0-3]):[0-5][0-9]$ ]]; then
          jq -c --arg s "$qa" --arg e "$qb" '. + {on: true, start: $s, end: $e}' state/quiet.json > state/quiet.tmp && mv state/quiet.tmp state/quiet.json
          say "Quiet hours set. I will stay silent from $qa to $qb and send one good-morning summary after."
        else
          say "Use two times like this: /quiet 23:00 08:30"
        fi
      fi ;;
    /snooze)
      [ -s state/quiet.json ] || echo '{}' > state/quiet.json
      if [ "$args" = "off" ]; then
        jq -c '.snooze_until = 0' state/quiet.json > state/quiet.tmp && mv state/quiet.tmp state/quiet.json
        say "Snooze cancelled."
      elif [[ "$args" =~ ^[0-9]+$ ]] && [ "$args" -ge 1 ] && [ "$args" -le 48 ]; then
        until=$(( $(date +%s) + args * 3600 ))
        jq -c --argjson u "$until" '.snooze_until = $u' state/quiet.json > state/quiet.tmp && mv state/quiet.tmp state/quiet.json
        say "Snoozed. I will stay quiet until $(TZ=Europe/London date -d "@$until" +%H:%M)."
      else
        say "Tell me how many hours, from 1 to 48: /snooze 8"
      fi ;;
    /*) say "Unknown command. Try /help" ;;
    *)
      jq -c --arg t "$args" '. as $v | ($t | ascii_downcase | [scan("[a-z]{4,}")] | map(select(. as $w | ["that","this","with","have","what","your","about","from","there","they","would","could","just","like","been","were","will","into","some","then","than","when","where"] | index($w) | not))) | reduce .[] as $w ($v; .[$w] = ((.[$w] // 0) + 1))' state/vocab.json > state/vocab.tmp && mv state/vocab.tmp state/vocab.json
      msgs=$(jq -r '.msgs // 0' state/persona.json)
      style=$(jq -r '.style // "auto"' state/persona.json)
      top=$(jq -r 'to_entries | sort_by(-.value) | .[0:5] | map(.key) | join(",")' state/vocab.json)
      {
        echo "kp=$(jq -r '.kp.kp // empty' state/world.json 2>/dev/null)"
        echo "dp=$(jq -r '.dp // empty' state/world.json 2>/dev/null)"
        echo "aqi=$(jq -r '.air.aqi // empty' state/world.json 2>/dev/null)"
        echo "temp=$(jq -r '.wx.temp // empty' state/world.json 2>/dev/null)"
        echo "quakes=$(jq -r '.quakes.n // empty' state/world.json 2>/dev/null)"
        echo "msgs=$msgs"
        echo "style=$style"
        echo "words=$top"
        echo "coined=$(cut -f1 state/lexicon.tsv 2>/dev/null | head -n 5 | paste -sd, -)"
      } > out/ctx.txt
      reply=$(lua5.4 reflex/persona/voice.lua out/ctx.txt "$args" 2>/dev/null)
      say "${reply:-...the glyphs are silent.}"
      jq -c '.msgs += 1' state/persona.json > state/persona.tmp && mv state/persona.tmp state/persona.json ;;
  esac
done
exit 0
