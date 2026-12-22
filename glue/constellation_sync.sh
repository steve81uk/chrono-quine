#!/usr/bin/env bash
# Fetch verified public world state from steve81uk/constellation (fail-closed).
# Stored under world/ (public), cleanly separated from state/ which glue/vault.sh seals into vault.gpg with STATE_KEY.
set -euo pipefail
URL="${CONSTELLATION_STATE_URL:-https://raw.githubusercontent.com/steve81uk/constellation/main/state/verified_state.json}"
OUT="${1:-world/verified_state.json}"
mkdir -p "$(dirname "$OUT")"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
curl -fsSL --max-time 25 --retry 2 -A "chrono-quine/1.0" "$URL" -o "$tmp"
jq -e '.schema == "constellation.verified-state/1" and .provenance.verified == true and (.provenance.rmx_sha256 | type == "string" and length >= 16)' "$tmp" > /dev/null
mv "$tmp" "$OUT"
echo "constellation-sync: verified state updated ($(jq -r '.mood + " stage=" + (.stage|tostring) + " rmx=" + .provenance.rmx_sha256[0:12]' "$OUT"))"
