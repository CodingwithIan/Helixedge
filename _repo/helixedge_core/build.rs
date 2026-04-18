fn main() {
    cxx_build::bridge("src/main.rs")
        .file("ext/compute_engine/src/alignment.cpp")
        .file("ext/compute_engine/src/basecaller.cpp")
        .include("ext/compute_engine/include")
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
}
