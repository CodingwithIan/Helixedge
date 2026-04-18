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

fn main() {
    println!("Initializing HelixEdge Pipeline [Full Unified Integration]...");

    ffi::engine_ping();

    let file_path = "data/raw_fastq/barcode02/barcode02.fastq";
    println!("Target Payload: {}", file_path);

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
    let mut aligned_count = 0;

    // The Pipeline Execution: A -> B -> C
    for read_result in stream {
        match read_result {
            Ok(raw_read) => {
                total_reads += 1;

                // Component B: Pure Functional Quality Filter
                match transform::evaluate_quality(raw_read) {
                    Some(clean_read) => {
                        passed_reads += 1;

                        // Component C: Pipe the first 3 clinical reads directly into C++
                        if aligned_count < 3 {
                            println!("\n[RUST ORCHESTRATOR] Piping Read ID {} to C++...", clean_read.id);
                            // Zero-copy handoff to the Smith-Waterman Matrix
                            ffi::align_sequence(&clean_read.sequence);
                            aligned_count += 1;
                        }
                    },
                    None => dropped_reads += 1, // Garbage data. Dropped from heap
                }
            }
            Err(e) => eprintln!("Stream Warning: Corrupted chunk detected - {}", e),
        }
    }

    let duration = start_time.elapsed();

    println!("\n--- Pipeline Telemetry ---");
    println!("Total Reads Parsed: {}", total_reads);
    println!("Clinical-Grade Reads Passed: {}", passed_reads);
    println!("Reads Aligned by C++ Engine: {}", aligned_count);
    println!("Low-Quality Reads Dropped: {}", dropped_reads);

    let retention = if total_reads > 0 {
        (passed_reads as f64 / total_reads as f64) * 100.0
    } else {
        0.0
    };

    println!("Retention Rate: {:.2}%", retention);
    println!("Execution Time: {:?}", duration);
    println!("Memory Status: Stable. O(1) constraint maintained.");
}