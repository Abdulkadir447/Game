# Connecting Arena Agent to Your Local Machine (PC)

**LM = your local machine.** This guide explains how this Arena agent
can work with files/Godot on *your* PC — and the honest limits.

## The short answer

Arena Agent Mode runs in a **cloud sandbox**. It cannot see your PC's
`127.0.0.1`, your files, or your Godot install directly, and its
outbound internet is allow-listed (GitHub/npm/PyPI only) — so it
cannot curl a tunnel URL to your PC either. There is **no
"Connect local machine" button** in Arena.

You connect them with a **bridge** in one of two ways:

| Way | How it works | Best for |
|---|---|---|
| **A. Skainet Bridge** (recommended) | A small program on your PC exposes your machine to the AI via REST/MCP + a private tunnel | Letting the AI run Godot, read/edit files, run tests on your PC |
| **B. GitHub workflow** (already set up) | Arena edits this repo → you pull on your PC → run tests → paste output back | Zero extra software; works today |

---

## Way A — Skainet Bridge (`IvanSkainet/arena-agent`)

"One process, one port" local automation bridge: REST + MCP +
browser extension, token-authenticated. Latest release v4.172.0.

### 1. Install on your PC

1. Download the ZIP: <https://github.com/IvanSkainet/arena-agent/releases/latest>
   (`arena-agent-v4.172.0.zip`, ~4 MB)
2. Extract it:
   - Windows: `C:\Users\You\arena-bridge`
   - Linux/macOS: `~/arena-bridge`
3. Run the installer:
   - Windows: double-click `install.bat`
   - Linux/macOS: `chmod +x install.sh && ./install.sh`
   - It creates `token.txt` (your credential) and asks before
     installing any optional component. Python 3.10+ required.

### 2. Verify it is running

```bash
curl http://127.0.0.1:8765/health       # health check
curl http://127.0.0.1:8765/v1/version   # version + platform
```

Open the dashboard: <http://127.0.0.1:8765/gui>

### 3. Expose it to the cloud AI (tunnel)

The Arena sandbox cannot reach `127.0.0.1` on your PC, so the bridge
must be reachable over HTTPS. The bridge supports Tailscale,
Cloudflared, ZeroTier, ngrok and bore with automatic failover:

```bash
# See providers + public URL (needs your token)
curl -sH "Authorization: Bearer $(cat ~/arena-bridge/token.txt)" \
  http://127.0.0.1:8765/v1/tunnels/status | jq

# Ask the bridge where clients should connect right now
curl -sH "Authorization: Bearer $(cat ~/arena-bridge/token.txt)" \
  http://127.0.0.1:8765/v1/tunnels/active
```

- **Recommended: Tailscale Funnel** — private TLS hostname, no port
  forwarding. Install from <https://tailscale.com/download>.
- Fallbacks: `cloudflared`, `ngrok` (needs free authtoken), `bore`
  (zero-account).

### 4. Hand the AI the URL + credential

```text
Base URL: https://<your-tunnel-hostname>
Auth:     Authorization: Bearer <credential from token.txt>
```

> ⚠️ **Security:** `token.txt` can run commands on your PC. Only
> share it over a private channel, use Tailscale (private network)
> rather than a public tunnel where possible, and rotate it if it
> ever leaks. **Never paste it in a public chat/forum.**

### 5. Browser extension (for web chats)

The bridge ships an **Arena Chat Bridge** browser extension that
watches assistant messages for ```` ```arena-tool ```` blocks,
executes them locally, and inserts the result back into the chat.
Load it unpacked: `chrome://extensions` → Developer mode →
Load unpacked → select the bridge's `chat_extension/` folder.
Supports ChatGPT, Claude, Gemini, Grok, Perplexity, OpenRouter,
DeepSeek, Kimi, Qwen and a generic fallback.

> **Agent Mode note:** the extension targets normal web chats.
> Inside *this* Agent Mode sandbox, outbound hosts are allow-listed,
> so the sandbox `bash` tool still cannot reach your tunnel URL.
> For Agent Mode, use Way B below (or run a local agent — e.g.
> Claude Code on your PC — pointed at the bridge's MCP endpoint,
> where `127.0.0.1:8765` *is* reachable).

---

## Way B — GitHub workflow (works right now, no bridge needed)

This repo already supports it:

1. Arena edits code here and you see the changes.
2. On your PC: `git pull` (or clone fresh), open in Godot, press F5.
3. Run the test suite: `./tools/headless_test.sh`
   (checker → import → compile check → tests → 180-frame run).
4. Paste any error output back into Arena — it fixes and re-pushes.

This is slower than a live bridge but needs zero extra software
and zero security risk. It is the default until you set up Way A.

---

## Which should you pick?

- **Just want to run/test the game?** → Way B. Done already.
- **Want the AI to run Godot / edit files on your PC live?** →
  Way A (Skainet Bridge + Tailscale), ideally with a local agent
  (Claude Code) that can reach `127.0.0.1:8765`.
- **Want AI help *inside* the Godot editor?** → GodotAI plugin
  (Ollama/LM Studio, local) — see `docs/TOOLS.md` and the Godot
  Asset Library. That connects Godot to your local model, not
  Arena to your PC.

Tell Arena which way you chose and it will walk you through the
next step (e.g. "I installed the bridge, here is my tunnel URL —
run the headless test on my PC").
