# Changelog

All notable changes to DiskMap Pro will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.0.0] — 2026-07-27

Initial public release.

### Added

- Multithreaded recursive filesystem scanning
- Pause, resume, and cancel during a scan
- Live progress counters (files, folders, elapsed time)
- Reparse point detection
- Access-denied folder handling with counted reporting
- Recursive folder statistics (size, file count, folder count)
- Top-100 largest files across the scan
- Top-100 largest folders by recursive size
- Live in-memory substring search
- Optional full-path search matching
- Multi-file CSV export (Summary, Largest Files, Largest Folders, optional Folder Listing) with UTF-8 BOM
- Self-contained HTML report with embedded CSS
- Column sorting with natural sort via `StrCmpLogicalW`
- Native Windows sort arrows on column headers
- Windows shell icons for all file types
- Keyboard shortcuts: Ctrl+F, F5, Ctrl+E, Esc, Enter, Backspace
- Auto-sizing Path column
- Empty-state overlays for tree and list
- Adjustable splitter between tree and list
