import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';

enum PipelineStatus {
  readingSignal,
  translatingDna,
  scanningPathogens,
  evaluatingResistance,
  complete,
}

class PipelineNotifier extends Notifier<PipelineStatus> {
  Timer? _timer;

  @override
  PipelineStatus build() {
    return PipelineStatus.readingSignal;
  }

  void startPipeline() {
    state = PipelineStatus.readingSignal;
    _timer?.cancel();
    int tick = 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (tick == 0)
        state = PipelineStatus.translatingDna;
      else if (tick == 1)
        state = PipelineStatus.scanningPathogens;
      else if (tick == 2)
        state = PipelineStatus.evaluatingResistance;
      else if (tick == 3) {
        state = PipelineStatus.complete;
        timer.cancel();
      }
      tick++;
    });
  }

  void reset() {
    _timer?.cancel();
    state = PipelineStatus.readingSignal;
  }
}

final pipelineProgressProvider =
    NotifierProvider<PipelineNotifier, PipelineStatus>(
      () => PipelineNotifier(),
    );
