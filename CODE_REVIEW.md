# DiskMap Pro — Code Review

**Purpose:** Engineering review intended for another developer joining the
project. Not marketing. Honest assessment of what works, what doesn't, and
what a future maintainer should know.

**Reviewed at:** Commit C (Polish milestone complete).

**Reviewer:** This is a self-review performed after completion of the UI Polish milestone.

---

## Project scale

- **16 Delphi units** across Models, Services, Engines, Utils, and Forms
- **~1,800-line MainForm** coordinating the UI
- Validated on a **796 GB** Windows system drive
- Successfully scanned **790,000 files**
- Successfully catalogued **150,000 folders**
- Full-drive scan completed in **~87 seconds**
- Background-threaded scanning with pause / resume / cancel
- Live progress polling at 150ms
- Self-contained HTML report generation
- Multi-file CSV export (Excel-friendly)
- In-memory substring search across the entire tree
- Recursive statistics with top-N largest files and folders

---

## 1. Repository cleanup summary

The following orphan files were identified in the source tree and are
scheduled for deletion. None were referenced by `Project3.dpr`; all were
scaffolding from Delphi's initial project creation or from feature stubs
that were never populated.

| File | Location | What it was |
|---|---|---|
| `uDriveInfo.dfm` | `Source\Models\` | Orphan `TForm1` template. `uDriveInfo.pas` is a pure model class with no form; the `.dfm` was never referenced. |
| `uDuplicateEngine.pas` | `Source\Engines\` | Empty `interface`/`implementation`/`end.` stub. Duplicate detection was never designed or scheduled. |
| `uLoggingService.pas` | `Source\Services\` | Empty stub. No logging feature planned. |
| `uSettingsService.pas` | `Source\Services\` | Empty stub. Settings feature was contemplated (there is a Settings menu placeholder) but never designed. |
| `DiskMapPro.pas` | `Source\Forms\` | Empty `TForm2` template. Left over from initial project scaffolding when the project was briefly named "DiskMap Pro" before being renamed to `Project3`. |
| `DiskMapPro.dfm` | `Source\Forms\` | Matching orphan DFM. |
| `AboutForm.pas` | `Source\Forms\` | Empty `TForm5` template. The About dialog is now implemented as a plain `MessageDlg` in `MainForm.mnuAboutClick`; no separate form needed. |
| `ProgressForm.pas` | `Source\Forms\` | Empty `TForm6` template. Progress is shown inline via the status bar and marquee bar; no separate form needed. |
| `SettingsForm.dfm` | `Source\Forms\` | Orphan `TForm4`. No accompanying `.pas`. |

**Also removed:**

- `btnSettings` button from the main toolbar (was permanently non-functional; the Settings menu item was already removed in Commit B when the menu was rebuilt).
- `System.StrUtils` from `MainForm.pas` uses clause — the one call that seemed to require it (`StringReplace`) is actually resolved from `System.SysUtils`.

**Also added:**

- `uSearchEngine` was missing from `Project3.dpr`. It was still resolved via the compiler's search path but the omission was a consistency bug — every other unit is listed. Now added.

**No commented-out code, dead methods, unused fields, or obsolete TODOs were found** in any of the reviewed units. This was verified by grep and by hand-inspection of each file.

**One latent field noted but not removed:** `TFileInfo.FAttributes` is populated by the scan engine but no code currently reads it. It is retained because (a) it comes for free from the `TSearchRec`, (b) removing it changes the constructor signature and cascades edits across `TScanEngine`, and (c) attribute filtering is a plausible future feature. Marking it dead code would be inaccurate — it is latent, not dead.

---

## 2. Ownership audit

The project uses a strict ownership model with two disciplines:

- **Owning references** are held in `TObjectList<T>` with `OwnsObjects := True`, or as direct `T` fields freed in a destructor.
- **Non-owning (weak) references** are held in `TList<T>` (never `TObjectList`), or as `T` fields explicitly documented as non-owning, and are never freed by the holder.

Every dynamically allocated object has exactly one owner.

### The scan tree

```
TScanResult (owned by TMain.FLastScanResult)
  ├── FRootFolder: TFolderInfo         [OWNED]
  │     └── FChildFolders: TObjectList<TFolderInfo>[OwnsObjects=True]
  │           └── (recursively, each folder owns its children)
  │     └── FFiles: TObjectList<TFileInfo>[OwnsObjects=True]
  │           └── (each folder owns its files)
  │     └── FParentFolder: TFolderInfo [WEAK — never freed through]
  ├── FStatistics: TStatisticsResult   [OWNED]
  │     └── FTopFiles: TList<TFileInfo>[WEAK — items live in the tree]
  │     └── FTopFolders: TList<TFolderInfo>[WEAK — items live in the tree]
  └── FSummary: TScanSummary            [VALUE TYPE — no lifetime]
```

**Destruction order in `TScanResult.Destroy`:** Statistics freed *first*, then RootFolder. This order matters. If we ever added iteration during destruction, freeing the tree first would leave the top-N lists holding dangling pointers momentarily. The current order is safe under any future evolution.

### TMain's owned state

| Field | Type | Owner? | Free path |
|---|---|---|---|
| `FDrives` | `TObjectList<TDriveInfo>` (owns) | Yes | `FormDestroy` |
| `FScanThread` | `TScanThread` | Yes | `btnScanClick` (previous run) or `FormDestroy` |
| `FLastScanResult` | `TScanResult` | Yes | Replaced in `ScanThreadTerminate` on new scan, or `FormDestroy` |
| `FSearchResult` | `TSearchResult` | Yes | `FreeAndNil` on new search / clear / new scan / `FormDestroy` |
| `FShellIcons` | `TShellIconProvider` | Yes | `FormDestroy` via `ReleaseShellIcons` |

### Weak references stored in VCL controls

`TTreeNode.Data` and `TListItem.Data` hold pointers to `TFolderInfo` and `TFileInfo` objects that live inside the scan tree. These are weak references — the VCL controls do not free them. When a new scan starts, `tvFolders.Items.Clear` and `lvFiles.Items.Clear` drop the pointers (without freeing the pointees), then `FreeAndNil(FLastScanResult)` cascades the actual free.

### Special note: `TFileInfo.ParentFolder` typed as `TObject`

Cannot be typed as `TFolderInfo` because that would create a circular interface uses (`uFileInfo` → `uFolderInfo` → `uFileInfo`). Callers cast to `TFolderInfo` where they need folder-specific access. This is documented in `uFileInfo.pas`. Weak reference either way — never freed through.

### Ownership findings

**No ownership ambiguities found. No double-free risks found.**

The one place with subtle destruction ordering (`TScanResult.Destroy`) is correctly ordered and commented. The weak references (top-N lists, VCL `.Data` pointers) are correctly held in non-owning containers.

---

## 3. Exception safety audit

Every `.Create` in the codebase was inspected. Each falls into one of two safe patterns:

**Pattern A — Immediately owned by parent object:**
```pascal
FChildFolders := TObjectList<TFolderInfo>.Create(True);
```
Assigned to a field in the same constructor. If the constructor throws later, Delphi automatically calls the destructor, which frees the field. Safe.

**Pattern B — Local variable protected by try/finally:**
```pascal
AllFiles := TList<TFileInfo>.Create;
try
  CollectAllFiles(ARoot, AllFiles);
  // ...
finally
  AllFiles.Free;
end;
```
Safe by inspection.

### Places checked

- `TScanEngine.Scan` — creates `TScanResult`, `TFolderInfo` (root), `TStatisticsEngine`. Root folder is immediately handed to `TScanResult.SetRootFolder` which owns it. `TStatisticsEngine` is a local in try/finally. `TScanResult` is the return value — the caller owns it.
- `TStatisticsEngine.ComputeTopFiles` / `.ComputeTopFolders` — local `TList` in try/finally. Safe.
- `TFileSystemService.GetAvailableDrives` — creates `TObjectList<TDriveInfo>` as return value; creates individual `TDriveInfo` objects and adds them to the list. If `Add` were to throw between `.Create` and `.Add`, the `TDriveInfo` would leak. This is a theoretical concern; `TObjectList.Add` doesn't throw in practice. **Rated: low risk, acceptable.**
- `TExportEngine` — creates `TFileStream` and `TStreamWriter` in each writer method, both in try/finally. Safe.
- `TSearchEngine.Search` — creates `TSearchResult` as return value, no other allocations. Safe.
- `TMain.FormCreate` — creates `TObjectList<TDriveInfo>` and `TShellIconProvider` as fields; if the constructor throws, `FormDestroy` fires and frees them via `FreeAndNil` guards. Safe.
- `TMain.NavigateToFolder` — creates local `TList<TFolderInfo>` in try/finally. Safe.
- `TMain.btnExportClick` — creates `TExportDialogForm` in try/finally. Safe.
- `TExportDialogForm.btnExportClick` — creates `TSaveDialog` and `TExportEngine` in try/finally. Safe.

### Exception safety findings

**No leak paths found.** The one theoretical concern (`TFileSystemService`) is a well-known Delphi idiom that in practice does not throw.

One robustness note: `TScanEngine.ScanDirectory` catches broad `Exception` and treats it as "access denied." This intentionally swallows any exception from `FindFirst`/`FindNext` including some that aren't access denials (path too long, disk error, etc.). For a portfolio scanner this is acceptable — the scan continues and the summary reports the count. For a production tool, distinguishing access denial from I/O errors would be worthwhile.

---

## 4. Threading audit

The threading model is deliberately minimalist. It went through one design revision (Commit A) to add pause/resume/cancel, and was designed around a strict conservation principle: **the UI thread never blocks and never touches scan internals; the scan thread never touches VCL controls.**

### The threading contract

There is exactly one background thread, `TScanThread`. Communication with the UI is through `TScanContext` and nothing else.

```
UI thread                        Scan thread
─────────                        ───────────
Cancel  ─writes FCancelled──►   reads FCancelled (loop, exits if true)
PauseScan ─writes FPaused ──►   reads FPaused (sleep-loop while true)
ResumeScan ─writes FPaused ──►
                                writes FFilesScanned (increment)
                                writes FFoldersScanned (increment)
reads FilesScanned  ◄─────────  (via polling timer, display only)
reads FoldersScanned ◄────────
```

**Flags (FCancelled, FPaused):** `Boolean` reads/writes are atomic on all Windows targets. No lock needed.

**Counters (FFilesScanned, FFoldersScanned):** `Int64` reads are *not* atomic on Win32. A read could be torn for one 150ms display frame, then self-correct on the next poll. For a progress counter this is cosmetically harmless. The authoritative counts come from the finished `TScanSummary` after the thread has terminated, which is fully safe (thread is done, no concurrent writer).

This tradeoff (accept torn reads for display, avoid a lock) is documented at the top of `TScanContext` in `uScanEngine.pas`. It's a deliberate choice with disclosed reasoning, not an oversight.

### No callbacks. No `Synchronize`. No `Queue`.

Progress updates are pulled by a UI-thread `TTimer` polling the counters at 150ms. This was chosen specifically to avoid the class of bugs where the scan thread queues UI updates faster than the UI can process them, or where `Synchronize` blocks the scan on UI paint delays.

### `OnTerminate` handling

`TScanThread.OnTerminate` fires on the UI thread (Delphi's VCL contract). The handler `ScanThreadTerminate` reads the result via `DetachResult` (which transfers ownership from thread to caller) and populates the UI. The thread object itself is *not* freed inside `OnTerminate` — that would deadlock because the thread waits for its own terminate handler to return. Cleanup is deferred to the next scan's start (or `FormDestroy`).

This was a bug we hit and fixed in an earlier phase; the current handling is correct and commented.

### Pause/Resume/Cancel deadlock analysis

- **Cancel while running:** UI writes `FCancelled := True`. Scan thread reads it at the top of each directory and inside the `FindNext` loop. Scan unwinds, thread terminates. No deadlock.
- **Pause while running:** UI writes `FPaused := True`. Scan thread sees it at the top of the next directory and enters `HandlePause`, which sleeps in 50ms slices re-checking the flag. No lock, no wait handle — just polled Boolean.
- **Cancel while paused:** UI writes `FCancelled := True`. `TScanContext.Cancel` also clears `FPaused` explicitly, so the sleep-loop's `Paused` check goes false and it exits, then the walker's `Cancelled` check catches it and unwinds. No deadlock.
- **Close app while scanning:** `FormDestroy` calls `Context.Cancel` before `WaitFor`. Thread unwinds quickly. Then `WaitFor` returns, and the thread is freed. No hang.

### Thread lifetime

Deterministic:
- Created by `StartScan`
- Runs `Execute` to completion (or cancellation)
- `OnTerminate` runs on UI thread
- Thread object persists until the next `StartScan` frees it, or until `FormDestroy`

There is exactly one thread at any time. Never overlapping.

### Threading findings

**Contract is honored throughout.** The scan thread never touches VCL. The UI thread never blocks on the scan. Pause/Resume/Cancel cannot deadlock. Shutdown is fast.

The torn-Int64-read acceptance is the only concession to expediency, and it's disclosed.

---

## 5. Architecture review

### Layering

```
┌─────────────────────────────────────────┐
│  Forms (VCL)                            │
│    MainForm, ExportDialog                │
└────────┬────────────────────────────────┘
         │ uses
         ▼
┌─────────────────────────────────────────┐
│  Engines (pure Object Pascal)           │
│    Scan, Statistics, Export, Search      │
└────────┬────────────────────────────────┘
         │ uses
         ▼
┌─────────────────────────────────────────┐
│  Services                               │
│    FileSystemService (drive enum)        │
└────────┬────────────────────────────────┘
         │ uses
         ▼
┌─────────────────────────────────────────┐
│  Models (pure data)                     │
│    ScanResult, FolderInfo, FileInfo,     │
│    ScanSummary, StatisticsResult,        │
│    DriveInfo                             │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│  Utils (leaf — no project deps)          │
│    Formatting, ShellIcons, Comparators   │
└─────────────────────────────────────────┘
```

Layering is strict. No engine uses a form. No model uses an engine.

### Responsibility per component

**Models** hold data, expose properties, do simple field arithmetic (e.g., `TFolderInfo.AddFile` increments direct counters). They know nothing about scanning, statistics, sorting, exporting, or the UI. They can be exercised without any I/O.

**Services** interface with the OS in ways that don't fit the scan/analysis loop. Currently there is one: `TFileSystemService.GetAvailableDrives` uses `GetLogicalDrives` / `GetVolumeInformation` / `GetDiskFreeSpaceEx` to enumerate drives at startup. Called once during `FormCreate`.

**Engines** operate on models. Each has one job:
- `TScanEngine` — walks the disk and builds the tree. Touches disk (`FindFirst`/`FindNext`), touches models. Does not touch statistics, exporting, searching, or UI.
- `TStatisticsEngine` — computes recursive sizes and top-N lists from an already-built tree. Pure in-memory. Does not touch disk or UI.
- `TExportEngine` — reads a completed `TScanResult` and writes CSV/HTML to disk. Does not touch models beyond reading, does not touch UI.
- `TSearchEngine` — walks the in-memory tree matching against a criteria record. Never touches disk. Never touches UI.

**Forms** coordinate — user actions in, engine calls out, results displayed. No form contains business logic other than presentation choices (e.g., folders-first display, default sort direction per column, view-mode switching).

**Utils** are stateless helpers with no project dependencies:
- `TFormatting` — `FormatBytes`, `FormatDate`, `FormatCount` (thousands separators via VCL locale).
- `TShellIconProvider` — wraps `SHGetFileInfo` with a per-extension cache.
- `TFileComparers` / `TFolderComparers` / `TNaturalSort` — comparator factories using Windows `StrCmpLogicalW` for natural sort.

### Separation findings

**Cleanly separated.** No engine imports a form. No model imports an engine. Every unit has one reason to change.

### Extensibility

The design accommodates future features cleanly:

- **New engine analyses** slot into `TStatisticsEngine` or become new engines. `TStatisticsResult` was intentionally structured to hold multiple result types (`TopFiles`, `TopFolders`, and future `TopByExtension`, `Duplicates`, etc.).
- **New export formats** slot into `TExportEngine` via `TExportFormat` enum + one new private method. The public `Export()` API stays stable.
- **New search filters** slot into `TSearchCriteria` (currently `Query` + `SearchPaths`) and get AND-ed inside `MatchesFile`/`MatchesFolder`. `TSearchEngine.Search` signature unchanged.
- **New view modes** slot into `TViewMode` enum + populate method + case in `SetViewMode`. Column captions and sort defaults are already per-mode.

### Areas that could be improved in a future version

**1. `TMain` is doing too much.** At ~1800 lines, it's larger than any other unit. Some of its logic could reasonably move out:
- Empty-state overlay management → a small `TEmptyStateController` helper.
- Sort state + column-click dispatch → a `TListViewSortController`.
- Column captions per view → a `TViewColumnConfig` record.

None of this is required for correctness. It would improve testability and reduce the surface area of the biggest file.

**2. `TScanContext` conflates two concerns.** It's simultaneously the pause/cancel channel AND the progress counter surface. Splitting into `TScanControl` (flags) and `TScanProgress` (counters) would be more classically clean. In practice they always co-exist and share a lifetime, so the current design is defensible.

**3. Test coverage.** There are no unit tests. Every engine is pure enough to test easily:
- `TStatisticsEngine.Compute` on a synthetic `TFolderInfo` tree.
- `TSearchEngine.Search` with known criteria.
- `TExportEngine.CsvEscape` / `.HtmlEscape` on edge-case strings.
- `TFileComparers` / `TNaturalSort` on numbered filename sets.
For a portfolio project without tests, this is the biggest structural weakness. Adding a DUnitX or DUnit project and covering the engines would take a day and would substantially raise the professional-finish level.

**4. Path handling.** The scan engine uses `Winapi.FindFirst`, which is subject to the classic Windows `MAX_PATH` (~260 chars) limitation. Paths deeper than that will produce access-denied errors and be counted as skipped. Solvable by prefixing paths with `\\?\` and using `FindFirstFileW` directly, but non-trivial and out of scope for a portfolio milestone.

**5. Large-scan memory footprint.** The full tree stays in memory. On a 900,000-file drive, this is ~150MB of `TFileInfo` objects plus their strings. Fine for the intended use case. A streaming variant that discards non-top-N leaves after computing stats would scale further but is a substantial rewrite.

---

## 6. Code quality observations

### Naming

Consistent throughout:
- Type names prefixed with `T`.
- Interface types prefixed with `I` (only comparators use these).
- Enum values prefixed with abbreviated type (`ef`, `vm`, `dt`, etc.).
- Fields prefixed `F`.
- Local variables and parameters lowerCamelCase or PascalCase without prefix.
- Methods PascalCase.

Delphi conventions followed uniformly.

### Formatting

Consistent throughout:
- 2-space indent.
- `begin`/`end` on their own lines (occasionally same-line for one-liners in `case`).
- Long parameter lists broken at natural boundaries.
- Comments in prose, not telegraphic.
- Method headers commented where behavior is non-obvious; trivial getters/setters uncommented.

### Comments

Comments explain *why*, not *what*. Load-bearing invariants are documented at declaration sites (ownership rules, threading contracts, non-obvious ordering constraints). No commented-out code.

### Duplication

Two forms of duplication were considered and accepted:
- `ClearSearchIfActive` pattern in view-button click handlers and `lvFilesDblClick` — a nested procedure was used inside `lvFilesDblClick`, the three view buttons open-code the same three lines. Extracting to a shared method would be marginal.
- `AddFolderRow` and `AddFileRow` are the exclusive row-building primitives. Every populate method routes through them. No duplication of row-building code.

Otherwise: no duplication.

### Overall

Code is workmanlike, readable, and consistent. Not clever. Not defensive to the point of noise. Comments earn their place.

---

## 7. Remaining technical debt

Honest assessment. What a developer joining the project should be aware of:

**Included in the milestone (acceptable trade-offs):**

- `TFileInfo.FAttributes` field populated but not read. Latent, not dead.
- Win32 Int64 counters read without a lock. Documented, cosmetically harmless.
- `TScanEngine.ScanDirectory` catches broad `Exception`. Loses fidelity but keeps the walker robust.
- `TStatisticsEngine.ComputeTopFiles` sorts all files then truncates, rather than using a bounded heap. For portfolio-scale scans this completes in under a second; the code is trivially auditable.

**Genuine debt:**

- **No unit tests.** The engines are pure and easy to test. Not doing it is a real gap.
- **MainForm is large.** ~1800 lines is not unmaintainable, but is at the upper end of what one person can hold in their head. Extraction candidates listed in section 5.
- **No settings persistence.** The Settings menu item was removed in Commit B; there is no user-persistable state (default drive, sort preference, top-N cap, etc.). A future settings implementation would live in a new `TSettingsService`.

**Deferred features (not debt, just work not done):**

- File type analysis (extension breakdown).
- Duplicate detection.
- File/folder deletion.
- Back/Forward browsing history.
- Dark mode.
- Localization.

---

## 8. Recommended future improvements

Ordered by return on effort.

**1. Add unit tests for the engines.**
A DUnitX project covering `TStatisticsEngine`, `TSearchEngine`, `TExportEngine.CsvEscape`/`HtmlEscape`, and `TFileComparers`. Half a day. Biggest jump in professional finish per hour of work.

**2. Write a proper README with screenshots.**
Currently there is no README. The application produces a striking HTML report — a screenshot of that plus the main UI would communicate the project's value in seconds. Half a day.

**3. Add file type analysis (Phase 15 as originally planned).**
Groups files by extension, shows share of total size. Fits into `TStatisticsResult` (add `TopByExtension: TDictionary<string, TExtensionStat>`) and `TStatisticsEngine`. New view mode `vmFileTypes`. Single day of work; substantial user-visible value.

**4. Refactor MainForm.**
Extract the sort/column controller and the empty-state controller. Reduces MainForm to ~1400 lines and makes the sort logic independently testable. Half a day.

**5. Long-path support.**
Prefix scan paths with `\\?\` and switch to `FindFirstFileW`. Removes the MAX_PATH limitation and reduces the false "access denied" count on modern drives. Half a day but requires careful testing.

**6. Bounded top-N.**
Replace full-sort-and-truncate with a bounded min-heap for `ComputeTopFiles`. Only worthwhile if scans regularly exceed several million files. Not urgent.

**7. Settings persistence.**
Add `TSettingsService` reading/writing an INI or JSON file next to the executable. Configurable: default drive, top-N cap, format for CSV numbers, HTML theme. Half a day plus a Settings dialog.

**8. Cancellable statistics pass.**
Currently the statistics pass runs unconditionally after a completed scan and is not itself cancellable. On a 5-million-file scan it takes a few seconds; on a 20-million-file scan it might feel like a hang. A small refactor to make `TStatisticsEngine.Compute` check the same `TScanContext.Cancelled` flag would fix this. Two hours.

---

## Verdict

Sound architecture, cleanly layered, honest comments, no ownership or threading bugs. The main structural weakness is the absence of unit tests. The main quality-of-life gap is the size of `MainForm`. Everything else is either an acceptable trade-off (disclosed and reasoned) or a deferred feature (out of scope for the milestone).

The codebase is fit for its stated purpose — a portfolio piece demonstrating that its author can design and ship a non-trivial Windows application in Delphi — and would be a comfortable starting point for a developer joining the project.
