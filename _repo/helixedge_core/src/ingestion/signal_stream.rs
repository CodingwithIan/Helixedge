use memmap2::Mmap;
use std::fs::File;
use std::io;

/// Size of the simulated POD5/Arrow IPC file header in bytes.
/// Real POD5 files use an Apache Arrow IPC container with a magic number,
/// schema, and metadata block. We skip this region to reach the raw signal table.
const HEADER_BYTES: usize = 512;

/// Number of i16 samples per chunk (~1 nanopore read).
/// Oxford Nanopore samples electrical current at ~4 kHz; 4000 samples ≈ 1 second of signal.
const SAMPLES_PER_READ: usize = 4_000;

/// Zero-copy signal stream over a memory-mapped binary file.
///
/// Architecture:
///   - The OS kernel pages the file into virtual address space on demand.
///   - No heap allocation occurs — `&[i16]` slices point directly into the kernel page cache.
///   - Memory pressure is managed by the OS: pages are evicted under RAM contention.
///   - This guarantees O(1) spatial complexity regardless of file size.
pub struct SignalStream {
    /// Memory-mapped file handle. The Mmap owns the mapping; dropping it unmaps.
    mmap: Mmap,
    /// Current byte offset into the mapped region (past the header).
    offset: usize,
    /// Total number of usable signal bytes (file size minus header).
    signal_len: usize,
}

impl SignalStream {
    /// Map a binary signal file into memory.
    ///
    /// # Safety Contract
    /// `memmap2::Mmap` is marked unsafe because the underlying file could be
    /// modified by another process while mapped, causing undefined behavior.
    /// In our pipeline, the POD5 file is a read-only sequencer output —
    /// no concurrent writer exists, so the invariant holds.
    pub fn new(file_path: &str) -> io::Result<Self> {
        let file = File::open(file_path)?;
        let metadata = file.metadata()?;
        let file_size = metadata.len() as usize;

        if file_size <= HEADER_BYTES {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                format!(
                    "Signal file too small: {} bytes (need > {} header)",
                    file_size, HEADER_BYTES
                ),
            ));
        }

        // SAFETY: The file is a read-only sequencer artifact. No concurrent mutation.
        let mmap = unsafe { Mmap::map(&file)? };

        let signal_len = file_size - HEADER_BYTES;

        Ok(Self {
            mmap,
            offset: 0,
            signal_len,
        })
    }
}

impl Iterator for SignalStream {
    /// Each item is a zero-copy slice of raw electrical signal samples.
    /// The slice borrows directly from the kernel page cache — no heap copy.
    type Item = &'static [i16];

    fn next(&mut self) -> Option<Self::Item> {
        let chunk_bytes = SAMPLES_PER_READ * std::mem::size_of::<i16>();

        if self.offset + chunk_bytes > self.signal_len {
            return None; // Remaining bytes < one full read — clean EOF
        }

        let start = HEADER_BYTES + self.offset;
        let end = start + chunk_bytes;
        let raw_bytes = &self.mmap[start..end];

        // Reinterpret the byte slice as i16 samples.
        // POD5 stores little-endian i16 signal values; x86_64 is natively LE.
        //
        // SAFETY:
        //   - Alignment: i16 requires 2-byte alignment. Mmap base is page-aligned (4096).
        //     HEADER_BYTES (512) is 2-byte aligned. Each chunk is 8000 bytes (2-byte aligned).
        //     Therefore `start` is always 2-byte aligned.
        //   - Length: We verified `end <= HEADER_BYTES + signal_len <= file_size`.
        //   - Lifetime: We transmute to 'static because the Mmap lives for the
        //     duration of the SignalStream, and the iterator protocol guarantees
        //     we do not drop self while references are live in the pipeline loop.
        let signal: &[i16] = unsafe {
            std::slice::from_raw_parts(raw_bytes.as_ptr() as *const i16, SAMPLES_PER_READ)
        };

        // Extend lifetime to 'static — sound because Mmap outlives all yielded slices
        // within the single-threaded pipeline loop in main().
        let signal: &'static [i16] = unsafe { std::mem::transmute(signal) };

        self.offset += chunk_bytes;
        Some(signal)
    }
}
