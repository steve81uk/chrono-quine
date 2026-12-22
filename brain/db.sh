#!/usr/bin/env bash
# SQLite: turns the logs into a small database and asks it questions. Writes state/insights.txt
set -uo pipefail
mkdir -p out/work
W=state/world_log.ndjson
if [ ! -s "$W" ]; then echo "No readings yet, so nothing to analyse." > state/insights.txt; exit 0; fi
jq -r '[.t, .kp.kp, .wx.temp, .wx.pressure, .air.aqi] | map(. // "" | tostring) | join(",")' "$W" > out/work/world.csv
if [ -s state/ledger.ndjson ]; then
  jq -r 'select(.t != null) | [.t, (.new // 0), (.total // 0), (.last // "")] | map(tostring) | join(",")' state/ledger.ndjson > out/work/moments.csv
else : > out/work/moments.csv; fi
rm -f out/work/chrono.db
sqlite3 out/work/chrono.db <<'SQL' > out/work/insights.raw 2>&1
CREATE TABLE world(t TEXT, kp TEXT, temp TEXT, pressure TEXT, aqi TEXT);
CREATE TABLE moments(t INTEGER, new INTEGER, total INTEGER, last TEXT);
.mode csv
.import out/work/world.csv world
.import out/work/moments.csv moments
UPDATE world SET kp = NULL WHERE kp = '';
UPDATE world SET temp = NULL WHERE temp = '';
UPDATE world SET pressure = NULL WHERE pressure = '';
UPDATE world SET aqi = NULL WHERE aqi = '';
.mode list
SELECT 'Readings logged: ' || COUNT(*) || ' (first one ' || MIN(t) || ')' FROM world;
SELECT 'Temperature: low ' || ROUND(MIN(CAST(temp AS REAL)), 1) || ', high ' || ROUND(MAX(CAST(temp AS REAL)), 1) || ', average ' || ROUND(AVG(CAST(temp AS REAL)), 1) || ' C' FROM world WHERE temp IS NOT NULL HAVING COUNT(temp) > 0;
SELECT 'Air pressure: low ' || ROUND(MIN(CAST(pressure AS REAL)), 1) || ', high ' || ROUND(MAX(CAST(pressure AS REAL)), 1) || ' hPa' FROM world WHERE pressure IS NOT NULL HAVING COUNT(pressure) > 0;
SELECT 'Highest geomagnetic Kp so far: ' || MAX(CAST(kp AS REAL)) FROM world WHERE kp IS NOT NULL HAVING COUNT(kp) > 0;
SELECT 'Cleanest air so far: score ' || MIN(CAST(aqi AS REAL)) || ', worst ' || MAX(CAST(aqi AS REAL)) FROM world WHERE aqi IS NOT NULL HAVING COUNT(aqi) > 0;
SELECT 'Most active day: ' || d || ' with ' || n || ' new moments' FROM (SELECT date(t, 'unixepoch') AS d, SUM(new) AS n FROM moments WHERE t > 0 GROUP BY d ORDER BY n DESC LIMIT 1);
SELECT 'Days of data: ' || COUNT(DISTINCT date(t, 'unixepoch')) FROM moments WHERE t > 0 HAVING COUNT(*) > 0;
SQL
grep -v -E '^(Error|.*error)' out/work/insights.raw > state/insights.txt
[ -s state/insights.txt ] || echo "The database had nothing to say yet." > state/insights.txt
if command -v julia > /dev/null 2>&1 && [ -s brain/corr.jl ]; then julia brain/corr.jl >> state/insights.txt 2>/dev/null || true; fi
exit 0
