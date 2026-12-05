#!/bin/sh
# Step 8.3: start the kiosk container on the SE. Build the image first (Step 8.2).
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
