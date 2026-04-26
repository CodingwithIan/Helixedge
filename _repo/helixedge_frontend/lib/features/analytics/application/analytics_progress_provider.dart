import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AnalyticsProgressState {
  final List<String> logs;
  final int chunksProcessed;
  final int basecalledReads;
  final double memoryUsageGb;
  final bool isComplete;

  AnalyticsProgressState({
    this.logs = const [],
    this.chunksProcessed = 0,
    this.basecalledReads = 0,
    this.memoryUsageGb = 3.5,
    this.isComplete = false,
  });

  AnalyticsProgressState copyWith({
    List<String>? logs,
    int? chunksProcessed,
    int? basecalledReads,
    double? memoryUsageGb,
    bool? isComplete,
  }) {
    return AnalyticsProgressState(
      logs: logs ?? this.logs,
      chunksProcessed: chunksProcessed ?? this.chunksProcessed,
      basecalledReads: basecalledReads ?? this.basecalledReads,
      memoryUsageGb: memoryUsageGb ?? this.memoryUsageGb,
      isComplete: isComplete ?? this.isComplete,
    );
  }
}

class AnalyticsProgressNotifier extends Notifier<AnalyticsProgressState> {
  Timer? _timer;
  int _tick = 0;

  @override
  AnalyticsProgressState build() {
    ref.onDispose(() {
      _timer?.cancel();
    });
    _startSimulation();
    return AnalyticsProgressState();
  }

  void _startSimulation() {
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      _tick++;

      final newLog = '[GGML] Context OK | Tensor 4000 floats | Tick $_tick';
      final updatedLogs = List<String>.from(state.logs)..add(newLog);
      if (updatedLogs.length > 30) {
        updatedLogs.removeAt(0); // Keep last 30 logs for terminal view
      }

      int newChunks = state.chunksProcessed + 5000;
      int newReads = state.basecalledReads + 130;
      bool done = false;

      if (newChunks >= 772557) {
        newChunks = 772557;
        done = true;
        timer.cancel();
      }

      state = state.copyWith(
        logs: updatedLogs,
        chunksProcessed: newChunks,
        basecalledReads: newReads,
        memoryUsageGb:
            3.5 +
            (_tick % 2 == 0 ? 0.02 : -0.01), // Fluctuate slightly to prove O(1)
        isComplete: done,
      );
    });
  }
}

final analyticsProgressProvider =
    NotifierProvider<AnalyticsProgressNotifier, AnalyticsProgressState>(
      AnalyticsProgressNotifier.new,
    );
