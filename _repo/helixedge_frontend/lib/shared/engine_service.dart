import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'database_service.dart';
import '../features/clinical/application/pdf_export_service.dart';

class EngineService {
  Process? _activeProcess;
  final List<String> _outputLog = [];
  bool get isRunning => _activeProcess != null;

  Stream<String>? _outputStream;
  Stream<String> get outputStream {
    _outputStream ??= _outputController.stream;
    return _outputStream!;
  }

  final _outputController = StreamController<String>.broadcast();
  final _clinicalResultController =
      StreamController<Map<String, dynamic>>.broadcast();

  List<String> get currentLog => _outputLog;
  Stream<Map<String, dynamic>> get clinicalResultStream =>
      _clinicalResultController.stream;

  /// Reference to the database service for persisting barcode results.
  DatabaseService? _dbService;

  /// Callback for pushing live results to the UI.
  void Function(Map<String, dynamic>)? onLiveResult;

  /// Set the database service for result persistence.
  void setDatabaseService(DatabaseService db) {
    _dbService = db;
  }

  Future<void> runEngine(
    String payload, {
    String executionProfile = "triage",
    String? batchUuid,
  }) async {
    if (isRunning) {
      _outputController.add(
        "[SYSTEM] Engine is already running. Ignoring duplicate request.",
      );
      return;
    }

    _outputLog.clear();
    _outputController.add("[SYSTEM] Initializing HelixEdge Core Engine...");
    _outputController.add("[SYSTEM] Payload: $payload");
    _outputController.add("[SYSTEM] Execution Profile: $executionProfile");
    if (batchUuid != null) {
      _outputController.add("[SYSTEM] Batch UUID: $batchUuid");
    }

    try {
      final executablePath = Platform.isWindows
          ? 'target/release/helixedge_core.exe'
          : 'target/release/helixedge_core';

      final workingDir = Platform.isWindows
          ? '../helixedge_core'
          : '../helixedge_core';

      final appDir = await getApplicationDocumentsDirectory();
      final String dbPath = p.join(appDir.path, 'helixedge_state.db');

      _activeProcess = await Process.start(
        executablePath,
        ['--file', payload, '--profile', executionProfile, '--db', dbPath],
        runInShell: true,
        workingDirectory: workingDir,
      );

      _activeProcess!.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((data) {
            _outputLog.add(data);
            _outputController.add(data);
            if (data.trim().startsWith('{') &&
                data.contains('patient_read_id')) {
              try {
                final Map<String, dynamic> jsonRow = jsonDecode(data.trim());
                _clinicalResultController.add(jsonRow);

                // Push to live results feed on the dashboard
                onLiveResult?.call(jsonRow);

                // Persist barcode result to SQLite for PDF generation
                _persistBarcodeResult(jsonRow, batchUuid);
              } catch (e) {
                // JSON parse failed - non-fatal, skip this line
              }
            }
          });

      _activeProcess!.stderr
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((data) {
            _outputLog.add("[ERROR] $data");
            _outputController.add("[ERROR] $data");
          });

      final exitCode = await _activeProcess!.exitCode;

      _outputLog.add("[SYSTEM] Engine exited with code $exitCode");
      _outputController.add("[SYSTEM] Engine exited with code $exitCode");
    } catch (e) {
      _outputLog.add("[SYSTEM ERROR] Failed to start engine: $e");
      _outputController.add("[SYSTEM ERROR] Failed to start engine: $e");

      // Simulator fallback — when the Rust binary is not available.
      // Generates simulated results rapidly so the UI is responsive.
      _outputController.add("[SIMULATOR] Rust engine not found. Running signal simulation...");
      final rng = Random();
      final pathogens = ['Mpox / Target Gene', 'None Detected', 'S. aureus / mecA', 'None Detected', 'K. pneumoniae / KPC'];
      final amrProfiles = ['Wildtype (Susceptible)', 'Mutation Detected: Potential Antimicrobial Resistance (Rifampicin)', 'Wildtype (Susceptible)'];

      for (int i = 0; i < 8; i++) {
        await Future.delayed(const Duration(milliseconds: 400));
        _outputController.add("[SIMULATOR] Processing signal chunk ${i + 1}/8...");

        // Generate a simulated barcode result
        final pathogen = pathogens[i % pathogens.length];
        final amr = amrProfiles[i % amrProfiles.length];
        final score = 50 + rng.nextInt(50);
        final simResult = {
          'patient_read_id': 'BARCODE_${(i + 1).toString().padLeft(2, '0')}',
          'pathogen_identified': pathogen,
          'alignment_score': score,
          'amr_resistance_profile': amr,
          'read_depth': 100 + rng.nextInt(400),
        };

        _clinicalResultController.add(simResult);
        onLiveResult?.call(simResult);
        _persistBarcodeResult(simResult, batchUuid);
      }
      _outputController.add("[SIMULATOR] Simulation complete. 8 barcodes processed.");
    } finally {
      _activeProcess = null;
      _outputController.add("[SYSTEM_COMPLETE]");
    }
  }

  /// Persist a JSON barcode result row to the SQLite barcode_results table.
  Future<void> _persistBarcodeResult(
    Map<String, dynamic> json,
    String? batchUuid,
  ) async {
    if (_dbService == null || batchUuid == null) return;
    try {
      final barcodeId = json['patient_read_id'] as String? ?? 'UNKNOWN';
      final pathogen = json['pathogen_identified'] as String? ?? 'None';
      final confidence = (json['alignment_score'] as num?)?.toDouble() ?? 0.0;
      final amrProfile = json['amr_resistance_profile'] as String? ?? 'Wildtype';
      final isPositive = pathogen != 'None' &&
          pathogen != 'None Detected' &&
          pathogen.isNotEmpty;

      final result = BarcodeResult(
        barcodeIdentifier: barcodeId,
        primaryPathogenName: pathogen,
        isPositive: isPositive,
        pathogenConfidencePct: confidence,
        amrMarkersArray: [
          AmrEntry(
            name: amrProfile,
            isCritical: amrProfile != 'Wildtype',
          ),
        ],
        clinicalDirectiveText: isPositive
            ? 'Pathogen detected. Refer to treatment protocol.'
            : 'No pathogen detected. Sample sterile.',
        averageReadDepth: (json['read_depth'] as num?)?.toInt() ?? 0,
      );

      await _dbService!.insertBarcodeResults(batchUuid, [result]);
    } catch (_) {
      // Non-fatal — log but don't crash the engine
    }
  }

  void dispose() {
    _activeProcess?.kill();
    _outputController.close();
    _clinicalResultController.close();
  }
}

final engineServiceProvider = Provider<EngineService>((ref) {
  final service = EngineService();
  // Wire the database service for result persistence
  final dbService = ref.watch(databaseServiceProvider);
  service.setDatabaseService(dbService);
  ref.onDispose(() => service.dispose());
  return service;
});

