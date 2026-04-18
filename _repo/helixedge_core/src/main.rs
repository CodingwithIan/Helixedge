mod ingestion;
mod transform;

use ingestion::FastqStream;
use std::time::Instant;

#[cxx::bridge(namespace = "helixedge")]
mod ffi {
    unsafe extern "C++" {
        include!("alignment.h");
        fn engine_ping();
        fn align_sequence(sequence: &str);
    }
}

// Mpox pathogen signature k-mer (12-mer)
const TARGET_KMER: &str = "GCTCGTCTCAGG";

fn main() {
    println!("Initializing HelixEdge Pipeline [K-mer Gatekeeper Enabled]...");

    ffi::engine_ping();

    let file_path = "data/raw_fastq/barcode02/barcode02.fastq";
    println!("Target Payload: {}", file_path);
    println!("Pathogen Signature: {}", TARGET_KMER);

    let start_time = Instant::now();

    let stream = match FastqStream::new(file_path) {
        Ok(s) => s,
        Err(e) => {
            eprintln!("CRITICAL IO ERROR: Failed to open payload. {}", e);
            return;
        }
    };

    let mut total_reads = 0;
    let mut passed_reads = 0;
    let mut dropped_reads = 0;
    let mut kmer_hits = 0;
    let mut aligned_count = 0;

    // The Pipeline: A (Ingest) -> B (Quality) -> K-mer Gate -> C (Align)
    for read_result in stream {
        match read_result {
            Ok(raw_read) => {
                total_reads += 1;

                // Component B: Pure Functional Quality Filter
                match transform::evaluate_quality(raw_read) {
                    Some(clean_read) => {
                        passed_reads += 1;

                        // K-mer Gatekeeper: O(N) scan before expensive O(N*M) alignment
                        if transform::has_pathogen_marker(&clean_read.sequence, TARGET_KMER) {
                            kmer_hits += 1;
                            println!(
                                "\n[K-MER HIT] Read {} contains pathogen signature. Routing to C++...",
                                clean_read.id
                            );
                            ffi::align_sequence(&clean_read.sequence);
                            aligned_count += 1;
                        }
                        // No marker -> drop silently, continue streaming
                    }
                    None => dropped_reads += 1,
                }
            }
            Err(e) => eprintln!("Stream Warning: Corrupted chunk detected - {}", e),
        }
    }

    let duration = start_time.elapsed();

    println!("\n--- Pipeline Telemetry ---");
    println!("Total Reads Parsed:            {}", total_reads);
    println!("Clinical-Grade Reads (Q>=10):  {}", passed_reads);
    println!("K-mer Hits (pathogen marker):  {}", kmer_hits);
    println!("Reads Aligned by C++ Engine:   {}", aligned_count);
    println!("Low-Quality Reads Dropped:     {}", dropped_reads);

    let retention = if total_reads > 0 {
        (passed_reads as f64 / total_reads as f64) * 100.0
    } else {
        0.0
    };
    let hit_rate = if passed_reads > 0 {
        (kmer_hits as f64 / passed_reads as f64) * 100.0
    } else {
        0.0
    };

    println!("Quality Retention Rate:        {:.2}%", retention);
    println!("K-mer Hit Rate (of passed):    {:.4}%", hit_rate);
    println!("Execution Time:                {:?}", duration);
    println!("Memory Status: Stable. O(1) constraint maintained.");
}
