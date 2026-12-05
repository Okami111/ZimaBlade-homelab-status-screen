# ZimaBoard SE homelab monitor and status screen

Turn a ZimaBoard SE (formerly ZimaBlade) into a monitor that lives outside your ZimaOS server. It collects numbers from the server, checks every app once a minute, shows everything on a small screen, and sends an alert to Discord and your phone when something breaks.

The point of a separate box: if the server goes down, the SE is still up to tell you. If the SE goes down, a free outside service notices the missing heartbeat.

> **Built and tested** in December 2026 on a ZimaBoard SE (Atom x7-E3950, 16 GB RAM, 64 GB eMMC) running ZimaOS, watching a ZimaOS server with an NVIDIA GPU, a RAID array, a USB UPS and an OPNsense firewall on a ZimaBoard 2 (built with the [ZimaBoard 2 OPNsense firewall guide](https://github.com/Okami111/zimaboard2-opnsense-firewall)). The GPU, UPS and firewall parts are optional. The AMD and Intel GPU options follow those exporters' own docs and weren't part of that test. Grafana, Uptime Kuma and ZimaOS move menus around between versions, so a label may differ slightly from what you see.

## What you end up with

```mermaid
flowchart LR
  subgraph SRV["ZimaOS server"]
    apps["Your apps"]
    exp["Exporters: node, cAdvisor, SMART, GPU (optional)"]
    ups["Built-in UPS support (optional)"]
  end
  subgraph SE["ZimaBoard SE · sentinel"]
    prom["Prometheus"]
    kuma["Uptime Kuma"]
    graf["Grafana"]
    kiosk["Kiosk (Chromium)"]
    hb["heartbeat"]
  end
  subgraph FW["OPNsense firewall (optional)"]
    fwexp["node_exporter plugin"]
  end
  prom -->|pulls| exp
  prom -->|pulls| ups
  prom -->|pulls| fwexp
  kuma -->|checks| apps
  graf --> kiosk --> screen["Your screen"]
  graf -->|alerts| discord["Discord"]
  kuma -->|alerts| discord
  graf -->|alerts| ntfy["ntfy push to phone"]
  kuma -->|alerts| ntfy
  hb -->|every 5 min| hc["healthchecks.io"]
```

- A screen showing which apps are up, RAID health, drive health, storage use, CPU and GPU load, temperatures, and (optionally) UPS battery and internet traffic.
- Discord and phone alerts for a down app, a failing drive, a degraded RAID, a full drive, a hot CPU or a power cut.
- An outside check that catches a dead SE, a power cut or an internet outage.
- Every app as a tile on the SE's ZimaOS dashboard, if you want that.
- No drives to buy. Everything fits on the SE's 64 GB.

## Before you start

Check the [required items](docs/00-required-items.md) first. In short: a ZimaBoard SE, a screen, a ZimaOS server with your Docker apps, and free accounts for Discord or ntfy and healthchecks.io. A GPU, a UPS and an [OPNsense firewall](https://github.com/Okami111/zimaboard2-opnsense-firewall) are optional, and the guide says what to skip if you don't have them.

Plan for an afternoon. Nothing in this guide opens a port to the internet.

## Steps

Tick each box as you go (fork the repo, or keep your own copy of this list).

- [ ] [Required items](docs/00-required-items.md)
- [ ] [Step 1: Collect details from your server](docs/01-collect-server-details.md)
- [ ] [Step 2: Unbox, first boot and a fixed address](docs/02-first-boot.md)
- [ ] [Step 3: Monitoring stack on the SE](docs/03-monitoring-stack.md)
- [ ] [Step 4: Exporters on the server, plus your GPU](docs/04-server-exporters.md)
- [ ] [Step 5: OPNsense metrics (optional)](docs/05-opnsense.md)
- [ ] [Step 5b: UPS metrics (optional)](docs/05b-ups.md)
- [ ] [Step 6: Uptime Kuma checks, Discord and ntfy](docs/06-uptime-kuma.md)
- [ ] [Step 7: Grafana dashboards and the Status Board](docs/07-grafana-dashboards.md)
- [ ] [Step 8: Kiosk mode on the screen](docs/08-kiosk.md)
- [ ] [Step 9: Alerts, and who watches the watcher](docs/09-alerts.md)
- [ ] [Step 10: Verification checklist](docs/10-verification.md)
- [ ] [Step 11: Show the stack as apps on the ZimaOS dashboard](docs/11-zimaos-apps.md)

Stuck? See [troubleshooting](docs/troubleshooting.md). Filming or sharing your build? Read [before you share](docs/privacy.md).

## Example addresses used in this guide

Every page uses these example addresses. **Replace them with your own** wherever they appear in a command or file. [Step 1](docs/01-collect-server-details.md) and [Step 2](docs/02-first-boot.md) show you how to find yours.

| Device | Example address | Ports this build uses |
| --- | --- | --- |
| Your router or firewall | `192.168.1.1` | 9100 node_exporter plugin ([OPNsense](https://github.com/Okami111/zimaboard2-opnsense-firewall) only, LAN side) |
| Your ZimaOS server | `192.168.1.10` | 9100 node-exporter, 8088 cAdvisor, 9633 SMART, 9835 NVIDIA or 9836 Intel GPU exporter, 3493 NUT (ZimaOS's own UPS service) |
| The ZimaBoard SE (`sentinel`) | `192.168.1.20` | 3000 Grafana, 3001 Uptime Kuma, 9090 Prometheus, 9100 node-exporter, 9199 nut-exporter |

## What's in this repo

Each step page has copy-paste commands that write these files in place. The copies here are the finished versions, so you can compare or rebuild.

| Folder | Goes to | Used in |
| --- | --- | --- |
| [`sentinel/`](sentinel/) | `/DATA/AppData/monitoring/` on the SE | Steps 3 to 5b |
| [`server/`](server/) | Its own folder on your ZimaOS server | Step 4 |
| [`dashboards/`](dashboards/) | Grafana's import page | Step 7 |
| [`kiosk/`](kiosk/) | `/DATA/AppData/kiosk/` on the SE | Step 8 |
| [`zimaos-apps/`](zimaos-apps/) | ZimaOS **App Store > Custom Install > Import** | Step 11 |

Secrets never go in this repo or your copy of it: the Grafana password, the Uptime Kuma API key, Discord webhook URLs, your ntfy topic and your healthchecks.io ping URL. `sentinel/.env.example` shows where the first two live on the SE.

## Disclosure

The ZimaBoard SE (formerly ZimaBlade) used in this project was provided to me for free by the wonderful folks at Zima. I was not paid to create this project. This is an independent guide, not an official Zima, Grafana or Prometheus publication.

## Found a problem?

If a step doesn't match what you see, [open an issue](../../issues) with your ZimaOS version and the step number. Please don't paste webhook URLs, API keys, your ntfy topic, your public IP address or MAC addresses into an issue.

## Sources

- [ZimaOS UPS setup](https://www.zimaspace.com/docs/zimaos/ups-setup) and [UPS compatibility list](https://www.zimaspace.com/docs/hardware/ups-compatibility-list)
- [Touchscreen kiosk dashboard on ZimaBoard 2 using Docker, X.Org and Chromium](https://community.zimaspace.com/t/guide-touchscreen-kiosk-dashboard-on-zimaboard-2-using-docker-x-org-chromium/8362) (Zima community guide this kiosk is based on)
- [Prometheus](https://prometheus.io/docs/), [Grafana](https://grafana.com/docs/grafana/latest/), [Uptime Kuma](https://github.com/louislam/uptime-kuma), [ntfy](https://docs.ntfy.sh/), [healthchecks.io](https://healthchecks.io/docs/)
- Exporters: [node_exporter](https://github.com/prometheus/node_exporter), [cAdvisor](https://github.com/google/cadvisor), [smartctl_exporter](https://github.com/prometheus-community/smartctl_exporter), [nvidia_gpu_exporter](https://github.com/utkuozdemir/nvidia_gpu_exporter), [intel-gpu-exporter](https://github.com/onedr0p/intel-gpu-exporter), [nut_exporter](https://github.com/DRuggeri/nut_exporter)

## License

This guide is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](LICENSE). You're free to share and adapt it, including commercially, as long as you give credit and link back.
