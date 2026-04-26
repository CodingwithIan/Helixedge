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
  final String? statusMessage;
  final String? jsonPayload;

  ClinicalResult({
    required this.patientId,
    required this.pathogenIdentified,
    required this.amrResistanceProfiles,
    required this.confidenceScore,
    this.isComplete = false,
    this.statusMessage,
    this.jsonPayload,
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
      statusMessage: 'Reading /raw_signal/$patientId.pod5...',
    );

    await Future.delayed(const Duration(seconds: 2));

    double dropRate =
        12.4 + _random.nextDouble() * 5.0; // Simulate 12-17% drop rate
    yield ClinicalResult(
      patientId: patientId,
      pathogenIdentified: 'Analyzing...',
      amrResistanceProfiles: [],
      confidenceScore: 0.0,
      statusMessage:
          'K-mer filtering drop rate: ${dropRate.toStringAsFixed(1)}%',
    );

    await Future.delayed(const Duration(seconds: 3));

    final String mockJson =
        '''
{
  "patient_read_id": "$patientId",
  "pathogen_identified": "Mycobacterium tuberculosis",
  "alignment_score": 0.98,
  "amr_resistance_profile": ["Rifampicin Resistance Detected"]
}
''';

    yield ClinicalResult(
      patientId: patientId,
      pathogenIdentified: 'Mycobacterium tuberculosis',
      amrResistanceProfiles: ['Rifampicin Resistance Detected'],
      confidenceScore: 0.98,
      isComplete: true,
      statusMessage: 'Pipeline complete',
      jsonPayload: mockJson,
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
