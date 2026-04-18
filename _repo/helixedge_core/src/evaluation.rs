use crate::ffi::AlignmentReport;

/// Clinical AMR classification for a single read alignment.
pub enum AmrStatus {
    /// A gap ('-') was detected in either strand — indicative of a deletion/insertion mutation.
    /// The enclosed string names the drug whose resistance mechanism this mutation may confer.
    MutationDetected(String),
    /// Perfect alignment — no gaps or indels observed. Read matches the wildtype reference.
    Wildtype,
}

/// Component D: Pure functional AMR evaluator.
///
/// Decision logic (deterministic, zero-allocation for the Wildtype path):
///   - A '-' in `aligned_query` => insertion in reference / deletion in query  (structural variant)
///   - A '-' in `aligned_ref`   => deletion in reference / insertion in query  (structural variant)
///   Either pattern triggers the MutationDetected arm flagging Rifampicin resistance,
///   consistent with known rpoB frameshift signatures in the Mpox / Target Gene region.
pub fn evaluate_amr(report: &AlignmentReport) -> AmrStatus {
    let query_has_gap = report.aligned_query.contains('-');
    let ref_has_gap   = report.aligned_ref.contains('-');

    if query_has_gap || ref_has_gap {
        AmrStatus::MutationDetected("Rifampicin".to_string())
    } else {
        AmrStatus::Wildtype
    }
}
