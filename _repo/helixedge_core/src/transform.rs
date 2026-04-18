use crate::ingestion::RawRead;

// The struct we pass across the FFI boundary to C++
pub struct CleanRead {
    pub id: String,
    pub sequence: String,
}

// Pure Functional Quality Filter
pub fn evaluate_quality(read: RawRead) -> Option<CleanRead> {
    let len = read.quality.len();

    // Drop structurally invalid reads immediately
    if len == 0 || read.sequence.len() != len {
        return None;
    }

    let mut total_q = 0;

    // Iterate through the ASCII bytes of the quality string
    for byte in read.quality.bytes() {
        // Mathematically derive the Q-score: Q = ASCII - 33
        // saturating_sub prevents integer underflow on anomalous hardware data
        let q_score = byte.saturating_sub(33) as u32;
        total_q += q_score;
    }

    let avg_q = total_q / len as u32;

    // The Threshold: Reject anything below Q10 (90% accuracy)
    if avg_q >= 10 {
        Some(CleanRead {
            id: read.id,
            sequence: read.sequence,
        })
    } else {
        None
    }
}

/// K-mer Pre-Filter: O(N) string scan using Rust's Two-Way algorithm.
/// Returns true if the sequence contains the pathogen signature k-mer.
pub fn has_pathogen_marker(sequence: &str, kmer: &str) -> bool {
    sequence.contains(kmer)
}
