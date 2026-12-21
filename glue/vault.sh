#!/usr/bin/env bash
# Private vault: all personal state lives in one encrypted file (vault.gpg), never in plain text.
# Usage: vault.sh open | seal      (needs the STATE_KEY secret)
set -uo pipefail
V=vault.gpg
PRIVATE="state lang/rules.gs lang/ebb.eb lang/ebb.eb.graves"
SHAF="${RUNNER_TEMP:-/tmp}/vault.sha"
[ -n "${STATE_KEY:-}" ] || { echo "vault: STATE_KEY is not set"; exit 3; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
pack() {
  local list="" f
  for f in $PRIVATE; do [ -e "$f" ] && list="$list $f"; done
  # shellcheck disable=SC2086
  tar --sort=name --mtime='UTC 2020-01-01' --owner=0 --group=0 --numeric-owner -cf - $list 2> /dev/null | gzip -n -9 > "$1"
}
case "${1:-}" in
  open)
    if [ ! -f "$V" ]; then echo "vault: none yet (first run)"; echo "none" > "$SHAF"; exit 0; fi
    printf '%s' "$STATE_KEY" | gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-fd 0 --decrypt --output "$tmp/v.tgz" "$V" 2> /dev/null || { echo "vault: could not open it (wrong key?)"; exit 4; }
    tar xzf "$tmp/v.tgz" || { echo "vault: archive unreadable"; exit 5; }
    pack "$tmp/base.tgz"; sha256sum "$tmp/base.tgz" | cut -d' ' -f1 > "$SHAF"
    echo "vault: opened" ;;
  seal)
    pack "$tmp/new.tgz"
    new=$(sha256sum "$tmp/new.tgz" | cut -d' ' -f1)
    old=$(cat "$SHAF" 2> /dev/null || echo none)
    if [ "$new" = "$old" ] && [ -f "$V" ]; then echo "vault: unchanged"; exit 0; fi
    printf '%s' "$STATE_KEY" | gpg --batch --yes --quiet --pinentry-mode loopback --passphrase-fd 0 --symmetric --cipher-algo AES256 --s2k-digest-algo SHA512 --s2k-count 65011712 --output "$V" "$tmp/new.tgz" || { echo "vault: seal failed"; exit 6; }
    echo "$new" > "$SHAF"
    echo "vault: sealed" ;;
  *) echo "usage: vault.sh open|seal"; exit 2 ;;
esac
