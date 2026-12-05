[Previous](./06-uptime-kuma.md) · [Index](../README.md) · [Next](./08-kiosk.md)

# Step 7: Grafana dashboards and the Status Board

You import ready-made dashboards for the detail, and one **Status Board** for the screen: the whole homelab on one page, readable from across the room.

## 7.1 Log in and check the data source

1. Open `http://192.168.1.20:3000` (your SE) and log in as `admin` with the password from `.env`. If you never changed `pick-a-long-password`, change it now under **Profile > Change password**.
2. **Connections > Data sources > Prometheus > Save & test**. It should say it queried the Prometheus API.

## 7.2 Import the detail dashboards

**Dashboards > New > Import**, type the ID, pick the **Prometheus** data source, then **Import**. Skip the ones for parts you don't have.

| Dashboard | ID | Shows | Pick in its dropdowns |
| --- | --- | --- | --- |
| Node Exporter Full | [1860](https://grafana.com/grafana/dashboards/1860) | Every server and SE metric in depth | job `server-node` or `sentinel-node` |
| Cadvisor exporter | [14282](https://grafana.com/grafana/dashboards/14282) | CPU, memory and network per container | |
| SMARTctl Exporter Dashboard | [22604](https://grafana.com/grafana/dashboards/22604) | Drive temperatures and SMART counters | |
| Uptime Kuma - Metrics | [21259](https://grafana.com/grafana/dashboards/21259) | Response times per monitor | |
| Nvidia GPU Metrics (NVIDIA only) | [14574](https://grafana.com/grafana/dashboards/14574) | GPU detail. Needs Grafana 11.2 or newer | job `server-gpu` |
| Intel GPU Metrics (Intel iGPU only) | [23251](https://grafana.com/grafana/dashboards/23251) | Engine load and power | Its panels expect the job name `intel-gpu`. If they stay empty, rename `server-igpu` to `intel-gpu` in `prometheus.yml` and restart Prometheus |
| OPNsense (OPNsense only, [firewall guide](https://github.com/Okami111/zimaboard2-opnsense-firewall)) | [22248](https://grafana.com/grafana/dashboards/22248-opnsense/) | Firewall CPU, memory, interfaces | **scrape_jobs:** untick **All** and pick `opnsense-firewall`. Its panels match one job exactly, so All shows "No data". To keep the choice, **Save dashboard** with **Save current variable values as dashboard default** ticked |

## 7.3 Import the Status Board

The board is ready-made in this repo as [`dashboards/status-board.json`](../dashboards/status-board.json): 19 tiles in four rows.

1. On GitHub, open `dashboards/status-board.json` and click **Copy raw file** (the copy icon at the top right of the file view).
2. In Grafana: **Dashboards > New > Import**. Paste into the **Import via dashboard JSON model** box and click **Load**, then **Import**.
3. The board opens at `http://192.168.1.20:3000/d/status-board/status-board`. Its UID is `status-board`, which the kiosk in [Step 8](08-kiosk.md) uses.

You don't need Grafana's JSON Model editor for any of this. In Grafana 12 it moved under **Edit as code**, but importing does the same job.

## 7.4 Set the two dropdowns

At the top of the board are two dropdowns:

- **Storage:** pick the drive or pool you most care about filling up, usually your storage pool under `/media/`. `/DATA` is ZimaOS's app drive.
- **WAN interface:** with [OPNsense](https://github.com/Okami111/zimaboard2-opnsense-firewall), pick your WAN interface from [Step 5](05-opnsense.md). Without OPNsense, ignore it.

Then **Save dashboard** with **Save current variable values as dashboard default** ticked, so the screen opens with your choices.

## 7.5 Remove what you don't use

Tiles for optional parts you skipped say **Not set up**. Leave them, or remove them: hover over the tile, open its menu (three dots), **Remove**, then **Save dashboard**.

| You skipped | Tiles to remove |
| --- | --- |
| GPU | GPU |
| UPS ([Step 5b](05b-ups.md)) | UPS power, UPS battery, UPS load, UPS runtime |
| OPNsense ([Step 5](05-opnsense.md)) | Internet traffic, Firewall CPU |

Some tiles show "No data" until later steps: Services needs the Kuma API key from 6.5, and Active alerts fills in after [Step 9](09-alerts.md).

## What's on the board

To change a tile, click its title, then **Edit**.

| Row | Tile | Shows | Colours |
| --- | --- | --- | --- |
| 1 Health | Services down | Monitors that are down in Uptime Kuma | "All up" green, 1 or more red |
| 1 Health | RAID | Missing drives across every RAID array | "Healthy" green, any missing red. "No RAID" without an array |
| 1 Health | Storage used | The drive or pool picked in **Storage** | Orange at 80%, red at 90% |
| 1 Health | SMART failures | Drives failing their SMART self-check | 0 green, 1 or more red |
| 1 Health | Internet | The Uptime Kuma monitor named `Internet` | Online green, Offline red |
| 1 Health | Server uptime | Time since the server last booted | |
| 1 Health | UPS power, UPS battery | Mains or battery, and charge | Red on battery or below 50% |
| 2 Load | Server CPU, Server RAM | Percent used | |
| 2 Load | CPU temp | Hottest CPU sensor: `k10temp` (AMD), `coretemp` (Intel) | Orange 75 °C, red 85 °C |
| 2 Load | UPS load, UPS runtime | Percent load, time left on battery | |
| 2 Load | GPU | Load and temperature, for NVIDIA, AMD or Intel | |
| 3 Traffic | Internet traffic | Download and upload on the OPNsense WAN | |
| 3 Traffic | Busiest containers | Top 5 containers by CPU | |
| 3 Traffic | Firewall CPU | OPNsense CPU | |
| 4 Services | Services | One tile per Uptime Kuma monitor | UP green, DOWN red, PENDING orange, MAINT blue |
| 4 Services | Active alerts | Grafana alerts firing right now | |

Rules for the board:

- Big numbers, few words. Each tile answers one question at a glance.
- No IP addresses, MAC addresses or hostnames anywhere on it, so it's safe to film.
- The detail dashboards from 7.2 stay off the screen. Open them on your computer when a tile turns red.

If you change the board, export it (**Export > Export as JSON**) and keep the file, so a rebuilt SE gets your latest version.

---

[Previous](./06-uptime-kuma.md) · [Index](../README.md) · [Next](./08-kiosk.md)
