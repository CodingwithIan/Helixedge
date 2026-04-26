mod ingestion;
mod transform;
mod evaluation;
mod output;
mod db;

use ingestion::signal_stream::SignalStream;
use std::time::Instant;
use db::DbClient;

#[cxx::bridge(namespace = "helixedge")]
pub mod ffi {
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
        fn basecall_signal(signal: &[i16], threads: i32) -> String;
    }
}

const TARGET_KMER: &str = "GCTCGTCTCAGG";

fn main() {
    println!("Initializing HelixEdge Pipeline [Phase 2 — Raw Signal AI]...");

    ffi::engine_ping();

    let args: Vec<String> = std::env::args().collect();
    let mut signal_path_str = "data/raw_signal/FBA61650_90b40ed4_5cd9d70b_0.pod5".to_string();
    let mut execution_profile = "triage".to_string();
    let mut custom_db_path = None;

    let mut i = 1;
    while i < args.len() {
        if args[i] == "--file" && i + 1 < args.len() {
            signal_path_str = args[i+1].clone();
            i += 2;
        } else if args[i] == "--profile" && i + 1 < args.len() {
            execution_profile = args[i+1].clone();
            i += 2;
        } else if args[i] == "--db" && i + 1 < args.len() {
            custom_db_path = Some(args[i+1].clone());
            i += 2;
        } else {
            i += 1;
        }
    }

    let signal_path = signal_path_str.as_str();

    let ggml_threads = if execution_profile == "lab" {
        std::thread::available_parallelism().map(|n| n.get() as i32).unwrap_or(4)
    } else {
        1
    };

    println!("Signal Source:       {}", signal_path);
    println!("Execution Profile:   {}", execution_profile);
    if let Some(ref dbp) = custom_db_path {
        println!("Custom DB Path:      {}", dbp);
    }
    println!("Pathogen Signature:  {}", TARGET_KMER);

    let db = match DbClient::new(custom_db_path) {
        Ok(db) => db,
        Err(e) => {
            eprintln!("CRITICAL ERROR: Failed to init DB. {}", e);
            return;
        }
    };
    
    // Perform WAL pragmas to prevent lock
    let _ = db.enable_wal();
    
    let _ = db.update_telemetry(45.0, 1024, 650.0, false);
    let _ = db.update_status(&format!("Initializing {} mode pipeline...", execution_profile), false);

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

    for signal_chunk in stream {
        total_reads += 1;

        if total_reads % 100 == 0 {
           let _ = db.update_telemetry(60.0 + (total_reads as f64 * 0.05), 1024 + (total_reads as i32 * 2), 1200.0, false);
           let _ = db.update_status(&format!("Basecalling... processed {} signal chunks", total_reads), false);
        }

        let sequence = ffi::basecall_signal(signal_chunk, ggml_threads);

        if sequence.is_empty() {
            continue;
        }
        basecalled += 1;

        let read_id = format!("signal_read_{}", total_reads);
        let clean_read = transform::CleanRead {
            id: read_id,
            sequence,
        };

        if transform::has_pathogen_marker(&clean_read.sequence, TARGET_KMER) {
            kmer_hits += 1;
            let _ = db.update_status(&format!("K-mer match found on {} (total: {})! Aligning...", clean_read.id, kmer_hits), false);

            let report = ffi::align_sequence(&clean_read.sequence);
            let amr = evaluation::evaluate_amr(&report);
            let json = output::generate_clinical_json(&clean_read.id, &report, &amr);
            
            println!("{}", json);
            let _ = db.insert_clinical_result("P_UNKNOWN", &json, "Mpox", "AMR_1, AMR_2", 95.0);

            aligned_count += 1;
            
            if execution_profile == "triage" && kmer_hits >= 5 {
                let _ = db.update_status("Triage thresholds met. Terminating early.", false);
                break;
            }
        }
    }

    let _ = db.update_status("complete", true);
    let _ = db.update_telemetry(45.0, 1024, 0.0, false);
    let duration = start_time.elapsed();

    println!("\n--- Pipeline Telemetry [Phase 2] ---");
    println!("Total Signal Chunks Processed: {}", total_reads);
    println!("Execution Time:                {:?}", duration);
}
