[Previous](./00-required-items.md) · [Index](../README.md) · [Next](./02-first-boot.md)

# Step 1: Collect details from your server

Before touching the SE, find out a few things about your ZimaOS server. Every command on this page only reads; nothing is changed or installed. Write the answers down: later steps ask for them.

## 1.1 Open a terminal on the server

Use whichever you normally use:

- **SSH** from your computer: `ssh <your-user>@192.168.1.10` (your server's address). Turn SSH on in ZimaOS **Settings** first if it's off.
- **ZimaOS's web terminal**, if your version has one in **Settings**.

Not sure of the server's address? It's in the browser's address bar when you open the ZimaOS dashboard, and on your router's list of connected devices.

## 1.2 Run the checks

Paste these one at a time. ZimaOS has no `xargs`, so the loops are written out.

```bash
cat /etc/os-release | head -3
sudo docker version --format '{{.Server.Version}}'; sudo docker compose version
sudo docker info --format 'root={{.DockerRootDir}} runtimes={{.Runtimes}}'
sudo docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Ports}}\t{{.Status}}'
cat /proc/mdstat
df -h
for f in /sys/class/hwmon/hwmon*/name; do echo "$f: $(cat $f)"; done
for c in /sys/class/drm/card*/device/vendor; do echo "$c: $(cat $c)"; done
netstat -tln 2>/dev/null || ss -tln
printf 'LIST UPS\n' | nc -w 3 127.0.0.1 3493
```

## 1.3 What to write down

| Check | What to look for | Used in |
| --- | --- | --- |
| `os-release`, `docker version` | Your ZimaOS and Docker versions, and that `docker compose` answers | [Step 4](04-server-exporters.md) |
| `docker info` | `root=` is where Docker keeps its data, usually `/var/lib/docker`. `runtimes=` lists `nvidia` if Docker can use an NVIDIA card | [Step 4](04-server-exporters.md) |
| `docker ps -a` | Every app and the port it's on, for example `0.0.0.0:8096->8096/tcp` for Jellyfin. Note which apps have a web page and which don't (databases, bots, VPN and tunnel containers) | [Step 6](06-uptime-kuma.md) and [Step 9](09-alerts.md) |
| `/proc/mdstat` | A line like `md0 : active raid5 ...` means you have a RAID array. If the file lists no `md` devices, you don't | [Step 7](07-grafana-dashboards.md) |
| `df -h` | Where your storage is mounted. On ZimaOS, apps live on `/DATA`, and storage pools and extra drives usually appear under `/media/`. The `/` line always shows 100%: it's ZimaOS's read-only system image, and that's normal | [Step 7](07-grafana-dashboards.md) |
| `hwmon` names | Your CPU temperature sensor: `k10temp` on AMD Ryzen, `coretemp` on Intel. `amdgpu` means an AMD GPU or iGPU | [Step 7](07-grafana-dashboards.md) |
| `drm` vendors | Which GPUs the server has: `0x10de` is NVIDIA, `0x1002` is AMD, `0x8086` is Intel. No lines at all means no GPU driver is loaded | [Step 4](04-server-exporters.md) |
| `netstat` or `ss` | Ports already in use. This build needs 9100, 8088 and 9633 free on the server, plus 9835 (NVIDIA) or 9836 (Intel) for a GPU | [Step 4](04-server-exporters.md) |
| `LIST UPS` | A line like `UPS ups "..."` means ZimaOS's UPS service is running. The word after `UPS` is the name you need. No answer, or `nc: command not found`, means skip it for now and see [Step 5b](05b-ups.md) | [Step 5b](05b-ups.md) |

If one of the four ports is already taken by another app, pick a different free port for that exporter in Step 4 and use the same number wherever this guide uses the original.

---

[Previous](./00-required-items.md) · [Index](../README.md) · [Next](./02-first-boot.md)
