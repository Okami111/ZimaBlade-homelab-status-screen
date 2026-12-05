[Previous](./04-server-exporters.md) · [Index](../README.md) · [Next](./05b-ups.md)

# Step 5: OPNsense metrics (optional)

**Skip this step** if your router isn't OPNsense. Afterwards, delete the **Internet traffic** and **Firewall CPU** tiles from the Status Board in [Step 7](07-grafana-dashboards.md).

Want an OPNsense firewall? This build's firewall is a ZimaBoard 2 set up with the [ZimaBoard 2 OPNsense firewall guide](https://github.com/Okami111/zimaboard2-opnsense-firewall).

One official plugin turns OPNsense into a Prometheus target. It reports the firewall's CPU, memory, temperatures and traffic on every interface. This guide uses `192.168.1.1` for the firewall's LAN address; use yours.

## 5.1 Install the plugin

1. OPNsense, **System > Firmware > Plugins**. Search for `os-node_exporter` and install it.
2. Refresh the page. The plugin adds a Node Exporter settings page under **Services**.
3. Enable it. Set the listen address to the **LAN** interface address and keep port 9100. Never let it listen on WAN.
4. Save. From the SE's terminal, test it:

```bash
curl -s http://192.168.1.1:9100/metrics | grep node_network_receive_bytes_total
```

You should see one line per interface. Note which one is your **WAN** (internet) interface: in OPNsense, **Interfaces > Overview** shows it, for example `igc1` on a ZimaBoard 2.

No firewall rule is needed. The SE and OPNsense are both on LAN, and OPNsense's default LAN rule allows LAN to the firewall.

## 5.2 Add the job on the SE

Run it once only. Keep the job name `opnsense-firewall`: the OPNsense dashboard in Step 7 ([dashboard 22248](https://grafana.com/grafana/dashboards/22248-opnsense/)) only finds jobs named `opnsense-<name>`, with the dash.

```bash
sudo tee -a /DATA/AppData/monitoring/prometheus/prometheus.yml > /dev/null <<'EOF'

  - job_name: opnsense-firewall
    static_configs:
      - targets: ['192.168.1.1:9100']
        labels: {host: firewall}
EOF
curl -X POST http://localhost:9090/-/reload
```

The `opnsense-firewall` target on `http://192.168.1.20:9090/targets` turns UP within a minute.

## Good to know

- If you turn on Suricata in IPS mode later, the interface counters can stop matching real traffic ([OPNsense forum](https://forum.opnsense.org/index.php?topic=20295.0)). A WAN graph that flattens after you enable intrusion prevention is why.
- The [AthennaMind opnsense-exporter](https://github.com/AthennaMind/opnsense-exporter) adds gateway latency, services and firewall stats through the OPNsense API. It needs an API key, so it's a later add-on.

---

[Previous](./04-server-exporters.md) · [Index](../README.md) · [Next](./05b-ups.md)
