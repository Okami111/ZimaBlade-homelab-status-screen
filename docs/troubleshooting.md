[Previous](./11-zimaos-apps.md) · [Index](../README.md) · [Next](./privacy.md)

# Troubleshooting

Grouped by step. Most of these came up during the real build. The addresses are the guide's examples: `192.168.1.1` router or firewall, `192.168.1.10` server, `192.168.1.20` SE.

## Any step on ZimaOS

| Problem | Likely cause | Fix |
| --- | --- | --- |
| `docker build` or `docker compose` fails with an unknown flag or a config error | ZimaOS's Docker config folder | Add `--config /tmp` right after `docker`, for example `sudo docker --config /tmp compose up -d` |
| `openssl: command not found` | ZimaOS doesn't ship `openssl` | For a random string, use `cat /proc/sys/kernel/random/uuid` |
| `xargs: command not found` | ZimaOS doesn't ship `xargs` | Use a `for` loop, as in [Step 1](01-collect-server-details.md) |
| You changed `prometheus.yml`, the reload says nothing, but Prometheus still uses the old settings | `sed -i` and most editors save a new file. Docker's single-file mount keeps showing the container the old one | `sudo docker restart prometheus`, then check with `sudo docker exec prometheus cat /etc/prometheus/prometheus.yml`. Appending with `tee -a`, as this guide does, keeps the same file, so a reload is enough after that |
| A secret (webhook URL, ntfy topic, ping URL, API key) showed in a screenshot or video | Anyone who sees it can use it | Make a new one and delete the old: Discord **Edit Channel > Integrations > Webhooks**, a new ntfy topic, a new Kuma API key, or a new healthchecks.io check |

## Step 3: Monitoring stack

| Problem | Likely cause | Fix |
| --- | --- | --- |
| Prometheus or Grafana restarts over and over | Folder permissions | Re-run the `chown` lines in 3.6, then `sudo docker logs prometheus` or `grafana` |
| Grafana still takes `pick-a-long-password` after you edited `.env` | Grafana only reads the admin password from the environment on its very first start | Change it in Grafana: **Profile > Change password** |
| Prometheus won't start after you added an optional job | A `tee -a` block ran twice, so the job is in the file twice | `sudo nano /DATA/AppData/monitoring/prometheus/prometheus.yml`, delete the second copy of the job, save, then `sudo docker restart prometheus` |

## Step 4: Server exporters and GPU

| Problem | Likely cause | Fix |
| --- | --- | --- |
| A server target is DOWN with "connection refused" | The exporter isn't running, or another app has the port | `sudo docker compose ps` in `/DATA/AppData/monitoring-exporters` on the server. Compare with the ports from [Step 1](01-collect-server-details.md) |
| cAdvisor shows no containers | Docker keeps its data somewhere other than `/var/lib/docker` | Change that volume to the Docker root from [Step 1](01-collect-server-details.md) |
| No `node_md_disks` metrics, but you have RAID | `/proc` not seen through `/host` | Confirm `pid: host` and the `/:/host:ro,rslave` volume in the server compose file |
| **No data: RAID rebuilding** (or another server rule) fires and clears several times an hour, and `sudo docker logs node-exporter` on the server shows `write: broken pipe` | A cloud drive mount answers slowly. node-exporter waits for it, the scrape passes Prometheus's 10-second timeout, and Prometheus hangs up. ZimaOS 1.8 moved Google Drive from `/media/` to `/DATA/.media/` and `/var/lib/casaos_data/.media/`, so an older copy of the skip rule misses it | On the SE, `curl -s http://localhost:9090/api/v1/query --data-urlencode 'query=max_over_time(node_filesystem_device_error{job="server-node",device_error!=""}[24h])'` names the slow mount with `mountpoint timeout`. Make node-exporter's `mount-points-exclude` match its path ([4.1](04-server-exporters.md#41-the-compose-file)), then `sudo docker compose up -d node-exporter` in `/DATA/AppData/monitoring-exporters`. `curl -s http://localhost:9100/metrics \| grep -c google_drive` on the server should print `0` |
| `nvidia_smi_last_collect_success 0` | The container can't reach the GPU | Check `docker info` lists the `nvidia` runtime. Copy the GPU lines from an app that already uses the card, such as Jellyfin. If nothing works, remove the exporter for now |
| No `node_drm_gpu_busy_percent` on an AMD system | `--collector.drm` missing, or the driver isn't `amdgpu` | Check the flag in the compose file and recreate node-exporter. Some older Vega iGPUs always report 100%; that's a driver quirk |
| Intel exporter prints nothing for `igpu_engines` | No `/dev/dri` access | Check `ls /dev/dri` on the server shows `renderD128`, and that the container runs privileged with that volume |

## Step 5: OPNsense

See the [ZimaBoard 2 OPNsense firewall guide](https://github.com/Okami111/zimaboard2-opnsense-firewall) for the firewall itself.

| Problem | Likely cause | Fix |
| --- | --- | --- |
| `curl http://192.168.1.1:9100/metrics` gets no answer | The plugin listens on another interface, or isn't enabled | **Services > Node Exporter**: enabled, listening on the LAN address |
| OPNsense dashboard 22248 says "No data" everywhere, but the curl works | The job isn't named `opnsense-<name>`, or **scrape_jobs** is set to All | Keep the job name `opnsense-firewall`. Reload the dashboard and pick `opnsense-firewall` in **scrape_jobs** instead of All. Save with **Save current variable values as dashboard default** ticked |
| **scrape_jobs** only offers All | Grafana hasn't re-read its job list, or Prometheus didn't load the job | Run `curl -s http://localhost:9090/api/v1/label/job/values; echo` on the SE. If `opnsense-firewall` is listed, reload the page (F5) or change the time range. If it's listed but still missing from the dropdown, delete the dashboard and import 22248 again with **Prometheus** picked. If it isn't listed, restart Prometheus |
| WAN graph goes flat after turning on Suricata | IPS mode hides traffic from interface counters | Expected. Use Suricata's own stats for traffic |

## Step 5b: UPS

| Problem | Likely cause | Fix |
| --- | --- | --- |
| `LIST UPS` gets no answer | ZimaOS's UPS support is off, or the UPS isn't recognised | **Settings > General > Power loss protection (UPS)** on the server. Check your UPS is on the [compatibility list](https://www.zimaspace.com/docs/hardware/ups-compatibility-list) |
| `LIST UPS` works on the server with `127.0.0.1` but not from the SE, or says access denied | NUT on the server only answers local clients | This build didn't need to change ZimaOS's NUT settings, so the guide doesn't cover it. Skip Step 5b, or [open an issue](../../../issues) with your ZimaOS version |
| The 5b.4 check prints nothing | `nut-exporter` isn't running | Run the first half of 5b.3, then `sudo docker compose up -d nut-exporter` in `/DATA/AppData/monitoring` |
| UPS tiles say "Not set up" | Wrong UPS name in the `params` line | Use the name from 5b.2. Fix it with `sudo nano`, then `sudo docker restart prometheus` |
| UPS runtime tile says "Not set up", the others work | Your UPS doesn't report runtime | Remove the tile |

## Step 6: Uptime Kuma, Discord and ntfy

| Problem | Likely cause | Fix |
| --- | --- | --- |
| Discord **Test** fails with a 404, and the form shows Bot Token, Chat ID and a Server Url box | **Notification Type** is set to Telegram, so Kuma sent your Discord URL to a Telegram address | Scroll to the top of the dialog and set **Notification Type** to **Discord**. Paste the URL into **Discord Webhook URL** |
| Not sure what to do after installing the ntfy app | ntfy needs a topic, which works like a private channel | Make a topic with `echo "homelab-$(cat /proc/sys/kernel/random/uuid)"`. In the app tap **+**, paste it, keep `ntfy.sh`, **Subscribe**. Test with `curl -d "Test" https://ntfy.sh/<your-topic>` |
| `uptime-kuma` target shows 401 | The API key file still has the placeholder | Redo 6.5, then reload Prometheus |
| Discord alerts stop during an internet outage | Discord can't be reached | Expected. healthchecks.io alerts you from outside after the grace time |

## Step 7: Grafana and the Status Board

| Problem | Likely cause | Fix |
| --- | --- | --- |
| No **JSON Model** in the dashboard settings | Grafana 12 moved it under **Edit as code** | You don't need it. Import [`dashboards/status-board.json`](../dashboards/status-board.json) as in 7.3 |
| A tile shows an error instead of "No data" | The data source UID isn't `prometheus` | Check 3.5's provisioning file. Or edit the tile, pick **Prometheus** as its data source and save |
| Storage used says "No data" | Nothing picked in the **Storage** dropdown | Pick your pool at the top of the board and save as in 7.4 |
| CPU temp says "No data" | Your CPU sensor has another name | Run `node_hwmon_chip_names` in Grafana **Explore**, then edit the tile and add the chip name to the `chip_name=~` list |
| Internet tile says "No data" | No Uptime Kuma monitor is named exactly `Internet` | Rename the monitor, or edit the tile's query |
| The board is taller than the screen | More tiles than fit | On a touchscreen, scroll by touch. Otherwise remove the tiles you look at least |

## Step 8: Kiosk

| Problem | Likely cause | Fix |
| --- | --- | --- |
| Screen stays on the ZimaOS console | Kiosk container failed to start | `sudo docker logs kiosk`. Look for X.Org errors |
| Black screen or "Basic output test failed" | Wrong display stack | Use X.Org with the modesetting driver, not Wayland or cage ([guide](https://community.zimaspace.com/t/guide-touchscreen-kiosk-dashboard-on-zimaboard-2-using-docker-x-org-chromium/8362)) |
| Screen shows a ZimaOS login page | Kiosk URL points at port 80 | Use port 3000 in `KIOSK_URL` |
| Screen shows a Grafana login page | Anonymous access is off | Check `GF_AUTH_ANONYMOUS_ENABLED=true` and recreate Grafana |
| `docker run` says the name "/kiosk" is already in use | The first kiosk container still exists | `sudo docker rm -f kiosk`, then run the command again. After [Step 11](11-zimaos-apps.md), change `KIOSK_URL` in the Status Screen tile's **Settings** instead |
| Screen goes black after a while | Power saving | Check the `xset` lines in `entrypoint.sh` and the ServerFlags in `xorg.conf` |
| Board gets slow after several days | Chromium memory growth | `sudo docker restart kiosk` |

## Step 9: Alerts and healthchecks.io

| Problem | Likely cause | Fix |
| --- | --- | --- |
| Phone alerts are long: `**Firing**`, Labels, Annotations, `localhost:3000` links | ntfy's built-in `grafana` template shows Grafana's whole default message | Use the `phone` notification template and the `?tpl=yes&t=…&m=…` URL from 9.1 |
| An alert called `DatasourceNoData` (or **No data: …**) for a rule like RAID rebuilding, resolved minutes later | Prometheus missed one scrape of that exporter, and the rule has Pending `0s` | Not a real problem. Set that rule's **Alert state if no data** to **Keep Last State** (9.2). Check the gap with `up{job="server-node"}` in Explore. If it happens several times an hour, a slow cloud mount is stalling node-exporter ([Step 4](#step-4-server-exporters-and-gpu)) |
| Can't find where to paste a query in the alert rule form | The form opens in **Builder** mode | Switch **Builder** to **Code** and paste the query |
| A query pasted into Grafana errors on `\|` | It was copied from the raw file, where table pipes are escaped | Delete the backslash in front of each `\|` |
| A rule's preview says **No data** | Its target isn't reporting, or you don't have that part | Check `http://192.168.1.20:9090/targets`. RAID rules show No data without RAID |
| The new healthchecks.io check has a period of days and a grace time of hours | Those are the form's default units | Change **days** and **hours** to **minutes** |
| healthchecks.io alerts arrive on your phone as raw JSON | The topic was put in the ntfy integration's server URL | Edit the integration: **Server URL** `https://ntfy.sh`, **Topic** your full topic |
| The check went green after **Ping now**, but you're not sure the SE pings | **Ping now** pings from your browser, not the SE | On the SE: `sudo docker exec heartbeat sh -c 'curl -fsS -m 10 "$HC_PING_URL"; echo'` prints `OK` |
| healthchecks.io check stays grey | The heartbeat still has the placeholder URL | Redo 9.4 step 4, and check with `sudo docker exec heartbeat env \| grep HC_PING_URL`. After Step 11, use the Sentinel Agents tile's **Settings** |

## Step 11: ZimaOS apps

| Problem | Likely cause | Fix |
| --- | --- | --- |
| No pings reach healthchecks.io after Step 11. `sudo docker logs heartbeat` shows `curl: option : blank argument where content is expected` | ZimaOS rewrote `$$HC_PING_URL` when it saved the app, so the ping URL in the command came out blank. Older copies of `sentinel-agents.yml` had this | Uninstall **Sentinel Agents** (don't tick delete data), then import the current [`zimaos-apps/sentinel-agents.yml`](../zimaos-apps/sentinel-agents.yml) with your ping URL. Its curl reads the URL itself (`--variable`), so there's no `$` to rewrite. Check with `sudo docker inspect --format '{{json .Config.Cmd}}' heartbeat`: it should show `{{HC_PING_URL}}` |
| **Import** rejects the file, or the form stays empty | It was pasted into the **Docker CLI** tab | In the Import dialog, choose the **Docker Compose** tab |
| Status Screen fails with "pull access denied" | ZimaOS tried to download `kiosk:latest`, which only exists on your SE | Skip that tile and start the kiosk with [`kiosk/run.sh`](../kiosk/run.sh). The screen works the same, without a tile |
| healthchecks.io says **sentinel is DOWN** during 11.2 | Stopping the old containers also stops the heartbeat | Expected. It clears when Sentinel Agents is running. Pause the check first next time |
| An app won't start: name or port already in use | The command-line container is still there | Redo 11.2, then install the app again |

---

[Previous](./11-zimaos-apps.md) · [Index](../README.md) · [Next](./privacy.md)
