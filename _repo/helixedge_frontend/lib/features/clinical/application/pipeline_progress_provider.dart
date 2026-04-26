import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/database_service.dart';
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
  @override
  PipelineStatus build() {
    ref.listen<AsyncValue<ClinicalResult>>(clinicalResultProvider, (
      previous,
      next,
    ) {
      if (state == PipelineStatus.readingSignal ||
          state == PipelineStatus.complete) {
        // Only progress if we are in an intermediate state, depending on how this is designed.
        // Actually, let's just trace forward.
      }

      final result = next.value;
      if (result == null) return;

      if (result.isComplete) {
        state = PipelineStatus.complete;
      } else if (result.statusMessage != null) {
        final msg = result.statusMessage!;
        if (msg.contains("translating") || msg.contains("GGML")) {
          state = PipelineStatus.translatingDna;
        } else if (msg.contains("scanning") || msg.contains("aligned")) {
          state = PipelineStatus.scanningPathogens;
        } else if (msg.contains("evaluating") ||
            msg.contains("telemetry") ||
            (result.pathogenIdentified != 'Pending...' &&
                result.pathogenIdentified != 'Analyzing...')) {
          state = PipelineStatus.evaluatingResistance;
        }
      }
    });

    return PipelineStatus.readingSignal;
  }

  void startPipeline() async {
    final engine = ref.read(engineServiceProvider);
    if (engine.isRunning) return;

    state = PipelineStatus.readingSignal;

    final ingestionState = ref.read(ingestionStateProvider);
    final payload = ingestionState.selectedPayload ?? "unknown.pod5";

    await engine.runEngine(payload);
  }

  void reset() {
    state = PipelineStatus.readingSignal;
  }
}

final pipelineProgressProvider =
    NotifierProvider<PipelineNotifier, PipelineStatus>(
      () => PipelineNotifier(),
    );
