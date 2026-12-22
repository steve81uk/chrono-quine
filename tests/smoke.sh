#!/usr/bin/env bash
# Self-test: runs the key scripts on made-up data in a scratch folder. Prints PASS or FAIL for each.
set -uo pipefail
here=$(pwd)
T=$(mktemp -d)
cp -r glue lang brain "$T"/ 2>/dev/null
cd "$T" && mkdir -p state out
pass=0; fail=0
ok() { if eval "$2" > /dev/null 2>&1; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1"; fail=$((fail + 1)); fi; }

echo '{"on":true,"start":"23:00","end":"08:30","tz":"Europe/London"}' > state/quiet.json
ok "quiet hours at 03:00" 'QUIET_NOW=03:00 bash glue/quiet.sh check'
ok "awake at 12:00" '! QUIET_NOW=12:00 bash glue/quiet.sh check'

awk 'BEGIN { split("still_dark_N walk_dim_E walk_bright_E shake_bright_S", c, " "); srand(3); for (i = 0; i < 150; i++) { n = 1 + int(rand() * 2); for (j = 0; j < n; j++) printf "%s ", c[i % 4 + 1] } }' > state/glyph_seq.txt
ok "glyphscript learns" 'perl lang/gs.pl state/glyph_seq.txt lang/rules.gs state/lang_log.ndjson | grep -q "gen 1"'
ok "ebb dreams" 'perl lang/ebb.pl state/glyph_seq.txt lang/ebb.eb lang/rules.gs state/ebb_pos state/ebb_log.ndjson | grep -q "Dream of the next"'
ok "vocabulary" 'perl glue/vocab.pl state/glyph_seq.txt state/lexicon.tsv | grep -q " x"'

for i in $(seq 1 20); do echo "{\"t\":\"2026-12-21T$(printf %02d $((i % 24))):00:00Z\",\"kp\":{\"kp\":2},\"wx\":{\"temp\":$((i % 9)),\"pressure\":$((1000 + i))},\"air\":{\"aqi\":$((20 + i))}}"; done > state/world_log.ndjson
echo '{"event":"genesis"}' > state/ledger.ndjson
ok "database insights" 'bash brain/db.sh && grep -q "Readings logged" state/insights.txt'

echo "$pass passed, $fail failed"
cd "$here"; rm -rf "$T"
[ "$fail" -eq 0 ]
