[Previous](./01-collect-server-details.md) · [Index](../README.md) · [Next](./03-monitoring-stack.md)

# Step 2: Unbox, first boot and a fixed address

By the end of this step the SE is on your network at a fixed address, and you have a terminal on it. This guide uses `192.168.1.20` for the SE; use a free address on your own network.

## 2.1 Connect it

1. Unbox and check the contents. If you're filming the unboxing, keep the shipping label out of frame.
2. Plug Ethernet into a free port on your switch or router.
3. Connect the Mini DP cable to the screen and turn the screen on.
4. Plug in the SE's power adapter last. If you have a UPS, use a battery outlet.
5. The screen shows ZimaOS's console with its version, model and IP address. That's normal. ZimaOS has no desktop.

## 2.2 First-run setup

1. On your computer, open `http://<IP shown on the screen>` and run ZimaOS's setup.
2. Use a different password from your main server's.
3. Name the device `sentinel` if setup asks for a name.
4. Install any ZimaOS update offered in **Settings**, then let it reboot.

## 2.3 Give the SE a fixed address

Prometheus and your bookmarks need the SE to keep the same address. Reserve one on whatever hands out addresses on your network (your router or firewall). The setting is usually called a **DHCP reservation**, **static lease** or **address reservation**.

1. In your router's list of connected devices (often **DHCP leases** or **Clients**), find the SE and copy its MAC address.
2. Add a reservation: that MAC address, a free address such as `192.168.1.20`, and the name `sentinel`.
3. Save, then reboot the SE from the ZimaOS dashboard. Check that the screen now shows the reserved address.

**On OPNsense with Dnsmasq** (as in the [ZimaBoard 2 OPNsense firewall guide](https://github.com/Okami111/zimaboard2-opnsense-firewall)): **Services > Dnsmasq DNS & DHCP > Leases** shows the SE and its MAC address. Then **Services > Dnsmasq DNS & DHCP > Hosts**, add a host with name `sentinel`, domain `home.arpa`, your chosen IP and the MAC address written with colons. Save and apply. Afterwards `ping sentinel.home.arpa` answers from the SE.

## 2.4 Open a terminal and run three checks

Use SSH (turn it on in ZimaOS **Settings**) or ZimaOS's web terminal. Run:

```bash
sudo docker version --format '{{.Server.Version}}'
sudo docker compose version
netstat -tln 2>/dev/null || ss -tln
```

The stack needs ports 3000, 3001, 9090 and 9100 free on the SE, plus 9199 if you'll do the UPS step. ZimaOS uses port 80 for its own dashboard. On a fresh SE they're all free. If `docker compose` isn't found, see [troubleshooting](troubleshooting.md).

---

[Previous](./01-collect-server-details.md) · [Index](../README.md) · [Next](./03-monitoring-stack.md)
