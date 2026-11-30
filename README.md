# TONOW - standalone site

Live UK road incidents, closures, diversions and planned works, plus navigation links. Static files, installable on a phone (PWA).

## Files
- `index.html` - the app (phone: bottom tabs; 760px and wider: side rail, multi-column cards)
- `data/tonow.json` - the data the page loads. Snapshot checked Mon 30 Nov 2026 05:30 UK.
- `manifest.json`, `sw.js`, `icons/` - PWA install and offline shell
- `tools/make-icons.ps1` - regenerates the PNG icons (PowerShell, no install needed)
- `tools/serve.ps1` - local test server: `powershell -ExecutionPolicy Bypass -File tools\serve.ps1`, then open http://127.0.0.1:8080/

## Tested (on this machine)
- Served locally and opened in a headless browser at 375px and 1280px wide: layout renders, no console errors.
- Not tested: a real phone, the install prompt, the service worker offline, the GPS button over https.

## Data: honest status
The data file starts as a snapshot (national items checked Mon 30 Nov 2026 05:30 UK).

- **London (automatic, once hosted):** `tools/refresh-tfl.ps1` rebuilds the East, South West, North and North West London lists from the TfL feed (https://api.tfl.gov.uk/Road/all/Disruption). `.github/workflows/refresh.yml` runs it every 30 minutes on GitHub Actions and commits the change. The script was run locally and its output inspected; the GitHub Actions run itself has NOT been tested.
- **Not automatic:** the national list (`incidents`), Surrey and South East stay as the snapshot. No automated source has been tested for them. Update `data/tonow.json` by hand or ask TJ TRON.
- **Known mapping limits:** boroughs without a tab (Westminster, Southwark, Lewisham and others) are dropped. Hammersmith and Fulham items, such as Wood Lane, are placed under South West London. A40 Westway is placed under North West London.
- **Stale warning:** the Live and Works tabs judge freshness by the national `updatedAt`; the South and North tabs use `londonUpdatedAt`. The Surrey and South East items on the South tab are still a snapshot, so a fresh London stamp does not make them current.
- **Updates reach installed copies:** `sw.js` fetches the page network-first (cache is the offline fallback). Bump `SHELL` in `sw.js` if you change cached file names.

Enable the workflow: repository Settings > Actions > General > Workflow permissions > Read and write.

## Host on GitHub Pages
1. Create a GitHub account and a new public repository, e.g. `tonow`.
2. Upload everything in this folder to the repository root (Add file > Upload files).
3. Repository Settings > Pages > Source: Deploy from a branch > `main` / root > Save.
4. After a minute the site is at `https://<your-username>.github.io/tonow/`.
5. On a phone, open that address. Android Chrome: menu > Install app. iPhone Safari: Share > Add to Home Screen.

Saved places are stored in the browser on each device only.
