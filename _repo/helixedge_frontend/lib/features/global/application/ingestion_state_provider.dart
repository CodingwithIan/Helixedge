import 'package:flutter_riverpod/flutter_riverpod.dart';

enum OperationMode { clinical, analytics }

enum ExecutionProfile { triage, lab }

class IngestionState {
  final String? selectedPayload;
  final OperationMode selectedMode;
  final ExecutionProfile executionProfile;

  const IngestionState({
    this.selectedPayload,
    this.selectedMode = OperationMode.clinical,
    this.executionProfile = ExecutionProfile.triage,
  });

  IngestionState copyWith({
    String? selectedPayload,
    OperationMode? selectedMode,
    ExecutionProfile? executionProfile,
  }) {
    return IngestionState(
      selectedPayload: selectedPayload ?? this.selectedPayload,
      selectedMode: selectedMode ?? this.selectedMode,
      executionProfile: executionProfile ?? this.executionProfile,
    );
  }

  bool get isReadyToRun => selectedPayload != null;
}

class IngestionStateNotifier extends Notifier<IngestionState> {
  @override
  IngestionState build() => const IngestionState();

  void selectPayload(String name) {
    state = state.copyWith(selectedPayload: name);
  }

  void selectMode(OperationMode mode) {
    state = state.copyWith(selectedMode: mode);
  }

  void setExecutionProfile(ExecutionProfile profile) {
    state = state.copyWith(executionProfile: profile);
  }
}

final ingestionStateProvider =
    NotifierProvider<IngestionStateNotifier, IngestionState>(() {
      return IngestionStateNotifier();
    });
