import 'package:flutter_riverpod/flutter_riverpod.dart';

enum OperationMode { clinical, analytics }

class IngestionState {
  final String? selectedPayload;
  final OperationMode selectedMode;

  const IngestionState({
    this.selectedPayload,
    this.selectedMode = OperationMode.clinical,
  });

  IngestionState copyWith({
    String? selectedPayload,
    OperationMode? selectedMode,
  }) {
    return IngestionState(
      selectedPayload: selectedPayload ?? this.selectedPayload,
      selectedMode: selectedMode ?? this.selectedMode,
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
}

final ingestionStateProvider =
    NotifierProvider<IngestionStateNotifier, IngestionState>(() {
      return IngestionStateNotifier();
    });
