# Screenshot Shot List

Instructions for producing the five screenshots referenced in [README.md](../README.md).

Take them in order, at **100% Windows display scaling**, from a fresh app launch
each time unless noted. Save as **PNG** (not JPEG) at native resolution.

---

## Preparation

1. Set Windows display scaling to 100% (Settings → System → Display → Scale).
2. Create a `docs/screenshots/` folder in the repository root.
3. Build DiskMap Pro and have `DiskMapPro.exe` ready to run.
4. Use the built-in **Snipping Tool** (Win+Shift+S) for clean window captures.
5. Optional but professional: add a subtle drop shadow to each capture during editing.

---

## 1. Main window after a full C:\ scan

**File:** `docs/screenshots/01-main-window.png`

**Setup:**
1. Launch DiskMap Pro.
2. In the drive dropdown, select **C:** (or whatever your system drive is).
3. Click **Scan**.
4. Wait for the scan to complete (~1–2 minutes on a typical system drive).
5. The tree root will auto-expand and the list will populate with C:\ contents.

**Capture the entire application window.**

**What should be visible:**
- Full toolbar (Scan, Pause, Stop, Export, Folder View, Largest Files, Largest Folders)
- Drive selector showing the scanned drive
- Search box on the right side of the second toolbar
- Tree on the left with C:\ expanded, showing children like Program Files, Users, Windows
- List on the right showing the root's folders and files, with shell icons
- Status bar showing the scan summary (files count, folder count, total size, largest file, elapsed time)

**Notes:**
- If the label at the bottom shows warnings ("Access denied: N folders"), that's fine — it demonstrates real-world robustness.

---

## 2. Largest Files view

**File:** `docs/screenshots/02-largest-files.png`

**Setup:**
1. From the state after screenshot 1, click **Largest Files** in the toolbar.
2. Wait for the list to populate.

**Capture the entire application window.**

**What should be visible:**
- List showing the top 100 largest files, sorted descending by size
- File icons matching each extension (green icons for videos, red for PDFs, etc.)
- Column headers reading Name / Size / Type / Modified / Path
- The down-arrow sort indicator on the Size column header
- Status bar showing "Largest files - showing top 100 across the scan"

---

## 3. Largest Folders view

**File:** `docs/screenshots/03-largest-folders.png`

**Setup:**
1. Click **Largest Folders**.
2. Wait for the list to populate.

**Capture the entire application window.**

**What should be visible:**
- List showing the top 100 largest folders by recursive size
- Column headers reading Name / **Total Size** / **File Count** / **Folder Count** / Path
  (columns 2–3 change meaning in this view)
- Folder icons on every row
- Down-arrow sort indicator on Total Size
- Status bar showing "Largest folders - showing top 100 across the scan"

---

## 4. Live search

**File:** `docs/screenshots/04-search.png`

**Setup:**
1. Click **Folder View** to return to normal browsing.
2. Type a query like `windows` or `report` into the Search box.
3. Wait ~200 ms for results to appear.

**Capture the entire application window.**

**What should be visible:**
- The search box with the query text
- List showing matching files and folders — folders first, then files
- Both folder and file icons visible
- Path column populated
- Status bar showing "Search: 'windows' — N matches" or "showing first 1000 of N matches"

---

## 5. Generated HTML report

**File:** `docs/screenshots/05-html-report.png`

**Setup:**
1. Click **Export** in the toolbar.
2. In the dialog, select **HTML Report** and click Export.
3. In the Save dialog, accept the default filename and save it somewhere memorable.
4. When the completion dialog appears, click **Yes** to open the containing folder.
5. Double-click the generated `.html` file to open it in your default browser.
6. Scroll so both the purple header and the first few rows of the Largest Files table are visible.

**Capture the browser window** (or just the report area if you prefer a cleaner shot).

**What should be visible:**
- The purple gradient header with "DiskMap Pro Scan Report"
- Root path and generation timestamp in the header meta
- Summary cards showing Files / Folders / Total Size / Largest File / etc.
- At least the header row and a few data rows of the Largest Files table
- Modern typography (Segoe UI) and clean spacing

**Notes:**
- If the report is very tall, capture the top portion. The header and summary are what sell it.
- Ensure the browser's chrome (URL bar, tabs) is either included cleanly or cropped out — don't leave a partial URL bar visible.

---

## Post-capture

1. Crop each screenshot tightly around the meaningful content.
2. Compress with something like [TinyPNG](https://tinypng.com/) before committing — a raw PNG can be 500 KB+, and compressed it's usually under 150 KB with no visible quality loss.
3. Confirm all five files are named exactly as listed above.
4. Commit them to `docs/screenshots/` in the repo.

The README references these paths directly. If you rename or move any file, update the corresponding `<img>` src in [README.md](../README.md).
