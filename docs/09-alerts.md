[Previous](./08-kiosk.md) · [Index](../README.md) · [Next](./10-verification.md)

# Step 9: Alerts, and who watches the watcher

Alerts are split into three jobs so you never get the same problem twice:

- **Uptime Kuma** ([Step 6](06-uptime-kuma.md)): an app is down or back.
- **Grafana**: hardware and capacity, like a dead drive, a full drive or a hot CPU.
- **healthchecks.io**: the SE itself, your power or your internet has gone quiet.

## 9.1 Grafana contact point

1. **Alerting > Contact points > Add contact point**. Name `Discord`, integration **Discord**, paste the `Grafana` webhook from 6.2. Press **Test**.
2. **Alerting > Notification policies**. Set the default contact point to `Discord`, group by `alertname` and `job`, and set the repeat interval to 4h.
3. Give phone alerts a short format. **Alerting > Contact points > Notification Templates > Add notification template group**. Name it `phone`, paste this and save:

    ```
    {{ define "phone.title" -}}
    {{ if eq .Status "firing" }}🔴 {{ else }}✅ {{ end -}}
    {{ if eq .CommonLabels.alertname "DatasourceNoData" }}No data: {{ end -}}
    {{ or .CommonLabels.rulename .CommonLabels.alertname }}
    {{- end }}

    {{ define "phone.message" -}}
    {{ range .Alerts -}}
    {{ if eq .Status "resolved" }}Resolved: {{ end -}}
    {{ if eq .Labels.alertname "DatasourceNoData" }}Prometheus got no data for "{{ .Labels.rulename }}"{{ else }}{{ .Annotations.summary }}{{ end }}
    {{ end -}}
    {{ end }}
    ```

4. Open the `Discord` contact point again and **Add integration > Webhook**, method POST, with this URL:

    ```
    https://ntfy.sh/<your-topic>?tpl=yes&t=%7B%7B.title%7D%7D&m=%7B%7B.message%7D%7D
    ```

    `tpl`, `t` and `m` tell ntfy to show Grafana's title and message as they are ([ntfy docs](https://docs.ntfy.sh/publish/)). Under **Optional Webhook settings**, set **Title** to `{{ template "phone.title" . }}` and **Message** to `{{ template "phone.message" . }}`. Save, then **Test**. Each alert reaches your phone as one short line, such as **🔴 RAID degraded** with `RAID degraded: 1 drive(s) missing`. Without the template, ntfy shows Grafana's whole default message: labels, annotations and `localhost` links that don't open on a phone.

Only using ntfy? Make the contact point with the Webhook integration alone and name it `Phone`; pick that name wherever this page says `Discord`.

## 9.2 Alert rules

Every rule goes through the same form. The first one takes longest, because it also creates the folder and the evaluation group.

**Filling in the form, using rule 2 (RAID degraded) as the example.** **Alerting > Alert rules > New alert rule**, then:

1. **Section 1, Name:** `RAID degraded`.
2. **Section 2, query:** leave the data source on **Prometheus**. On the right, above the Metric box, switch **Builder** to **Code** and paste the query from the table below. Ignore the Metric and Label filters boxes; Code mode replaces them.
3. **Section 2, Alert condition:** set **WHEN QUERY** to **IS ABOVE** and the box to `0`, as in the table's Condition column. Click **Preview alert rule condition**. It should show **Normal**, meaning nothing is wrong right now.
4. **Section 3, folder and labels:** folder **Homelab**. The first time, create it with **New folder**. Labels are optional.
5. **Section 4, evaluation behaviour:** evaluation group **homelab**, evaluated **every 1m**. The first time, create it with **New evaluation group**. Set **Pending period** to the table's Pending value (`1m` here).
6. **Section 5, notifications:** **Select contact point**, then **Discord**. That contact point also sends to ntfy if you added it in 9.1.
7. **Section 6, message:** paste the table's Summary into **Summary**.
8. **Save rule and exit**. The rule shows under Homelab with the state Normal.

Repeat for each row. Pending is how long the condition must stay true before the alert fires; `0s` means at once. Skip the rows marked optional if you skipped that part.

For every row with Pending `0s`, also open **Configure no data and error handling** in the evaluation section and set **Alert state if no data** to **Keep Last State**. Otherwise one missed scrape fires a `DatasourceNoData` alert named after that rule, such as **No data: RAID rebuilding**. A real outage is still caught by **Target down**, which waits 2 minutes.

| # | Name | Query (Code mode) | Condition | Pending | Summary |
| --- | --- | --- | --- | --- | --- |
| 1 | Target down | `up` | IS BELOW 1 | 2m | `Target {{ $labels.job }} is down` |
| 2 | RAID degraded | `sum by (device) (node_md_disks_required{job="server-node"}) - sum by (device) (node_md_disks{job="server-node",state="active"})` | IS ABOVE 0 | 1m | `RAID {{ $labels.device }} is missing {{ $values.A }} drive(s)` |
| 3 | RAID rebuilding | `max by (device) (node_md_state{job="server-node",state=~"recovering\|resync"})` | IS ABOVE 0 | 0s | `RAID {{ $labels.device }} is rebuilding` |
| 4 | Drive failed SMART | `smartctl_device_smart_status` | IS BELOW 1 | 0s | `Drive {{ $labels.device }} failed its SMART check` |
| 5 | Reallocated sectors growing | `increase(smartctl_device_attribute{attribute_name="Reallocated_Sector_Ct",attribute_value_type="raw"}[24h])` | IS ABOVE 0 | 0s | `Drive {{ $labels.device }} is reallocating sectors` |
| 6 | Drive hot | `smartctl_device_temperature{temperature_type="current"}` | IS ABOVE 50 | 10m | `Drive {{ $labels.device }} is over 50 C` |
| 7 | Server drive nearly full | `100 * (1 - node_filesystem_avail_bytes{job="server-node",fstype!~"tmpfs\|devtmpfs\|overlay\|squashfs\|erofs\|fuse.*\|vfat\|iso9660",mountpoint=~"/DATA\|/media/.+"} / node_filesystem_size_bytes{job="server-node",fstype!~"tmpfs\|devtmpfs\|overlay\|squashfs\|erofs\|fuse.*\|vfat\|iso9660",mountpoint=~"/DATA\|/media/.+"})` | IS ABOVE 85 | 30m | `{{ $labels.mountpoint }} on the server is over 85% full` |
| 8 | SE storage nearly full | `100 * (1 - node_filesystem_avail_bytes{job="sentinel-node",mountpoint="/DATA"} / node_filesystem_size_bytes{job="sentinel-node",mountpoint="/DATA"})` | IS ABOVE 80 | 30m | `The SE's storage is over 80% full` |
| 9 | CPU hot | `max(node_hwmon_temp_celsius{job="server-node"} * on(chip) group_left(chip_name) node_hwmon_chip_names{job="server-node",chip_name=~"k10temp\|zenpower\|coretemp\|cpu_thermal"})` | IS ABOVE 85 | 5m | `Server CPU is over 85 C` |
| 10 | GPU hot (optional) | `max(nvidia_smi_temperature_gpu) or max(node_hwmon_temp_celsius{job="server-node"} * on(chip) group_left(chip_name) node_hwmon_chip_names{job="server-node",chip_name="amdgpu"})` | IS ABOVE 83 | 5m | `GPU is over 83 C` |
| 11 | RAM high | `100 * (1 - node_memory_MemAvailable_bytes{job="server-node"} / node_memory_MemTotal_bytes{job="server-node"})` | IS ABOVE 90 | 10m | `Server RAM is over 90%` |
| 12 | Background containers missing (optional) | See 9.3 | IS BELOW your count | 3m | `A background container is missing ({{ $values.A }} running)` |
| 13 | Power cut (optional, UPS) | `network_ups_tools_ups_status{flag="OB"}` | IS ABOVE 0 | 0s | `Power cut: the UPS is on battery` |
| 14 | UPS battery low (optional, UPS) | `network_ups_tools_ups_status{flag="LB"}` | IS ABOVE 0 | 0s | `UPS battery is low` |
| 15 | UPS load high (optional, UPS) | `network_ups_tools_ups_load` | IS ABOVE 80 | 10m | `UPS load is over 80%` |

When you copy a query from GitHub's rendered page, it comes out with plain `|` characters, which is what Grafana wants. If you copy from the raw file instead, delete the backslash in front of each `|`.

Notes:

- Rule 1 checks every target at once, so a down target alerts with its own job name.
- Never add a rule for the server's `/` partition: ZimaOS's system image always reads 100%. Rule 7 only looks at `/DATA` and `/media/...`, and skips cloud and system mounts.
- Rule 10 has no Intel iGPU part, because Intel iGPUs share the CPU's sensor. Rule 9 covers them.
- If a rule's preview says **No data** instead of Normal, check its target on `http://192.168.1.20:9090/targets`. Rules 2 and 3 show No data on a server without RAID; that's fine, or skip them. For rule 8, run `df -h` on the SE and use the mount point it shows if `/DATA` isn't listed.

## 9.3 Containers with no web page (optional rule 12)

Uptime Kuma can only check containers that answer on a port. Databases, bots, Tailscale and tunnel containers don't, so this rule counts them instead and alerts when one disappears.

1. Pick the containers to watch from [Step 1](01-collect-server-details.md)'s `docker ps` list, for example `immich-postgres`, `immich-redis` and `tailscale`. Use the names exactly as `docker ps` shows them.
2. Join them with `|` and count them. With those three:

```text
count(container_last_seen{job="server-cadvisor",name=~"immich-postgres|immich-redis|tailscale"})
```

3. Condition **IS BELOW** `3` (your count), pending `3m`. If you add or remove a name later, change the number too.

## 9.4 Who watches the watcher

If the SE dies, or your power or internet goes out, nothing at home can send an alert. healthchecks.io works from outside: the SE pings it every 5 minutes, and it alerts you when the pings stop. The free plan covers this ([pricing](https://healthchecks.io/pricing)).

1. Sign up at healthchecks.io and **Add Check**. Fill in the form like this:

| Field | Enter |
| --- | --- |
| Name | `sentinel` |
| Slug, Tags | Leave empty, or tag it `homelab` |
| Schedule | **Simple** |
| Period | `5`, then change **days** to **minutes** |
| Grace Time | `10`, then change **hours** to **minutes** |

2. **Save**, then open the check and copy its ping URL. It looks like `https://hc-ping.com/` plus a long ID. Keep it private: anyone with it can mark your check healthy.
3. Under **Integrations** (top menu), add Discord (the same channel is fine), ntfy and your email. In the ntfy form, set **Server URL** to just `https://ntfy.sh` and **Topic** to your full topic from 6.2b (`homelab-` plus the long ID). If you put the topic in the server URL, alerts reach your phone as raw JSON. If you set the topic to just `homelab`, they go to a public topic anyone can read.
4. Give the heartbeat the URL. Replace `https://hc-ping.com/YOUR-ID` with yours in the first line:

```bash
sudo sed -i 's|^HC_PING_URL=.*|HC_PING_URL=https://hc-ping.com/YOUR-ID|' /DATA/AppData/monitoring/.env
sudo grep HC_PING_URL /DATA/AppData/monitoring/.env
cd /DATA/AppData/monitoring && sudo docker compose up -d heartbeat
sudo docker exec heartbeat env | grep HC_PING_URL
```

The `sed` uses `|` instead of `/` as its separator because the URL is full of slashes. The last line should show your URL, not the placeholder. Already did [Step 11](11-zimaos-apps.md)? Then don't use `.env`: open the **Sentinel Agents** tile's menu, **Settings**, change `HC_PING_URL` under the heartbeat container and save.

5. The check turns green within 5 minutes. To prove the SE itself can ping, run `sudo docker exec heartbeat sh -c 'curl -fsS -m 10 "$HC_PING_URL"; echo'` on the SE: it prints `OK`. The **Ping now** button on healthchecks.io pings from your browser, so it only shows the check works, not that the SE is pinging. The heartbeat from [Step 3](03-monitoring-stack.md) sends a failure ping instead of a normal one when Prometheus, Grafana or Uptime Kuma on the SE stops answering, so you hear about that within 5 minutes too.

---

[Previous](./08-kiosk.md) · [Index](../README.md) · [Next](./10-verification.md)
