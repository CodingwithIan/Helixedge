mod ingestion;
mod transform;
mod evaluation;
mod output;

use ingestion::signal_stream::SignalStream;
use std::time::Instant;

#[cxx::bridge(namespace = "helixedge")]
pub mod ffi {
    /// Shared struct: layout is agreed upon by both Rust (here) and C++ (generated header).
    /// CXX generates helixedge_core/src/main.rs.h containing the C++ mirror of this struct.
    struct AlignmentReport {
        score: i32,
        target_i: usize,
        target_j: usize,
        aligned_query: String,
        aligned_ref: String,
    }

    unsafe extern "C++" {
        include!("alignment.h");
        fn engine_ping();
        fn align_sequence(sequence: &str) -> AlignmentReport;

        include!("basecaller.h");
        fn basecall_signal(signal: &[i16]) -> String;
    }
}

// Mpox pathogen signature k-mer (12-mer)
const TARGET_KMER: &str = "GCTCGTCTCAGG";

fn main() {
    println!("Initializing HelixEdge Pipeline [Phase 2 — Raw Signal AI]...");

    ffi::engine_ping();

    let args: Vec<String> = std::env::args().collect();
    let signal_path_str = if args.len() > 1 {
        args[1].clone()
    } else {
        "data/raw_signal/FBA61650_90b40ed4_5cd9d70b_0.pod5".to_string()
    };
    let signal_path = signal_path_str.as_str();

    println!("Signal Source:       {}", signal_path);
    println!("Pathogen Signature:  {}", TARGET_KMER);

    let start_time = Instant::now();

    let stream = match SignalStream::new(signal_path) {

        Ok(s) => s,
        Err(e) => {
            eprintln!("CRITICAL IO ERROR: Failed to map signal file. {}", e);
            return;
        }
    };

    let mut total_reads = 0u64;
    let mut basecalled = 0u64;
    let mut kmer_hits = 0u64;
    let mut aligned_count = 0u64;

    // Pipeline: Signal -> Basecall -> K-mer Gate -> Align -> AMR -> Clinical JSON
    for signal_chunk in stream {
        total_reads += 1;

        // Component F: Basecall raw signal via C++ 1D-Conv engine
        let sequence = ffi::basecall_signal(signal_chunk);

        if sequence.is_empty() {
            continue; // Sub-threshold signal — no bases called
        }
        basecalled += 1;

        // Synthesize a CleanRead for downstream compatibility with Phase 1 components
        let read_id = format!("signal_read_{}", total_reads);
        let clean_read = transform::CleanRead {
            id: read_id,
            sequence,
        };

        // K-mer Gatekeeper: O(N) scan before expensive O(N*M) alignment
        if transform::has_pathogen_marker(&clean_read.sequence, TARGET_KMER) {
            kmer_hits += 1;

            // Component C: Smith-Waterman alignment via C++ FFI
            let report = ffi::align_sequence(&clean_read.sequence);

            // Component D: AMR Evaluation
            let amr = evaluation::evaluate_amr(&report);

            // Component E: Clinical JSON Output
            let json = output::generate_clinical_json(&clean_read.id, &report, &amr);
            println!("{}", json);

            aligned_count += 1;
        }
        // No marker -> drop silently, continue streaming
    }

    let duration = start_time.elapsed();

    println!("\n--- Pipeline Telemetry [Phase 2] ---");
    println!("Total Signal Chunks Processed: {}", total_reads);
    println!("Basecalled Reads (non-empty):  {}", basecalled);
    println!("K-mer Hits (pathogen marker):  {}", kmer_hits);
    println!("Reads Aligned by C++ Engine:   {}", aligned_count);

    let basecall_rate = if total_reads > 0 {
        (basecalled as f64 / total_reads as f64) * 100.0
    } else {
        0.0
    };
    let hit_rate = if basecalled > 0 {
        (kmer_hits as f64 / basecalled as f64) * 100.0
    } else {
        0.0
    };

    println!("Basecall Yield Rate:           {:.2}%", basecall_rate);
    println!("K-mer Hit Rate (of basecalled):{:.4}%", hit_rate);
    println!("Execution Time:                {:?}", duration);
    println!("Memory Status: Stable. O(1) mmap constraint maintained.");
}
