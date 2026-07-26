# Changelog

All notable changes to DiskMap Pro will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [1.0.0] — 2026

Initial public release.

### Added

#### Scanning
- Multithreaded recursive filesystem scanning
- Pause, resume, and cancel scans mid-run
- Live progress reporting (files scanned, folders scanned, elapsed time)
- Junction / reparse point detection
- Access-denied folder handling with count reporting

#### Analysis
- Recursive folder statistics (size, file count, folder count)
- Top-100 largest files across the scan
- Top-100 largest folders by recursive size
- Live in-memory substring search across the full tree
- Optional full-path matching for search

#### Export
- Multi-file CSV export (Summary, Largest Files, Largest Folders, optional Folder Listing)
- UTF-8 with BOM for Excel compatibility
- Both raw-bytes and human-readable size columns
- Self-contained HTML report with embedded CSS

#### User Experience
- Windows shell icons via `SHGetFileInfo` with a shared system image list
- Natural sort using `StrCmpLogicalW`
- Per-view column sorting with smart defaults
- Native Windows sort arrows on column headers
- Keyboard shortcuts: Ctrl+F (search), F5 (rescan), Ctrl+E (export), Esc (clear search)
- Enter/Backspace navigation for keyboard-only browsing
- Auto-sizing Path column
- Empty-state overlays
- Adjustable splitter between tree and list

#### Architecture
- Clean layered separation: Models / Services / Engines / Utils / Forms
- Single public entry point per engine
- Documented ownership model with no double-free risks
- Deterministic threading contract: UI polls, thread scans, no callbacks
- Fast shutdown even mid-scan
