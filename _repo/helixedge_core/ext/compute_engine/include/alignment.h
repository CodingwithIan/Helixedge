#pragma once
#include "rust/cxx.h"

// CXX auto-generates this header from the #[cxx::bridge] in src/main.rs.
// It contains the C++ mirror of the AlignmentReport shared struct.
// Path: <crate_name>/<bridge_file>.h, resolved via OUT_DIR/cxxbridge/include.
#include "helixedge_core/src/main.rs.h"

namespace helixedge {
    void engine_ping();
    AlignmentReport align_sequence(rust::Str sequence);
}
