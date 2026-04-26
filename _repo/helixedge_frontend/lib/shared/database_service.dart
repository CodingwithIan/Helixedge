import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TelemetryMetrics {
  final double cpuTemperature;
  final int memoryUsageMb;
  final double ssdIoThrouputMb;
  final bool isThrottling;

  TelemetryMetrics({
    required this.cpuTemperature,
    required this.memoryUsageMb,
    required this.ssdIoThrouputMb,
    required this.isThrottling,
  });
}

class ClinicalResult {
  final String patientId;
  final String pathogenIdentified;
  final List<String> amrResistanceProfiles;
  final double confidenceScore;
  final bool isComplete;
  final String? statusMessage;
  final String? jsonPayload;

  ClinicalResult({
    required this.patientId,
    required this.pathogenIdentified,
    required this.amrResistanceProfiles,
    required this.confidenceScore,
    this.isComplete = false,
    this.statusMessage,
    this.jsonPayload,
  });
}

class DatabaseService {
  Database? _db;

  Future<Database> _getDb() async {
    if (_db != null && _db!.isOpen) return _db!;
    sqfliteFfiInit();
    final databaseFactory = databaseFactoryFfi;

    // Fallback path in app dir
    final appDir = await getApplicationDocumentsDirectory();
    final String path = p.join(appDir.path, 'helixedge_state.db');

    _db = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS pipeline_status (
              id INTEGER PRIMARY KEY, 
              status_message TEXT, 
              is_complete INTEGER DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS clinical_results (
              id INTEGER PRIMARY KEY, 
              patient_id TEXT,
              json_payload TEXT, 
              pathogen_identified TEXT, 
              amr_profiles TEXT, 
              confidence_score REAL
            )
          ''');
          await db.execute('''
            CREATE TABLE IF NOT EXISTS telemetry (
              id INTEGER PRIMARY KEY, 
              cpu_temp REAL, 
              mem_usage INTEGER, 
              io_throughput REAL, 
              is_throttling INTEGER
            )
          ''');
        },
      ),
    );
    return _db!;
  }

  Stream<TelemetryMetrics> getTelemetryStream() async* {
    while (true) {
      await Future.delayed(const Duration(milliseconds: 500));
      try {
        final db = await _getDb();
        final results = await db.query(
          'telemetry',
          orderBy: 'id DESC',
          limit: 1,
        );
        if (results.isNotEmpty) {
          final row = results.first;
          yield TelemetryMetrics(
            cpuTemperature: (row['cpu_temp'] as num?)?.toDouble() ?? 0.0,
            memoryUsageMb: (row['mem_usage'] as int?) ?? 0,
            ssdIoThrouputMb: (row['io_throughput'] as num?)?.toDouble() ?? 0.0,
            isThrottling: ((row['is_throttling'] as int?) ?? 0) == 1,
          );
        } else {
          yield TelemetryMetrics(
            cpuTemperature: 40.0,
            memoryUsageMb: 1024,
            ssdIoThrouputMb: 0.0,
            isThrottling: false,
          );
        }
      } catch (e) {
        yield TelemetryMetrics(
          cpuTemperature: 40.0,
          memoryUsageMb: 1024,
          ssdIoThrouputMb: 0.0,
          isThrottling: false,
        );
      }
    }
  }

  Stream<ClinicalResult> getPipelineResultStream() async* {
    while (true) {
      await Future.delayed(const Duration(milliseconds: 500));
      try {
        final db = await _getDb();

        final pipelineResults = await db.query(
          'pipeline_status',
          orderBy: 'id DESC',
          limit: 1,
        );

        final clinicalResults = await db.query(
          'clinical_results',
          orderBy: 'id DESC',
          limit: 1,
        );

        bool isCompleteLocal = false;
        String? statusMsg;
        if (pipelineResults.isNotEmpty) {
          final pRow = pipelineResults.first;
          isCompleteLocal = ((pRow['is_complete'] as int?) ?? 0) == 1;
          statusMsg = pRow['status_message'] as String?;
        }

        if (clinicalResults.isNotEmpty) {
          final row = clinicalResults.first;

          final String rawAmr = (row['amr_profiles'] as String?) ?? '';
          final List<String> amrList = rawAmr.isEmpty ? [] : rawAmr.split(',');

          yield ClinicalResult(
            patientId: (row['patient_id'] as String?) ?? 'UNKNOWN',
            pathogenIdentified:
                (row['pathogen_identified'] as String?) ?? 'Analyzing...',
            amrResistanceProfiles: amrList,
            confidenceScore:
                (row['confidence_score'] as num?)?.toDouble() ?? 0.0,
            isComplete: isCompleteLocal,
            statusMessage: statusMsg,
            jsonPayload: row['json_payload'] as String?,
          );
        } else {
          yield ClinicalResult(
            patientId: 'PT-9921',
            pathogenIdentified: 'Pending...',
            amrResistanceProfiles: [],
            confidenceScore: 0.0,
            isComplete: isCompleteLocal,
            statusMessage: statusMsg ?? 'Waiting for computation engine...',
          );
        }
      } catch (e) {
        yield ClinicalResult(
          patientId: 'PT-9921',
          pathogenIdentified: 'Error...',
          amrResistanceProfiles: [],
          confidenceScore: 0.0,
          isComplete: false,
          statusMessage: 'Database connection error',
        );
      }
    }
  }
}

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

final telemetryStreamProvider = StreamProvider<TelemetryMetrics>((ref) {
  final service = ref.watch(databaseServiceProvider);
  return service.getTelemetryStream();
});

final clinicalResultProvider = StreamProvider<ClinicalResult>((ref) {
  final service = ref.watch(databaseServiceProvider);
  return service.getPipelineResultStream();
});
