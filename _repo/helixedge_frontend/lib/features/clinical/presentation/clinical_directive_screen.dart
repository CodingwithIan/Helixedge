import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../application/clinical_result_provider.dart';
import '../application/pdf_export_service.dart';

class ClinicalDirectiveScreen extends ConsumerWidget {
  const ClinicalDirectiveScreen({super.key});

  void _showPdfPreview(BuildContext context, WidgetRef ref, dynamic result) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600, maxHeight: 800),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'MEDICAL REPORT',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  const Divider(color: Colors.black),
                  const SizedBox(height: 16),
                  Text(
                    'Patient ID: ${result.patientId}',
                    style: const TextStyle(color: Colors.black, fontSize: 16),
                  ),
                  Text(
                    'Pathogen Identified: ${result.pathogenIdentified}',
                    style: const TextStyle(color: Colors.black, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'AMR Profile:',
                    style: TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  ...result.amrResistanceProfiles.map(
                    (g) => Text(
                      '- $g',
                      style: const TextStyle(color: Colors.black, fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Confidence Score: ${(result.confidenceScore * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(color: Colors.black, fontSize: 16),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.black),
                        ),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: HelixColors.primary,
                        ),
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          try {
                            await ref
                                .read(pdfExportServiceProvider)
                                .exportPdf();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: HelixColors.primary,
                                  content: Text(
                                    'Medical Report PDF exported successfully.',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Export failed: $e')),
                              );
                            }
                          }
                        },
                        child: const Text(
                          'Export PDF',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultAsync = ref.watch(clinicalResultProvider);

    return resultAsync.when(
      loading: () => const Scaffold(
        backgroundColor: HelixColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: HelixColors.primary),
        ),
      ),
      error: (e, s) => Scaffold(
        backgroundColor: HelixColors.backgroundLight,
        body: Center(child: Text('Error: $e')),
      ),
      data: (result) {
        bool isCritical =
            result.pathogenIdentified != 'None Detected' &&
            result.pathogenIdentified != 'Analyzing...';
        String pathogen = result.pathogenIdentified;
        List<String> guidelines = result.amrResistanceProfiles.isNotEmpty
            ? result.amrResistanceProfiles
            : ['Patient is clear', 'Standard triage applies'];

        final color = isCritical
            ? const Color(0xFFEF4444)
            : const Color(0xFF0D9488);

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
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isCritical
                        ? Icons.warning_amber_rounded
                        : Icons.check_circle_outline,
                    size: 80,
                    color: color,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    pathogen,
                    style: Theme.of(
                      context,
                    ).textTheme.displayLarge?.copyWith(color: color),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  ...guidelines
                      .map(
                        (g) => Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Row(
                            children: [
                              Icon(Icons.arrow_right, color: color),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  g,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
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
                      child: const Text(
                        'Acknowledge & Clear',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () => _showPdfPreview(context, ref, result),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: HelixColors.primary),
                      ),
                      child: const Text(
                        'Preview & Export PDF',
                        style: TextStyle(
                          color: HelixColors.primary,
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
      },
    );
  }
}
