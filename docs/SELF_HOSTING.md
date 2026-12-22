# Run your own Chrono-Quine

You need a free GitHub account and the Telegram app. No server, no computer, no coding.

1. Fork this repository on GitHub and make your fork **private**. It stores your data, and a private repo keeps it away from strangers.
2. In Telegram, message @BotFather, send /newbot and follow the steps. Copy the bot token it gives you.
3. Get your chat id: send any message to your new bot, then ask @userinfobot for your id (a number).
4. In your fork open Settings > Secrets and variables > Actions > New repository secret and add three secrets:
   - TG_TOKEN: the bot token
   - TG_CHAT: your chat id
   - STATE_KEY: a long random passphrase you make up (20+ characters). It encrypts your private state into vault.gpg. Save it in a password manager: if you lose it the vault cannot be opened.
5. Open the Actions tab, enable workflows, choose heartbeat, then Run workflow.
6. Message your bot. Useful commands: /home <town> for local weather, /quiet 23:00 08:30 for sleep mode, /snooze, /brain, /chart, /face.

Never paste tokens or the passphrase into chat, issues, or files in the repository.

## Privacy
- Personal state is encrypted into vault.gpg with STATE_KEY before each commit.
- If you fork an older copy, remove personal files from the Git history before making anything public.
- Without STATE_KEY the bot still runs but saves no personal state.

## Making it yours
- Add paintings to art/ (see art/README.md).
- Reflexes live in reflex/ (Lua). Rules for the glyph analyser live in cipher/ (Prolog).
- Quiet hours, home town and reminders are set from Telegram, so no code edits are needed.
