# HelixEdge

**Offline Multiplexed Genomic Surveillance System**

HelixEdge is a clinical-grade, edge-deployed genomic analysis platform designed for resource-constrained environments. It processes multiplexed nanopore sequencing data for rapid pathogen identification and antimicrobial resistance (AMR) profiling — entirely offline, with zero cloud dependency.

---

## Architecture Overview

```
┌──────────────────────────────────────────────────────────┐
│                    HelixEdge Frontend                     │
│                  (Flutter / Dart / SQLite)                │
│                                                          │
│  Boot Gateway ──► Operational Dashboard ──► History       │
│       │                    │                  Ledger      │
│       │                    │                    │         │
│  Auto-Detect          Engine IPC           PDF Export     │
│  Sequencer            (Process.start)      (pdf pkg)     │
│       │                    │                    │         │
│  Manual Override      JSON stdout ──► SQLite ──┘         │
│  (file_picker)        barcode_results                    │
└──────────────────────────────────────────────────────────┘
                          │
                    Process IPC
                          │
┌──────────────────────────────────────────────────────────┐
│                    HelixEdge Core                         │
│                    (Rust Engine)                          │
│                                                          │
│  Signal Translation ──► Pathogen Alignment ──► AMR       │
│  (GGML / Dorado)       (Minimap2)             Profiling  │
└──────────────────────────────────────────────────────────┘
```

---

## Core Functional Flow

### 1. Boot Gateway (`/boot`)
- **Auto-Detection**: The hardware telemetry probe automatically scans for a connected Oxford Nanopore sequencer via USB. The state machine cycles through: `Initializing` → `Listening` → `Ready`.
- **Fallback — Manual File Override**: If the sequencer is offline (`hw_state_offline`), the system presents a file picker restricted to `.pod5` raw signal files. The selected file path is stored in `PreRunIngestionState.payloadFilePath` and the hardware state transitions to `Ready`, enabling the launch button.
- **Execution Mode Selection**: Operator selects **Triage Mode** (rapid/finite) or **Lab Mode** (exhaustive/parallel). The selection is persisted to state and passed downstream.

### 2. Operational Dashboard (`/dashboard`)
- **Pre-Run Ingestion Form**: Operator fills 3 mandatory fields before initiating a run:
  - `clinic_origin_id` — Sample Origin Clinic (max 50 chars)
  - `operator_id` — Attending Technician ID (max 20 chars)
  - `multiplex_count` — Number of multiplexed vials (1–24)
- **Run Confirmation Dialog**: Prevents accidental starts. Warns operator to verify flow cell and vial loading.
- **Engine Invocation**: On confirmation, the system:
  1. Generates a UUID v4 `batch_uuid`
  2. Transitions hardware to `hw_state_active`
  3. Invokes the Rust engine via `Process.start()` with `--file`, `--profile`, `--db` arguments
  4. Streams stdout JSON rows → parses → writes `BarcodeResult` objects to SQLite `barcode_results` table
  5. When the engine process exits, transitions to `hw_state_completed`
- **Active Run Dashboard**: Displays real-time telemetry (CPU temperature, RAM allocation, chunks processed, reads/min, translocation speed, SSD cache, thermal throttle state).
- **Live Barcode Results Feed**: As the engine processes each barcode, results appear in a real-time table on the dashboard showing Read ID, Pathogen, Alignment Score, AMR Profile, and POS/NEG status. The most recent 12 results are displayed with newest first, color-coded by severity (crimson for positives, emerald for negatives).

### 3. Dynamic Memory Allocation
- At application startup, `OperationalTelemetry.initSystemMemoryCap()` queries the host machine's total physical RAM:
  - **Linux**: Reads `/proc/meminfo` → `MemTotal`
  - **Windows**: Calls `wmic ComputerSystem get TotalPhysicalMemory`
- The engine memory ceiling is set to **60% of total system RAM**, clamped to `[1.0 GB, 16.0 GB]`.
- This replaces the previous static 2.5 GB hardcap, ensuring O(n) memory scaling proportional to the deployment machine's capacity.

### 4. Run Completion & PDF Generation
- On `hw_state_active` → `hw_state_completed` transition:
  1. Barcode results are fetched from SQLite `barcode_results` table
  2. A **Master Batch Report PDF** is generated with:
     - Title: "HELIXEDGE: MULTIPLEXED GENOMIC SURVEILLANCE MASTER BATCH REPORT"
     - Header metadata: Batch UUID, Origin Clinic, ISO 8601 timestamps, Execution Mode, Operator ID, Software Version, Hardware Fingerprint
     - Per-barcode result blocks: pathogen name, confidence %, AMR markers with `[CRITICAL]` flags, clinical directive text, read depth
  3. PDF is spooled to OS print dialog or saved to file
  4. Batch run record is persisted to SQLite `batch_runs` table
  5. Dashboard resets for the next run

### 5. Clinical History Ledger (`/history`)
- Displays all past sequencing runs from SQLite with:
  - Aggregate statistics banner (total runs, vials, positives, critical AMR alerts)
  - Search/filter by UUID, clinic, operator, mode
  - Row color-coding: crimson (critical AMR), amber (positives), green (clean)
  - Actions: Reprint PDF, Save PDF to file, Delete with confirmation
  - Pagination (10 rows/page)

---

## Data Persistence

### SQLite Schema (`helixedge_state.db`)

| Table | Purpose |
|---|---|
| `telemetry` | Real-time hardware metrics from the Rust daemon |
| `batch_runs` | One row per completed sequencing run |
| `barcode_results` | Per-barcode pathogen/AMR results linked to batch_uuid |

### Zero-PII Compliance
Per the Analog Bridge paradigm (Section 4.3 of the spec), **no patient-identifiable information is stored in the digital ledger**. All PII mapping is performed via a physical paper logbook maintained by the attending technician.

---

## Project Structure

```
helixedge_main/
├── docs/
│   └── newdoc.md                    # Technical specification (source of truth)
├── helixedge_core/                  # Rust backend engine
│   └── target/release/              # Compiled binary
├── helixedge_frontend/              # Flutter frontend
│   ├── lib/
│   │   ├── main.dart                # Entry point + memory cap init
│   │   ├── shared/
│   │   │   ├── app_theme.dart       # Victorian Ledger design system
│   │   │   ├── database_service.dart # SQLite CRUD operations
│   │   │   ├── engine_service.dart  # Rust IPC bridge + result persistence
│   │   │   └── router.dart          # Production routes (boot/dashboard/history)
│   │   └── features/
│   │       ├── global/
│   │       │   ├── application/
│   │       │   │   └── boot_sequence_provider.dart  # HW state machine
│   │       │   └── presentation/
│   │       │       └── boot_screen.dart             # Boot gateway UI
│   │       ├── dashboard/
│   │       │   ├── application/
│   │       │   │   └── operational_telemetry_provider.dart  # Telemetry + pre-run state
│   │       │   └── presentation/
│   │       │       └── operational_dashboard_screen.dart    # Main operational UI
│   │       └── clinical/
│   │           ├── application/
│   │           │   ├── history_ledger_provider.dart  # SQLite-backed history
│   │           │   └── pdf_export_service.dart       # PDF generation engine
│   │           └── presentation/
│   │               └── history_ledger_screen.dart    # Clinical history UI
│   ├── packaging/
│   │   ├── linux/
│   │   │   ├── build_linux.sh       # Linux build + .deb + .tar.gz
│   │   │   └── helixedge.desktop    # Desktop integration
│   │   └── windows/
│   │       ├── build_windows.bat    # Windows build + Inno Setup
│   │       └── helixedge_setup.iss  # Inno Setup installer script
│   └── dist/                        # Build artifacts output
└── README.md
```

---

## Building & Distribution

### Prerequisites
- Flutter SDK 3.x+
- For Linux: `cmake`, `clang`, `libgtk-3-dev`, `libsqlite3-dev`
- For Windows: Visual Studio 2022 with C++ desktop workload

### Development
```bash
cd helixedge_frontend
flutter pub get
flutter run -d linux    # or -d windows
```

### Linux Production Build
```bash
cd helixedge_frontend
chmod +x packaging/linux/build_linux.sh
./packaging/linux/build_linux.sh
```
**Output**: `dist/helixedge-1.0.0-linux-x64.tar.gz` (portable) + `.deb` (on Debian systems)

**Install portable**:
```bash
tar xzf dist/helixedge-1.0.0-linux-x64.tar.gz
cd helixedge-1.0.0-linux-x64
./run_helixedge.sh
```

### Windows Production Build
```batch
cd helixedge_frontend
packaging\windows\build_windows.bat
```
**Output**: `dist\HelixEdge_Setup_1.0.0.exe` (with Inno Setup) or `dist\HelixEdge_1.0.0_win64_portable.zip`

---

## Compliance & Standards

| Standard | Coverage |
|---|---|
| **ISO 15189** | Batch UUID traceability, operator ID audit trail |
| **WHO GLASS** | AMR surveillance data structure compatibility |
| **Zero-PII** | No patient data in digital storage (Analog Bridge) |
| **HIPAA** | Offline-only, no network transmission |

---

## Build Verification

| Check | Status |
|---|---|
| `flutter analyze` | **0 errors** (6 info-level in legacy files) |
| `flutter build linux --release` | ✅ Compiles successfully |
| Linux packaging | ✅ 19 MB portable `.tar.gz` |
| Auto-detect → fallback flow | ✅ Sequencer probe → manual file override |
| Engine invocation | ✅ Rust IPC with batch UUID bridging |
| Dynamic memory allocation | ✅ System RAM query, 60% ceiling |
| Live barcode results | ✅ Real-time dashboard feed during runs |
| PDF generation | ✅ ASCII-safe, file export + print spool |
| SQLite persistence | ✅ batch_runs + barcode_results CRUD |
| Rust backend optimized | ✅ JSON field extraction, no hardcoded values |

---

## Version

**HelixEdge v1.0.0-rc1** (build 2026.05)

---

## License

Proprietary — HelixEdge Team. All rights reserved.
