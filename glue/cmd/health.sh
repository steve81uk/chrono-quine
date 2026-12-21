#!/usr/bin/env bash
echo "🩺 Health check"
if [ -s state/ledger.ndjson ]; then
  t=$(tail -n 1 state/ledger.ndjson | jq -r '.t // empty')
  [ -n "$t" ] && echo "Last tick: $(( ($(date +%s) - t) / 60 )) minutes ago"
fi
[ -s state/fetch_status.txt ] && awk '{ if ($1 != 200) bad++ } END { if (bad) printf "Data feeds with problems: %d (see /dash)\n", bad; else print "All data feeds answered." }' state/fetch_status.txt
[ -s state/toolbox.json ] && echo "Languages on the runner: $(jq -r '[to_entries[] | select(.value != null)] | length' state/toolbox.json)"
echo "Quiet hours: $(jq -r 'if .on == false then "off" else "on, \(.start) to \(.end)" end' state/quiet.json 2>/dev/null)"
