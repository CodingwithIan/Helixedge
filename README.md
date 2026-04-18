# HelixEdge

> **Offline-first genomic surveillance for rapid pathogen identification and AMR tracking at the clinical point of care.**

HelixEdge processes Oxford Nanopore sequencing data on resource-constrained edge hardware — refurbished clinic laptops included — with zero cloud dependencies. It is a polyglot pipeline designed for determinism, safety, and clinical legibility.

---

## System Architecture

```mermaid
graph TB
    subgraph HW["🔬 Hardware Layer"]
        MINION["Oxford Nanopore MinION Mk1B<br/>USB 3.0 · ~4,000 reads/batch"]
    end

    subgraph INGEST["Component A — Ingestion (Rust)"]
        MMAP["memmap2 · Zero-Copy mmap<br/>OS page cache · no heap alloc"]
        ZCOPY["zerocopy crate<br/>FromBytes · AsBytes · Unaligned"]
        MMAP --> ZCOPY
    end

    subgraph BASECALL["Component B — Basecalling (C++ / GGML)"]
        QUANT["INT8 Quantization<br/>4× memory reduction vs FP32"]
        SIMD["SIMD CPU Dispatcher<br/>AVX2 → 256-bit YMM · SSE4.1 → 128-bit XMM"]
        QUANT --> SIMD
    end

    subgraph ALIGN["Component C — Alignment (C++)"]
        SPLITIDX["Split-Index Strategy<br/>Chunked ref db · ≤1.0 GB per subset"]
        SW["Smith-Waterman (Parasail)<br/>Farrar striped · SIMD-vectorized"]
        SPLITIDX --> SW
    end

    subgraph EVAL["Component D — AMR Evaluation (Rust)"]
        AC["Aho-Corasick Automaton<br/>O(N+Z) · Compressed Double-Array"]
        KMER["K-mer Gatekeeper<br/>O(N) pure-functional filter"]
        KMER --> AC
    end

    subgraph OUTPUT["Component E — Output (Rust)"]
        JSON["Deterministic Clinical JSON<br/>Mode A · Mode B"]
        CRAM["CRAM Compression<br/>50–70% smaller than BAM"]
        SQLITE["SQLite · Protocol Buffers<br/>Local persistence + IPC"]
        JSON --> CRAM
        JSON --> SQLITE
    end

    subgraph UI["Flutter UI Layer"]
        MODEA["Mode A — Clinical Triage<br/>Red Card · Instant decision"]
        MODEB["Mode B — Lab Analytics<br/>K-mer counts · QC histograms"]
    end

    MINION -->|"Raw ionic current .POD5/.FASTQ"| INGEST
    INGEST -->|"Immutable FFI pointer"| BASECALL
    BASECALL -->|"Nucleotide stream A,C,G,T"| ALIGN
    ALIGN -->|"Aligned reads + coordinates"| EVAL
    EVAL -->|"AMR resistance profile"| OUTPUT
    OUTPUT -->|"Protobuf IPC"| UI

    style HW fill:#1E293B,color:#F8FAFC,stroke:#0D9488
    style INGEST fill:#0F3D38,color:#F8FAFC,stroke:#0D9488
    style BASECALL fill:#0F3D38,color:#F8FAFC,stroke:#0D9488
    style ALIGN fill:#0F3D38,color:#F8FAFC,stroke:#0D9488
    style EVAL fill:#0F3D38,color:#F8FAFC,stroke:#0D9488
    style OUTPUT fill:#0F3D38,color:#F8FAFC,stroke:#0D9488
    style UI fill:#1E293B,color:#F8FAFC,stroke:#10B981
```

---

## Sample Flow — Raw Signal to Clinical Directive

```mermaid
sequenceDiagram
    participant HW as MinION Mk1B
    participant A as Component A<br/>Ingestion (Rust)
    participant B as Component B<br/>Basecalling (C++/GGML)
    participant C as Component C<br/>Alignment (C++)
    participant D as Component D<br/>AMR Eval (Rust)
    participant E as Component E<br/>Output (Rust)
    participant UI as Flutter UI

    HW->>A: Raw .POD5 ionic current stream<br/>(USB 3.0, ~4,000 reads/batch)
    Note over A: mmap() to OS page cache<br/>zerocopy cast to &[u8]<br/>Heap alloc = O(1)

    A->>B: *const u8 FFI pointer (immutable)<br/>Rust retains ownership

    Note over B: INT8 quantization<br/>AVX2 SIMD convolution<br/>GGML tensor inference

    B->>C: Nucleotide sequence {A,C,G,T}<br/>(immutable stream)

    Note over C: Load ref chunk D1 (1.0 GB)<br/>Smith-Waterman striped<br/>Drop D1, load D2, repeat

    C->>D: Aligned reads + coordinates

    Note over D: K-mer O(N) pre-filter<br/>Aho-Corasick FSM traversal<br/>O(N+Z) AMR matching

    D->>E: Resistance profile flags

    Note over E: Deterministic JSON emit<br/>CRAM compression<br/>SQLite persistence

    E->>UI: Protobuf IPC message

    UI-->>UI: Mode A: Red Card directive<br/>Mode B: Lab analytics view

    Note over A,E: Each chunk processed then dropped<br/>from virtual address space (lazy eval)
```

---

## Memory Budget

```mermaid
graph LR
    subgraph RAM["4 GB Physical RAM"]
        OS["Linux OS + Flutter UI<br/>~600 MB"]
        APP["C++ / Rust Engine<br/>≤ 2.5 GB ceiling"]
        ZRAM["zRAM Swap Buffer<br/>~900 MB compressed safety net"]
    end

    subgraph DETAIL["Engine Memory Breakdown"]
        MMAP2["mmap page cache<br/>O(1) heap — kernel managed"]
        GGML["GGML INT8 weights<br/>~600 MB (4× savings vs FP32)"]
        REFIDX["Split ref index chunk<br/>≤ 1.0 GB per subset"]
        ACFSM["Aho-Corasick FSM<br/>2-bit compressed · fits L2 cache"]
    end

    APP --> DETAIL
    OS -. "OOM kill guard" .-> ZRAM

    style RAM fill:#1E293B,color:#F8FAFC,stroke:#0D9488
    style DETAIL fill:#0F3D38,color:#F8FAFC,stroke:#0D9488
```

---

## Algorithmic Complexity

```mermaid
graph LR
    A["Component A<br/>Ingestion<br/>───────────<br/>Time: O(N)<br/>Space: O(1)"]
    B["Component B<br/>Basecalling<br/>───────────<br/>Time: O(N/v)<br/>Space: O(model)"]
    C["Component C<br/>Alignment<br/>───────────<br/>Time: O(m×n/v)<br/>Space: O(C=1GB)"]
    D["Component D<br/>AMR Eval<br/>───────────<br/>Time: O(N+Z)<br/>Space: O(K·2-bit)"]
    E["Component E<br/>Output<br/>───────────<br/>Time: O(Z)<br/>Space: O(Δ) CRAM"]

    A -->|"*const u8 FFI"| B
    B -->|"ACGT stream"| C
    C -->|"Aligned reads"| D
    D -->|"AMR flags"| E

    style A fill:#0D9488,color:#F8FAFC,stroke:#0D9488
    style B fill:#0D9488,color:#F8FAFC,stroke:#0D9488
    style C fill:#0D9488,color:#F8FAFC,stroke:#0D9488
    style D fill:#0D9488,color:#F8FAFC,stroke:#0D9488
    style E fill:#10B981,color:#F8FAFC,stroke:#10B981
```

> `v` = SIMD vector width (AVX2: 16 · SSE4.1: 8) · `Z` = matched AMR genes · `Δ` = positional delta vs reference

---

## Tech Stack

| Layer | Technology | Role |
|---|---|---|
| Ingestion | **Rust** | Streaming, `memmap2` zero-copy parsing, orchestration |
| Native compute | **C++20 / GGML** | INT8 basecalling, SIMD alignment, AVX2 acceleration |
| FFI bridge | **`cxx`** | Zero-copy Rust ↔ C++ memory integration |
| UI | **Flutter** | Lightweight local clinical and research interfaces |
| Persistence | **SQLite** | Local output and metadata storage |
| Messaging | **Protocol Buffers** | Efficient IPC between backend and frontend |

---

## Why HelixEdge Exists

In low-resource clinical environments, diagnostics often depend on delayed lab workflows or empirical prescribing. HelixEdge gives clinicians and lab teams a way to make faster, local decisions from sequencing data — without any internet connection required.

The system is shaped by three hard constraints:

1. **Offline operation** — no cloud dependency for core function
2. **Low-memory hardware** — strict 4 GB RAM ceiling
3. **Deterministic, reproducible output** — identical inputs always produce identical results

---

## Core Design Principles

| Principle | What it means in practice |
|---|---|
| Offline-first | No cloud dependency required for core operation |
| Streaming over loading | Large payloads processed in chunks; never assumed to fit in RAM |
| Zero-copy boundaries | Rust and C++ communicate through an FFI bridge with immutable transfer |
| Lazy evaluation | Each stage only computes what the next stage needs |
| Deterministic output | Identical inputs → identical clinical directives |
| Hardware-aware execution | C++ core adapts to AVX2 or SSE4.1 depending on the host CPU |

---

## Pipeline Stages

### Component A — Ingestion (Rust)
Raw `.pod5` and `.fastq` data is streamed from the MinION Mk1B via USB 3.0. Rust uses `memmap2` to map the stream directly into the OS page cache — bypassing the application heap entirely. The `zerocopy` crate (`FromBytes`, `AsBytes`, `Unaligned`) validates binary payloads in-place without allocation. Time complexity: **O(N)**. Heap space complexity: **O(1)**.

### Component B — Basecalling (C++ / GGML)
Continuous picoampere electrical signal is decoded into discrete nucleotides using a GGML inference engine. Neural network weights are **INT8-quantized** (4× memory reduction vs FP32). A runtime CPU dispatcher selects AVX2 (256-bit YMM registers, 32 ops/cycle) or SSE4.1 (128-bit XMM, 16 ops/cycle) at startup, yielding a **10× throughput acceleration** over FP32 at a <2% accuracy cost.

### Component C — Alignment (C++ / Parasail)
A 3.2 GB reference database cannot fit within the 4 GB RAM ceiling. HelixEdge uses a **Split-Index Strategy** — partitioning the reference into ≤1.0 GB chunks, aligning all reads against each chunk sequentially, dropping it, then loading the next. Alignment uses **Farrar's striped Smith-Waterman** via Parasail, SIMD-vectorized across the full register width.

### Component D — AMR Evaluation (Rust)
An **Aho-Corasick finite state machine** (compressed Double-Array, 2-bit nucleotide encoding) scans aligned reads against the full AMR target dictionary simultaneously in a single linear pass — **O(N+Z)** regardless of how many resistance targets exist. A K-mer pre-filter gates reads before the automaton.

### Component E — Output (Rust)
Results are serialized into deterministic clinical JSON and persisted to disk using **CRAM reference-based encoding** (Δ = S ⊕ R), reducing file sizes 50–70% vs BAM. JSON and CRAM paths are indexed in a local SQLite database. Results are forwarded to Flutter via Protocol Buffers IPC.

---

## Hardware Profile

HelixEdge targets a specific edge deployment:

| Constraint | Spec |
|---|---|
| CPU | Core i5 class or equivalent |
| RAM | **4 GB ceiling** |
| Storage | 500 GB SATA SSD minimum (HDDs explicitly unsupported) |
| Network | Optional — full offline operation required |
| OS | Ubuntu 22.04 LTS |

---

## Prerequisites

Before building or running the project, ensure the following are installed:

- **Rust toolchain** (`rustc`, `cargo`)
- **C++20 compiler** (`clang++` or `g++`)
- **CMake** — required to compile GGML from source
- **AVX2-compatible CPU**
- **AWS CLI** — for bootstrapping open data payloads

---

## Data Environment Bootstrapping

> **Critical:** Genomic payloads and AI weights are large and excluded from version control. You must bootstrap your local environment before compiling.

### 1. Initialize the GGML Submodule

HelixEdge uses [GGML](https://github.com/ggerganov/ggml) for local tensor math. From the repository root:

```bash
git submodule add https://github.com/ggerganov/ggml.git ext/ggml
git submodule update --init --recursive
```

### 2. Download the AI Weights (Dorado Fast Model)

```bash
mkdir -p models/
cd models/
wget https://github.com/hiruna72/slow5-dorado/releases/download/v1.1.1/slow5-dorado-v1.1.1-x86_64-linux.tar.xz \
  -O downloader.tar.xz
tar xf downloader.tar.xz
find . -type f -name "slow5-dorado" \
  -exec {} download --model dna_r10.4.1_e8.2_400bps_fast@v5.2.0 --models-directory . \;
cd ..
```

### 3. Sync Raw Signal Telemetry (POD5 & FASTQ)

```bash
mkdir -p data/raw_signal/
mkdir -p data/raw_fastq/barcode02/

# Pull the raw 6 GB POD5 signal file
aws s3 cp --no-sign-request \
  s3://ont-open-data/pathogen_surveillance_2025.09/raw/pod5/FBA61650_90b40ed4_5cd9d70b_0.pod5 \
  data/raw_signal/

# Pull the FASTQ telemetry
aws s3 sync --no-sign-request \
  s3://ont-open-data/pathogen_surveillance_2025.09/basecalls/fastq/barcode02/ \
  data/raw_fastq/barcode02/
```

---

## Build and Run

Use the release profile for real runs. The first compile will take several minutes as CMake builds GGML from source.

```bash
cargo run --release
```

---

## Expected Output

A successful run memory-maps the raw signal, initializes the GGML tensor context, processes signal using AVX2 SIMD operations, filters noise, and emits deterministic clinical JSON:

```json
{"patient_read_id":"signal_read_734994","pathogen_identified":"Mpox / Target Gene","alignment_score":16,"target_coordinate":[1258,6],"aligned_query":"TACTGAT","aligned_ref":"TAC-GAT","amr_resistance_profile":"Mutation Detected: Potential Antimicrobial Resistance (Rifampicin)"}
{"patient_read_id":"signal_read_750785","pathogen_identified":"Mpox / Target Gene","alignment_score":18,"target_coordinate":[358,6],"aligned_query":"TACGAT","aligned_ref":"TACGAT","amr_resistance_profile":"Wildtype (Susceptible)"}
```

```
--- Pipeline Telemetry [Phase 2] ---
Total Signal Chunks Processed: 772,557
Basecalled Reads (non-empty):  772,557
K-mer Hits (pathogen marker):  292
Reads Aligned by C++ Engine:   292
Basecall Yield Rate:           100.00%
Execution Time:                2032.62s
Memory Status:                 Stable. O(1) mmap constraint maintained.
```

---

## Usage Modes

### Mode A — Clinical Triage
A simplified interface for fast point-of-care decision support. When the AMR evaluator flags a resistance marker (e.g., `tetA`), a "Red Card" directive is emitted mapping directly to Ministry of Health prescribing guidelines (e.g., *Administer Azithromycin. Do NOT use Tetracycline.*). Prioritizes clarity, low cognitive load, and immediate actionability.

### Mode B — Laboratory Analytics
A richer view for research and surveillance teams. Exposes raw K-mer counts, flow cell sequencing depth, and quality control histograms for deeper analysis.

---

## System Resilience

### OS-Level zRAM Swap
The C++/Rust engine enforces a 2.5 GB ceiling, but Ubuntu 22.04 and the Flutter UI consume up to 600 MB of overhead. To prevent OOM Kill events during transient memory spikes, HelixEdge configures a **4 GB zRAM swap partition** — a RAM-resident compressed block device that absorbs pressure without touching the SSD.

### Thermal Watchdog
Continuous AVX2 SIMD operations generate significant thermal load on refurbished hardware. An asynchronous **Thermal Watchdog daemon** monitors CPU coretemp sensors. If the junction temperature exceeds **85°C**, it suspends Component B and Component C thread pools while Component A continues buffering incoming reads to the SSD page cache. Computation resumes automatically once the silicon cools — no data loss, no sequence interruption.

---

## Troubleshooting

**Pipeline cannot find data or model files**
Confirm that `data/` and `models/` directories exist and that the S3 sync and `slow5-dorado` commands completed successfully.

**Native build fails**
Verify that the C++ compiler supports C++20, CMake is installed, and AVX2 SIMD flags are available on the target machine.

**System feels unstable on low-memory hardware**
Confirm no large background processes are running and that zRAM swap is configured correctly.

---

## Visual Standards

### Color Palette

| Swatch | Name | Hex |
|---|---|---|
| ![#1E293B](https://placehold.co/16x16/1E293B/1E293B.png) | Deep Slate | `#1E293B` |
| ![#0D9488](https://placehold.co/16x16/0D9488/0D9488.png) | Surgical Teal | `#0D9488` |
| ![#F8FAFC](https://placehold.co/16x16/F8FAFC/F8FAFC.png) | Clinical Off-White | `#F8FAFC` |
| ![#EF4444](https://placehold.co/16x16/EF4444/EF4444.png) | Softened Crimson | `#EF4444` |
| ![#F59E0B](https://placehold.co/16x16/F59E0B/F59E0B.png) | Clinical Amber | `#F59E0B` |
| ![#10B981](https://placehold.co/16x16/10B981/10B981.png) | Emerald | `#10B981` |
| ![#CBD5E1](https://placehold.co/16x16/CBD5E1/CBD5E1.png) | Slate 300 | `#CBD5E1` |

### Typography
- **Primary**: Inter
- **Fallback**: Roboto or equivalent legible sans-serif
- Hierarchy through weight and spacing — not decoration

---

## Contributing

Contributions should preserve the project's core goals:

- Offline operation
- Low-memory execution
- Deterministic results
- Clinically legible output
- Clean separation between Rust orchestration and C++ compute

Before changing performance-sensitive code, test the impact on memory use, runtime, and reproducibility.

---

*HelixEdge is built to turn constrained edge hardware into a practical genomic surveillance node — without sacrificing determinism, safety, or clinical clarity.*
