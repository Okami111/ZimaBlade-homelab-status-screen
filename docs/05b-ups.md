[Previous](./05-opnsense.md) · [Index](../README.md) · [Next](./06-uptime-kuma.md)

# Step 5b: UPS metrics (optional)

**Skip this step** if you don't have a UPS connected to your ZimaOS server by USB. Afterwards, delete the four UPS tiles from the Status Board in [Step 7](07-grafana-dashboards.md), skip the UPS alert rules in [Step 9](09-alerts.md), and leave `nut-exporter` out in [Step 11](11-zimaos-apps.md).

ZimaOS 1.5.3 and later has UPS support built in. It runs NUT (Network UPS Tools), which listens on port 3493. A small exporter on the SE reads it over the network, so no cable moves and nothing else changes on the server.

## 5b.1 Turn on ZimaOS's UPS support

On the **server's** ZimaOS dashboard:

1. Connect the UPS to the server with its USB data cable.
2. **Settings > General > Power loss protection (UPS)**, switch it on, and pick your UPS ([Zima's UPS guide](https://www.zimaspace.com/docs/zimaos/ups-setup)).

ZimaOS supports USB UPSes that use NUT's `usbhid-ups` driver, which covers most consumer USB models ([compatibility list](https://www.zimaspace.com/docs/hardware/ups-compatibility-list)).

## 5b.2 Find the UPS's name in NUT

From the SE's terminal, with your server's address:

```bash
printf 'LIST UPS\n' | nc -w 3 192.168.1.10 3493
```

The answer looks like `UPS <name> "<description>"`. Write down the name. The commands below use `ups`, the name ZimaOS gave the UPS in this build. If yours is different, replace `ups` in 5b.3 (the `params` line) and 5b.4 (the `?ups=` part).

If `nc` isn't found, or you get no answer, try the check from the server itself with `127.0.0.1` instead of the address. If it answers there but not from the SE, see [troubleshooting](troubleshooting.md).

## 5b.3 Add the exporter and the Prometheus job

Both files end inside their lists, so you can append to them. Put your server's address in place of `192.168.1.10`. Run the block once only.

```bash
sudo tee -a /DATA/AppData/monitoring/docker-compose.yml > /dev/null <<'EOF'

  nut-exporter:
    image: druggeri/nut_exporter:latest
    container_name: nut-exporter
    restart: unless-stopped
    network_mode: host
    environment:
      - NUT_EXPORTER_SERVER=192.168.1.10
    command:
      - --nut.vars_enable=battery.charge,battery.runtime,input.voltage,ups.load,ups.status
EOF

sudo tee -a /DATA/AppData/monitoring/prometheus/prometheus.yml > /dev/null <<'EOF'

  - job_name: ups
    metrics_path: /ups_metrics
    params:
      ups: ['ups']
    static_configs:
      - targets: ['localhost:9199']
        labels: {host: server}
EOF

cd /DATA/AppData/monitoring
sudo docker compose up -d nut-exporter
curl -X POST http://localhost:9090/-/reload
```

The exporter listens on port 9199 and serves metrics at `/ups_metrics` ([nut_exporter](https://github.com/DRuggeri/nut_exporter)).

## 5b.4 Check it

```bash
curl -s 'http://localhost:9199/ups_metrics?ups=ups' | grep -E 'battery_charge|battery_runtime|ups_load|ups_status'
```

You should see battery charge, load, and a status line per flag. `network_ups_tools_ups_status` carries a `flag` label such as `OL` (on mains), `OB` (on battery) or `LB` (low battery). The `ups` target on `http://192.168.1.20:9090/targets` turns UP within about 30 seconds.

## What it adds

| Where | Panel or rule | Query |
| --- | --- | --- |
| Status Board | UPS power, UPS battery, UPS load, UPS runtime | Already in the board you import in [Step 7](07-grafana-dashboards.md) |
| Alert | Power cut, UPS battery low, UPS load high | Rules 13 to 15 in [Step 9](09-alerts.md) |

During a power cut the internet usually goes too, so the Discord alert may not get out. healthchecks.io's missed-heartbeat alert still reaches you if the outage outlasts the UPS. Shutting the server down safely stays with ZimaOS's own UPS settings, which this build leaves alone.

---

[Previous](./05-opnsense.md) · [Index](../README.md) · [Next](./06-uptime-kuma.md)
