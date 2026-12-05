# Dashboards

`status-board.json` is the Status Board for the screen. [Step 7.3](../docs/07-grafana-dashboards.md) imports it.

- **Import:** in Grafana, **Dashboards > New > Import**, then paste the file's contents or upload it. It keeps the UID `status-board`, so the kiosk URL in Step 8 works.
- **Two dropdowns** at the top pick your storage pool and, with OPNsense, your WAN interface (7.4).
- **Tiles for optional parts** (GPU, UPS, OPNsense) say "Not set up" until you add that part. Remove the ones you don't need (7.5).
- **After you change the board:** **Export > Export as JSON** and keep the file, so a rebuilt SE gets your latest version.

The file holds panel layout and queries only, with no passwords or tokens. It uses the data source with UID `prometheus`, which Step 3.5 sets up.
