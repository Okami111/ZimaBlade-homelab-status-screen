[Previous](./troubleshooting.md) · [Index](../README.md)

# Before you share screenshots or video

A status screen is fun to show off. A few things on it, and around it, shouldn't end up online.

**Keep out of photos, video and public files:**

- IP addresses, MAC addresses, hostnames and your public (WAN) address. Grafana's detail dashboards and Uptime Kuma's monitor list both show these.
- Your folder paths and the full list of your containers and ports.
- The Uptime Kuma API key, Discord webhook URLs, your healthchecks.io ping URL, your ntfy topic and the Grafana password. If one slips into a screenshot, replace it (see [troubleshooting](troubleshooting.md)).
- Your Discord server name and channel list, if you film an alert arriving.
- The shipping label, if you film an unboxing.
- The ZimaOS console on the screen before the kiosk starts. It shows the SE's IP address.

**Safe to show:** the Status Board as imported in [Step 7](07-grafana-dashboards.md), which uses plain names only, the hardware, the kiosk coming back after a reboot, and a red tile turning green during the service test.

**If you publish your own copy of this repo:** keep `.env`, `kuma_api_key` and any exported Grafana data out of it. The included `.gitignore` already skips them.

---

[Previous](./troubleshooting.md) · [Index](../README.md)
