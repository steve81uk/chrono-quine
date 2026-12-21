# Chrono-Quine

Self-healing polyglot project that runs on GitHub Actions. Telegram persona: Glyphwake.

Phone sensors are quantised into glyph tokens (still/walk/shake x dark/dim/bright x compass octant). Prolog tests whether the stream has structure beyond a shuffled null, the same method applied to Linear A and Voynich seed corpora. Elixir runs hypothesis branches in parallel, Lua holds hot-swappable reflexes, Rust supervises and guards mutations.

## Languages
- Rust: core/ (orchestrator, guards) and bridge/ (WASM sensor page)
- Elixir: hypotheses/
- Prolog: cipher/
- Lua: reflex/
- Bash: glue/ (thin Telegram, TTS, STT glue)
- JS: relay/worker.js (optional Telegram webhook relay only)

## Secrets (Settings > Secrets and variables > Actions)
- TG_TOKEN: bot token from @BotFather
- TG_CHAT: your numeric chat id
- TG_SECRET: only for webhook mode (random string)

## Workflows
- heartbeat: cron every 30 min, plus repository_dispatch (sensor, user_msg, evolve). gate -> verify -> tick, with automatic rollback.
- pages: builds the Rust WASM sensor page to GitHub Pages (run manually once).
- telegram-webhook: set, check or delete the Telegram webhook.

## Safety
- No push trigger, so commits cannot loop. State commits carry [skip ci].
- Hourly run cap in the gate job.
- Self-mutation allowed only under reflex/ and cipher/rules/.
- Never commit tokens.
