[Previous](./03-monitoring-stack.md) · [Index](../README.md) · [Next](./05-opnsense.md)

# Step 4: Exporters on the server, plus your GPU

Small containers on your ZimaOS server hand its numbers to the SE. They only report; they can't change anything. This is the only change to the server in the whole build, and it lives in its own folder.

| Exporter | Port | What it reports |
| --- | --- | --- |
| node-exporter | 9100 | CPU, RAM, temperatures, network, every filesystem, RAID state from `/proc/mdstat`, and AMD GPU load |
| cAdvisor | 8088 | CPU, memory and network per container, and when each container was last seen |
| smartctl-exporter | 9633 | SMART health, temperature and error counters for every drive |
| GPU exporter (optional, 4.3) | 9835 or 9836 | GPU load and temperature, for NVIDIA cards or Intel iGPUs |

Run everything on this page in a terminal **on the server**, as in [Step 1](01-collect-server-details.md).

## 4.1 The compose file

```bash
sudo mkdir -p /DATA/AppData/monitoring-exporters
sudo tee /DATA/AppData/monitoring-exporters/docker-compose.yml > /dev/null <<'EOF'
services:
  node-exporter:
    image: quay.io/prometheus/node-exporter:latest
    container_name: node-exporter
    restart: unless-stopped
    network_mode: host
    pid: host
    command:
      - --path.rootfs=/host
      # Default exclusions plus a Google Drive connected in ZimaOS, wherever ZimaOS
      # puts it: /media/ on 1.7, /DATA/.media/ and /var/lib/casaos_data/.media/ on 1.8.
      # $$ is how compose writes a single $.
      - --collector.filesystem.mount-points-exclude=^/(dev|proc|run/credentials/.+|sys|var/lib/docker/.+|var/lib/containers/storage/.+|(DATA/|var/lib/casaos_data/)?\.?media/google_drive_.+)($$|/)
      # AMD GPU and iGPU load. Harmless on machines without an AMD GPU.
      - --collector.drm
    volumes:
      - /:/host:ro,rslave

  cadvisor:
    # Check github.com/google/cadvisor/releases for a newer version number
    image: ghcr.io/google/cadvisor:0.55.1
    container_name: cadvisor
    restart: unless-stopped
    privileged: true
    devices:
      - /dev/kmsg
    ports:
      - "8088:8080"
    command:
      - --docker_only=true
      - --housekeeping_interval=30s
      - --store_container_labels=false
    volumes:
      - /:/rootfs:ro
      - /var/run:/var/run:ro
      - /sys:/sys:ro
      - /var/lib/docker/:/var/lib/docker:ro
      - /dev/disk/:/dev/disk:ro

  smartctl-exporter:
    image: prometheuscommunity/smartctl-exporter:latest
    container_name: smartctl-exporter
    restart: unless-stopped
    privileged: true
    user: root
    ports:
      - "9633:9633"
EOF
```

Notes on each one:

- **node-exporter** runs on the host network so it sees the server's real network cards. It skips a Google Drive connected in ZimaOS: checking a cloud drive's free space means asking Google, node-exporter waits for the answer, and a slow reply can push the whole scrape past Prometheus's 10-second timeout. The rule is harmless if you have no Google Drive. `--collector.drm` adds AMD GPU load; it's off by default in node-exporter ([collector list](https://github.com/prometheus/node_exporter#disabled-by-default)).
- **cAdvisor** moved its images to `ghcr.io` from version 0.53.0 onward. The flags keep it light: Docker containers only, checked every 30 seconds. If [Step 1](01-collect-server-details.md) showed a Docker root other than `/var/lib/docker`, change that volume's left side to match.
- **smartctl-exporter** needs root and privileged mode to read the drives ([project page](https://github.com/prometheus-community/smartctl_exporter)). It brings its own `smartctl`.

## 4.2 Start and check

```bash
cd /DATA/AppData/monitoring-exporters
sudo docker compose up -d
sudo docker compose ps
curl -s http://localhost:9100/metrics | grep -c node_md_disks
curl -s http://localhost:8088/metrics | grep -c container_last_seen
curl -s http://localhost:9633/metrics | grep smartctl_device_smart_status
```

What good looks like:

- The first count is above zero if you have a RAID array (0 is fine without one). The second count is above zero.
- One `smartctl_device_smart_status` line per drive, each ending in `1` (passed).

If `docker compose` fails with an unknown flag or config error, use `sudo docker --config /tmp compose up -d`.

Then open `http://192.168.1.20:9090/targets` (your SE). `server-node`, `server-cadvisor` and `server-smart` should turn UP within a minute.

## 4.3 Your GPU (optional)

Pick the line that matches the vendor code [Step 1](01-collect-server-details.md) printed. A server with an AMD iGPU and an NVIDIA card can do both.

| Your GPU | Vendor code | What to do |
| --- | --- | --- |
| NVIDIA card | `0x10de` | 4.3a |
| AMD card, or the iGPU in a Ryzen "G" or newer Ryzen CPU | `0x1002` | Nothing. `--collector.drm` in 4.1 already covers it. Check with `curl -s http://localhost:9100/metrics \| grep node_drm_gpu_busy_percent` |
| Intel iGPU (Quick Sync) | `0x8086` | 4.3b |
| No GPU | none | Skip to [Step 5](05-opnsense.md) |

### 4.3a NVIDIA

The exporter needs the NVIDIA driver and Docker's NVIDIA runtime. [Step 1](01-collect-server-details.md)'s `docker info` lists `nvidia` under runtimes when both are installed. If it isn't listed, get the NVIDIA driver working on ZimaOS first; installing it is outside this guide.

```bash
sudo tee -a /DATA/AppData/monitoring-exporters/docker-compose.yml > /dev/null <<'EOF'

  nvidia-gpu-exporter:
    image: utkuozdemir/nvidia_gpu_exporter:1.4.1
    container_name: nvidia-gpu-exporter
    restart: unless-stopped
    runtime: nvidia
    environment:
      - NVIDIA_VISIBLE_DEVICES=all
      - NVIDIA_DRIVER_CAPABILITIES=utility
    ports:
      - "9835:9835"
EOF
cd /DATA/AppData/monitoring-exporters && sudo docker compose up -d
curl -s http://localhost:9835/metrics | grep nvidia_smi_last_collect_success
```

It should print `nvidia_smi_last_collect_success 1`. A `0` means the container can't reach the GPU ([install guide](https://github.com/utkuozdemir/nvidia_gpu_exporter/blob/main/docs/INSTALL.md)): copy the GPU lines from an app that already uses it, such as Jellyfin's compose file.

Then, **on the SE**, add the job (your server's address in place of `192.168.1.10`) and reload Prometheus. Run it once only:

```bash
sudo tee -a /DATA/AppData/monitoring/prometheus/prometheus.yml > /dev/null <<'EOF'

  - job_name: server-gpu
    static_configs:
      - targets: ['192.168.1.10:9835']
        labels: {host: server}
EOF
curl -X POST http://localhost:9090/-/reload
```

### 4.3b Intel iGPU

[intel-gpu-exporter](https://github.com/onedr0p/intel-gpu-exporter) reads `intel_gpu_top` and reports how busy the render and video (Quick Sync) engines are. Its author archived the project in 2025, but the image still works and is the one the [Intel GPU Metrics dashboard](https://grafana.com/grafana/dashboards/23251) uses. It needs privileged mode and the `/dev/dri` devices.

```bash
sudo tee -a /DATA/AppData/monitoring-exporters/docker-compose.yml > /dev/null <<'EOF'

  intel-gpu-exporter:
    image: ghcr.io/onedr0p/intel-gpu-exporter:rolling
    container_name: intel-gpu-exporter
    restart: unless-stopped
    privileged: true
    pid: host
    ports:
      - "9836:8080"
    volumes:
      - /dev/dri/:/dev/dri/
EOF
cd /DATA/AppData/monitoring-exporters && sudo docker compose up -d
curl -s http://localhost:9836/metrics | grep igpu_engines_video_0_busy
```

It should print a line with a number, 0 when nothing is transcoding. Then, **on the SE**, add the job and reload Prometheus. Run it once only:

```bash
sudo tee -a /DATA/AppData/monitoring/prometheus/prometheus.yml > /dev/null <<'EOF'

  - job_name: server-igpu
    static_configs:
      - targets: ['192.168.1.10:9836']
        labels: {host: server}
EOF
curl -X POST http://localhost:9090/-/reload
```

Intel iGPUs have no temperature sensor of their own. The CPU temperature tile covers them, since they share the chip.

## 4.4 Who can reach these ports

The exporters answer anyone on your LAN. Your router or firewall blocks them from the internet as long as you don't forward these ports, and they only hand out numbers: no passwords, nothing that can be changed. Adding basic auth (`--web.config.file`) is a possible later add-on.

---

[Previous](./03-monitoring-stack.md) · [Index](../README.md) · [Next](./05-opnsense.md)
