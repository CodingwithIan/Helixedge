import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/database_service.dart';

// ---------------------------------------------------------------------------
// Batch Run Record — SQLite schema mapping per newdoc.md Section 5.1
//
// Field identifiers aligned to spec:
//   run_timestamp, batch_uuid_short, total_barcodes_found,
//   total_pathogens_flagged, amr_alert_count, run_mode,
//   run_completion_state
// ---------------------------------------------------------------------------
class BatchRunRecord {
  /// run_timestamp — Integer (UNIX Epoch), primary chronological sort metric.
  final int runTimestamp;

  /// batch_uuid_short — String, truncated UUID (e.g. "UUID-a8f4...").
  final String batchUuidShort;

  /// Full batch UUID for PDF reprinting and CRAM export.
  final String batchUuidFull;

  /// total_barcodes_found — Integer, viable multiplexed samples in the run.
  final int totalBarcodesFound;

  /// Total samples evaluated (denominator for positives ratio).
  final int totalSamples;

  /// total_pathogens_flagged — Integer, rendered as "X/Y" ratio.
  final int totalPathogensFlagged;

  /// amr_alert_count — Integer, rendered as "X Critical" in crimson if > 0.
  final int amrAlertCount;

  /// run_mode — String, "Triage" or "Lab".
  final String runMode;

  /// run_completion_state — String,
  /// "Completed", "Manual Override", or "Thermally Terminated".
  final String runCompletionState;

  /// clinic_origin_id for PDF re-generation.
  final String clinicOriginId;

  /// operator_id for PDF re-generation.
  final String operatorId;

  /// timestamp_start — ISO 8601 (for PDF metadata).
  final String? timestampStart;

  /// timestamp_end — ISO 8601 (for PDF metadata).
  final String? timestampEnd;

  /// execution_mode_string — full spec text for PDF.
  final String? executionModeString;

  /// software_version — for PDF metadata.
  final String? softwareVersion;

  /// device_serial_number — for PDF metadata.
  final String? deviceSerialNumber;

  const BatchRunRecord({
    required this.runTimestamp,
    required this.batchUuidShort,
    required this.batchUuidFull,
    required this.totalBarcodesFound,
    required this.totalSamples,
    required this.totalPathogensFlagged,
    required this.amrAlertCount,
    required this.runMode,
    required this.runCompletionState,
    required this.clinicOriginId,
    required this.operatorId,
    this.timestampStart,
    this.timestampEnd,
    this.executionModeString,
    this.softwareVersion,
    this.deviceSerialNumber,
  });
}

// ---------------------------------------------------------------------------
// History Ledger State — wraps records + aggregate stats
// ---------------------------------------------------------------------------
class HistoryLedgerState {
  final List<BatchRunRecord> records;
  final Map<String, int> stats;
  final bool isLoading;

  const HistoryLedgerState({
    this.records = const [],
    this.stats = const {
      'total_runs': 0,
      'total_positives': 0,
      'total_critical_amr': 0,
      'total_vials': 0,
    },
    this.isLoading = true,
  });

  HistoryLedgerState copyWith({
    List<BatchRunRecord>? records,
    Map<String, int>? stats,
    bool? isLoading,
  }) {
    return HistoryLedgerState(
      records: records ?? this.records,
      stats: stats ?? this.stats,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ---------------------------------------------------------------------------
// History Ledger Notifier — reads/writes from SQLite
// ---------------------------------------------------------------------------
class HistoryLedgerNotifier extends Notifier<HistoryLedgerState> {
  @override
  HistoryLedgerState build() {
    // Trigger async load on first build
    _loadFromDatabase();
    return const HistoryLedgerState(isLoading: true);
  }

  Future<void> _loadFromDatabase() async {
    try {
      final dbService = ref.read(databaseServiceProvider);
      final records = await dbService.getAllBatchRuns();
      final stats = await dbService.getAggregateStats();
      state = HistoryLedgerState(
        records: records,
        stats: stats,
        isLoading: false,
      );
    } catch (e) {
      // If DB fails, show empty state
      state = const HistoryLedgerState(
        records: [],
        isLoading: false,
      );
    }
  }

  /// Reload records from the database.
  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    await _loadFromDatabase();
  }

  /// Append a new completed run to the ledger and persist to SQLite.
  Future<void> addRecord(BatchRunRecord record) async {
    try {
      final dbService = ref.read(databaseServiceProvider);
      await dbService.insertBatchRun(record);
      // Refresh from DB to stay in sync
      await _loadFromDatabase();
    } catch (e) {
      // Fallback: add to state directly if DB write fails
      state = state.copyWith(
        records: [record, ...state.records],
      );
    }
  }

  /// Delete a batch run record.
  Future<void> deleteRecord(String batchUuid) async {
    try {
      final dbService = ref.read(databaseServiceProvider);
      await dbService.deleteBatchRun(batchUuid);
      await _loadFromDatabase();
    } catch (_) {}
  }

  /// Sort records by run_timestamp.
  void sortByDate({bool ascending = false}) {
    final sorted = [...state.records];
    sorted.sort((a, b) => ascending
        ? a.runTimestamp.compareTo(b.runTimestamp)
        : b.runTimestamp.compareTo(a.runTimestamp));
    state = state.copyWith(records: sorted);
  }
}

final historyLedgerProvider =
    NotifierProvider<HistoryLedgerNotifier, HistoryLedgerState>(() {
  return HistoryLedgerNotifier();
});
