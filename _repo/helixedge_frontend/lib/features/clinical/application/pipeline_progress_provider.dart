// SOFT-DELETED: This file is part of the legacy pipeline progress pipeline.
// It has been superseded by the OperationalTelemetry state machine
// in operational_telemetry_provider.dart.
//
// Retained for reference during backend IPC integration.
// Do not import from production screens.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/engine_service.dart';
import '../../global/application/ingestion_state_provider.dart';
import 'clinical_result_provider.dart';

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
    final payload =
        ingestionState.selectedPayload ??
        "data/raw_signal/FBA61650_90b40ed4_5cd9d70b_0.pod5";
    final profile = ingestionState.executionProfile == ExecutionProfile.triage
        ? "triage"
        : "lab";

    await engine.runEngine(payload, executionProfile: profile);
  }

  void reset() {
    state = PipelineStatus.readingSignal;
  }
}

final pipelineProgressProvider =
    NotifierProvider<PipelineNotifier, PipelineStatus>(
      () => PipelineNotifier(),
    );

final pipelineSubStatusProvider = Provider<String>((ref) {
  final result = ref.watch(clinicalResultProvider).value;
  return result?.statusMessage ?? "Initializing System...";
});
