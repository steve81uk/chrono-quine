# What this project is for

Chrono-Quine, with its Telegram voice Glyphwake, is a **personal pattern companion** that looks after itself.

It does five things, in a loop:

1. **Senses**: your phone's movement, light and compass, plus public feeds for weather, air, space weather, earthquakes and floods.
2. **Remembers**: every reading is saved in this repository, so nothing needs a server. World data (space weather, the dragonfly) can stay in plain sight; anything about the owner (home, quiet hours, local weather) lives only in the encrypted vault (vault.gpg, sealed with the STATE_KEY secret), so the git history keeps its memory without publishing it.
3. **Notices**: small rule languages (glyphscript and Ebb) learn which moments tend to follow which, and let old habits fade.
4. **Predicts**: a short forecast for the sky and a dream of your next few moments, always with an honest sense of how sure it is.
5. **Helps**: a daily brief, to-do list, reminders, a dashboard and a chat, kept quiet while you sleep.

The rules it lives by:

- It runs on free GitHub Actions and public data, with no paid services.
- It stays private: secrets never go into files.
- It is honest about what it does not know, and says so when the data is too thin.
- It may change itself in small, tested steps, and can undo a bad change.
- It never nags: quiet hours and snooze come first.
