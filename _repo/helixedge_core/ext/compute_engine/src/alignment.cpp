#include "alignment.h"
#include <iostream>
#include <string>
#include <vector>
#include <algorithm>

namespace helixedge {

    void engine_ping() {
        std::cout << "[C++ ENGINE] FFI Bridge established. AVX2/SSE4.1 matrix layer standing by." << std::endl;
    }

    void align_sequence(rust::Str sequence) {
        // Zero-copy convert Rust string slice to C++ string
        std::string query(sequence.data(), sequence.size());

        // Hardcoded reference pathogen (target for local alignment)
        std::string reference = "TACGAT";

        const size_t rows = query.length() + 1;
        const size_t cols = reference.length() + 1;

        std::cout << "[C++ ENGINE] Received Query:     " << query << " (len=" << query.length() << ")" << std::endl;
        std::cout << "[C++ ENGINE] Reference Pathogen:  " << reference << " (len=" << reference.length() << ")" << std::endl;
        std::cout << "[C++ ENGINE] Scoring Matrix Dimensions: " << rows << " x " << cols << std::endl;

        // =====================================================================
        // FLAT 1D VECTOR — contiguous memory for cache locality and future SIMD
        // Layout: matrix[i][j] => flat[i * cols + j]
        // Total cells: (M+1)*(N+1) where M=|query|, N=|reference|
        // Memory: 13 * 7 * 4 bytes = 364 bytes for this pair. Trivial.
        // =====================================================================
        std::vector<int> matrix(rows * cols, 0);

        // Smith-Waterman scoring constants
        constexpr int MATCH    =  3;
        constexpr int MISMATCH = -3;
        constexpr int GAP      = -2;

        // Track the global maximum score and its position
        int max_score = 0;
        size_t max_i = 0;
        size_t max_j = 0;

        // =====================================================================
        // O(N*M) dynamic programming — Smith-Waterman local alignment
        // Row 0 and column 0 remain zero (local alignment boundary condition).
        // For each cell (i,j):
        //   diagonal = matrix[(i-1)*cols + (j-1)] + score(query[i-1], ref[j-1])
        //   up       = matrix[(i-1)*cols + j]     + GAP
        //   left     = matrix[i*cols + (j-1)]     + GAP
        //   matrix[i*cols + j] = max(0, diagonal, up, left)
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
        // Traceback: walk backwards from (max_i, max_j) until we hit a zero cell
        // to recover the aligned subsequences.
        // =====================================================================
        std::string aligned_query;
        std::string aligned_ref;
        size_t ti = max_i;
        size_t tj = max_j;

        while (ti > 0 && tj > 0 && matrix[ti * cols + tj] > 0) {
            int current = matrix[ti * cols + tj];
            int score = (query[ti - 1] == reference[tj - 1]) ? MATCH : MISMATCH;
            int diag = matrix[(ti - 1) * cols + (tj - 1)] + score;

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

        // Reverse since we built the strings backwards
        std::reverse(aligned_query.begin(), aligned_query.end());
        std::reverse(aligned_ref.begin(), aligned_ref.end());

        // =====================================================================
        // Report
        // =====================================================================
        std::cout << "[C++ ENGINE] --- Smith-Waterman Alignment Result ---" << std::endl;
        std::cout << "[C++ ENGINE] Maximum Alignment Score: " << max_score << std::endl;
        std::cout << "[C++ ENGINE] Target Coordinate:       (" << max_i << ", " << max_j << ")" << std::endl;
        std::cout << "[C++ ENGINE] Aligned Query:    " << aligned_query << std::endl;
        std::cout << "[C++ ENGINE] Aligned Reference: " << aligned_ref << std::endl;
        std::cout << "[C++ ENGINE] Matrix Memory:     " << (rows * cols * sizeof(int)) << " bytes (flat 1D, cache-contiguous)" << std::endl;
    }

} // namespace helixedge
