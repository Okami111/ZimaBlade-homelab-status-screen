[Previous](./02-first-boot.md) · [Index](../README.md) · [Next](./04-server-exporters.md)

# Step 3: Install the monitoring stack on the SE

Five containers run on the SE from one compose file. All of them use the host network, so no port mapping is needed.

| Container | Port | Job |
| --- | --- | --- |
| prometheus | 9090 | Collects and stores every number, 30 days kept |
| grafana | 3000 | Dashboards, the screen and metric alerts |
| uptime-kuma | 3001 | Checks every service and app, plus Discord and phone alerts |
| node-exporter | 9100 | The SE's own health, so the monitor is monitored too |
| heartbeat | none | Pings healthchecks.io every 5 minutes while the stack is healthy |

## 3.1 Make the folders

Run these in the SE's terminal:

```bash
sudo mkdir -p /DATA/AppData/monitoring/prometheus/data
sudo mkdir -p /DATA/AppData/monitoring/grafana/data
sudo mkdir -p /DATA/AppData/monitoring/grafana/provisioning/datasources
sudo mkdir -p /DATA/AppData/monitoring/uptime-kuma
cd /DATA/AppData/monitoring
```

## 3.2 The compose file

```bash
sudo tee /DATA/AppData/monitoring/docker-compose.yml > /dev/null <<'EOF'
services:
  prometheus:
    image: prom/prometheus:latest
    container_name: prometheus
    restart: unless-stopped
    network_mode: host
    user: "65534:65534"
    command:
      - --config.file=/etc/prometheus/prometheus.yml
      - --storage.tsdb.path=/prometheus
      - --storage.tsdb.retention.time=30d
      - --storage.tsdb.retention.size=8GB
      - --web.enable-lifecycle
    volumes:
      - ./prometheus/prometheus.yml:/etc/prometheus/prometheus.yml:ro
      - ./prometheus/kuma_api_key:/etc/prometheus/kuma_api_key:ro
      - ./prometheus/data:/prometheus

  grafana:
    image: grafana/grafana:latest
    container_name: grafana
    restart: unless-stopped
    network_mode: host
    environment:
      - GF_SECURITY_ADMIN_USER=admin
      - GF_SECURITY_ADMIN_PASSWORD=${GF_ADMIN_PASSWORD}
      - GF_AUTH_ANONYMOUS_ENABLED=true
      - GF_AUTH_ANONYMOUS_ORG_ROLE=Viewer
      - GF_AUTH_ANONYMOUS_HIDE_VERSION=true
      - GF_USERS_DEFAULT_THEME=dark
      - GF_ANALYTICS_REPORTING_ENABLED=false
    volumes:
      - ./grafana/data:/var/lib/grafana
      - ./grafana/provisioning:/etc/grafana/provisioning:ro

  uptime-kuma:
    image: louislam/uptime-kuma:2
    container_name: uptime-kuma
    restart: unless-stopped
    network_mode: host
    volumes:
      - ./uptime-kuma:/app/data

  node-exporter:
    image: quay.io/prometheus/node-exporter:latest
    container_name: node-exporter
    restart: unless-stopped
    network_mode: host
    pid: host
    command:
      - --path.rootfs=/host
    volumes:
      - /:/host:ro,rslave

  heartbeat:
    image: curlimages/curl:latest
    container_name: heartbeat
    restart: unless-stopped
    network_mode: host
    environment:
      - HC_PING_URL=${HC_PING_URL}
    # curl reads HC_PING_URL from the environment itself (--variable), so there is no $ here.
    # ZimaOS rewrites $$ when it saves an app, which left the ping URL blank.
    entrypoint: ["/bin/sh", "-c"]
    command:
      - |
        while true; do
          if curl -fsS -m 10 http://localhost:9090/-/healthy >/dev/null &&
             curl -fsS -m 10 http://localhost:3000/api/health >/dev/null &&
             curl -fsS -m 10 http://localhost:3001 >/dev/null; then
            curl -fsS -m 10 --retry 3 --variable %HC_PING_URL --expand-url "{{HC_PING_URL}}" >/dev/null
          else
            curl -fsS -m 10 --retry 3 --variable %HC_PING_URL --expand-url "{{HC_PING_URL}}/fail" >/dev/null
          fi
          sleep 300
        done
EOF
```

## 3.3 Secrets file

The Grafana password and the healthchecks.io link live in `.env`, never in the compose file. You get the link in [Step 9](09-alerts.md), so a placeholder is fine for that one. **Change `pick-a-long-password` now.** Grafana only reads it on its very first start, so editing it later does nothing.

```bash
sudo tee /DATA/AppData/monitoring/.env > /dev/null <<'EOF'
GF_ADMIN_PASSWORD=pick-a-long-password
HC_PING_URL=https://hc-ping.com/replace-in-step-9
EOF
sudo chmod 600 /DATA/AppData/monitoring/.env
```

## 3.4 Prometheus config

This lists the targets every build has. The optional ones (GPU, [OPNsense](https://github.com/Okami111/zimaboard2-opnsense-firewall), UPS) are added in their own steps. The three `server-` targets show DOWN until Step 4. That's expected.

**Replace `192.168.1.10` with your server's address** in all three places before you run this.

```bash
sudo tee /DATA/AppData/monitoring/prometheus/prometheus.yml > /dev/null <<'EOF'
global:
  scrape_interval: 30s
  scrape_timeout: 10s
  evaluation_interval: 30s

scrape_configs:
  - job_name: prometheus
    static_configs:
      - targets: ['localhost:9090']

  - job_name: sentinel-node
    static_configs:
      - targets: ['localhost:9100']
        labels: {host: sentinel}

  - job_name: uptime-kuma
    basic_auth:
      username: kuma
      password_file: /etc/prometheus/kuma_api_key
    static_configs:
      - targets: ['localhost:3001']
        labels: {host: sentinel}

  - job_name: server-node
    static_configs:
      - targets: ['192.168.1.10:9100']
        labels: {host: server}

  - job_name: server-cadvisor
    static_configs:
      - targets: ['192.168.1.10:8088']
        labels: {host: server}

  - job_name: server-smart
    scrape_interval: 60s
    static_configs:
      - targets: ['192.168.1.10:9633']
        labels: {host: server}
EOF
echo 'replace-in-step-6' | sudo tee /DATA/AppData/monitoring/prometheus/kuma_api_key > /dev/null
```

Keep the job names exactly as written. The Status Board and the alert rules look for them by name.

Later steps add jobs to the end of this file with `tee -a`. Each of those blocks must run **once only**: running one twice adds the job twice, and Prometheus refuses a config with a duplicated job.

## 3.5 Grafana data source

This connects Grafana to Prometheus automatically on first start.

```bash
sudo tee /DATA/AppData/monitoring/grafana/provisioning/datasources/prometheus.yml > /dev/null <<'EOF'
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    uid: prometheus
    access: proxy
    url: http://localhost:9090
    isDefault: true
EOF
```

## 3.6 Permissions and start

Prometheus runs as user 65534 and Grafana as 472, so their folders must belong to those users.

```bash
sudo chown -R 65534:65534 /DATA/AppData/monitoring/prometheus
sudo chown -R 472:472 /DATA/AppData/monitoring/grafana
cd /DATA/AppData/monitoring
sudo docker compose up -d
sudo docker compose ps
```

If `docker compose` fails with an unknown flag or config error, put `--config /tmp` after `docker`: `sudo docker --config /tmp compose up -d`. ZimaOS needs the same for `docker build` in the [kiosk guide](https://community.zimaspace.com/t/guide-touchscreen-kiosk-dashboard-on-zimaboard-2-using-docker-x-org-chromium/8362).

## 3.7 Check it

```bash
curl -s http://localhost:9090/-/healthy
curl -s http://localhost:3000/api/health
curl -sI http://localhost:3001 | head -1
curl -s http://localhost:9100/metrics | grep node_boot_time
```

You should see `Prometheus Server is Healthy.`, a small JSON with `"database": "ok"`, an HTTP status line, and one `node_boot_time_seconds` line. Then open `http://192.168.1.20:9090/targets` (your SE's address). `prometheus` and `sentinel-node` should be UP.

---

[Previous](./02-first-boot.md) · [Index](../README.md) · [Next](./04-server-exporters.md)
