#[cxx::bridge(namespace = "helixedge")]
mod ffi {
    unsafe extern "C++" {
        // Simplified. CXX will use the include path we defined in build.rs
        include!("alignment.h");

        fn engine_ping();
    }
}

fn main() {
    println!("Initializing HelixEdge Pipeline...");
    println!("[RUST ORCHESTRATOR] Handing execution over to C++ via FFI...");

    // Call the C++ function safely
    ffi::engine_ping();

    println!("[RUST ORCHESTRATOR] C++ execution complete. Pipeline stabilized.");
}