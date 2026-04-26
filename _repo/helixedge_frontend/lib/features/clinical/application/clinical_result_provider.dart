import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/mock_ipc_service.dart';

final clinicalResultProvider = Provider<AsyncValue<ClinicalResult>>((ref) {
  // Use a hardcoded patientId for the mock demo flow
  return ref.watch(clinicalResultStreamProvider('PT-9921'));
});
