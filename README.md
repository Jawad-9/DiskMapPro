# DiskMap Pro

<p align="center">
  <img src="docs/screenshots/01-main-window.png" width="900" alt="DiskMap Pro main window after a completed C: drive scan">
</p>

<p align="center"><em>A modern Windows disk space analyzer built with Delphi 12, featuring multithreaded scanning, real-time analysis, live search, and professional reporting.</em></p>

<p align="center">
  <img src="docs/screenshots/05-html-report.png" width="600" alt="Generated HTML report">
</p>

---

## Project Highlights

- Built with **Delphi 12** (Object Pascal), targeting Windows 32-bit
- Responsive **multithreaded scanning** with pause / resume / cancel
- Validated on a real-world dataset:
  - **~790,000** files
  - **~150,000** folders
  - **~796 GB** scanned
- Clean **layered architecture** (Forms / Engines / Services / Models / Utils)
- Generates professional **CSV** and **HTML** reports
- **16 units**, strict separation of concerns, documented ownership model
- Full engineering review available in [CODE_REVIEW.md](CODE_REVIEW.md)

---

## Features

### Scanning

- Multithreaded recursive scanning that keeps the UI responsive
- Pause, resume, and cancel mid-scan
- Live progress counters (files, folders, elapsed time) at 150 ms
- Junction/reparse point detection to prevent infinite loops
- Graceful handling of access-denied folders

### Analysis

- Recursive folder statistics (total size, file count, folder count)
- Top-100 largest files across the whole scan
- Top-100 largest folders by recursive size
- Live in-memory search across every scanned file and folder
- Optional full-path matching for search
- Sub-second result caps prevent UI lag on huge scans

### Export

- Multi-file CSV export (Summary, Largest Files, Largest Folders, optional Folder Listing)
- UTF-8 with BOM, Excel-friendly
- Both raw-bytes and human-readable size columns
- Self-contained HTML report with embedded CSS (no external assets)
- Modern styling: purple gradient header, card layout, sticky table headers

### User Experience

- Windows shell icons for every file type via `SHGetFileInfo`
- Natural sorting via `StrCmpLogicalW` (File2 sorts before File10)
- Native Windows sort arrows on column headers
- Full keyboard shortcut support: **Ctrl+F**, **F5**, **Ctrl+E**, **Esc**, **Enter**, **Backspace**
- Per-view column sorting with smart defaults
- Auto-sizing Path column
- Empty-state overlays instead of blank controls
- Responsive layout with adjustable splitter

---

## Screenshots

### 1. Main window after scanning C:\

<p align="center">
  <img src="docs/screenshots/01-main-window.png" width="850" alt="Main window after scan">
</p>

Explorer-style tree on the left, sortable list on the right, live status bar summary at the bottom.

### 2. Largest Files

<p align="center">
  <img src="docs/screenshots/02-largest-files.png" width="850" alt="Largest Files view">
</p>

Top-100 files across the scan, sorted descending by size. Double-click any row to jump to the file's folder.

### 3. Largest Folders

<p align="center">
  <img src="docs/screenshots/03-largest-folders.png" width="850" alt="Largest Folders view">
</p>

Top-100 folders by recursive size. Columns adapt to show File Count and Folder Count.

### 4. Live search

<p align="center">
  <img src="docs/screenshots/04-search.png" width="850" alt="Live search results">
</p>

Type into the search box and results appear after a 200 ms debounce. Substring match, case-insensitive, natural-sorted, folders first.

### 5. Generated HTML report

<p align="center">
  <img src="docs/screenshots/05-html-report.png" width="850" alt="Generated HTML report">
</p>

Self-contained single-file report. Portable, printable, embeddable in any repo or email.

---

## Getting Started

### Requirements

- Windows 10 or 11
- **Delphi 12 Community Edition** (free) or higher — only needed to build from source

### Build from source

```bash
git clone https://github.com/jawad-9/DiskMapPro.git
```

1. Open `Source\DiskMapPro.dproj` in Delphi
2. Ensure the target is set to **Windows 32-bit**
3. **Project → Build**
4. Run with F9

### Just run it

Download the latest `DiskMapPro.exe` from the [Releases](../../releases) page.

Single-file executable — no installer, no dependencies.

---

## Architecture

Strictly layered. Every unit has one reason to change.

```mermaid
flowchart TD
    Forms["<b>Forms</b> (VCL)<br/>MainForm, ExportDialog"]
    Engines["<b>Engines</b><br/>Scan, Statistics, Export, Search"]
    Services["<b>Services</b><br/>FileSystemService"]
    Models["<b>Models</b><br/>ScanResult, FolderInfo, FileInfo,<br/>ScanSummary, StatisticsResult, DriveInfo"]
    Utils["<b>Utils</b><br/>Formatting, ShellIcons, Comparators"]

    Forms -->|uses| Engines
    Forms -->|uses| Utils
    Forms -->|reads| Models
    Engines -->|uses| Services
    Engines -->|reads/writes| Models
    Engines -->|uses| Utils
    Services -->|creates| Models
```

- **Models** are pure data. No I/O, no VCL, no engine knowledge.
- **Services** interface with the OS in ways that don't fit the scan/analysis loop (drive enumeration).
- **Engines** operate on models. Each has one job: scan, compute statistics, export, or search.
- **Forms** coordinate. User actions in, engine calls out, results displayed. No business logic.
- **Utils** are stateless helpers with no project dependencies.

No engine imports a form. No model imports an engine. Full ownership rules, threading contract, and exception-safety audit are documented in [CODE_REVIEW.md](CODE_REVIEW.md).

---

## Roadmap

### Completed

- [x] Multithreaded background scanning
- [x] In-memory filesystem model
- [x] Recursive folder statistics
- [x] Largest Files view
- [x] Largest Folders view
- [x] Explorer-style navigation
- [x] Live in-memory search
- [x] Column sorting with natural sort
- [x] CSV export (multi-file)
- [x] HTML report generation
- [x] Pause / Resume / Cancel scans
- [x] Live progress reporting
- [x] Windows shell icons
- [x] Keyboard shortcuts
- [x] UI polish and empty states

### Planned

- [ ] File Type Analysis (extension breakdown)
- [ ] Duplicate File Finder
- [ ] File / Folder deletion
- [ ] Long-path support (`\\?\` prefix)
- [ ] Unit tests (DUnitX)
- [ ] Settings persistence

---

## Documentation

- [CODE_REVIEW.md](CODE_REVIEW.md) — engineering review with ownership audit, threading model, and architecture assessment
- [CHANGELOG.md](CHANGELOG.md) — release history
- [CONTRIBUTING.md](CONTRIBUTING.md) — how to report bugs, suggest features, or contribute code

---

## License

MIT — see [LICENSE](LICENSE).

---

## Author

**Jawad** — Computer Science student at Yanbu Industrial College, Saudi Arabia.

Built as a portfolio project. Feedback and contributions welcome.

- GitHub: [@jawad-9](https://github.com/jawad-9)
