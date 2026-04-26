import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/engine_service.dart';
import '../../global/application/ingestion_state_provider.dart';

enum PipelineStatus {
  readingSignal,
  translatingDna,
  scanningPathogens,
  evaluatingResistance,
  complete,
}

class PipelineNotifier extends Notifier<PipelineStatus> {
  StreamSubscription? _logSub;

  @override
  PipelineStatus build() {
    return PipelineStatus.readingSignal;
  }

  void startPipeline() async {
    final engine = ref.read(engineServiceProvider);
    if (engine.isRunning) return;

    state = PipelineStatus.readingSignal;
    final payload =
        ref.read(ingestionStateProvider).selectedPayload ?? "unknown.pod5";

    _logSub?.cancel();
    _logSub = engine.outputStream.listen((log) {
      if (log.contains("[SYSTEM_COMPLETE]")) {
        state = PipelineStatus.complete;
      } else if (log.contains("[GGML] Loaded models")) {
        state = PipelineStatus.translatingDna;
      } else if (log.contains("[GGML] First decode") ||
          log.contains("aligned_query")) {
        state = PipelineStatus.scanningPathogens;
      } else if (log.contains("Pipeline Telemetry")) {
        state = PipelineStatus.evaluatingResistance;
      }
    });

    await engine.runEngine(payload);
  }

  void reset() {
    _logSub?.cancel();
    state = PipelineStatus.readingSignal;
  }
}

final pipelineProgressProvider =
    NotifierProvider<PipelineNotifier, PipelineStatus>(
      () => PipelineNotifier(),
    );
