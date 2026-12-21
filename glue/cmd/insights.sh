#!/usr/bin/env bash
echo "🧠 What I have learned so far"
[ -s state/insights.txt ] && cat state/insights.txt || echo "The hourly brain job has not run yet."
[ -s state/ebb_report.txt ] && cat state/ebb_report.txt
