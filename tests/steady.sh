#!/usr/bin/env bash
# The steady mood: a one-tick spike does not flip it, a sustained storm does, and it settles without flicker.
set -uo pipefail
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
pass=0; fail=0
echo 1800000000 > "$T/clock"              # a file, so ticks inside $(...) still move the clock on
tick() { local t; t=$(( $(cat "$T/clock") + 1800 )); echo "$t" > "$T/clock"; echo "{\"kp\":{\"kp\":$1}}" > "$T/w.json"; node glue/steady.js "$T/w.json" "$T/s.json" "$t" | jq -r .level; }
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; pass=$((pass + 1)); else echo "FAIL $1 (got $2, want $3)"; fail=$((fail + 1)); fi; }
for _ in 1 2 3 4; do tick 2 > /dev/null; done
check "a one-tick spike to Kp 5.3 stays quiet" "$(tick 5.3)" quiet
check "and is forgotten" "$(tick 2)" quiet
for _ in 1 2 3; do tick 6.3 > /dev/null; done
check "Kp 6.3 for 1.5 hours is a storm" "$(tick 6.3)" storm
check "one quiet reading does not end it" "$(tick 2)" storm
levels=""; for _ in $(seq 1 24); do levels="$levels $(tick 2)"; done
flips=$(echo "$levels" | tr ' ' '\n' | grep . | uniq | wc -l)
check "it settles storm -> unsettled -> quiet with no flicker" "$flips" 3
check "and ends quiet" "$(echo "$levels" | awk '{print $NF}')" quiet
echo "$pass passed, $fail failed"; [ "$fail" = 0 ]
