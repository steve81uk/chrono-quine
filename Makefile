# The brain: each target is one small stage, each in a different tool. Run with: make -k brain
SHELL := /bin/bash
.PHONY: brain probe db ebb report plot

brain: probe db ebb report plot

probe:
	@bash brain/probe.sh

db:
	@bash brain/db.sh

ebb:
	@perl lang/ebb.pl state/glyph_seq.txt lang/ebb.eb lang/rules.gs state/ebb_pos state/ebb_log.ndjson > state/ebb_report.txt || true

report:
	@{ echo "# Brain report"; echo; echo "## What the database and maths found"; sed 's/^/- /' state/insights.txt 2>/dev/null; echo; echo "## Ebb, the fading-memory language"; sed 's/^/- /' state/ebb_report.txt 2>/dev/null; echo; echo "## Toolbox"; jq -r 'to_entries[] | "- \(.key): \(.value // "not available")"' state/toolbox.json 2>/dev/null; } > state/BRAIN.md || true

plot:
	@bash brain/chart.sh || true
