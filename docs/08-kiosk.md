[Previous](./07-grafana-dashboards.md) · [Index](../README.md) · [Next](./09-alerts.md)

# Step 8: Kiosk mode on the screen

ZimaOS can't draw a browser on its own screen, so a container does it. It runs X.Org and Chromium in full screen and opens the Status Board. This follows the [ZimaBoard 2 kiosk guide](https://community.zimaspace.com/t/guide-touchscreen-kiosk-dashboard-on-zimaboard-2-using-docker-x-org-chromium/8362), with two changes:

- Debian 13 instead of 12. The SE's older Intel graphics don't need the backports Mesa that the ZimaBoard 2's N100 needed.
- It waits for Grafana before opening the page.

A touchscreen works for scrolling the board with no extra setup. The guide above covers touch calibration if you need it.

## 8.1 Files

```bash
sudo mkdir -p /DATA/AppData/kiosk

sudo tee /DATA/AppData/kiosk/Dockerfile > /dev/null <<'EOF'
FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      xserver-xorg-core xserver-xorg-input-libinput xinit x11-xserver-utils \
      openbox chromium fonts-noto-core libgl1-mesa-dri unclutter curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*
ENTRYPOINT ["/entrypoint.sh"]
EOF

sudo tee /DATA/AppData/kiosk/xorg.conf > /dev/null <<'EOF'
Section "Device"
    Identifier "Intel"
    Driver "modesetting"
    Option "AccelMethod" "none"
EndSection

Section "Screen"
    Identifier "Default"
    Device "Intel"
EndSection

Section "ServerFlags"
    Option "BlankTime" "0"
    Option "StandbyTime" "0"
    Option "SuspendTime" "0"
    Option "OffTime" "0"
EndSection
EOF

sudo tee /DATA/AppData/kiosk/entrypoint.sh > /dev/null <<'EOF'
#!/bin/sh
KIOSK_URL="${KIOSK_URL:-http://localhost:3000}"

# Wait until Grafana answers, so the screen never shows an error page
until curl -fs http://localhost:3000/api/health >/dev/null; do sleep 5; done

Xorg :0 vt1 -s 0 -dpms -nolisten tcp &
sleep 4
export DISPLAY=:0
xset s off
xset -dpms
xset s noblank
openbox --sm-disable &
unclutter -idle 1 -root &
sleep 1

exec chromium --kiosk --no-sandbox --disable-gpu --disable-dev-shm-usage \
  --noerrdialogs --disable-infobars --no-first-run \
  --disable-features=Translate --check-for-update-interval=31536000 \
  --user-data-dir=/tmp/chromium \
  "$KIOSK_URL"
EOF

sudo chmod +x /DATA/AppData/kiosk/entrypoint.sh
```

## 8.2 Build

On ZimaOS, `docker build` needs `--config /tmp` or it fails with an unknown-flag error ([guide](https://community.zimaspace.com/t/guide-touchscreen-kiosk-dashboard-on-zimaboard-2-using-docker-x-org-chromium/8362)). The build downloads Chromium, so give it a few minutes.

```bash
sudo docker --config /tmp build -t kiosk:latest /DATA/AppData/kiosk
```

## 8.3 Run

The URL opens the Status Board by its UID, `status-board`, set by the import in 7.3. Nothing in it needs changing: `localhost` is the SE itself.

```bash
sudo docker --config /tmp run -d \
  --name kiosk \
  --restart unless-stopped \
  --network host \
  --privileged \
  -e KIOSK_URL='http://localhost:3000/d/status-board/status-board?orgId=1&kiosk&refresh=30s' \
  -v /DATA/AppData/kiosk/xorg.conf:/etc/X11/xorg.conf:ro \
  -v /DATA/AppData/kiosk/entrypoint.sh:/entrypoint.sh:ro \
  -v /run/udev:/run/udev:ro \
  kiosk:latest
```

What each part does:

- `--privileged` gives X.Org the graphics device and the console.
- `&kiosk` in the URL hides Grafana's menus and top bar.
- Grafana's anonymous Viewer access from [Step 3](03-monitoring-stack.md) lets the screen show the board without logging in. Anyone on your LAN can view dashboards the same way, but only `admin` can change anything.
- `--restart unless-stopped` brings the screen back by itself after a reboot or power cut.

## 8.4 Rotating pages (optional)

A single still board is easiest to read. If you want the screen to cycle, use **Dashboards > Playlists > New**: Status Board for 60 s, then Node Exporter Full and any other dashboard you like for 20 s each. Start it in Kiosk mode and copy the link ([Grafana playlists](https://grafana.com/docs/grafana/latest/dashboards/create-manage-playlists/)). Then swap the link in as `KIOSK_URL`:

- **Kiosk started with the 8.3 command:** first `sudo docker rm -f kiosk` (otherwise Docker says the name is already in use), then run 8.3 again with the new `KIOSK_URL`.
- **Kiosk running as the Status Screen app ([Step 11](11-zimaos-apps.md)):** don't use `docker run`. Open the tile's **Settings**, change `KIOSK_URL` and save. ZimaOS recreates the container.

Not sure which? `sudo docker inspect kiosk --format '{{index .Config.Labels "com.docker.compose.project"}}'` prints `sentinel-kiosk` for the app, and nothing for the 8.3 container.

## 8.5 Check it

- Within about a minute of starting, the screen switches from ZimaOS's console to the Status Board.
- Reboot the SE from ZimaOS. The board should come back with no keyboard or mouse.
- `sudo docker logs kiosk` shows the X.Org and Chromium output if the screen stays black.

---

[Previous](./07-grafana-dashboards.md) · [Index](../README.md) · [Next](./09-alerts.md)
