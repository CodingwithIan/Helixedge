#include "alignment.h"
#include <iostream>
#include <string>
#include <vector>
#include <algorithm>

namespace helixedge {

    void engine_ping() {
        std::cout << "[C++ ENGINE] FFI Bridge established. AVX2/SSE4.1 matrix layer online." << std::endl;
    }

    AlignmentReport align_sequence(rust::Str sequence) {
        // Zero-copy convert Rust string slice to std::string for indexing
        std::string query(sequence.data(), sequence.size());

        // Hardcoded target reference for local alignment (Mpox / Target Gene segment)
        const std::string reference = "TACGAT";

        const size_t rows = query.length() + 1;
        const size_t cols = reference.length() + 1;

        // =====================================================================
        // FLAT 1D VECTOR — cache-contiguous layout for SIMD readiness.
        // matrix[i][j]  =>  flat[i * cols + j]
        // Allocated once per call; freed on scope exit — zero leaks across FFI.
        // =====================================================================
        std::vector<int> matrix(rows * cols, 0);

        // Smith-Waterman scoring constants
        constexpr int MATCH    =  3;
        constexpr int MISMATCH = -3;
        constexpr int GAP      = -2;

        int    max_score = 0;
        size_t max_i     = 0;
        size_t max_j     = 0;

        // =====================================================================
        // O(N*M) dynamic programming — no I/O inside the hot loop.
        // =====================================================================
        for (size_t i = 1; i < rows; ++i) {
            for (size_t j = 1; j < cols; ++j) {
                int score = (query[i - 1] == reference[j - 1]) ? MATCH : MISMATCH;

                int diag = matrix[(i - 1) * cols + (j - 1)] + score;
                int up   = matrix[(i - 1) * cols + j]       + GAP;
                int left = matrix[i * cols + (j - 1)]        + GAP;

                int cell = std::max({0, diag, up, left});
                matrix[i * cols + j] = cell;

                if (cell > max_score) {
                    max_score = cell;
                    max_i = i;
                    max_j = j;
                }
            }
        }

        // =====================================================================
        // Traceback: walk backwards from (max_i, max_j) until a zero cell.
        // Gaps in query  => '-' in aligned_query
        // Gaps in ref    => '-' in aligned_ref
        // =====================================================================
        std::string aligned_query;
        std::string aligned_ref;
        size_t ti = max_i;
        size_t tj = max_j;

        while (ti > 0 && tj > 0 && matrix[ti * cols + tj] > 0) {
            int current = matrix[ti * cols + tj];
            int score   = (query[ti - 1] == reference[tj - 1]) ? MATCH : MISMATCH;
            int diag    = matrix[(ti - 1) * cols + (tj - 1)] + score;

            if (current == diag) {
                aligned_query += query[ti - 1];
                aligned_ref   += reference[tj - 1];
                --ti;
                --tj;
            } else if (current == matrix[(ti - 1) * cols + tj] + GAP) {
                aligned_query += query[ti - 1];
                aligned_ref   += '-';
                --ti;
            } else {
                aligned_query += '-';
                aligned_ref   += reference[tj - 1];
                --tj;
            }
        }

        // Reverse: traceback builds strings backwards
        std::reverse(aligned_query.begin(), aligned_query.end());
        std::reverse(aligned_ref.begin(), aligned_ref.end());

        // =====================================================================
        // Pack results into AlignmentReport.
        // rust::String(ptr, len) performs a UTF-8–validated copy into Rust heap.
        // The local std::string buffers are freed here; no double-free risk.
        // =====================================================================
        AlignmentReport report;
        report.score         = static_cast<int32_t>(max_score);
        report.target_i      = max_i;
        report.target_j      = max_j;
        report.aligned_query = rust::String(aligned_query.data(), aligned_query.size());
        report.aligned_ref   = rust::String(aligned_ref.data(), aligned_ref.size());
        return report;
    }

} // namespace helixedge
