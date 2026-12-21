// Cloudflare Worker: Telegram webhook -> GitHub repository_dispatch.
// Secrets to set in Cloudflare: TG_SECRET, TG_CHAT, GH_PAT, REPO (steve81uk/chrono-quine)
export default {
  async fetch(req, env) {
    if (req.method !== "POST") return new Response("ok");
    if (req.headers.get("X-Telegram-Bot-Api-Secret-Token") !== env.TG_SECRET)
      return new Response("forbidden", { status: 403 });
    const m = (await req.json()).message;
    if (!m || String(m.chat.id) !== env.TG_CHAT) return new Response("ignored");
    const client_payload = {
      kind: m.voice ? "voice" : "text",
      text: m.text || "",
      file_id: m.voice ? m.voice.file_id : ""
    };
    await fetch(`https://api.github.com/repos/${env.REPO}/dispatches`, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${env.GH_PAT}`,
        Accept: "application/vnd.github+json",
        "User-Agent": "glyphwake-relay",
        "X-GitHub-Api-Version": "2022-11-28"
      },
      body: JSON.stringify({ event_type: "user_msg", client_payload })
    });
    return new Response("ok");
  }
};
