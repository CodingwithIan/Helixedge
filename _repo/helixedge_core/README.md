# HelixEdge: Offline Genomic Surveillance

HelixEdge is an offline-first genomic surveillance platform for rapid pathogen identification and antimicrobial resistance (AMR) tracking at the clinical point of care.

It is designed for resource-constrained edge hardware, such as refurbished clinic laptops, and avoids cloud dependencies entirely. The pipeline processes Oxford Nanopore sequencing data with a polyglot architecture:

- **Rust** for safe, streaming ingestion and orchestration ($O(1)$ memory).
- **C++ / GGML** for INT8 AI Basecalling and SIMD-accelerated alignment.
- **SQLite / Protocol Buffers** for local persistence and IPC.

## Architectural Mandates
- **Absolute Hardware Constraint:** Core i5 processor, 4GB RAM ceiling, SSD storage.
- **Zero-Copy Boundaries:** Rust and C++ communicate through an FFI bridge with immutable data transfer (`cxx`).
- **Lazy Evaluation:** Large payloads (like 6GB POD5 signal files) are processed in chunks and never loaded entirely into RAM.

## Prerequisites
To compile and run the HelixEdge pipeline, the host machine must have:
- **Rust Toolchain:** `rustc` and `cargo` (Edition 2021)
- **C++ Compiler:** `clang++` or `g++` with full `C++20` and `-mavx2` support.
- **CMake:** Required to compile the GGML C library backend.
- **AWS CLI:** Required to pull the open-source genomic telemetry datasets.

## Data Environment Bootstrapping (CRITICAL)
Because genomic payloads and AI weights are massive, the `/data/` and `/models/` directories are strictly excluded from version control. You **must** bootstrap your local environment before compiling.

### Step 1: Initialize the GGML Submodule
HelixEdge uses GGML as a git submodule for local tensor math and AI inference. The submodule lives at `ext/ggml` in the parent repository root (`helixedge_main/`). Run this from the top-level repo directory:
```bash
git submodule update --init --recursive
```
This pulls the GGML source tree that CMake will compile during `cargo build`.

### Step 2: Download the AI Weights (Dorado Fast Model)
The basecaller requires the Oxford Nanopore Dorado Fast v5.2.0 convolutional weights. We use the `slow5-dorado` binary (v1.1.1) as a downloader to pull the official model files.
```bash
mkdir -p models/
cd models/
wget https://github.com/hiruna72/slow5-dorado/releases/download/v1.1.1/slow5-dorado-v1.1.1-x86_64-linux.tar.xz -O downloader.tar.xz
tar xf downloader.tar.xz
find . -type f -name "slow5-dorado" -exec {} download --model dna_r10.4.1_e8.2_400bps_fast@v5.2.0 --models-directory . \;
```
This deposits the extracted `.tensor` weight files into `models/dna_r10.4.1_e8.2_400bps_fast@v5.2.0/`.

### Step 3: Sync the Raw Signal Telemetry (POD5) from AWS
The pipeline ingests raw Oxford Nanopore POD5 electrical signal files. These are hosted on the ONT open-data S3 bucket (no credentials required).
```bash
mkdir -p data/raw_signal/
aws s3 cp --no-sign-request s3://ont-open-data/pathogen_surveillance_2025.09/raw/pod5/FBA61650_90b40ed4_5cd9d70b_0.pod5 data/raw_signal/
```

## Compilation and Execution
Execute the pipeline using the aggressively optimized release profile. This strips debug symbols, inlines the streaming buffers, and engages the C++ AVX2 matrix acceleration.
```bash
cargo run --release
```
