import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../application/ingestion_state_provider.dart';

enum ErrorType { outOfMemory, corruptSignal, ffiPanic, unhandled }

class SystemErrorScreen extends ConsumerWidget {
  final ErrorType errorType;
  final String? message;

  const SystemErrorScreen({super.key, required this.errorType, this.message});

  String get _title {
    switch (errorType) {
      case ErrorType.outOfMemory:
        return 'Out of Memory Exception';
      case ErrorType.corruptSignal:
        return 'Corrupt Signal Data';
      case ErrorType.ffiPanic:
        return 'Compute Engine Panic';
      case ErrorType.unhandled:
        return 'System Error';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: HelixColors.deepSlate,
      body: Center(
        child: Container(
          width: 800,
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: HelixColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HelixColors.softenedCrimson),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 80,
                color: HelixColors.softenedCrimson,
              ),
              const SizedBox(height: 24),
              Text(
                _title,
                style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  color: HelixColors.softenedCrimson,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (message != null)
                Text(
                  message!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: HelixColors.deepSlate),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () {
                    // Acknowledge and restart
                    ref.invalidate(ingestionStateProvider);
                    context.go('/');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HelixColors.softenedCrimson,
                  ),
                  child: const Text(
                    'Acknowledge & Restart Pipeline',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
