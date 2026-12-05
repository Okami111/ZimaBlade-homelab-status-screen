[Previous](./09-alerts.md) · [Index](../README.md) · [Next](./11-zimaos-apps.md)

# Step 10: Verification checklist

The build is done when every box is ticked. Each test breaks one thing on purpose and checks that the right alert arrives.

- [ ] Every target on `http://192.168.1.20:9090/targets` is UP: prometheus, sentinel-node, uptime-kuma, server-node, server-cadvisor, server-smart, plus server-gpu or server-igpu, opnsense-firewall ([OPNsense](https://github.com/Okami111/zimaboard2-opnsense-firewall)) and ups if you set them up.
- [ ] Every Uptime Kuma monitor is green, and the Homelab status page lists them all.
- [ ] The Status Board shows real numbers in every tile you kept, with no "No data".
- [ ] RAID shows Healthy (or No RAID). SMART failures shows 0. UPS power, if you have it, shows On mains.
- [ ] **Service test.** Start a throwaway web container on the server, add it to Kuma, then stop it:

```bash
sudo docker run -d --name kuma-test -p 8899:80 traefik/whoami
```

In Kuma, add an HTTP(s) monitor named `Test` for `http://192.168.1.10:8899`. When it's green, stop the container with `sudo docker stop kuma-test`. A Discord alert and a phone push arrive within about 3 minutes, and its tile turns red. Start it again (`sudo docker start kuma-test`) and a recovery message follows. Then delete the monitor and run `sudo docker rm -f kuma-test`.

- [ ] **Exporter test:** on the server, `sudo docker stop smartctl-exporter`. Grafana's "Target down" alert arrives after about 2 minutes. Start it again with `sudo docker start smartctl-exporter`.
- [ ] **Self-check test:** on the SE, `sudo docker stop grafana`. healthchecks.io gets a failure ping within 5 minutes and alerts you. Then `sudo docker start grafana`.
- [ ] **Watcher test:** unplug the SE's power. healthchecks.io alerts you within about 15 minutes (5-minute period plus 10-minute grace). Plug it back in.
- [ ] After that power cut, the SE comes back on its own and the screen returns to the Status Board with no keyboard.
- [ ] The Grafana password, Uptime Kuma login and API key, webhook URLs, ntfy topic and healthchecks.io ping URL are in your password manager. None of them show on the screen.
- [ ] Image versions are written down from each app's About page and pinned in both compose files, so an update never surprises you.

---

[Previous](./09-alerts.md) · [Index](../README.md) · [Next](./11-zimaos-apps.md)
