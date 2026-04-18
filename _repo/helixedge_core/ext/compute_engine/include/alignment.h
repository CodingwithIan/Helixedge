#pragma once
#include "rust/cxx.h"
#include <iostream>
#include <string>
namespace helixedge {
    // Only the signature goes here
    void engine_ping();
    void align_sequence(rust::Str sequence);
}