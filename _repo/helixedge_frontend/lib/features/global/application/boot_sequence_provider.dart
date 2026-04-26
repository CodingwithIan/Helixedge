import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum BootStep {
  initializing,
  rustDaemonActive,
  ggmlContextReady,
  sqliteConnected,
  complete,
}

class BootSequenceNotifier extends Notifier<BootStep> {
  @override
  BootStep build() {
    _startBootSequence();
    return BootStep.initializing;
  }

  Future<void> _startBootSequence() async {
    await Future.delayed(const Duration(seconds: 1));
    state = BootStep.rustDaemonActive;

    await Future.delayed(const Duration(seconds: 1));
    state = BootStep.ggmlContextReady;

    await Future.delayed(const Duration(seconds: 1));
    state = BootStep.sqliteConnected;

    await Future.delayed(const Duration(seconds: 1));
    state = BootStep.complete;
  }
}

final bootSequenceProvider = NotifierProvider<BootSequenceNotifier, BootStep>(
  () {
    return BootSequenceNotifier();
  },
);
