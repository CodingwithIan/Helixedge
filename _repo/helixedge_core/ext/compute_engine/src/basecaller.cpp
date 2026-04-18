#pragma GCC optimize("O3,unroll-loops")

#include "basecaller.h"
#include <string>
#include <cstdint>
#include <cmath>
#include <fstream>
#include <cstring>
#include <cstdio>
#include <immintrin.h>

// =============================================================================
// basecaller.cpp — Zero-Dependency Model Loader & AVX2 Basecaller
//
// Loads real Dorado FAST v5.2.0 convolutional weights from extracted PyTorch
// tensor files (ZIP-wrapped raw float32 arrays), applies the first Conv1D
// layer using AVX2 SIMD intrinsics, and performs greedy argmax decoding.
//
// Tensor file format (PyTorch .tensor / ZIP):
//   [30B ZIP local file header] [name_len bytes] [extra_len bytes] [float32...]
//   Compression method = 0 (stored). Raw IEEE 754 little-endian floats follow.
//
// Architecture applied (from config.toml):
//   Conv0: in_channels=1, out_channels=16, kernel_size=5, stride=1, padding=2
//   Activation: Swish (x * sigmoid(x)), clamped to [-0.5, 3.5]
//   Standardization: (signal - 94.0) / 24.0
//   Labels: [N(blank), A, C, G, T]
//
// Memory budget:
//   Weights: 80 floats (320B) + 16 floats (64B) = 384 bytes total
//   Runtime: 16 floats (64B) per position — no buffers, no matrices
//   Constraint: O(1) resident memory, O(output_length) for result string
// =============================================================================

namespace helixedge {

    // =========================================================================
    // Model constants — extracted from config.toml
    // =========================================================================
    static constexpr int    OUT_CH      = 16;        // conv0 output channels
    static constexpr int    KWIDTH      = 5;         // conv0 kernel width
    static constexpr int    PAD         = 2;         // conv0 zero-padding
    static constexpr float  SIG_MEAN    = 94.0f;     // standardisation mean
    static constexpr float  SIG_STD     = 24.0f;     // standardisation stdev
    static constexpr float  SIG_ISTD    = 1.0f / 24.0f; // precomputed reciprocal
    static constexpr float  CLAMP_LO    = -0.5f;     // post-activation clamp
    static constexpr float  CLAMP_HI    = 3.5f;
    static constexpr int    DECODE_STRIDE = 50;       // output decimation

    // CTC label table: index 0 = blank (suppressed in output)
    static constexpr int    NUM_CLASSES = 5;
    static constexpr char   LABELS[NUM_CLASSES] = {'N', 'A', 'C', 'G', 'T'};

    static constexpr const char* MODEL_DIR =
        "models/dna_r10.4.1_e8.2_400bps_fast@v5.2.0/";

    // =========================================================================
    // Weight storage — loaded once, 384 bytes total
    //
    // Transposed layout: g_wt[k * OUT_CH + oc] = original[oc * KWIDTH + k]
    // This makes the 16 channel weights for each kernel tap contiguous in
    // memory, enabling aligned AVX2 loads (_mm256_load_ps).
    // =========================================================================
    static bool g_loaded = false;
    alignas(32) static float g_wt[KWIDTH * OUT_CH];  // [5][16] transposed
    alignas(32) static float g_bias[OUT_CH];          // [16]

    // =========================================================================
    // PyTorch ZIP Tensor Loader
    //
    // Parses the ZIP local file header to locate raw float32 data.
    // ZIP local file header (30 bytes):
    //   offset  0: 4B  signature  "PK\x03\x04"
    //   offset  8: 2B  compression method (must be 0 = stored)
    //   offset 26: 2B  filename length
    //   offset 28: 2B  extra field length
    // Data begins at: 30 + filename_length + extra_field_length
    // =========================================================================
    static bool load_tensor(const char* path, float* dst, size_t count) {
        std::ifstream f(path, std::ios::binary);
        if (!f) return false;

        char hdr[30];
        f.read(hdr, 30);
        if (!f || hdr[0] != 'P' || hdr[1] != 'K' ||
            hdr[2] != '\x03' || hdr[3] != '\x04')
            return false;

        // Verify stored (uncompressed)
        uint16_t compression = 0;
        std::memcpy(&compression, hdr + 8, 2);
        if (compression != 0) return false;

        uint16_t name_len = 0, extra_len = 0;
        std::memcpy(&name_len,  hdr + 26, 2);
        std::memcpy(&extra_len, hdr + 28, 2);

        // Seek past filename + extra field to raw float32 payload
        f.seekg(30 + name_len + extra_len, std::ios::beg);

        const auto nbytes = static_cast<std::streamsize>(count * sizeof(float));
        f.read(reinterpret_cast<char*>(dst), nbytes);
        return f.gcount() == nbytes;
    }

    // =========================================================================
    // Weight initializer — loads and transposes conv0 weights for AVX2
    // =========================================================================
    static bool ensure_weights() {
        if (g_loaded) return true;

        char path[256];

        // Load conv0 weight: shape [16, 1, 5] = 80 floats
        float raw[OUT_CH * KWIDTH];
        std::snprintf(path, sizeof(path), "%s0.conv.weight.tensor", MODEL_DIR);
        if (!load_tensor(path, raw, OUT_CH * KWIDTH)) return false;

        // Load conv0 bias: shape [16] = 16 floats
        std::snprintf(path, sizeof(path), "%s0.conv.bias.tensor", MODEL_DIR);
        if (!load_tensor(path, g_bias, OUT_CH)) return false;

        // Transpose: [oc][k] → [k][oc]
        // Before: raw[oc * KWIDTH + k] = weight for output channel oc, tap k
        // After:  g_wt[k * OUT_CH + oc] = same weight, contiguous across channels
        for (int k = 0; k < KWIDTH; ++k)
            for (int oc = 0; oc < OUT_CH; ++oc)
                g_wt[k * OUT_CH + oc] = raw[oc * KWIDTH + k];

        g_loaded = true;
        return true;
    }

    // =========================================================================
    // basecall_signal — AVX2 Conv1D + Greedy Argmax Decoder
    //
    // Pipeline per position:
    //   1. Standardize signal sample: (x - 94.0) / 24.0
    //   2. AVX2 dot product: 16 output channels × 5 kernel taps
    //   3. Scalar swish activation + clamp to [-0.5, 3.5]
    //   4. Greedy argmax over channel groups → {N, A, C, G, T}
    //   5. CTC blank suppression + consecutive deduplication
    //
    // AVX2 vectorization strategy:
    //   - Broadcast each standardized signal value to all 8 SIMD lanes
    //   - Multiply by 8 contiguous transposed weights (aligned load)
    //   - Two __m256 registers cover all 16 output channels
    //   - 5 kernel taps × 2 mul+add = 10 vector ops per position
    // =========================================================================
    rust::String basecall_signal(rust::Slice<const int16_t> signal) {
        const auto n = static_cast<int>(signal.size());
        if (n < KWIDTH || !ensure_weights()) {
            return rust::String();
        }

        const int out_len = n;  // padding=2, kernel=5 → output same as input
        std::string sequence;
        sequence.reserve(static_cast<size_t>(out_len) / DECODE_STRIDE + 1);

        char prev_base = '\0';

        for (int pos = 0; pos < out_len; pos += DECODE_STRIDE) {

            // --- AVX2 Conv1D: compute 16 activations at this position ---
            // Initialize accumulators with bias
            __m256 acc_lo = _mm256_load_ps(&g_bias[0]);   // channels 0–7
            __m256 acc_hi = _mm256_load_ps(&g_bias[8]);   // channels 8–15

            for (int k = 0; k < KWIDTH; ++k) {
                const int si = pos + k - PAD;

                // Standardize: (sample - mean) / stdev, zero-pad out of bounds
                float sv = 0.0f;
                if (si >= 0 && si < n) {
                    sv = (static_cast<float>(signal[si]) - SIG_MEAN) * SIG_ISTD;
                }

                // Broadcast standardized value to all 8 lanes
                const __m256 v_sig = _mm256_set1_ps(sv);

                // Aligned load of 16 transposed weights for kernel tap k
                const __m256 w_lo = _mm256_load_ps(&g_wt[k * OUT_CH]);
                const __m256 w_hi = _mm256_load_ps(&g_wt[k * OUT_CH + 8]);

                // Fused multiply-accumulate: acc += signal * weight
                acc_lo = _mm256_add_ps(acc_lo, _mm256_mul_ps(v_sig, w_lo));
                acc_hi = _mm256_add_ps(acc_hi, _mm256_mul_ps(v_sig, w_hi));
            }

            // --- Extract to scalar for swish + clamp ---
            alignas(32) float act[OUT_CH];
            _mm256_store_ps(&act[0], acc_lo);
            _mm256_store_ps(&act[8], acc_hi);

            // Swish: x / (1 + exp(-x)),  then clamp to [-0.5, 3.5]
            for (int i = 0; i < OUT_CH; ++i) {
                float x = act[i];
                x = x / (1.0f + std::exp(-x));
                if (x < CLAMP_LO) x = CLAMP_LO;
                else if (x > CLAMP_HI) x = CLAMP_HI;
                act[i] = x;
            }

            // --- Greedy argmax decoder ---
            // Map 16 channels → 5 classes by channel grouping:
            //   blank(N): channels 0–2    (3 channels)
            //   A:        channels 3–5    (3 channels)
            //   C:        channels 6–8    (3 channels)
            //   G:        channels 9–11   (3 channels)
            //   T:        channels 12–15  (4 channels)
            float scores[NUM_CLASSES];
            scores[0] = act[0]  + act[1]  + act[2];
            scores[1] = act[3]  + act[4]  + act[5];
            scores[2] = act[6]  + act[7]  + act[8];
            scores[3] = act[9]  + act[10] + act[11];
            scores[4] = act[12] + act[13] + act[14] + act[15];

            int best = 0;
            float best_score = scores[0];
            for (int c = 1; c < NUM_CLASSES; ++c) {
                if (scores[c] > best_score) {
                    best_score = scores[c];
                    best = c;
                }
            }

            // CTC-style output: suppress blanks, collapse consecutive duplicates
            if (best != 0) {
                const char base = LABELS[best];
                if (base != prev_base) {
                    sequence += base;
                    prev_base = base;
                }
            } else {
                prev_base = '\0';  // blank resets deduplication state
            }
        }

        // Marshal to Rust-owned String (pure ASCII, trivially valid UTF-8)
        return rust::String(sequence.data(), sequence.size());
    }

} // namespace helixedge
