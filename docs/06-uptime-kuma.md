[Previous](./05b-ups.md) · [Index](../README.md) · [Next](./07-grafana-dashboards.md)

# Step 6: Uptime Kuma checks, Discord and ntfy

Uptime Kuma checks each app once a minute and alerts you when one goes down or comes back. You can use Discord, ntfy push notifications to your phone, or both. This guide sets up both.

## 6.1 First run

1. Open `http://192.168.1.20:3001` (your SE).
2. Uptime Kuma 2 asks which database to use. Pick the built-in **SQLite**.
3. Create the admin account. Give it its own password manager entry.

## 6.2 Discord webhooks

Skip this if you only want phone alerts.

1. In your Discord server, create a private text channel, for example `#homelab-alerts`.
2. **Edit Channel > Integrations > Webhooks > New Webhook**. Name it `Uptime Kuma` and copy its URL.
3. Make a second webhook named `Grafana` for [Step 9](09-alerts.md).
4. Treat both URLs like passwords. Anyone with one can post into the channel. If one ever shows in a screenshot, delete it and make a new one.
5. In Uptime Kuma: **Settings > Notifications > Setup Notification**. Set **Notification Type** to **Discord** (check this first: if it says Telegram, the form asks for a Bot Token and the test fails with a 404). Paste the URL into **Discord Webhook URL**. Tick **Default enabled** and **Apply on all existing monitors**. Press **Test**, then **Save**.

## 6.2b Phone push with ntfy

ntfy sends alerts straight to your phone through the free ntfy.sh server, so nothing extra runs on the SE. It works like a private channel: you make up a secret topic name, your phone subscribes to it, and Uptime Kuma posts to it.

1. Install the ntfy app on your phone (Android or iOS).
2. Make a long, random topic name. On ntfy.sh there's no sign-up, so the topic name works like a password ([ntfy docs](https://docs.ntfy.sh/publish/)). This makes one on the SE. ZimaOS has no `openssl`, so it uses the kernel's random UUID:

```bash
echo "homelab-$(cat /proc/sys/kernel/random/uuid)"
```

3. Save the topic in your password manager. In the ntfy app, tap **+**, paste the topic, leave the server as `ntfy.sh` and tap **Subscribe**.
4. Test it from the SE: `curl -d "Test from sentinel" https://ntfy.sh/<your-topic>`. The push should land within seconds.
5. In Uptime Kuma: **Settings > Notifications > Setup Notification**, type **Ntfy**, server URL `https://ntfy.sh`, your topic, priority 5. Tick **Default enabled** and **Apply on all existing monitors**, then **Test** and **Save**.

## 6.3 The monitors

**Add New Monitor** for each app. Use these settings on every monitor: heartbeat interval 60 seconds, retries 2, retry interval 30 seconds. Two retries stop a single slow answer from sending an alert.

Name monitors in plain words, with no IP addresses: the names show on the screen. Put them in groups so the status page reads well.

**Three monitors every build should have.** The Status Board's Internet tile looks for a monitor named exactly `Internet`.

| Group | Monitor name | Type | Target |
| --- | --- | --- | --- |
| Network | Router | Ping | `192.168.1.1`, your router or firewall |
| Network | Internet | Ping | `1.1.1.1` |
| Server | Server | Ping | `192.168.1.10`, your server |

**Then one monitor per app.** Use the port [Step 1](01-collect-server-details.md)'s `docker ps` showed for each app. Apps installed from the ZimaOS App Store often use a different port from the app's default, so go by `docker ps`, not this table. Some common apps and the address that proves each one is really working:

| App | Type | Target (default port) | Notes |
| --- | --- | --- | --- |
| Jellyfin | HTTP(s) - Keyword | `http://192.168.1.10:8096/health`, keyword `Healthy` | |
| Plex | HTTP(s) | `http://192.168.1.10:32400/identity` | |
| Immich | HTTP(s) - Keyword | `http://192.168.1.10:2283/api/server/ping`, keyword `pong` | |
| Sonarr, Radarr, Prowlarr | HTTP(s) | `http://192.168.1.10:8989/ping`, `:7878/ping`, `:9696/ping` | |
| Jellyseerr or Overseerr | HTTP(s) | `http://192.168.1.10:5055/api/v1/status` | |
| qBittorrent, Deluge | HTTP(s) | `http://192.168.1.10:8080`, `:8112` | If it runs behind a VPN container, this also fails when the VPN container is down |
| Vaultwarden | HTTP(s) | `http://192.168.1.10:<port>/alive` | |
| Nextcloud | HTTP(s) - Keyword | `http://192.168.1.10:<port>/status.php`, keyword `"installed":true` | |
| Home Assistant | HTTP(s) | `http://192.168.1.10:8123` | |
| Portainer | HTTP(s) | `https://192.168.1.10:9443`, tick **Ignore TLS/SSL errors** | |
| Any other app with a web page | HTTP(s) | `http://192.168.1.10:<port>` | An answer of any kind counts as up |
| A game server or anything without a web page but with a port | TCP Port | `192.168.1.10`, its port | |
| Grafana (on the SE) | HTTP(s) | `http://localhost:3000/api/health` | Group: Monitoring |
| Prometheus (on the SE) | HTTP(s) | `http://localhost:9090/-/healthy` | Group: Monitoring |

Containers with no port at all (databases, bots, Tailscale, tunnels) can't be checked here. Grafana watches those in [Step 9](09-alerts.md) instead.

## 6.4 Status page

1. **Status Pages > New Status Page**. Name `Homelab`, slug `homelab`.
2. Add every group, then **Save**.

It gives you a one-page view from your phone, over a VPN such as Tailscale if you're away from home.

## 6.5 API key for Prometheus

Prometheus reads Kuma's up/down states so the screen can show them.

1. **Settings > API Keys > Generate**. Name it `prometheus` and copy the key. It's shown once.
2. Once the first key exists, Kuma stops accepting the password for its metrics page. That's what we want.
3. Save the key and reload Prometheus:

```bash
echo 'PASTE-THE-KEY-HERE' | sudo tee /DATA/AppData/monitoring/prometheus/kuma_api_key > /dev/null
sudo chown 65534:65534 /DATA/AppData/monitoring/prometheus/kuma_api_key
curl -X POST http://localhost:9090/-/reload
```

4. The `uptime-kuma` target on the Targets page turns UP. In Prometheus, the query `monitor_status` now returns one line per monitor: 1 is up, 0 is down.

---

[Previous](./05b-ups.md) · [Index](../README.md) · [Next](./07-grafana-dashboards.md)
