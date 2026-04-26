import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../application/pipeline_progress_provider.dart';

class ClinicalProgressScreen extends ConsumerStatefulWidget {
  const ClinicalProgressScreen({super.key});

  @override
  ConsumerState<ClinicalProgressScreen> createState() =>
      _ClinicalProgressScreenState();
}

class _ClinicalProgressScreenState
    extends ConsumerState<ClinicalProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(pipelineProgressProvider.notifier).startPipeline();
    });
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(pipelineProgressProvider);

    ref.listen<PipelineStatus>(pipelineProgressProvider, (previous, next) {
      if (next == PipelineStatus.complete) {
        context.go('/clinical/directive');
      }
    });

    String statusText = 'Reading Signal (POD5)';
    if (status == PipelineStatus.translatingDna)
      statusText = 'Translating DNA (GGML)';
    else if (status == PipelineStatus.scanningPathogens)
      statusText = 'Scanning Pathogens';
    else if (status == PipelineStatus.evaluatingResistance)
      statusText = 'Evaluating Resistance';
    else if (status == PipelineStatus.complete)
      statusText = 'Complete';

    return Scaffold(
      backgroundColor: HelixColors.backgroundLight,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              height: 200,
              width: 200,
              child: CircularProgressIndicator(
                color: HelixColors.primary,
                strokeWidth: 10,
              ),
            ),
            const SizedBox(height: 32),
            Text(
              statusText,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: HelixColors.deepSlate,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
