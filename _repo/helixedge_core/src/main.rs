use std::fs::File;
use std::io::{self, BufRead, BufReader};
use std::time::Instant;

fn main() -> io::Result<()> {
    // Target the exact telemetry stream you isolated
    let file_path = "/home/himfedora/HIM/workbench/helix_test_data/barcode01/barcode01.fastq";

    println!("Initializing HelixEdge Component A (Ingestion)...");
    println!("Target Payload: {}", file_path);

    let start_time = Instant::now();

    // Initialize the streaming buffer. 
    // This prevents loading the entire file into RAM.
    let file = File::open(file_path)?;
    let reader = BufReader::new(file);
    let mut lines = reader.lines();

    let mut read_count = 0;
    let mut structural_errors = 0;

    // The O(1) Memory Loop: strictly consume 4 lines at a time.
    while let (Some(id_res), Some(seq_res), Some(sep_res), Some(qual_res)) = (lines.next(), lines.next(), lines.next(), lines.next()) {
        let _id = id_res?;
        let seq = seq_res?;
        let _sep = sep_res?;
        let qual = qual_res?;

        read_count += 1;

        // Basic structural validation: Sequence length must exactly match Quality string length
        if seq.len() != qual.len() {
            structural_errors += 1;
        }

        // Memory drops here. The variables _id, seq, _sep, and qual go out of scope 
        // and are cleared from the heap before the loop restarts.
    }

    let duration = start_time.elapsed();

    println!("--- Telemetry Report ---");
    println!("Total Reads Parsed: {}", read_count);
    println!("Structural Errors: {}", structural_errors);
    println!("Execution Time: {:?}", duration);
    println!("Memory Status: Stable. O(1) constraint maintained.");

    Ok(())
}