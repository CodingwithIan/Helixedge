import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

// Re-export models for consumers
import '../features/clinical/application/history_ledger_provider.dart';
import '../features/clinical/application/pdf_export_service.dart';

// =============================================================================
// HelixEdge Database Service — SQLite persistence layer
//
// Schema aligned to newdoc.md Section 5.1:
//   batch_runs       — one row per Master Batch Run
//   barcode_results  — one row per detected barcode within a batch
//   telemetry        — live hardware metrics written by the Rust backend
//   pipeline_status  — pipeline completion state from the backend
// =============================================================================

class DatabaseService {
  Database? _db;
  static const int _schemaVersion = 2;

  Future<Database> getDb() async {
    if (_db != null && _db!.isOpen) return _db!;
    sqfliteFfiInit();
    final databaseFactory = databaseFactoryFfi;

    final appDir = await getApplicationDocumentsDirectory();
    await Directory(appDir.path).create(recursive: true);
    final String path = p.join(appDir.path, 'helixedge_state.db');

    _db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        onCreate: (db, version) async {
          await _createTables(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await _createTables(db);
          }
        },
      ),
    );

    return _db!;
  }

  Future<void> _createTables(Database db) async {
    // Legacy tables (backend compatibility)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pipeline_status (
        id INTEGER PRIMARY KEY,
        status_message TEXT,
        is_complete INTEGER DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS telemetry (
        id INTEGER PRIMARY KEY,
        cpu_temp REAL,
        mem_usage INTEGER,
        io_throughput REAL,
        is_throttling INTEGER,
        timestamp INTEGER DEFAULT (strftime('%s', 'now'))
      )
    ''');

    // =========================================================================
    // batch_runs — Section 5.1 SQLite Schema Mapping
    // =========================================================================
    await db.execute('''
      CREATE TABLE IF NOT EXISTS batch_runs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        run_timestamp INTEGER NOT NULL,
        batch_uuid TEXT UNIQUE NOT NULL,
        batch_uuid_short TEXT NOT NULL,
        total_barcodes_found INTEGER NOT NULL DEFAULT 0,
        total_pathogens_flagged INTEGER NOT NULL DEFAULT 0,
        amr_alert_count INTEGER NOT NULL DEFAULT 0,
        run_mode TEXT NOT NULL DEFAULT 'Triage',
        run_completion_state TEXT NOT NULL DEFAULT 'Completed',
        clinic_origin_id TEXT NOT NULL DEFAULT '',
        operator_id TEXT NOT NULL DEFAULT '',
        multiplex_count INTEGER NOT NULL DEFAULT 1,
        timestamp_start TEXT NOT NULL DEFAULT '',
        timestamp_end TEXT NOT NULL DEFAULT '',
        execution_mode_string TEXT NOT NULL DEFAULT '',
        software_version TEXT NOT NULL DEFAULT 'HelixEdge v1.0.0-rc1 (build 2026.05)',
        device_serial_number TEXT NOT NULL DEFAULT 'ONT-MinION-Mk1B / USB3.1-Gen2'
      )
    ''');

    // =========================================================================
    // barcode_results — per-barcode data linked to batch_runs
    // =========================================================================
    await db.execute('''
      CREATE TABLE IF NOT EXISTS barcode_results (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        batch_uuid TEXT NOT NULL,
        barcode_identifier TEXT NOT NULL,
        primary_pathogen_name TEXT NOT NULL DEFAULT 'None Detected',
        is_positive INTEGER NOT NULL DEFAULT 0,
        pathogen_confidence_pct REAL NOT NULL DEFAULT 0.0,
        amr_markers_json TEXT NOT NULL DEFAULT '[]',
        clinical_directive_text TEXT NOT NULL DEFAULT '',
        average_read_depth INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (batch_uuid) REFERENCES batch_runs(batch_uuid)
      )
    ''');

    // Index for fast lookups
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_barcode_batch 
      ON barcode_results(batch_uuid)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_batch_timestamp 
      ON batch_runs(run_timestamp DESC)
    ''');
  }

  // ===========================================================================
  // BATCH RUNS — CRUD
  // ===========================================================================

  /// Insert a completed batch run record.
  Future<int> insertBatchRun(BatchRunRecord record) async {
    final db = await getDb();
    return db.insert('batch_runs', {
      'run_timestamp': record.runTimestamp,
      'batch_uuid': record.batchUuidFull,
      'batch_uuid_short': record.batchUuidShort,
      'total_barcodes_found': record.totalBarcodesFound,
      'total_pathogens_flagged': record.totalPathogensFlagged,
      'amr_alert_count': record.amrAlertCount,
      'run_mode': record.runMode,
      'run_completion_state': record.runCompletionState,
      'clinic_origin_id': record.clinicOriginId,
      'operator_id': record.operatorId,
      'multiplex_count': record.totalSamples,
      'timestamp_start': record.timestampStart ?? '',
      'timestamp_end': record.timestampEnd ?? '',
      'execution_mode_string': record.executionModeString ?? '',
      'software_version': record.softwareVersion ?? 'HelixEdge v1.0.0-rc1 (build 2026.05)',
      'device_serial_number': record.deviceSerialNumber ?? 'ONT-MinION-Mk1B / USB3.1-Gen2',
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Retrieve all batch runs, ordered by timestamp descending.
  Future<List<BatchRunRecord>> getAllBatchRuns() async {
    final db = await getDb();
    final rows = await db.query(
      'batch_runs',
      orderBy: 'run_timestamp DESC',
    );
    return rows.map((row) => BatchRunRecord(
      runTimestamp: row['run_timestamp'] as int,
      batchUuidShort: row['batch_uuid_short'] as String,
      batchUuidFull: row['batch_uuid'] as String,
      totalBarcodesFound: row['total_barcodes_found'] as int,
      totalSamples: row['multiplex_count'] as int,
      totalPathogensFlagged: row['total_pathogens_flagged'] as int,
      amrAlertCount: row['amr_alert_count'] as int,
      runMode: row['run_mode'] as String,
      runCompletionState: row['run_completion_state'] as String,
      clinicOriginId: row['clinic_origin_id'] as String,
      operatorId: row['operator_id'] as String,
      timestampStart: row['timestamp_start'] as String?,
      timestampEnd: row['timestamp_end'] as String?,
      executionModeString: row['execution_mode_string'] as String?,
      softwareVersion: row['software_version'] as String?,
      deviceSerialNumber: row['device_serial_number'] as String?,
    )).toList();
  }

  /// Delete a batch run and its associated barcode results.
  Future<void> deleteBatchRun(String batchUuid) async {
    final db = await getDb();
    await db.delete('barcode_results', where: 'batch_uuid = ?', whereArgs: [batchUuid]);
    await db.delete('batch_runs', where: 'batch_uuid = ?', whereArgs: [batchUuid]);
  }

  /// Count total batch runs.
  Future<int> getBatchRunCount() async {
    final db = await getDb();
    final result = await db.rawQuery('SELECT COUNT(*) as cnt FROM batch_runs');
    return (result.first['cnt'] as int?) ?? 0;
  }

  // ===========================================================================
  // BARCODE RESULTS — CRUD
  // ===========================================================================

  /// Insert barcode results for a completed batch.
  Future<void> insertBarcodeResults(
    String batchUuid,
    List<BarcodeResult> results,
  ) async {
    final db = await getDb();
    final batch = db.batch();
    for (final r in results) {
      batch.insert('barcode_results', {
        'batch_uuid': batchUuid,
        'barcode_identifier': r.barcodeIdentifier,
        'primary_pathogen_name': r.primaryPathogenName,
        'is_positive': r.isPositive ? 1 : 0,
        'pathogen_confidence_pct': r.pathogenConfidencePct,
        'amr_markers_json': jsonEncode(
          r.amrMarkersArray.map((a) => {
            'name': a.name,
            'isCritical': a.isCritical,
          }).toList(),
        ),
        'clinical_directive_text': r.clinicalDirectiveText,
        'average_read_depth': r.averageReadDepth,
      });
    }
    await batch.commit(noResult: true);
  }

  /// Fetch barcode results for a specific batch UUID.
  Future<List<BarcodeResult>> getBarcodeResultsForBatch(String batchUuid) async {
    final db = await getDb();
    final rows = await db.query(
      'barcode_results',
      where: 'batch_uuid = ?',
      whereArgs: [batchUuid],
      orderBy: 'id ASC',
    );
    return rows.map((row) {
      final amrJson = jsonDecode(row['amr_markers_json'] as String) as List;
      return BarcodeResult(
        barcodeIdentifier: row['barcode_identifier'] as String,
        primaryPathogenName: row['primary_pathogen_name'] as String,
        isPositive: (row['is_positive'] as int) == 1,
        pathogenConfidencePct: (row['pathogen_confidence_pct'] as num).toDouble(),
        amrMarkersArray: amrJson.map((a) => AmrEntry(
          name: a['name'] as String,
          isCritical: a['isCritical'] as bool,
        )).toList(),
        clinicalDirectiveText: row['clinical_directive_text'] as String,
        averageReadDepth: row['average_read_depth'] as int,
      );
    }).toList();
  }

  // ===========================================================================
  // TELEMETRY — reads from the backend-written telemetry table
  // ===========================================================================

  /// Get the latest telemetry row (written by the Rust backend).
  Future<Map<String, dynamic>?> getLatestTelemetry() async {
    final db = await getDb();
    final results = await db.query(
      'telemetry',
      orderBy: 'id DESC',
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  // ===========================================================================
  // STATISTICS — aggregate queries for QoL dashboard
  // ===========================================================================

  /// Get aggregate statistics for the history ledger banner.
  Future<Map<String, int>> getAggregateStats() async {
    final db = await getDb();
    final result = await db.rawQuery('''
      SELECT
        COUNT(*) as total_runs,
        COALESCE(SUM(total_pathogens_flagged), 0) as total_positives,
        COALESCE(SUM(amr_alert_count), 0) as total_critical_amr,
        COALESCE(SUM(total_barcodes_found), 0) as total_vials
      FROM batch_runs
    ''');
    if (result.isEmpty) {
      return {
        'total_runs': 0,
        'total_positives': 0,
        'total_critical_amr': 0,
        'total_vials': 0,
      };
    }
    final row = result.first;
    return {
      'total_runs': (row['total_runs'] as int?) ?? 0,
      'total_positives': (row['total_positives'] as int?) ?? 0,
      'total_critical_amr': (row['total_critical_amr'] as int?) ?? 0,
      'total_vials': (row['total_vials'] as int?) ?? 0,
    };
  }
}

// =============================================================================
// Riverpod Providers
// =============================================================================

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});
