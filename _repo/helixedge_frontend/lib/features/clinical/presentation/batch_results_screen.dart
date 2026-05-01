import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../../../shared/database_service.dart';
import '../../global/application/ingestion_state_provider.dart';

class BatchResultsScreen extends ConsumerWidget {
  const BatchResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultsAsync = ref.watch(batchClinicalResultProvider);
    final manifest = ref.watch(ingestionStateProvider).manifest;

    return Scaffold(
      backgroundColor: HelixColors.backgroundLight,
      appBar: AppBar(
        leading: const BackButton(),
        title: Row(children: [
          Image.asset('assets/images/logo.png', height: 24),
          const SizedBox(width: 8),
          const Text('HelixEdge'),
        ]),
        backgroundColor: Colors.white,
        foregroundColor: HelixColors.deepSlate,
        elevation: 1,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 8.0,
            ),
            child: ElevatedButton.icon(
              onPressed: () {
                ref.invalidate(ingestionStateProvider);
                context.go('/');
              },
              icon: const Icon(Icons.refresh),
              label: const Text('New Run'),
              style: ElevatedButton.styleFrom(
                backgroundColor: HelixColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
            ),
          ),
        ],
      ),
      body: resultsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: HelixColors.primary),
        ),
        error: (e, s) => Center(child: Text('Error: $e')),
        data: (results) {
          final List<ClinicalResult> itemsToShow = List.of(results);

          if (itemsToShow.isEmpty) {
            return const Center(child: Text('No results available.'));
          }

          return Padding(
            padding: const EdgeInsets.all(32.0),
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 400,
                crossAxisSpacing: 24,
                mainAxisSpacing: 24,
                childAspectRatio: 1.5,
              ),
              itemCount: itemsToShow.length,
              itemBuilder: (context, index) {
                final result = itemsToShow[index];
                final mappedId =
                    manifest[result.patientId] ?? "Patient ${result.patientId}";

                final hasFindings =
                    result.pathogenIdentified.isNotEmpty &&
                    result.pathogenIdentified != 'None Detected' &&
                    result.pathogenIdentified != 'Analyzing Sequence...' &&
                    result.pathogenIdentified != 'Pending...';

                final color = hasFindings
                    ? const Color(0xFFEF4444)
                    : const Color(0xFF0D9488); // Softened Crimson : Surgical Teal

                return GestureDetector(
                  onTap: () =>
                      context.go('/clinical/directive/${result.patientId}'),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              mappedId,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: HelixColors.deepSlate,
                                  ),
                            ),
                            Icon(
                              hasFindings
                                  ? Icons.warning_amber_rounded
                                  : Icons.check_circle_outline,
                              color: color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Barcode: ${result.patientId}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: HelixColors.slate500,
                            fontFamily: 'JetBrains Mono',
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            result.pathogenIdentified,
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
