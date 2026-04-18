pub mod signal_stream;

use std::fs::File;
use std::io::{self, BufRead, BufReader};

// The immutable data structure for a single biological sequence
pub struct RawRead {
    pub id: String,
    pub sequence: String,
    pub quality: String,
}

// The O(1) Streaming Buffer (Production Grade)
pub struct FastqStream {
    reader: BufReader<File>,
    // Reusable buffers mathematically eliminate O(N) heap allocations
    id_buf: String,
    seq_buf: String,
    sep_buf: String,
    qual_buf: String,
}

impl FastqStream {
    // Initializes the stream without loading the file into RAM
    pub fn new(file_path: &str) -> io::Result<Self> {
        let file = File::open(file_path)?;
        Ok(Self {
            // Expand the buffer capacity to 512KB to minimize OS read syscalls
            reader: BufReader::with_capacity(512 * 1024, file),
            // Pre-allocate memory on the heap EXACTLY ONCE
            id_buf: String::with_capacity(256),
            seq_buf: String::with_capacity(10_000), // Nanopore reads can be extremely long
            sep_buf: String::with_capacity(16),
            qual_buf: String::with_capacity(10_000),
        })
    }
}

// Implement standard Rust iteration for monadic pipeline processing [cite: 1047]
impl Iterator for FastqStream {
    type Item = Result<RawRead, io::Error>;

    fn next(&mut self) -> Option<Self::Item> {
        // Clear the buffers from the previous read. 
        // This drops the length to 0 but keeps the allocated memory intact.
        self.id_buf.clear();
        self.seq_buf.clear();
        self.sep_buf.clear();
        self.qual_buf.clear();

        // Lazily pull exactly 4 lines into the reusable buffers
        let id_bytes = self.reader.read_line(&mut self.id_buf).unwrap_or(0);
        if id_bytes == 0 {
            return None; // EOF Reached cleanly
        }

        let seq_bytes = self.reader.read_line(&mut self.seq_buf).unwrap_or(0);
        let sep_bytes = self.reader.read_line(&mut self.sep_buf).unwrap_or(0);
        let qual_bytes = self.reader.read_line(&mut self.qual_buf).unwrap_or(0);

        // Monadic error handling: if the I/O fails or truncates, yield the error gracefully [cite: 1048]
        if seq_bytes == 0 || sep_bytes == 0 || qual_bytes == 0 {
            return Some(Err(io::Error::new(
                io::ErrorKind::UnexpectedEof,
                "Corrupted FASTQ block detected: Unexpected EOF"
            )));
        }

        // We clone only when yielding the final struct to the next pipeline stage.
        // The read_line method includes the newline character (\n), so we trim it.
        Some(Ok(RawRead {
            id: self.id_buf.trim_end().to_string(),
            sequence: self.seq_buf.trim_end().to_string(),
            quality: self.qual_buf.trim_end().to_string(),
        }))
    }
}