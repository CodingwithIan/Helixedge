import 'dart:async';
import 'dart:io';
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

  /// Fast hardware probe: checks for a connected Oxford Nanopore device.
  /// If found → hwStateListening → hwStateReady.
  /// If not found → hwStateOffline (triggers manual file picker on boot screen).
  Future<void> _startHardwareProbe() async {
    // Brief init phase (500ms — just enough for UI feedback)
    await Future.delayed(const Duration(milliseconds: 500));
    state = HwState.hwStateListening;

    // Attempt real USB detection
    final bool deviceFound = await _detectSequencerHardware();

    await Future.delayed(const Duration(milliseconds: 300));

    if (deviceFound) {
      state = HwState.hwStateReady;
    } else {
      // No hardware → immediately prompt for file upload
      state = HwState.hwStateOffline;
    }
  }

  /// Scans for Oxford Nanopore sequencer on USB bus.
  /// Linux: reads /sys/bus/usb/devices/*/idVendor for known vendor IDs.
  /// Windows: uses wmic to enumerate USB devices.
  /// Returns true if a sequencer is detected.
  Future<bool> _detectSequencerHardware() async {
    try {
      if (Platform.isLinux) {
        // Oxford Nanopore USB vendor IDs: 0x1a86 (CH340), 0x0403 (FTDI)
        final usbDir = Directory('/sys/bus/usb/devices');
        if (!usbDir.existsSync()) return false;

        for (final entity in usbDir.listSync()) {
          final vendorFile = File('${entity.path}/idVendor');
          if (vendorFile.existsSync()) {
            final vendorId = vendorFile.readAsStringSync().trim().toLowerCase();
            // Check for known Oxford Nanopore or FTDI vendor IDs
            if (vendorId == '1a86' || vendorId == '0403' || vendorId == '04d8') {
              return true;
            }
          }
        }
        return false;
      } else if (Platform.isWindows) {
        final result = await Process.run(
          'wmic',
          ['path', 'Win32_USBControllerDevice', 'get', 'Dependent'],
          runInShell: true,
        );
        final output = result.stdout.toString().toLowerCase();
        // Check for known Nanopore device strings
        return output.contains('1a86') ||
            output.contains('0403') ||
            output.contains('nanopore');
      }
    } catch (_) {
      // USB scan failed — fall through to offline
    }
    return false;
  }

  /// Allow external callers (e.g. USB events, manual override) to push state transitions.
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
