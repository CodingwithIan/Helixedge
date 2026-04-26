import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../application/clinical_result_provider.dart';

class ClinicalDirectiveScreen extends ConsumerWidget {
  const ClinicalDirectiveScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultAsync = ref.watch(clinicalResultProvider);

    return resultAsync.when(
      loading: () => const Scaffold(
        backgroundColor: HelixColors.backgroundLight,
        body: Center(child: CircularProgressIndicator(color: HelixColors.primary)),
      ),
      error: (e, s) => Scaffold(
        backgroundColor: HelixColors.backgroundLight,
        body: Center(child: Text('Error: $e')),
      ),
      data: (result) {
        bool isCritical = result.pathogenIdentified != 'None Detected' && 
                          result.pathogenIdentified != 'Analyzing...';
        String pathogen = result.pathogenIdentified;
        List<String> guidelines = result.amrResistanceProfiles.isNotEmpty 
            ? result.amrResistanceProfiles 
            : ['Patient is clear', 'Standard triage applies'];

        final color = isCritical ? const Color(0xFFEF4444) : const Color(0xFF0D9488);

        return Scaffold(
          backgroundColor: HelixColors.backgroundLight,
          body: Center(
            child: Container(
              width: 800,
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: HelixColors.slate300),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 20,
                  )
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCritical ? Icons.warning_amber_rounded : Icons.check_circle_outline,
                    size: 80,
                    color: color,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    pathogen,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: color,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  ...guidelines.map((g) => Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Icon(Icons.arrow_right, color: color),
                        const SizedBox(width: 8),
                        Expanded(child: Text(g, style: Theme.of(context).textTheme.bodyLarge)),
                      ],
                    ),
                  )).toList(),
                  const SizedBox(height: 48),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () {
                        // Navigate back to ingestion
                        context.go('/');
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: HelixColors.primary,
                      ),
                      child: const Text('Acknowledge & Clear', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
