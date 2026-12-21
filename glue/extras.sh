#!/usr/bin/env bash
set -uo pipefail
S=state/glyph_seq.txt
./glue/forecast.sh fetch > /dev/null 2>&1
./glue/remind.sh > /dev/null 2>&1
if [ -s "$S" ]; then
  echo
  echo "-- perl: coined words --"
  perl glue/vocab.pl "$S" state/lexicon.tsv 2>/dev/null || echo "(perl step skipped)"
  echo "-- awk: stats --"
  awk -f glue/stats.awk "$S" 2>/dev/null || echo "(awk step skipped)"
  echo "-- glyphscript --"
  perl lang/gs.pl "$S" lang/rules.gs state/lang_log.ndjson 2>/dev/null || echo "(glyphscript step skipped)"
fi
./glue/dash.sh > /dev/null 2>&1
exit 0
