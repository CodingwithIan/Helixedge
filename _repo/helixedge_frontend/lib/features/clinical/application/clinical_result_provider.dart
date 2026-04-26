import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/engine_service.dart';
import '../../../shared/database_service.dart';

class ClinicalResultNotifier extends Notifier<AsyncValue<ClinicalResult>> {
  StreamSubscription? _subJSON;
  StreamSubscription? _subLogs;
  int _hits = 0;
  double _scoreAcc = 0;

  @override
  AsyncValue<ClinicalResult> build() {
    final engine = ref.watch(engineServiceProvider);

    // Subscribe to engine results
    _subJSON?.cancel();
    _subJSON = engine.clinicalResultStream.listen((
      Map<String, dynamic> jsonRow,
    ) {
      _hits++;
      _scoreAcc += (jsonRow['alignment_score'] as num? ?? 0.0);

      final pathogen = jsonRow['pathogen_identified'] as String? ?? 'Mpox';
      final amr = jsonRow['amr_resistance_profile'] as String? ?? 'Wildtype';

      final double confidence =
          (_scoreAcc / _hits) /
          1000.0; // Normalizing against arbitrary max score

      state = AsyncData(
        ClinicalResult(
          patientId: 'PT-9921',
          pathogenIdentified: '$_hits reads: $pathogen',
          amrResistanceProfiles: [amr],
          confidenceScore: confidence > 1.0 ? 1.0 : confidence,
          isComplete: true,
        ),
      );
    });

    _subLogs?.cancel();
    _subLogs = engine.outputStream.listen((log) {
      if (log.contains("[SYSTEM_COMPLETE]") && _hits == 0) {
        state = AsyncData(
          ClinicalResult(
            patientId: 'PT-9921',
            pathogenIdentified: 'None Detected',
            amrResistanceProfiles: [],
            confidenceScore: 1.0,
            isComplete: true,
          ),
        );
      }
    });

    // Provide initial state
    return AsyncData(
      ClinicalResult(
        patientId: 'PT-9921',
        pathogenIdentified: 'Analyzing Sequence...',
        amrResistanceProfiles: [],
        confidenceScore: 0.0,
      ),
    );
  }
}

final clinicalResultProvider =
    NotifierProvider<ClinicalResultNotifier, AsyncValue<ClinicalResult>>(() {
      return ClinicalResultNotifier();
    });
