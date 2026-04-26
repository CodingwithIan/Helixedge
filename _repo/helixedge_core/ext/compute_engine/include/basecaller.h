#pragma once
#include "rust/cxx.h"

// =============================================================================
// basecaller.h — FFI boundary for the raw-signal AI inference engine.
//
// This header declares the C++ function that accepts a zero-copy slice of
// raw electrical current samples (int16_t) from the Rust SignalStream and
// returns the basecalled DNA sequence as a rust::String.
//
// The CXX bridge in src/main.rs maps rust::Slice<const int16_t> to this
// parameter type, enabling zero-copy signal transfer across the FFI boundary.
// =============================================================================

namespace helixedge
{
    rust::String basecall_signal(rust::Slice<const int16_t> signal, int32_t threads);
}
