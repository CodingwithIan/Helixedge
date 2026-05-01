import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---------------------------------------------------------------------------
// Legacy boot step enum — preserved for backward compatibility.
// ---------------------------------------------------------------------------
enum BootStep {
  initializing,
  rustDaemonActive,
  ggmlContextReady,
  sqliteConnected,
  complete,
}

// ---------------------------------------------------------------------------
// Hardware Telemetry State Machine (Clinical Information Architecture)
// ---------------------------------------------------------------------------
enum HwState {
  /// Hardware Initialization: Probing Device Parameters (Blocks UI)
  hwStateInitializing,

  /// Port Listening: Awaiting Flow Cell Insertion (Blocks UI)
  hwStateListening,

  /// Hardware Connected: Sequencer Active and Ready (Unlocks Start)
  hwStateReady,

  /// Sequencing Active: Data Acquisition in Progress (Routes to Dashboard)
  hwStateActive,

  /// Hardware Error: Script Termination (Prompts power cycle)
  hwStateError,

  /// Connection Error: Insufficient USB Bandwidth (Hard system lock)
  hwStateBandwidth,

  /// Sequencer Offline: Hardware Disconnected (Triggers manual override)
  hwStateOffline,

  /// Run Completed: Sequencing Terminated Successfully (Triggers auto-print)
  hwStateCompleted,
}

// ---------------------------------------------------------------------------
// UI string bindings for each HwState
// ---------------------------------------------------------------------------
class HwStateInfo {
  final String label;
  final bool blocksUi;
  final bool unlocksStart;
  final bool routesToDashboard;
  final bool promptsPowerCycle;
  final bool hardSystemLock;
  final bool triggersManualOverride;

  const HwStateInfo({
    required this.label,
    this.blocksUi = false,
    this.unlocksStart = false,
    this.routesToDashboard = false,
    this.promptsPowerCycle = false,
    this.hardSystemLock = false,
    this.triggersManualOverride = false,
  });
}

const Map<HwState, HwStateInfo> hwStateInfoMap = {
  HwState.hwStateInitializing: HwStateInfo(
    label: 'Hardware Initialization: Probing Device Parameters',
    blocksUi: true,
  ),
  HwState.hwStateListening: HwStateInfo(
    label: 'Port Listening: Awaiting Flow Cell Insertion',
    blocksUi: true,
  ),
  HwState.hwStateReady: HwStateInfo(
    label: 'Hardware Connected: Sequencer Active and Ready',
    unlocksStart: true,
  ),
  HwState.hwStateActive: HwStateInfo(
    label: 'Sequencing Active: Data Acquisition in Progress',
    routesToDashboard: true,
  ),
  HwState.hwStateError: HwStateInfo(
    label: 'Hardware Error: Script Termination',
    promptsPowerCycle: true,
  ),
  HwState.hwStateBandwidth: HwStateInfo(
    label: 'Connection Error: Insufficient USB Bandwidth',
    hardSystemLock: true,
  ),
  HwState.hwStateOffline: HwStateInfo(
    label: 'Sequencer Offline: Hardware Disconnected',
    triggersManualOverride: true,
  ),
  HwState.hwStateCompleted: HwStateInfo(
    label: 'Run Completed: Sequencing Terminated Successfully',
  ),
};

// ---------------------------------------------------------------------------
// Hardware Telemetry Notifier
// ---------------------------------------------------------------------------
class HardwareTelemetryNotifier extends Notifier<HwState> {
  @override
  HwState build() {
    _startHardwareProbe();
    return HwState.hwStateInitializing;
  }

  /// Simulates the hardware probe lifecycle.
  /// In production this would listen to a serial/USB stream from the sequencer.
  Future<void> _startHardwareProbe() async {
    // Phase 1: Probing device parameters
    await Future.delayed(const Duration(seconds: 2));
    state = HwState.hwStateListening;

    // Phase 2: Awaiting flow cell insertion
    await Future.delayed(const Duration(seconds: 2));
    state = HwState.hwStateReady;
  }

  /// Allow external callers (e.g. USB events) to push state transitions.
  void setHwState(HwState newState) {
    state = newState;
  }
}

final hardwareTelemetryProvider =
    NotifierProvider<HardwareTelemetryNotifier, HwState>(() {
  return HardwareTelemetryNotifier();
});

// ---------------------------------------------------------------------------
// Legacy Boot Sequence Notifier — kept for any downstream consumers.
// ---------------------------------------------------------------------------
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
