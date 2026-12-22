#!/usr/bin/env bash
if [ -s state/BRAIN.md ]; then head -c 3500 state/BRAIN.md; else echo "🧠 The brain report is not ready yet. It is built once an hour."; fi
