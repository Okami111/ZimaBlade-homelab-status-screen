FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      xserver-xorg-core xserver-xorg-input-libinput xinit x11-xserver-utils \
      openbox chromium fonts-noto-core libgl1-mesa-dri unclutter curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*
ENTRYPOINT ["/entrypoint.sh"]
