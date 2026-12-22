#!/usr/bin/env bash
# Verify glue/dragonfly.js supports legacy args, verified Constellation state, and fails closed on unverified state.
set -euo pipefail
T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT

# 1. Legacy positional invocation
node glue/dragonfly.js "$T/legacy" 64 2 calm 1 0
head -c 8 "$T/legacy.png" | od -An -tx1 | grep -q "89 50 4e 47"

# 2. Verified state invocation (use state/verified_state.json if present, else fixture)
STATE_FILE="state/verified_state.json"
if [ ! -s "$STATE_FILE" ]; then
  STATE_FILE="$T/fixture_verified.json"
  cat > "$STATE_FILE" <<'JSON'
  {"schema":"constellation.verified-state/1","made":1800000000,"mood":"stormy","stage":2,"wing_tempo_bpm":124.5,"wing_cycles":1.3,"aurora_intensity":0.75,"provenance":{"verified":true,"rmx_sha256":"0123456789abcdef0123456789abcdef"}}
JSON
fi
node glue/dragonfly.js "$T/verified" 64 --state "$STATE_FILE" --require-verified
head -c 8 "$T/verified.png" | od -An -tx1 | grep -q "89 50 4e 47"

# 3. Fail-closed on unverified state
echo '{"schema":"constellation.verified-state/1","provenance":{"verified":false}}' > "$T/bad.json"
if node glue/dragonfly.js "$T/bad" 64 --state "$T/bad.json" --require-verified 2>/dev/null; then
  echo "FAIL: dragonfly.js accepted unverified state" >&2
  exit 1
fi
echo "verified_state dragonfly tests ok"
