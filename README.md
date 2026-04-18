# HelixEdge

HelixEdge is an offline-first genomic surveillance platform for rapid pathogen identification and antimicrobial resistance (AMR) tracking at the clinical point of care.

It is designed for resource-constrained edge hardware, such as refurbished clinic laptops, and avoids cloud dependencies entirely. The pipeline processes Oxford Nanopore sequencing data with a polyglot architecture:

- **Rust** for safe, streaming ingestion and orchestration
- **C++** for SIMD-accelerated alignment and pattern matching
- **Flutter** for lightweight local user interfaces
- **SQLite** and **Protocol Buffers** for local persistence and IPC

## Why HelixEdge exists

In low-resource clinical environments, diagnostics often depend on delayed lab workflows or empirical prescribing. HelixEdge is built to help clinicians and lab teams make faster, local decisions from sequencing data without relying on internet connectivity.

The system is shaped by three hard constraints:

1. **Offline operation**
2. **Low-memory hardware**
3. **Deterministic, reproducible output**

## Core design principles

- **Offline-first**: no cloud dependency is required for core operation.
- **Streaming over loading**: large payloads are processed in chunks and never assumed to fit in RAM.
- **Zero-copy boundaries**: Rust and C++ communicate through an FFI bridge with immutable data transfer.
- **Lazy evaluation**: each stage only computes what the next stage needs.
- **Deterministic output**: identical inputs produce identical clinical directives.
- **Hardware-aware execution**: the C++ core adapts to AVX2 or SSE4.1 depending on the host CPU.

## Pipeline overview

HelixEdge is organized as a functional pipeline with five main stages:

### Component A - Ingestion
Rust handles streaming ingestion of raw Nanopore data using memory-safe, low-overhead techniques such as memory-mapped I/O and reusable buffers.

### Component B - Transformation
Raw signal is transformed into discrete basecalled reads using an optimized CPU-based path. The architecture is designed to keep model execution within the memory ceiling of low-end hardware.

### Component C - Computation
C++ performs reference-based genomic alignment using a split-index strategy and SIMD-accelerated Smith-Waterman routines.

### Component D - Evaluation
Aligned reads are scanned for AMR markers using an optimized Aho-Corasick automaton with compressed state transitions.

### Component E - Output
Results are serialized into deterministic clinical directives and persisted locally, with optional CRAM-based storage for aligned sequences.

## Technical stack

| Layer | Technology | Purpose |
| --- | --- | --- |
| Ingestion | Rust | Safe streaming, mmap handling, orchestration |
| Native compute | C++20 | Alignment, automata, SIMD acceleration |
| FFI bridge | `cxx` | Zero-copy Rust/C++ integration |
| UI | Flutter | Lightweight local clinical and research interfaces |
| Local storage | SQLite | Persistent mapping of outputs and metadata |
| Messaging | Protocol Buffers | Efficient IPC between backend and frontend |

## Hardware and operating constraints

HelixEdge is optimized for a very specific edge deployment profile:

- **CPU**: Core i5 class processor or equivalent
- **RAM**: 4 GB ceiling
- **Storage**: SSD only, preferably 500 GB SATA SSD
- **Network**: optional; core operation must work fully offline
- **OS**: Linux-based deployment is assumed for the backend pipeline

The system also expects thermal and memory pressure to be managed conservatively. On constrained devices, features such as zRAM and a thermal watchdog can help prevent pipeline interruption.

## Prerequisites

Before building or running the project, make sure the following are installed:

- Rust toolchain (`rustc`, `cargo`)
- A C++20 compiler (`clang++` or `g++`)
- SIMD support compatible with AVX2, with fallback support for SSE4.1
- AWS CLI for bootstrapping the open data payloads
- Standard Linux build tooling for native dependencies

## Repository layout

The exact folder names may vary, but the repository is organized around these concerns:

- `data/` - local genomic payloads and runtime inputs (gitignored)
- `src/` - Rust application and orchestration logic
- native C++ sources - alignment and AMR evaluation engine
- frontend sources - local Flutter interface
- `README.md` - project overview and setup instructions

## Data environment bootstrapping

The genomic datasets are intentionally excluded from version control because they are large, locally cached, and environment-specific.

Create the required directory structure from the repository root:

```bash
mkdir -p data/raw_fastq/barcode01/
mkdir -p data/raw_fastq/barcode02/
mkdir -p data/raw_signal/
```

Sync the FASTQ telemetry used for validation:

```bash
# Patient 1 payload
aws s3 sync --no-sign-request s3://ont-open-data/pathogen_surveillance_2025.09/basecalls/fastq/barcode01/ data/raw_fastq/barcode01/

# Patient 2 payload
aws s3 sync --no-sign-request s3://ont-open-data/pathogen_surveillance_2025.09/basecalls/fastq/barcode02/ data/raw_fastq/barcode02/
```

Pull the raw signal file used for basecaller testing:

```bash
aws s3 cp --no-sign-request s3://ont-open-data/pathogen_surveillance_2025.09/raw/pod5/FBA61650_90b40ed4_5cd9d70b_0.pod5 data/raw_signal/
```

## Build and run

Use the release profile for real runs:

```bash
cargo run --release
```

The release build is preferred because it enables optimization and reduces overhead across the streaming pipeline and native compute layer.

## Expected output

A successful run should initialize the Rust/C++ bridge, process the selected payload, and emit a deterministic clinical summary.

```text
Initializing HelixEdge Pipeline [Production Stress Test]...
[C++ ENGINE] FFI Bridge established. AVX2/SSE4.1 matrix layer standing by.
Target Payload: data/raw_fastq/barcode02/barcode02.fastq
--- Transformation Telemetry ---
Total Reads Parsed: 561195
Clinical-Grade Reads Passed: 561097
Low-Quality Reads Dropped: 98
Retention Rate: 99.98%
Memory Status: Stable. O(1) constraint maintained.
```

## Runtime notes

- The pipeline should be run from a machine with the correct local data directory structure.
- Do not expect the project to function correctly without the bootstrapped datasets.
- The backend is intended for local execution and should not depend on internet access after setup.
- If AVX2 is not available, the native layer should fall back to SSE4.1 where supported.
- Long-running jobs should be monitored for thermal pressure on refurbished hardware.

## Clinical triage and research modes

HelixEdge supports two practical usage modes:

### Mode A - Clinical triage
A simplified interface for fast point-of-care decision support. This mode prioritizes clarity, low cognitive load, and immediate actionability.

### Mode B - Laboratory analytics
A richer view for research and surveillance teams. This mode exposes sequencing metrics, quality summaries, and resistance insights for deeper analysis.

## Brand and visual identity

The attached visual standards define a calm, clinical, and trustworthy presentation.

### Visual direction
- Clean, symmetrical, and restrained
- Minimal visual noise
- Clinical reliability over hacker-style aesthetics
- High readability in stressful environments

### Color palette
- **Deep Slate** - `#1E293B`
- **Surgical Teal** - `#0D9488`
- **Clinical Off-White** - `#F8FAFC`
- **Softened Crimson** - `#EF4444`
- **Clinical Amber** - `#F59E0B`
- **Emerald** - `#10B981`
- **Slate 300** - `#CBD5E1`

### Typography
- Primary typeface: **Inter**
- Fallback: **Roboto** or another highly legible sans serif
- Use weight, spacing, and hierarchy instead of heavy decoration

## Troubleshooting

### The pipeline cannot find the data files
Confirm that the `data/` directory exists and that the S3 sync/copy commands completed successfully.

### Native build fails
Check that your C++ compiler supports C++20 and that the correct SIMD flags are available for the target machine.

### The system feels unstable on low-memory hardware
Verify the local environment first:
- no extra large processes are running
- the expected datasets are present
- the machine is using a swap strategy appropriate for the deployment profile

### Output is missing or incomplete
Check the end-to-end flow from ingestion to serialization:
1. raw input exists
2. basecalling completes
3. alignment produces a valid read stream
4. AMR evaluation detects the expected markers
5. output serialization writes to local storage

## Contributing

Contributions should preserve the project goals:

- offline operation
- low-memory execution
- deterministic results
- clinically legible output
- clean separation between Rust orchestration and C++ compute

Before changing performance-sensitive code, test the impact on memory use, runtime, and reproducibility.

## License

Add the project license here if one has been chosen.

---

HelixEdge is built to turn constrained edge hardware into a practical genomic surveillance node without sacrificing determinism, safety, or clinical clarity.
