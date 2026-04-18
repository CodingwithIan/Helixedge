fn main() {
    // =========================================================================
    // Step A: Compile the GGML C library from source via CMake
    //
    // The submodule lives at ../ext/ggml (repository root). We build it as a
    // static library with only the CPU backend enabled, AVX2 on, and all GPU /
    // dynamic-loading options disabled to respect the 4GB RAM edge constraint.
    // =========================================================================
    let ggml_dst = cmake::Config::new("../../ext/ggml")
        .define("BUILD_SHARED_LIBS", "OFF")
        .define("GGML_STATIC", "ON")
        .define("GGML_NATIVE", "OFF")
        .define("GGML_AVX2", "ON")
        .define("GGML_CPU", "ON")
        .define("GGML_CUDA", "OFF")
        .define("GGML_METAL", "OFF")
        .define("GGML_VULKAN", "OFF")
        .define("GGML_OPENCL", "OFF")
        .define("GGML_SYCL", "OFF")
        .define("GGML_RPC", "OFF")
        .define("GGML_BACKEND_DL", "OFF")
        .define("GGML_BUILD_EXAMPLES", "OFF")
        .define("GGML_BUILD_TESTS", "OFF")
        .build();

    // Link search paths — cmake crate places libs under lib/ or lib64/
    println!(
        "cargo:rustc-link-search=native={}/lib",
        ggml_dst.display()
    );
    println!(
        "cargo:rustc-link-search=native={}/lib64",
        ggml_dst.display()
    );

    // Link the GGML static libraries in dependency order:
    //   ggml (top-level) -> ggml-cpu (compute backend) -> ggml-base (core)
    println!("cargo:rustc-link-lib=static=ggml");
    println!("cargo:rustc-link-lib=static=ggml-cpu");
    println!("cargo:rustc-link-lib=static=ggml-base");

    // GGML's threading and math dependencies
    println!("cargo:rustc-link-lib=dylib=gomp");  // OpenMP (GGML CPU backend)
    println!("cargo:rustc-link-lib=dylib=pthread");
    println!("cargo:rustc-link-lib=dylib=m");
    println!("cargo:rustc-link-lib=dylib=dl");

    // =========================================================================
    // Step B: Compile the C++ compute engine via cxx_build
    //
    // This bridges our Rust FFI declarations in src/main.rs to the C++ source
    // files. The GGML include path is added so basecaller.cpp can #include
    // <ggml.h> and <ggml-cpu.h>.
    // =========================================================================
    cxx_build::bridge("src/main.rs")
        .file("ext/compute_engine/src/alignment.cpp")
        .file("ext/compute_engine/src/basecaller.cpp")
        .include("ext/compute_engine/include")
        .include("../../ext/ggml/include")
        .flag_if_supported("-std=c++20")
        .flag_if_supported("-O3")
        .flag_if_supported("-mavx2")
        .flag_if_supported("-mfma")
        .compile("helixedge_cxx");

    println!("cargo:rerun-if-changed=src/main.rs");
    println!("cargo:rerun-if-changed=ext/compute_engine/src/alignment.cpp");
    println!("cargo:rerun-if-changed=ext/compute_engine/include/alignment.h");
    println!("cargo:rerun-if-changed=ext/compute_engine/src/basecaller.cpp");
    println!("cargo:rerun-if-changed=ext/compute_engine/include/basecaller.h");
    println!("cargo:rerun-if-changed=../../ext/ggml/CMakeLists.txt");
}
