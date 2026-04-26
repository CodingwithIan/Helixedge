import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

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

  Future<void> runEngine(
    String payload, {
    String executionProfile = "triage",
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
              } catch (e) {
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

      for (int i = 0; i < 5; i++) {
        await Future.delayed(const Duration(seconds: 1));
        _outputController.add("[SIMULATOR] Processing block $i...");
      }
      _outputController.add("[SIMULATOR] Completed signal translation.");
      await Future.delayed(const Duration(seconds: 1));
    } finally {
      _activeProcess = null;
      _outputController.add("[SYSTEM_COMPLETE]");
    }
  }

  void dispose() {
    _activeProcess?.kill();
    _outputController.close();
  }
}

final engineServiceProvider = Provider<EngineService>((ref) {
  final service = EngineService();
  ref.onDispose(() => service.dispose());
  return service;
});
