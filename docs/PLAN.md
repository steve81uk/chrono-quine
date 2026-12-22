# Plan and status

## Aim
A friendly pocket companion that turns phone sensors and public world data (space weather, quakes, local weather, air quality) into a daily picture, a calm summary, and a creature that grows with the data. It runs free on GitHub Actions and talks through Telegram. Your data stays encrypted.

## Working now
- Heartbeat every 30 minutes with verify, rollback and an hourly run cap.
- Encrypted vault for personal state (vault.gpg, key in the STATE_KEY secret).
- Sleep mode: quiet hours, held messages, one good-morning summary.
- World data, hourly brain (SQLite, Julia, gnuplot), reminders, voice notes in and out.
- Glyph constellation art and video.
- Glyphwake the dragonfly: built-in painted 3D renderer, four growth stages, six moods, a short flying clip, sent to Telegram daily and on /face.

## Dragonfly rules
- Stage by moments recorded: under 40 nymph, 40 fledgling, 200 dragonfly, 800 elder.
- Mood priority: forced by /face <mood>, sleepy 22:00-07:00, stormy while the steady Kp is in storm (reaches 5, ends below 4.5; glue/steady.js), lonely after 24 hours without a message from you, rainy when pressure falls 1.5 or more, happy when the steady Kp is quiet (under 4, or back under 3.5 after unsettled) and air is good, otherwise calm.

## Daily sky drop
- glue/sky.sh: Constellation's bulletin as a Telegram voice note (Sky Song) and photo (punched card), once a day, never in quiet hours, never the same bulletin twice. Needs the CONSTELLATION_URL variable. /sky sends it now.

## Next
- Upload the painted portraits to art/ so they replace the built-in renderer.
- Overlay live data (stars per moment, habit dots) on painted art.
- Wake and sleep animation, and seasonal outfits.
- Wider tests for every glue script.
