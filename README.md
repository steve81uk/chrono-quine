# Chrono-Quine

A friendly pocket companion that runs free on GitHub Actions and talks to you on Telegram. Its persona is **Glyphwake**, a small painted dragonfly that grows and changes mood with your data.

## What it does
- Turns phone sensor readings into glyph tokens and checks for structure beyond a shuffled null (Prolog, same method used on Linear A and Voynich seed corpora).
- Pulls public world data: space weather, earthquakes, NASA events, local weather, air quality, flood notices, UK grid carbon.
- Sends a friendly Telegram summary, voice notes, a glyph constellation image and video, an hourly brain report and charts.
- Sleep mode (/quiet 23:00 08:30): messages are held overnight and sent as one morning summary.
- Reminders, to-dos, forecasts and a daily brief.

## Glyphwake the dragonfly
A painted-3D character drawn by glue/dragonfly.js: toon shading, anime outlines, oil-paint brush filter. It has four growth stages (nymph, fledgling, dragonfly, elder) and six moods (calm, happy, sleepy, stormy, rainy, lonely) driven by moments recorded, space weather, air pressure, the clock and how long you have been quiet. Space-weather moods follow a steady Kp, not one reading: the same drift-and-hysteresis method as RoninHealthEngine's DriftCalculator (rises with a 1 h half-life, settles with 6 h; stormy from 5, ending below 4.5), so a single jumpy reading can't flip the mood (glue/steady.js, tests/steady.sh). Send /face for a picture and a short flying clip, or /face happy to pick a mood. It also arrives once a day. Drop your own paintings in art/ and they replace the built-in drawing (see art/README.md).

## The daily sky drop
Set the repository variable `CONSTELLATION_URL` to your published [Constellation](https://github.com/steve81uk/constellation) page. Once a day, outside quiet hours, Glyphwake then sends that night's Sky Song as a voice note and the punched card as a photo, captioned with Kp, the song's tempo and key, the mood tier and the Cambridge outbreak count. /sky sends it now. It reads only the public `bulletin.json`, and nothing personal leaves the vault. Leave the variable unset and nothing changes.

## Languages
- Rust: core/ orchestrator and guards, bridge/ WASM sensor page
- Elixir: hypotheses/ parallel branches
- Prolog: cipher/ structure tests
- Lua: reflex/ hot-swappable reflexes
- JavaScript (Node): glue/dragonfly.js and glue/art.js renderers
- Bash, AWK, Perl, Julia, SQLite, gnuplot: glue/, brain/
- Ebb and Glyphscript: lang/ small project languages

## World data
`glue/fetch.sh` takes the space weather from the [Yggdrasil observatory](https://github.com/steve81uk/yggdrasil-observatory)'s
`data/space.json` (1 KB, `yggdrasil.space/1`), so Glyphwake reports the same Kp as the observatory and also gets solar
wind, Bz, flare class, aurora odds and the closest asteroid in one request. If the digest is missing, malformed or more
than three hours old it falls back to NOAA directly (`kp.src` says which). `SPACE_URL` overrides the address for testing.

## Secrets
TG_TOKEN, TG_CHAT and STATE_KEY (Settings > Secrets and variables > Actions). TG_SECRET only for webhook mode. Never commit them.

## Safety and privacy
- No push trigger, so commits cannot loop. State commits carry [skip ci].
- Hourly run cap. Self-mutation only under reflex/ and cipher/rules/, with rollback if verify fails.
- Personal state is encrypted in vault.gpg.

## Docs
- [Run your own](docs/SELF_HOSTING.md)
- [Plan and status](docs/PLAN.md)
- [Painted art guide](art/README.md)
- [Aim](AIM.md)
