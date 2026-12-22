#!/usr/bin/env bash
# Runs once an hour inside the heartbeat: self-test, watchdog, then the "brain" (SQLite, Julia, Ebb, gnuplot).
set -uo pipefail
now=$(date +%s)
last=$(cat state/last_brain 2> /dev/null || echo 0)
[ $((now - last)) -ge 3300 ] || { echo "brain: not due yet"; exit 0; }
echo "$now" > state/last_brain
mkdir -p out state
sudo apt-get install -y -qq gnuplot-nox gforth tcl sqlite3 > /dev/null 2>&1 || echo "brain: optional tools not installed"
[ -f tests/smoke.sh ] && { bash tests/smoke.sh || ./brain/alert.sh "my self-test failed, so something I changed may be broken. Open the heartbeat log to see which check failed."; }
[ -f brain/watch.sh ] && bash brain/watch.sh
make -k brain
exit 0
