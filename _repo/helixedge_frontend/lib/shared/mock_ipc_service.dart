import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TelemetryMetrics {
  final double cpuTemperature;
  final int memoryUsageMb;
  final double ssdIoThrouputMb;
  final bool isThrottling;

  TelemetryMetrics({
    required this.cpuTemperature,
    required this.memoryUsageMb,
    required this.ssdIoThrouputMb,
    required this.isThrottling,
  });
}

class ClinicalResult {
  final String patientId;
  final String pathogenIdentified;
  final List<String> amrResistanceProfiles;
  final double confidenceScore;
  final bool isComplete;

  ClinicalResult({
    required this.patientId,
    required this.pathogenIdentified,
    required this.amrResistanceProfiles,
    required this.confidenceScore,
    this.isComplete = false,
  });
}

class MockIpcService {
  final _random = Random();

  Stream<TelemetryMetrics> getTelemetryStream() async* {
    while (true) {
      await Future.delayed(const Duration(seconds: 1));
      double temp = 60.0 + _random.nextDouble() * 20.0;
      int mem = 350 + _random.nextInt(100);
      double io = _random.nextDouble() * 50.0;

      yield TelemetryMetrics(
        cpuTemperature: temp,
        memoryUsageMb: mem,
        ssdIoThrouputMb: io,
        isThrottling: temp > 75.0,
      );
    }
  }

  Stream<ClinicalResult> getPipelineResultStream(String patientId) async* {
    yield ClinicalResult(
      patientId: patientId,
      pathogenIdentified: 'Analyzing...',
      amrResistanceProfiles: [],
      confidenceScore: 0.0,
    );

    await Future.delayed(const Duration(seconds: 5));

    yield ClinicalResult(
      patientId: patientId,
      pathogenIdentified: 'Mycobacterium tuberculosis',
      amrResistanceProfiles: ['Rifampicin Resistance Detected'],
      confidenceScore: 0.98,
      isComplete: true,
    );
  }
}

final mockIpcServiceProvider = Provider<MockIpcService>((ref) {
  return MockIpcService();
});

final telemetryStreamProvider = StreamProvider<TelemetryMetrics>((ref) {
  final service = ref.watch(mockIpcServiceProvider);
  return service.getTelemetryStream();
});

final clinicalResultStreamProvider =
    StreamProvider.family<ClinicalResult, String>((ref, patientId) {
      final service = ref.watch(mockIpcServiceProvider);
      return service.getPipelineResultStream(patientId);
    });
