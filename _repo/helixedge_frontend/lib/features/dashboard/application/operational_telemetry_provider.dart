import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ---------------------------------------------------------------------------
// DIRECTIVE 1: Pre-Run Ingestion Form State (The Blind Run)
// ---------------------------------------------------------------------------

class PreRunIngestionState {
  final String clinicOriginId;
  final String operatorId;
  final int multiplexCount;
  final String? batchUuid;

  const PreRunIngestionState({
    this.clinicOriginId = '',
    this.operatorId = '',
    this.multiplexCount = 1,
    this.batchUuid,
  });

  PreRunIngestionState copyWith({
    String? clinicOriginId,
    String? operatorId,
    int? multiplexCount,
    String? batchUuid,
  }) {
    return PreRunIngestionState(
      clinicOriginId: clinicOriginId ?? this.clinicOriginId,
      operatorId: operatorId ?? this.operatorId,
      multiplexCount: multiplexCount ?? this.multiplexCount,
      batchUuid: batchUuid ?? this.batchUuid,
    );
  }

  /// Validation: all required fields filled with length constraints.
  bool get isValid =>
      clinicOriginId.isNotEmpty &&
      clinicOriginId.length <= 50 &&
      operatorId.isNotEmpty &&
      operatorId.length <= 20 &&
      multiplexCount >= 1 &&
      multiplexCount <= 24;
}

class PreRunIngestionNotifier extends Notifier<PreRunIngestionState> {
  @override
  PreRunIngestionState build() => const PreRunIngestionState();

  void setClinicOriginId(String value) {
    state = state.copyWith(clinicOriginId: value);
  }

  void setOperatorId(String value) {
    state = state.copyWith(operatorId: value);
  }

  void setMultiplexCount(int value) {
    state = state.copyWith(multiplexCount: value.clamp(1, 24));
  }

  /// Generate a UUID v4 and persist it in state when the run is initiated.
  void initiateRun() {
    state = state.copyWith(batchUuid: _generateUuidV4());
  }
}

final preRunIngestionProvider =
    NotifierProvider<PreRunIngestionNotifier, PreRunIngestionState>(() {
  return PreRunIngestionNotifier();
});

// ---------------------------------------------------------------------------
// DIRECTIVE 2: Operational & Hardware Telemetry (Active Queue)
//
// Variable identifiers aligned to newdoc.md Data Dictionary:
//   Section 3.2.1 — time_elapsed, chunks_processed, reads_per_minute,
//                    translocation_speed
//   Section 3.2.2 — cpu_core_temperature, thermal_throttle_state,
//                    ram_allocation_active, zram_swap_utilization,
//                    ssd_cache_remaining
// ---------------------------------------------------------------------------

class OperationalTelemetry {
  /// time_elapsed — String (HH:MM:SS)
  final Duration timeElapsed;

  /// chunks_processed — Integer
  final int chunksProcessed;

  /// reads_per_minute — Float
  final double readsPerMinute;

  /// translocation_speed — Float (bases/second)
  final double translocationSpeed;

  /// cpu_core_temperature — Integer (°C)
  final int cpuCoreTemperature;

  /// thermal_throttle_state — Boolean / String
  final bool thermalThrottleState;

  /// ram_allocation_active — Float (GB), hard cap 2.5GB
  final double ramAllocationActiveGb;

  /// zram_swap_utilization — Float (MB)
  final double zramSwapUtilizationMb;

  /// ssd_cache_remaining — Float (GB)
  final double ssdCacheRemainingGb;

  const OperationalTelemetry({
    this.timeElapsed = Duration.zero,
    this.chunksProcessed = 0,
    this.readsPerMinute = 0.0,
    this.translocationSpeed = 0.0,
    this.cpuCoreTemperature = 0,
    this.thermalThrottleState = false,
    this.ramAllocationActiveGb = 0.0,
    this.zramSwapUtilizationMb = 0.0,
    this.ssdCacheRemainingGb = 0.0,
  });

  /// CPU Junction Temperature thermal threshold (spec: ≥ 85°C).
  static const int thermalWarningThreshold = 85;

  /// Engine memory hard visual cap (spec: 2.5GB).
  static const double memoryCapGb = 2.5;

  bool get isCpuOverheating =>
      cpuCoreTemperature >= thermalWarningThreshold;
}

class OperationalTelemetryNotifier extends Notifier<OperationalTelemetry> {
  Timer? _timer;
  final Random _rng = Random();

  @override
  OperationalTelemetry build() {
    // Start a simulated telemetry stream.
    // In production, this would listen to the IPC stream from the Rust backend.
    _startSimulatedStream();
    ref.onDispose(() => _timer?.cancel());
    return const OperationalTelemetry();
  }

  void _startSimulatedStream() {
    int elapsedSeconds = 0;
    int totalChunks = 0;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      elapsedSeconds++;
      totalChunks += 5 + _rng.nextInt(15);

      final cpuTemp = 55 + _rng.nextInt(35); // 55-89 range
      final thermalActive = cpuTemp >= 85;
      final memFootprint = 0.4 + (_rng.nextDouble() * 2.0); // 0.4–2.4 GB
      final ramBuffer = 50.0 + (_rng.nextDouble() * 200.0); // 50–250 MB
      final ssdRemaining = 100.0 - (elapsedSeconds * 0.01); // Slowly decreasing

      state = OperationalTelemetry(
        timeElapsed: Duration(seconds: elapsedSeconds),
        chunksProcessed: totalChunks,
        readsPerMinute: (totalChunks / (elapsedSeconds / 60.0)),
        translocationSpeed: 250.0 + (_rng.nextDouble() * 200.0),
        cpuCoreTemperature: cpuTemp,
        thermalThrottleState: thermalActive,
        ramAllocationActiveGb: memFootprint,
        zramSwapUtilizationMb: ramBuffer,
        ssdCacheRemainingGb: ssdRemaining.clamp(0.0, 200.0),
      );
    });
  }

  /// Allow external state pushes (e.g. from a real IPC stream).
  void updateTelemetry(OperationalTelemetry metrics) {
    state = metrics;
  }
}

final operationalTelemetryProvider =
    NotifierProvider<OperationalTelemetryNotifier, OperationalTelemetry>(() {
  return OperationalTelemetryNotifier();
});

// ---------------------------------------------------------------------------
// UUID v4 generator (no external dependency)
// ---------------------------------------------------------------------------
String _generateUuidV4() {
  final rng = Random.secure();
  final bytes = List<int>.generate(16, (_) => rng.nextInt(256));

  // Set version (4) and variant (10xx)
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;

  String hex(int byte) => byte.toRadixString(16).padLeft(2, '0');

  return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
      '${hex(bytes[4])}${hex(bytes[5])}-'
      '${hex(bytes[6])}${hex(bytes[7])}-'
      '${hex(bytes[8])}${hex(bytes[9])}-'
      '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}${hex(bytes[14])}${hex(bytes[15])}';
}
