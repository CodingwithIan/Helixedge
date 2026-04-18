use crate::ffi::AlignmentReport;
use crate::evaluation::AmrStatus;

/// Escape a string for safe embedding in a JSON value.
/// Handles backslash and double-quote; all other genomic/ID characters are ASCII-safe.
fn json_escape(s: &str) -> String {
    let mut out = String::with_capacity(s.len());
    for ch in s.chars() {
        match ch {
            '\\' => out.push_str("\\\\"),
            '"'  => out.push_str("\\\""),
            c    => out.push(c),
        }
    }
    out
}

/// Component E: Clinical JSON Output.
///
/// Produces a strictly-formatted, deterministic JSON payload for downstream
/// clinical decision support systems. No external crates required — zero
/// additional dependencies, O(1) allocations relative to field sizes.
pub fn generate_clinical_json(
    read_id:    &str,
    report:     &AlignmentReport,
    amr_status: &AmrStatus,
) -> String {
    let amr_profile = match amr_status {
        AmrStatus::MutationDetected(drug) => {
            format!("Mutation Detected: Potential Antimicrobial Resistance ({})", drug)
        }
        AmrStatus::Wildtype => "Wildtype (Susceptible)".to_string(),
    };

    format!(
        concat!(
            "{{",
            "\"patient_read_id\":\"{rid}\",",
            "\"pathogen_identified\":\"Mpox / Target Gene\",",
            "\"alignment_score\":{score},",
            "\"target_coordinate\":[{ti},{tj}],",
            "\"aligned_query\":\"{aq}\",",
            "\"aligned_ref\":\"{ar}\",",
            "\"amr_resistance_profile\":\"{amr}\"",
            "}}"
        ),
        rid   = json_escape(read_id),
        score = report.score,
        ti    = report.target_i,
        tj    = report.target_j,
        aq    = json_escape(&report.aligned_query),
        ar    = json_escape(&report.aligned_ref),
        amr   = json_escape(&amr_profile),
    )
}
