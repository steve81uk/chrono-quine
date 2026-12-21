#!/usr/bin/env bash
# Records which languages and tools exist on the runner, so the project can grow into what is really there.
set -uo pipefail
v() { local name=$1; shift; local out; out=$("$@" 2>&1 | head -n 1); if command -v "$1" > /dev/null 2>&1 && [ -n "$out" ]; then jq -nc --arg n "$name" --arg v "$out" '{($n): $v}'; else jq -nc --arg n "$name" '{($n): null}'; fi; }
{
  v gnuplot gnuplot --version
  v gforth gforth --version
  v julia julia --version
  v node node --version
  v perl perl -e 'print "perl $^V"'
  v ruby ruby --version
  v sqlite3 sqlite3 --version
  v lua lua5.4 -v
  v prolog swipl --version
  v elixir elixir --version
  v ffmpeg ffmpeg -version
  v make make --version
  v awk awk -W version
  tcl=$(echo 'puts "tcl [info patchlevel]"' | tclsh 2>/dev/null | head -n 1)
  if [ -n "$tcl" ]; then jq -nc --arg v "$tcl" '{tcl: $v}'; else echo '{"tcl":null}'; fi
  fs=$(gforth -e '2 3 + . bye' 2>/dev/null | tr -d ' \n')
  jq -nc --arg v "$fs" '{forth_check: (if $v == "5" then "2 3 + = 5, works" else null end)}'
} | jq -s 'add' > state/toolbox.json
exit 0
