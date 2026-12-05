[Previous](./10-verification.md) · [Index](../README.md) · [Next](./troubleshooting.md)

# Step 11: Show the stack as apps on the ZimaOS dashboard

The containers from Steps 3, 5b and 8 were started from the command line, so ZimaOS doesn't show them as apps. This step is optional: the monitor works the same without it. This step moves them into ZimaOS's **Custom Install**, one tile each. They're the same containers, with the same names, using the same data folders, so nothing is lost: your dashboards, monitors, history and settings all carry over.

Monitoring is off for the few minutes this takes.

| Tile | File in this repo | Containers | Tile opens |
| --- | --- | --- | --- |
| Prometheus | [`zimaos-apps/prometheus.yml`](../zimaos-apps/prometheus.yml) | prometheus | The Targets page, port 9090 |
| Grafana | [`zimaos-apps/grafana.yml`](../zimaos-apps/grafana.yml) | grafana | Grafana, port 3000 |
| Uptime Kuma | [`zimaos-apps/uptime-kuma.yml`](../zimaos-apps/uptime-kuma.yml) | uptime-kuma | Uptime Kuma, port 3001 |
| Sentinel Agents | [`zimaos-apps/sentinel-agents.yml`](../zimaos-apps/sentinel-agents.yml) | node-exporter, heartbeat, and nut-exporter if you did Step 5b | The SE's own metrics, port 9100 |
| Status Screen | [`zimaos-apps/kiosk.yml`](../zimaos-apps/kiosk.yml) | kiosk | The Status Board |

The files are written like the apps in ZimaOS's own App Store: a normal compose file plus an `x-casaos` block that sets the tile's name, icon and the page it opens. Every path is absolute, pointing at the folders you already have.

## 11.1 Back up the data folders

A copy first, in case anything goes wrong. In the SE's terminal:

```bash
sudo du -sh /DATA/AppData/monitoring
sudo cp -a /DATA/AppData/monitoring /DATA/AppData/monitoring-backup
sudo cp -a /DATA/AppData/kiosk /DATA/AppData/kiosk-backup
```

The first line shows how big the copy is. It should be well under the free space on the SE's 64 GB.

## 11.2 Stop the command-line containers

The apps reuse the same container names and ports, so the old containers have to go first. This removes containers only. The data folders and the `kiosk:latest` image stay.

```bash
cd /DATA/AppData/monitoring
sudo docker compose down
sudo docker rm -f kiosk
sudo mv docker-compose.yml docker-compose.yml.old
sudo docker ps --format '{{.Names}}'
```

The rename on the fourth line stops anyone from running `docker compose up` in this folder later and starting a second, clashing copy. The last line should list none of: prometheus, grafana, uptime-kuma, node-exporter, nut-exporter, heartbeat, kiosk.

If `docker compose` complains about its config, put `--config /tmp` after `docker`, as in Step 3.

This also stops the heartbeat, so healthchecks.io sends a **sentinel is DOWN** alert about 15 minutes later. That one is expected, and it clears once the Sentinel Agents app is running. To avoid it, click **Pause** on the check first; the next ping resumes it.

## 11.3 Import each app

Do this five times, in the order of the table above:

1. On GitHub, open the file in `zimaos-apps/` and click **Copy raw file**.
2. On the ZimaOS dashboard, open the **App Store** and click **Custom Install** (top right).
3. In the dialog, click **Import** (top right of the dialog), choose the **Docker Compose** tab (not Docker CLI: these files are Compose files), paste the file, and confirm.
4. The form fills in from the file. Check that the network shows **host** and the volumes point at `/DATA/AppData/...`. Then click **Install**.
5. Wait for the tile to appear on the dashboard before starting the next one.

Two of the files need care:

- **Sentinel Agents:** before you import, put your healthchecks.io ping URL from 9.4 in the `HC_PING_URL` line. If you did Step 5b, put your server's address in `NUT_EXPORTER_SERVER`. If you didn't, delete the whole `nut-exporter` service from the pasted text. You can change values later in the app's settings (11.5).
- **Status Screen:** its image, `kiosk:latest`, was built on the SE in Step 8 and isn't on any registry. The file tells Docker not to download it (`pull_policy: never`). If ZimaOS still tries to download it and fails with "pull access denied", skip this tile and start the kiosk the old way with the command from [Step 8](08-kiosk.md) (it's also in [`kiosk/run.sh`](../kiosk/run.sh)). The screen works the same, it just has no tile.

## 11.4 Check it

- The dashboard shows the five tiles, and each tile opens its page.
- `sudo docker ps --format 'table {{.Names}}\t{{.Status}}'` lists all 7 containers as Up (6 without the UPS step).
- `http://192.168.1.20:9090/targets`: every target is UP, and older graphs still have their history.
- Grafana still has your login, your dashboards and the Status Board.
- Uptime Kuma still has its monitors, notifications and status page.
- The screen returns to the Status Board within about a minute.

When everything has run fine for a few days, delete the backups:

```bash
sudo rm -rf /DATA/AppData/monitoring-backup /DATA/AppData/kiosk-backup
```

## 11.5 Changing settings from now on

- Change an app's settings, such as `HC_PING_URL`, through ZimaOS: the tile's menu, then **Settings**. ZimaOS recreates the container with the new value.
- Config files are still files. `prometheus.yml` still lives in `/DATA/AppData/monitoring/prometheus/`. After editing it, restart the Prometheus app (or `sudo docker restart prometheus`), as the troubleshooting page explains.
- The compose file from Step 3 (renamed to `docker-compose.yml.old`) is now only a record. Don't start it on the SE again.
- If you ever uninstall one of these apps, don't tick ZimaOS's option to delete its data.

## If you need to go back

Uninstall the five apps in ZimaOS (keep their data), then:

```bash
cd /DATA/AppData/monitoring
sudo mv docker-compose.yml.old docker-compose.yml
sudo docker compose up -d
```

Then start the kiosk with the command from 8.3. Everything returns to how it was before this step.

---

[Previous](./10-verification.md) · [Index](../README.md) · [Next](./troubleshooting.md)
