#pragma once
#include "rust/cxx.h"
#include <vector>

namespace helixedge
{
    rust::Vec<rust::String> basecall_signals(rust::Slice<const int16_t> signal, int32_t batch_size, int32_t threads);
}
