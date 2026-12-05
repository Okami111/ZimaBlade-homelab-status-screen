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
