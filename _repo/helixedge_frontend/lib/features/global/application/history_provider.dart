import 'package:flutter_riverpod/flutter_riverpod.dart';

class RunRecord {
  final String date;
  final String sampleId;
  final String pathogen;
  final String status; // Healthy, Pending, Critical

  RunRecord({
    required this.date,
    required this.sampleId,
    required this.pathogen,
    required this.status,
  });
}

class HistoryNotifier extends Notifier<List<RunRecord>> {
  @override
  List<RunRecord> build() {
    return [
      RunRecord(
        date: '2023-10-27 14:22:01',
        sampleId: '#GX-99210-B',
        pathogen: 'None Detected',
        status: 'Healthy',
      ),
      RunRecord(
        date: '2023-10-27 13:05:15',
        sampleId: '#GX-99209-A',
        pathogen: 'Scanning...',
        status: 'Pending',
      ),
      RunRecord(
        date: '2023-10-27 11:45:33',
        sampleId: '#GX-99208-F',
        pathogen: 'Mpox Virus (Wildtype)',
        status: 'Critical',
      ),
    ];
  }
}

final historyProvider = NotifierProvider<HistoryNotifier, List<RunRecord>>(
  () => HistoryNotifier(),
);
