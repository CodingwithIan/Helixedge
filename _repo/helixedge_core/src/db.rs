use rusqlite::{Connection, Result, params};
use directories::UserDirs;
use std::path::PathBuf;

pub struct DbClient {
    conn: Connection,
}

impl DbClient {
    pub fn new(custom_path: Option<String>) -> Result<Self> {
        let db_path = if let Some(p) = custom_path {
            PathBuf::from(p)
        } else if let Some(user_dirs) = UserDirs::new() {
            if let Some(doc_dir) = user_dirs.document_dir() {
                doc_dir.join("helixedge_state.db")
            } else {
                PathBuf::from("helixedge_state.db")
            }
        } else {
            PathBuf::from("helixedge_state.db")
        };

        let conn = Connection::open(&db_path)?;

        // Immediately enable WAL and busy_timeout to prevent deadlocks with Flutter's polling reader
        conn.pragma_update(None, "journal_mode", "WAL")?;
        conn.pragma_update(None, "busy_timeout", "5000")?;

        // Initialize tables if they don't exist
        conn.execute(
            "CREATE TABLE IF NOT EXISTS pipeline_status (
                id INTEGER PRIMARY KEY, 
                status_message TEXT, 
                is_complete INTEGER DEFAULT 0
            )",
            [],
        )?;
        
        conn.execute(
            "CREATE TABLE IF NOT EXISTS clinical_results (
                id INTEGER PRIMARY KEY, 
                patient_id TEXT,
                json_payload TEXT, 
                pathogen_identified TEXT, 
                amr_profiles TEXT, 
                confidence_score REAL
            )",
            [],
        )?;
        
        conn.execute(
            "CREATE TABLE IF NOT EXISTS telemetry (
                id INTEGER PRIMARY KEY, 
                cpu_temp REAL, 
                mem_usage INTEGER, 
                io_throughput REAL, 
                is_throttling INTEGER
            )",
            [],
        )?;

        // Seed initial values
        conn.execute(
            "INSERT INTO pipeline_status (status_message, is_complete) VALUES (?1, ?2)",
            params!["Initializing...", 0],
        )?;

        Ok(DbClient { conn })
    }

    pub fn update_status(&self, message: &str, is_complete: bool) -> Result<()> {
        self.conn.execute(
            "INSERT INTO pipeline_status (status_message, is_complete) VALUES (?1, ?2)",
            params![message, if is_complete { 1 } else { 0 }],
        )?;
        Ok(())
    }

    pub fn insert_clinical_result(
        &self,
        patient_id: &str,
        json_payload: &str,
        pathogen: &str,
        amr_profiles: &str,
        confidence_score: f64,
    ) -> Result<()> {
        self.conn.execute(
            "INSERT INTO clinical_results (patient_id, json_payload, pathogen_identified, amr_profiles, confidence_score)
             VALUES (?1, ?2, ?3, ?4, ?5)",
            params![patient_id, json_payload, pathogen, amr_profiles, confidence_score],
        )?;
        Ok(())
    }

    pub fn update_telemetry(&self, cpu_temp: f64, mem_usage: i32, io: f64, throttle: bool) -> Result<()> {
        self.conn.execute(
            "INSERT INTO telemetry (cpu_temp, mem_usage, io_throughput, is_throttling) VALUES (?1, ?2, ?3, ?4)",
            params![cpu_temp, mem_usage, io, if throttle { 1 } else { 0 }],
        )?;
        Ok(())
    }

    pub fn enable_wal(&self) -> Result<()> {
        // Redundant safely ignore
        Ok(())
    }
}
