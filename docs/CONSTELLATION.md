# Constellation Integration & Vault Privacy

## Verified World State (`constellation.verified-state/1`)

`steve81uk/constellation` generates and proves tonight's world state using `relicmix` (`remix.py --verify` across `assembly`, `algol`, and `lisp`).

- `glue/constellation_sync.sh` pulls `state/verified_state.json` from `steve81uk/constellation` into **`world/verified_state.json`** (cleanly separated from `state/`, which `heartbeat.yml` seals into `vault.gpg`) and fails closed if `provenance.verified !== true` or `rmx_sha256` is missing.
- `glue/dragonfly.js` accepts `--state <path>` (or `VERIFIED_STATE_FILE` env var) and optional `--require-verified` to drive `mood`, `stage`, `wing_cycles` (wing beat tempo from StemLab's `song.json` + smoothed Kp), and `aurora_intensity` instead of only hard-coded thresholds.
- `.github/workflows/constellation-sync.yml` runs `tests/smoke.sh` and `tests/verified_state.sh`, refreshes `world/verified_state.json` every 6 hours, and commits with `[skip ci]`.

## Required Secret: `STATE_KEY`

**Privacy rule:** world data is public; personal data (`state/`, `lang/rules.gs`, `lang/ebb.eb`, `lang/ebb.eb.graves`) stays inside `vault.gpg`.

- `glue/vault.sh` encrypts `vault.gpg` with `gpg --symmetric --cipher-algo AES256 --s2k-digest-algo SHA512` using the `STATE_KEY` GitHub Actions secret.
- Once `STATE_KEY` is saved under `Settings -> Secrets and variables -> Actions`, the next `heartbeat` run creates `vault.gpg` and removes plain-text `state/` from git tracking (`git rm -r --cached state ...`).
- **Do not change `STATE_KEY` once `vault.gpg` exists** — `vault.sh open` will fail closed with `could not open it (wrong key?)`.
