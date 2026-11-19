# SLGL Inbound Control Tower

Static, client-side dashboard for Serena & Lily inbound container/booking visibility. No backend server required — hosted as a static site on GitHub Pages.

## How it's built

- `index.html`, `style.css`, `app.js` — the dashboard itself (plain HTML/CSS/JS, no build step, no framework).
- `data/slgl-data.json` — the data the dashboard reads. Generated from the source Excel workbook.
- `scripts/build-dashboard-data.py` — the importer. Reads `source-data/current/SLGL Daily Current.xlsx` and writes `data/slgl-data.json`. Looks up sheets by name, so it keeps working even if sheet order changes; it fails loudly (with a clear message) if an expected sheet or header column is missing.
- `scripts/refresh-from-inbox.py` — the refresh helper. Looks for any `.xlsx` file dropped in the repo root, promotes it to `source-data/current/SLGL Daily Current.xlsx`, archives the previous version to `source-data/archive/`, and reruns the importer. Safe to run repeatedly — it keeps track of what it already processed in `source-data/.last-processed.json` and does nothing if there's no new file.

## Updating the data

Claude's sandbox network does not allow pushing to GitHub (git push and the
GitHub API are both blocked there), so the rebuild and the GitHub push happen
in two separate places:

1. **Data rebuild (Claude can do this)** — drop the new daily Excel export
   anywhere in this folder (any filename ending in `.xlsx` works), then run
   `python3 scripts/refresh-from-inbox.py`. This finds the new file, promotes
   it to `source-data/current/SLGL Daily Current.xlsx`, archives the old one,
   and rewrites `data/slgl-data.json`. Claude's scheduled task does this part
   automatically every morning.
2. **Push to GitHub (run this yourself, in PowerShell, on your own computer)**
   — from this folder:
   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\deploy.ps1
   ```
   This commits whatever changed and pushes to GitHub, which triggers
   GitHub Actions (`.github/workflows/deploy.yml`) to redeploy the Pages site.
   Or run `scripts\refresh-and-deploy.ps1` to do both steps 1 and 2 in one
   command (needs Python installed on this machine too).

To automate step 2 as well, set up a Windows Task Scheduler entry that runs
`powershell -ExecutionPolicy Bypass -File "C:\Users\DougKim\Claude\Inbound\scripts\refresh-and-deploy.ps1"`
daily - see the chat for step-by-step setup instructions.

Both scripts read the GitHub token from `.github-token` in this folder
(gitignored, never committed) — keep that file private.

## Local preview

Just open `index.html` in a browser, or serve the folder with any static file server, e.g.:

```
python3 -m http.server 8000
```

then visit `http://localhost:8000`.
