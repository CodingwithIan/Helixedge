import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SyncStage { idle, handshake, encrypting, uploading, verifying, complete }

class SyncState {
  final SyncStage currentStage;
  final List<String> pendingReports;

  const SyncState({
    this.currentStage = SyncStage.idle,
    this.pendingReports = const ['Epi_Report_PT-9921', 'Epi_Report_PT-9922'],
  });

  SyncState copyWith({SyncStage? currentStage, List<String>? pendingReports}) {
    return SyncState(
      currentStage: currentStage ?? this.currentStage,
      pendingReports: pendingReports ?? this.pendingReports,
    );
  }
}

class SyncNotifier extends Notifier<SyncState> {
  @override
  SyncState build() => const SyncState();

  Future<void> establishUplink() async {
    state = state.copyWith(currentStage: SyncStage.handshake);
    await Future.delayed(const Duration(seconds: 1));

    state = state.copyWith(currentStage: SyncStage.encrypting);
    await Future.delayed(const Duration(seconds: 1));

    state = state.copyWith(currentStage: SyncStage.uploading);
    await Future.delayed(const Duration(seconds: 2));

    state = state.copyWith(currentStage: SyncStage.verifying);
    await Future.delayed(const Duration(seconds: 1));

    state = state.copyWith(
      currentStage: SyncStage.complete,
      pendingReports: [],
    );
  }

  void clearQueue() {
    state = state.copyWith(pendingReports: []);
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(
  () => SyncNotifier(),
);
