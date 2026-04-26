import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';

class ErrorScreen extends StatelessWidget {
  final Exception? error;

  const ErrorScreen({super.key, this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HelixColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text(
          'System Error',
          style: TextStyle(
            color: HelixColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: HelixColors.slate300),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 20,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 80,
                color: Color(0xFFE11D48), // Standard Danger Red
              ),
              const SizedBox(height: 24),
              Text(
                'Route Not Found',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  color: const Color(0xFF0F172A),
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                error?.toString() ??
                    'The requested path could not be resolved in the current HelixEdge cluster.',
                style: const TextStyle(
                  color: HelixColors.slate500,
                  fontSize: 16,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () {
                    context.go('/');
                  },
                  icon: const Icon(Icons.home, color: Colors.white),
                  label: const Text(
                    'Return to Core Dashboard',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HelixColors.primary,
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
