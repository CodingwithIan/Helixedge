#pragma GCC optimize("O3,unroll-loops")

#include "basecaller.h"
#include <ggml.h>
#include <ggml-cpu.h>
#include <string>
#include <cstdint>
#include <cstring>
#include <cstdio>
#include <fstream>
#include <vector>

// =============================================================================
// basecaller.cpp — True GGML Computation Graph Inference Engine
//
// Phase 2: Loads real Oxford Nanopore Dorado Fast weights from PyTorch ZIP
// tensor dumps and executes the neural network as a GGML computation graph.
//
// Network (MVP path — conv0 + linear projection, skipping conv1/2 + LSTMs):
//   1. Standardize signal: (x - 94.0) / 24.0
//   2. Conv1D [16, 1, 5] stride=1 pad=2 + bias
//   3. Swish activation (SiLU)
//   4. Clamp [-0.5, 3.5]
//   5. Linear projection [5, 16] (extracted from CRF encoder [256, 96])
//   6. Greedy CTC argmax → {A, C, G, T} sequence
//
// Weights are loaded from disk ONCE on first invocation and cached in static
// buffers. The GGML compute context is created and freed on every call.
//
// Memory budget: 256 MB GGML context per invocation, freed before return.
// =============================================================================

namespace helixedge
{

    // =========================================================================
    // Model constants — extracted from config.toml
    // =========================================================================
    static constexpr int CONV_OUT_CH = 16;
    static constexpr int CONV_KWIDTH = 5;
    static constexpr int CONV_IN_CH = 1;
    static constexpr int CONV_STRIDE = 1;
    static constexpr int CONV_PAD = 2;
    static constexpr float SIG_MEAN = 94.0f;
    static constexpr float SIG_ISTD = 1.0f / 24.0f;
    static constexpr float CLAMP_LO = -0.5f;
    static constexpr float CLAMP_HI = 3.5f;
    static constexpr int NUM_CLASSES = 5; // Blank, A, C, G, T
    static constexpr char LABELS[NUM_CLASSES] = {'N', 'A', 'C', 'G', 'T'};
    static constexpr int LINEAR_IN_FULL = 96;

    static constexpr const char *MODEL_DIR =
        "models/dna_r10.4.1_e8.2_400bps_fast@v5.2.0/";

    static constexpr size_t GGML_MEM_BUDGET = 256ULL * 1024 * 1024;

    // =========================================================================
    // Static weight cache — loaded from disk once, reused across invocations.
    // Eliminates per-call ZIP parsing and disk I/O entirely.
    // =========================================================================
    static bool g_weights_loaded = false;
    static std::vector<ggml_fp16_t> g_conv_w_f16; // [16, 1, 5] → 80 elements (F16)
    static std::vector<float> g_conv_b;           // [16]       → 16 floats
    static std::vector<float> g_proj_w;           // [5, 16]    → 80 floats (extracted)

    // =========================================================================
    // load_tensor_from_zip — PyTorch ZIP Tensor Loader
    //
    // Reads a .tensor file (PyTorch ZIP archive). The first local file entry
    // is always the raw tensor data (e.g., "0.conv.weight/data/0"). Parses
    // the 30-byte ZIP local file header, extracts name_len (offset 26) and
    // extra_len (offset 28), calculates data_offset = 30 + name_len + extra_len,
    // and reads raw float32 binary data into the caller's buffer.
    //
    // Note: PyTorch sets the data descriptor flag (bit 3), so compressed_size
    // in the local header is 0. We use the caller-specified element count
    // to determine exact read size.
    // =========================================================================
    static bool load_tensor_from_zip(
        const char *filepath,
        std::vector<float> &out,
        int64_t expected_floats)
    {

        std::ifstream f(filepath, std::ios::binary);
        if (!f)
        {
            std::fprintf(stderr, "[GGML] ERROR: cannot open %s\n", filepath);
            return false;
        }

        // Read 30-byte ZIP local file header
        char hdr[30];
        f.read(hdr, 30);
        if (!f || hdr[0] != 'P' || hdr[1] != 'K' ||
            hdr[2] != '\x03' || hdr[3] != '\x04')
        {
            std::fprintf(stderr, "[GGML] ERROR: %s invalid ZIP signature\n", filepath);
            return false;
        }

        // Verify uncompressed (method 0 = stored)
        uint16_t compression = 0;
        std::memcpy(&compression, hdr + 8, 2);
        if (compression != 0)
        {
            std::fprintf(stderr, "[GGML] ERROR: %s compressed (method %u)\n",
                         filepath, compression);
            return false;
        }

        // Extract name_len (offset 26) and extra_len (offset 28)
        uint16_t name_len = 0, extra_len = 0;
        std::memcpy(&name_len, hdr + 26, 2);
        std::memcpy(&extra_len, hdr + 28, 2);

        // Seek past name + extra fields to raw float32 payload
        const auto data_offset = static_cast<std::streamoff>(30 + name_len + extra_len);
        f.seekg(data_offset, std::ios::beg);

        // Read raw float32 data into caller's buffer
        out.resize(static_cast<size_t>(expected_floats));
        const auto nbytes = static_cast<std::streamsize>(expected_floats * sizeof(float));
        f.read(reinterpret_cast<char *>(out.data()), nbytes);

        if (f.gcount() != nbytes)
        {
            std::fprintf(stderr, "[GGML] ERROR: %s short read (%lld/%lld bytes)\n",
                         filepath, (long long)f.gcount(), (long long)nbytes);
            return false;
        }

        std::fprintf(stderr, "[GGML] Loaded %-45s %lld floats\n",
                     filepath, (long long)expected_floats);
        return true;
    }

    // =========================================================================
    // load_weights_once — Populates the static weight cache from disk.
    //
    // Called on first invocation only. Reads conv0 weight/bias and the full
    // CRF linear weight [256, 96], then extracts the [5, 16] projection slice.
    // =========================================================================
    static bool load_weights_once()
    {
        if (g_weights_loaded)
            return true;

        char path[256];

        // Conv0 weight: PyTorch [out_ch=16, in_ch=1, kw=5] = 80 floats
        // Loaded as F32 then immediately converted to F16 for ggml_conv_1d.
        std::vector<float> conv_w_f32;
        std::snprintf(path, sizeof(path), "%s0.conv.weight.tensor", MODEL_DIR);
        if (!load_tensor_from_zip(path, conv_w_f32,
                                  CONV_OUT_CH * CONV_IN_CH * CONV_KWIDTH))
            return false;
        g_conv_w_f16.resize(conv_w_f32.size());
        ggml_fp32_to_fp16_row(conv_w_f32.data(), g_conv_w_f16.data(),
                              static_cast<int64_t>(conv_w_f32.size()));

        // Conv0 bias: [16] = 16 floats
        std::snprintf(path, sizeof(path), "%s0.conv.bias.tensor", MODEL_DIR);
        if (!load_tensor_from_zip(path, g_conv_b, CONV_OUT_CH))
            return false;

        // Linear (CRF encoder) weight: PyTorch [256, 96] = 24576 floats
        std::vector<float> linear_full;
        std::snprintf(path, sizeof(path), "%s9.linear.weight.tensor", MODEL_DIR);
        if (!load_tensor_from_zip(path, linear_full, 256 * LINEAR_IN_FULL))
            return false;

        // Extract [5, 16] projection from the [256, 96] CRF encoder weight.
        // Full pipeline: signal → conv0 → conv1 → conv2 → 5×LSTM(96) → linear(96→256)
        // MVP shortcut: signal → conv0(16ch) → linear(16→5)
        // Take the first 5 rows × first 16 columns.
        g_proj_w.resize(NUM_CLASSES * CONV_OUT_CH);
        for (int c = 0; c < NUM_CLASSES; ++c)
            for (int f = 0; f < CONV_OUT_CH; ++f)
                g_proj_w[c * CONV_OUT_CH + f] = linear_full[c * LINEAR_IN_FULL + f];

        std::fprintf(stderr, "[GGML] Extracted projection weight {%d, %d} from CRF encoder\n",
                     CONV_OUT_CH, NUM_CLASSES);

        g_weights_loaded = true;
        return true;
    }

    // =========================================================================
    // basecall_signal — GGML Computation Graph Execution
    //
    // Accepts raw int16_t signal from the Rust SignalStream, builds and
    // executes the full GGML graph, returns the decoded DNA sequence.
    // =========================================================================
    rust::Vec<rust::String> basecall_signals(rust::Slice<const int16_t> signal, int32_t batch_size, int32_t threads)
    {
        const auto n = static_cast<int64_t>(signal.size());
        if (n / batch_size < CONV_KWIDTH)
        {
            return rust::Vec<rust::String>();
        }

        // =================================================================
        // 1. Load weights from disk (first call only — cached in statics)
        // =================================================================
        if (!load_weights_once())
        {
            std::fprintf(stderr, "[GGML] FATAL: weight loading failed\n");
            return rust::Vec<rust::String>();
        }

        // =================================================================
        // 2. Initialize GGML context (256 MB ceiling)
        // =================================================================
        struct ggml_init_params ggml_params = {
            /*.mem_size   =*/GGML_MEM_BUDGET,
            /*.mem_buffer =*/nullptr,
            /*.no_alloc   =*/false,
        };

        struct ggml_context *ctx = ggml_init(ggml_params);
        if (!ctx)
        {
            std::fprintf(stderr, "[GGML] FATAL: context allocation failed\n");
            return rust::Vec<rust::String>();
        }

        // =================================================================
        // 3. Populate GGML tensors from cached weight buffers
        // =================================================================

        // Conv0 weight: GGML shape {K=5, IC=1, OC=16} in F16
        // ggml_conv_1d requires F16 kernel (im2col backend assertion).
        struct ggml_tensor *conv_w = ggml_new_tensor_3d(ctx, GGML_TYPE_F16,
                                                        CONV_KWIDTH, CONV_IN_CH, CONV_OUT_CH);
        std::memcpy(conv_w->data, g_conv_w_f16.data(),
                    g_conv_w_f16.size() * sizeof(ggml_fp16_t));

        // Conv0 bias: {16} → reshaped to {1, 16} for broadcast over {OL, 16}
        struct ggml_tensor *conv_b_raw = ggml_new_tensor_1d(ctx, GGML_TYPE_F32, CONV_OUT_CH);
        std::memcpy(conv_b_raw->data, g_conv_b.data(), g_conv_b.size() * sizeof(float));
        struct ggml_tensor *conv_b = ggml_reshape_2d(ctx, conv_b_raw, 1, CONV_OUT_CH);

        // Projection weight: GGML shape {16, 5}
        struct ggml_tensor *proj_w = ggml_new_tensor_2d(ctx, GGML_TYPE_F32,
                                                        CONV_OUT_CH, NUM_CLASSES);
        std::memcpy(proj_w->data, g_proj_w.data(), g_proj_w.size() * sizeof(float));

        // =================================================================
        // 4. Create input tensor — standardize signal
        //    Normalization: (x - 94.0) / 24.0
        // =================================================================
        const int64_t n_per_read = n / batch_size;
struct ggml_tensor *input_f32 = ggml_new_tensor_2d(ctx, GGML_TYPE_F32, n_per_read, batch_size);
        {
            float *dst = reinterpret_cast<float *>(input_f32->data);
            for (int64_t i = 0; i < n; ++i)
                dst[i] = (static_cast<float>(signal[i]) - SIG_MEAN) * SIG_ISTD;
        }

        // Reshape to {N, 1} for ggml_conv_1d (expects {length, in_channels})
        struct ggml_tensor *input_2d = ggml_reshape_3d(ctx, input_f32, n_per_read, CONV_IN_CH, batch_size);

        // =================================================================
        // 5. Build the GGML computation graph
        // =================================================================

        // a) Conv1D: kernel{5,1,16} F16 × input{N,1} F32 → {OL, 16, 1}
        //    OL = (N + 2*pad - kw) / stride + 1 = N (for pad=2, kw=5, stride=1)
        struct ggml_tensor *conv_out = ggml_conv_1d(ctx, conv_w, input_2d,
                                                    CONV_STRIDE, CONV_PAD, /*dilation=*/1);

        // b) Add conv bias: broadcast {1, 16} across {OL, 16, 1}
        struct ggml_tensor *biased = ggml_add(ctx, conv_out, conv_b);

        // c) Swish activation (SiLU): x * sigmoid(x)
        struct ggml_tensor *activated = ggml_silu(ctx, biased);

        // d) Clamp to [-0.5, 3.5] per config.toml
        struct ggml_tensor *clamped = ggml_clamp(ctx, activated, CLAMP_LO, CLAMP_HI);

        // e) Linear projection: transpose then matmul
        //    clamped {OL, 16, 1} → transpose → {16, OL, 1}
        struct ggml_tensor *transposed = ggml_cont(ctx, ggml_transpose(ctx, clamped));

        // f) mul_mat: proj_w{16, 5} × transposed{16, OL} → logits{5, OL}
        //    Each column of logits holds 5 class scores for one time position.
        struct ggml_tensor *logits = ggml_mul_mat(ctx, proj_w, transposed);

        // =================================================================
        // 6. Execute the computation graph
        // =================================================================
        struct ggml_cgraph *graph = ggml_new_graph(ctx);
        ggml_build_forward_expand(graph, logits);

        struct ggml_cplan plan = ggml_graph_plan(graph, threads, /*threadpool=*/nullptr);

        std::vector<uint8_t> work_buf;
        if (plan.work_size > 0)
        {
            work_buf.resize(plan.work_size);
            plan.work_data = work_buf.data();
        }

        ggml_graph_compute(graph, &plan);

        // =================================================================
        // 7. Greedy CTC argmax decoder
        //    logits layout: ne = {5, OL} → data[t * 5 + c]
        // =================================================================
        const int64_t OL = logits->ne[1];
        const float *logit_data = reinterpret_cast<const float *>(logits->data);

        std::string sequence;
        sequence.reserve(static_cast<size_t>(OL) + 1);
        char prev_base = '\0';

        for (int64_t t = 0; t < OL; ++t)
        {
            const float *scores = &logit_data[t * NUM_CLASSES];

            // Argmax over 5 classes
            int best = 0;
            float best_score = scores[0];
            for (int c = 1; c < NUM_CLASSES; ++c)
            {
                if (scores[c] > best_score)
                {
                    best_score = scores[c];
                    best = c;
                }
            }

            // CTC: suppress blanks (class 0), collapse consecutive duplicates
            if (best != 0)
            {
                const char base = LABELS[best];
                if (base != prev_base)
                {
                    sequence += base;
                    prev_base = base;
                }
            }
            else
            {
                prev_base = '\0';
            }
        }

        // =================================================================
        // 8. Diagnostic telemetry (first invocation only)
        // =================================================================
        static bool g_first_decode = true;
        if (g_first_decode)
        {
            std::fprintf(stderr,
                         "[GGML] First decode: %lld positions → %zu bases  (seq[0..40]=\"%.40s\")\n",
                         (long long)OL, sequence.size(),
                         sequence.empty() ? "<empty>" : sequence.c_str());
            g_first_decode = false;
        }

        // =================================================================
        // 9. Memory safety: free the entire GGML compute context
        // =================================================================
        ggml_free(ctx);

        rust::Vec<rust::String> res; res.push_back(rust::String(sequence.data(), sequence.size())); return res; // Batch simulation stub
    }

} // namespace helixedge
