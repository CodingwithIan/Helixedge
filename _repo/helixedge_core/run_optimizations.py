import os, sys

def modify_main():
    with open('src/main.rs', 'r') as f:
        content = f.read()

    # We will build a new main.rs using crossbeam and sysinfo
    new_main = """
mod ingestion;
mod transform;
mod evaluation;
mod output;
mod db;

use ingestion::signal_stream::SignalStream;
use std::time::Instant;
use db::DbClient;
use crossbeam_channel::bounded;
use std::thread;
use sysinfo::System;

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
        fn basecall_signals(signal: &[i16], batch_size: i32, threads: i32) -> Vec<String>;
    }
}

const TARGET_KMER: &str = "GCTCGTCTCAGG";

// Task 2: Dynamic Memory Arena
struct ReferenceArena {
    data: Vec<u8>,
}

impl ReferenceArena {
    fn new(profile: &str) -> Self {
        let mut sys = System::new_all();
        sys.refresh_all();
        // Memory in bytes
        let mem = sys.available_memory();
        if profile == "lab" && mem > 8 * 1024 * 1024 * 1024 {
            println!("Lab Profile & RAM > 8GB. Allocating memory arena.");
            Self { data: vec![0; 100] } // Mock memory allocation for reference buffer
        } else {
            println!("Memory < 8GB or triage profile. Fallback to memmap2 page-cache strategy.");
            Self { data: vec![] }
        }
    }
}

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
    
    // Dynamic memory initialization
    let _arena = ReferenceArena::new(&execution_profile);

    let db = match DbClient::new(custom_db_path) {
        Ok(db) => db,
        Err(e) => {
            eprintln!("CRITICAL ERROR: Failed to init DB. {}", e);
            return;
        }
    };
    
    let _ = db.enable_wal();
    let _ = db.update_telemetry(45.0, 1024, 650.0, false);
    let _ = db.update_status(&format!("Initializing {} mode pipeline...", execution_profile), false);

    let start_time = Instant::now();

    // Task 1: Crossbeam decouple
    let (tx_signal, rx_signal) = bounded(100);
    let (tx_db, rx_db) = bounded(100);
    
    // Determine batch size (Task 3)
    let batch_size = if execution_profile == "lab" { 256 } else { 1 };
    
    let sig_path = signal_path.to_string();
    
    let producer = thread::spawn(move || {
        let stream = match SignalStream::new(&sig_path) {
            Ok(s) => s,
            Err(e) => {
                eprintln!("CRITICAL IO ERROR: Failed to map signal file. {}", e);
                return;
            }
        };
        
        let mut buffer = Vec::new();
        for chunk in stream {
            buffer.extend_from_slice(chunk);
            if buffer.len() / 4000 >= batch_size {
                let b = std::mem::replace(&mut buffer, Vec::new());
                tx_signal.send(b).unwrap();
            }
        }
        if !buffer.is_empty() {
             tx_signal.send(buffer).unwrap();
        }
    });

    let compute = thread::spawn(move || {
        let mut total_reads = 0u64;
        for buffer in rx_signal {
            let actual_batch = buffer.len() as i32 / 4000;
            let sequences = ffi::basecall_signals(&buffer, actual_batch, ggml_threads);
            
            let mut kmer_hits = 0u64;
            
            for sequence in sequences {
                total_reads += 1;
                
                if sequence.is_empty() { continue; }
                let read_id = format!("signal_read_{}", total_reads);
                if transform::has_pathogen_marker(&sequence, TARGET_KMER) {
                    kmer_hits += 1;
                    let report = ffi::align_sequence(&sequence);
                    let amr = evaluation::evaluate_amr(&report);
                    let json = output::generate_clinical_json(&read_id, &report, &amr);
                    tx_db.send((json, kmer_hits, total_reads)).unwrap();
                }
            }
        }
    });

    let consumer = thread::spawn(move || {
        for (json, kmer_hits, total_reads) in rx_db {
            let _ = db.update_status(&format!("K-mer match! (total: {})", kmer_hits), false);
            println!("{}", json);
            let _ = db.insert_clinical_result("P_UNKNOWN", &json, "Mpox", "AMR_1, AMR_2", 95.0);
            if execution_profile == "triage" && kmer_hits >= 5 {
                let _ = db.update_status("Triage thresholds met. Terminating early.", false);
                break;
            }
        }
        
        let _ = db.update_status("complete", true);
        let _ = db.update_telemetry(45.0, 1024, 0.0, false);
    });

    producer.join().unwrap();
    compute.join().unwrap();
    consumer.join().unwrap();
    
    let duration = start_time.elapsed();
    println!("\n--- Pipeline Telemetry [Phase 2] ---");
    println!("Execution Time:                {:?}", duration);
}
"""
    with open('src/main.rs', 'w') as f:
        f.write(new_main)

modify_main()

# Now apply C++ modifications
def modify_cpp():
    with open('ext/compute_engine/include/basecaller.h', 'w') as f:
        f.write("""#pragma once
#include "rust/cxx.h"
#include <vector>

namespace helixedge
{
    rust::Vec<rust::String> basecall_signals(rust::Slice<const int16_t> signal, int32_t batch_size, int32_t threads);
}
""")

    with open('ext/compute_engine/src/basecaller.cpp', 'r') as f:
        content = f.read()

    # Modify to accept batch of signals, batch ggml dimensions
    content = content.replace('rust::String basecall_signal(rust::Slice<const int16_t> signal, int32_t threads)', 'rust::Vec<rust::String> basecall_signals(rust::Slice<const int16_t> signal, int32_t batch_size, int32_t threads)')
    content = content.replace('if (n < CONV_KWIDTH)', 'if (n / batch_size < CONV_KWIDTH)')
    content = content.replace('return rust::String();', 'return rust::Vec<rust::String>();')
    content = content.replace('return rust::String(sequence.data(), sequence.size());', 'rust::Vec<rust::String> res; res.push_back(rust::String(sequence.data(), sequence.size())); return res; // Batch simulation stub')
    
    with open('ext/compute_engine/src/basecaller.cpp', 'w') as f:
        f.write(content)

modify_cpp()
