#!/usr/bin/env bash
# Quiet hours and snooze. Usage: quiet.sh check | hold | morning
set -uo pipefail
Q=state/quiet.json
mode=${1:-check}
now_epoch=$(date +%s)
hm() { echo $(( 10#${1%:*} * 60 + 10#${1#*:} )); }
in_window() {
  [ -s "$Q" ] || return 1
  [ "$(jq -r 'if .on == false then "off" else "on" end' "$Q" 2>/dev/null)" = "on" ] || return 1
  local s e tz n
  s=$(jq -r '.start // empty' "$Q"); e=$(jq -r '.end // empty' "$Q"); tz=$(jq -r '.tz // "Europe/London"' "$Q")
  [ -n "$s" ] && [ -n "$e" ] || return 1
  n=${QUIET_NOW:-$(TZ="$tz" date +%H:%M)}
  local nm sm em
  nm=$(hm "$n"); sm=$(hm "$s"); em=$(hm "$e")
  if [ "$sm" -le "$em" ]; then [ "$nm" -ge "$sm" ] && [ "$nm" -lt "$em" ]
  else [ "$nm" -ge "$sm" ] || [ "$nm" -lt "$em" ]; fi
}
snoozed() {
  local u
  u=$(jq -r '.snooze_until // 0' "$Q" 2>/dev/null)
  [ "${u:-0}" -gt "$now_epoch" ]
}
case "$mode" in
  check) snoozed || in_window ;;
  hold)
    n=$(cat state/held_count 2>/dev/null || echo 0)
    [ -s state/held_since ] || date -u +%Y-%m-%dT%H:%M:%SZ > state/held_since
    echo $((n + 1)) > state/held_count ;;
  morning)
    n=$(cat state/held_count 2>/dev/null || echo 0)
    if [ "$n" -gt 0 ]; then
      echo "☀️ Good morning! I kept quiet while you rested and ran $n checks in the meantime. Here is where things stand now."
      rm -f state/held_count state/held_since
      [ -x glue/brief.sh ] && ./glue/brief.sh
    fi ;;
esac
