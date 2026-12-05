[Index](../README.md) · [Next](./01-collect-server-details.md)

# Required items

Everything on this page is either in the ZimaBoard SE's box, something you probably already own, or free.

## Required

| Item | Why | Notes |
| --- | --- | --- |
| ZimaBoard SE (formerly ZimaBlade) running ZimaOS | Runs the whole monitoring stack and drives the screen | Any RAM size works; this build used 16 GB and stays well under it. The built-in 64 GB eMMC is enough, so no drives are needed. Keep ZimaOS: this guide runs everything in Docker on it |
| The SE's power adapter | Power | Came in the box. If you have a UPS, plug it into a battery outlet, not a surge-only one |
| A screen with an HDMI or DisplayPort input | Shows the Status Board | A small portable monitor is ideal. The board is laid out for 1920x1080. A touchscreen lets you scroll the board by touch |
| Mini DisplayPort to HDMI cable (or Mini DP to DP) | SE to the screen | The SE's video output is Mini DisplayPort |
| Power for the screen | | The SE's USB-C port is its power input, so it can't power the screen. Use the screen's own adapter |
| Ethernet cable and a free switch or router port | Network | The SE has one gigabit port |
| USB keyboard | First boot only | Unplug it afterwards |
| A ZimaOS server running your Docker apps | The thing being watched | Any ZimaOS server works: a ZimaCube, a ZimaBoard 2 or your own build. You need SSH or terminal access to it (Step 1) |
| A computer with a web browser | Setup | For ZimaOS, Grafana, Uptime Kuma and GitHub |
| At least one alert channel: a Discord server you control, or the free ntfy app on your phone | Alerts | This guide sets up both. Either one alone works |
| A free [healthchecks.io](https://healthchecks.io) account | Tells you when the SE itself, your power or your internet goes down | The free plan covers this build |

All the software is free and open source: Prometheus, Grafana, Uptime Kuma, node_exporter, cAdvisor, smartctl_exporter and the kiosk (Debian, X.Org, Chromium).

## Optional

Skip any of these and the rest of the guide still works. The table says what to leave out.

| Item | What it adds | If you don't have it |
| --- | --- | --- |
| A GPU in the server: NVIDIA card, AMD card or iGPU, or Intel iGPU (Quick Sync) | GPU load and temperature on the board, for example during Jellyfin or Plex transcodes | Skip 4.3. The GPU tile shows "Not set up", or you can delete it. Skip alert rule 10 |
| A USB UPS connected to the ZimaOS server, with ZimaOS's **Power loss protection (UPS)** turned on | Battery, load and runtime on the board, plus power-cut alerts | Skip [Step 5b](05b-ups.md). Delete the four UPS tiles, and skip alert rules 13 to 15 and the `nut-exporter` service in Step 11 |
| An OPNsense firewall, for example a ZimaBoard 2 set up with the [ZimaBoard 2 OPNsense firewall guide](https://github.com/Okami111/zimaboard2-opnsense-firewall) | Internet traffic and firewall CPU on the board | Skip [Step 5](05-opnsense.md). Delete the Internet traffic and Firewall CPU tiles |
| A RAID array on the server | RAID health tile and alerts | Nothing to skip. The RAID tile shows "No RAID" and its alerts never fire |
| A password manager | Somewhere safe for the secrets this build creates | Strongly recommended |

## Decisions made for you

| Decision | This guide uses | Why |
| --- | --- | --- |
| OS on the SE | ZimaOS, with the screen driven by a kiosk container | ZimaOS has no desktop, so the attached screen only shows its version and IP. A [Zima community guide](https://community.zimaspace.com/t/guide-touchscreen-kiosk-dashboard-on-zimaboard-2-using-docker-x-org-chromium/8362) runs a full-screen browser inside Docker instead. Nothing to reinstall |
| Name | `sentinel` | Any name works. It shows in a few container and app names |
| What runs where | Prometheus, Grafana, Uptime Kuma and the kiosk on the SE. Small exporters on the server | The monitor has to survive the server going down. The server only hands out numbers |
| Alerts | Uptime Kuma for apps, Grafana for hardware, healthchecks.io for the SE itself | You never get the same problem twice, and something outside your home notices when everything at home is down |
| Software versions | `latest` while you build, then pin versions once it all works | Avoids surprise upgrades later ([Step 10](10-verification.md)) |
| Changes to the server | One new folder with three or four exporter containers | Nothing else on the server changes |

---

[Index](../README.md) · [Next](./01-collect-server-details.md)
