# Constellation Integration & Vault Privacy

## Verified World State (`constellation.verified-state/1`)

`steve81uk/constellation` generates and proves tonight's world state using `relicmix` (`remix.py --verify` across `assembly`, `algol`, and `lisp`).

- `glue/constellation_sync.sh` pulls `state/verified_state.json` from `steve81uk/constellation` and fails closed if `provenance.verified !== true` or `rmx_sha256` is missing.
- `glue/dragonfly.js` accepts `--state <path>` (or `VERIFIED_STATE_FILE` env var) and optional `--require-verified` to drive `mood`, `stage`, `wing_cycles` (wing beat tempo from StemLab's `song.json` + smoothed Kp), and `aurora_intensity` instead of only hard-coded thresholds.
- `.github/workflows/constellation-sync.yml` refreshes `state/verified_state.json` every 6 hours, runs `tests/verified_state.sh`, and commits with `[skip ci]`.

## Required Secret: `STATE_KEY`

**Privacy rule:** world data is public; personal data (home location, sleep hours, movement, Telegram state, glyph history) must stay inside `vault.gpg`.

Before running personal state updates in CI, add the `STATE_KEY` repository secret:
1. Open `https://github.com/steve81uk/chrono-quine/settings/secrets/actions`
2. Click **New repository secret**
3. Name: `STATE_KEY`
4. Value: a strong passphrase for `glue/vault.sh` (`gpg --symmetric`)

Without `STATE_KEY`, `glue/vault.sh` cannot open or seal `vault.gpg`.
