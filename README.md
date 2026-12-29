# MacBook AI Server — \$0/Mo 24/7 Self-Hosted n8n + PostgreSQL 16 + Cloudflare Tunnel

Turn any spare MacBook (or \$5 Linux VPS) into a production-grade, 24/7 self-hosted AI automation server with **zero execution limits**, **PostgreSQL 16**, **zero open router ports**, and **automated 14-day rolling backups**.

> 📺 **Full Step-by-Step Video Build:** Watch on **OwnTheStackNow** → `[INSERT_EPISODE_01_YOUTUBE_URL]`

---

## Architecture

```text
┌─────────────────────────────┐         HTTPS / MCP (Zero Open Ports)
│  Your Daily Laptop / Phone  │ ───────────────────────────────────────┐
│  (Browser, Claude, Mobile)  │                                        │
└─────────────────────────────┘                                        ▼
                                                            ┌─────────────────────┐
                                                            │  Cloudflare Edge    │
                                                            │  (Zero Trust HTTPS) │
                                                            └──────────┬──────────┘
                                                                       │ Outbound Encrypted Tunnel
┌──────────────────────────────────────────────────────────────────────┼──────────────────┐
│  Old MacBook (or Linux VPS) — 24/7 Headless Server                   │                  │
│                                                                      ▼                  │
│  ┌─────────────────────┐   Docker Internal Net   ┌─────────────────────────┐            │
│  │  cloudflared (256M) │ ──────────────────────► │  n8n Server (4 GB cap)  │            │
│  │  (Zero exposed IPs) │                         │  127.0.0.1:5678 only    │            │
│  └─────────────────────┘                         └────────────┬────────────┘            │
│                                                               │                         │
│                                                               ▼                         │
│                                                  ┌─────────────────────────┐            │
│                                                  │  PostgreSQL 16 (1 GB)   │            │
│                                                  │  + 14-Day Auto Backups  │            │
│                                                  └─────────────────────────┘            │
└─────────────────────────────────────────────────────────────────────────────────────────┘
```

### Why This Beats Basic Tutorials
- **PostgreSQL 16 (Not SQLite):** Prevents database lockups and corruption when multiple AI agents fire webhooks simultaneously.
- **Loopback-Only Port Binding (`127.0.0.1:5678`):** Your n8n instance is never exposed raw on your local LAN or public router—all external webhooks route through Cloudflare's outbound encrypted tunnel.
- **Automatic Execution Pruning:** Keeps SSD usage flat forever (`EXECUTIONS_DATA_MAX_AGE=168` hours / `10,000` records max).
- **Hard Memory Caps:** Prevents runaway containers from freezing your laptop (`1 GB` Postgres, `4 GB` n8n, `256 MB` cloudflared).
- **14-Day Rolling Backups:** One-command PostgreSQL dump + encrypted `n8n_data` archive rotation.

---

## 5-Minute Quickstart

### 1. Prepare Your Spare Mac (Skip if Using a Linux VPS)
1. Install **[OrbStack](https://orbstack.dev)** (strongly recommended over Docker Desktop on older Intel Macs — dramatically lower idle CPU, RAM, and fan noise) or Docker Desktop.
2. In OrbStack / Docker settings, cap VM memory to **6–8 GB** (on a 16 GB machine) so macOS stays responsive.
3. Prevent macOS from sleeping while plugged into AC power (display turns off after 15 min, server stays online 24/7):
   ```bash
   sudo pmset -c sleep 0 disksleep 0 displaysleep 15
   ```
   *(Verify anytime with `pmset -g`.)*

### 2. Clone & Launch Locally
```bash
git clone https://github.com/ownthestacknow/macbook-ai-server.git
cd macbook-ai-server
chmod +x scripts/setup-server.sh scripts/backup-n8n.sh
./scripts/setup-server.sh
```
The setup script automatically generates a cryptographically strong `N8N_ENCRYPTION_KEY` and `POSTGRES_PASSWORD`, writes `.env` with `chmod 600`, pulls images, and starts PostgreSQL 16 + n8n.

> ⚠️ **CRITICAL:** Copy `N8N_ENCRYPTION_KEY` from `.env` into your password manager immediately. Every API key and credential you save inside n8n is encrypted with it—if you lose this key, backups cannot decrypt your credentials.

Open `http://localhost:5678` to confirm n8n is live locally.

### 3. Add Free HTTPS Webhooks With Cloudflare Tunnel (Zero Open Ports)
1. Add your domain to **Cloudflare Free DNS**.
2. Go to **Cloudflare Zero Trust → Networks → Tunnels → Create a tunnel** (choose `Cloudflared`).
3. Copy the tunnel token into `CLOUDFLARE_TUNNEL_TOKEN` inside `.env`, and set `N8N_WEBHOOK_URL=https://n8n.yourdomain.com`.
4. Under the tunnel's **Public Hostname** tab, add:
   - **Subdomain:** `n8n` | **Domain:** `yourdomain.com`
   - **Service Type:** `HTTP` | **URL:** `n8n:5678` *(container-to-container over Docker network!)*
5. Re-run `./scripts/setup-server.sh` — it automatically detects `CLOUDFLARE_TUNNEL_TOKEN` and launches the `tunnel` profile.

### 4. Schedule Automated 14-Day Rolling Backups
Run a manual backup anytime:
```bash
./scripts/backup-n8n.sh
```
To run automatically every day at 3:00 AM, add a cron job (`crontab -e`):
```cron
0 3 * * * /path/to/macbook-ai-server/scripts/backup-n8n.sh >> /path/to/macbook-ai-server/backups/cron.log 2>&1
```

---

## Don't Have a Spare Laptop?
This exact `docker-compose.yml` works identically on any **\$5–\$7/month Ubuntu VPS** (Hostinger, DigitalOcean, Hetzner, Railway) with Docker installed—just skip Step 1.

---

## Next in the OwnTheStackNow Series
- **Episode 2:** Deploying a 5-Agent Autonomous Team directly onto this server (`Scout → Writer → Sender → Handler → Analyst`)
- **Episode 3:** Connecting Sub-500ms ElevenLabs Voice AI Webhooks to this n8n instance
- **Episode 4:** Controlling this server remotely from Claude Desktop via Instance-Level MCP

## License
MIT — build, fork, and own your stack.
