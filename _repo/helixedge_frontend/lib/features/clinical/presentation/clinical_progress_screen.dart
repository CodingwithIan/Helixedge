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

  int _getCurrentStep(PipelineStatus status) {
    switch (status) {
      case PipelineStatus.readingSignal:
        return 0;
      case PipelineStatus.translatingDna:
        return 1;
      case PipelineStatus.scanningPathogens:
        return 2;
      case PipelineStatus.evaluatingResistance:
      case PipelineStatus.complete:
        return 3;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(pipelineProgressProvider);
    final subStatus = ref.watch(pipelineSubStatusProvider);
    final isComplete = status == PipelineStatus.complete;

    ref.listen<PipelineStatus>(pipelineProgressProvider, (previous, next) {
      if (next == PipelineStatus.complete) {
        // Stay on this screen wait for user to click finish
      }
    });

    String statusText = 'Reading Signal (POD5)';
    if (status == PipelineStatus.translatingDna) {
      statusText = 'Translating DNA (GGML)';
    } else if (status == PipelineStatus.scanningPathogens) {
      statusText = 'Scanning Pathogens';
    } else if (status == PipelineStatus.evaluatingResistance) {
      statusText = 'Evaluating Resistance';
    } else if (status == PipelineStatus.complete) {
      statusText = 'Sequencing Complete';
    }

    final currentStep = _getCurrentStep(status);

    return Scaffold(
      backgroundColor: HelixColors.backgroundLight,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 64.0, vertical: 32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 120,
                width: 120,
                child: isComplete
                    ? const Icon(
                        Icons.check_circle_outline,
                        color: HelixColors.primary,
                        size: 120,
                      )
                    : const CircularProgressIndicator(
                        color: HelixColors.primary,
                        strokeWidth: 8,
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
              const SizedBox(height: 32),

              // Sanitized UI Stepper
              Expanded(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Stepper(
                    currentStep: currentStep,
                    controlsBuilder: (context, details) =>
                        const SizedBox.shrink(),
                    steps: [
                      Step(
                        title: const Text('1. Initializing System'),
                        subtitle: currentStep == 0
                            ? Text(
                                subStatus,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  fontFamily: 'Inter',
                                ),
                              )
                            : null,
                        content: const SizedBox.shrink(),
                        isActive: currentStep >= 0,
                        state: currentStep > 0
                            ? StepState.complete
                            : StepState.indexed,
                      ),
                      Step(
                        title: const Text('2. Basecalling Sequencing Signal'),
                        subtitle: currentStep == 1
                            ? Text(
                                subStatus,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  fontFamily: 'Inter',
                                ),
                              )
                            : null,
                        content: const SizedBox.shrink(),
                        isActive: currentStep >= 1,
                        state: currentStep > 1
                            ? StepState.complete
                            : StepState.indexed,
                      ),
                      Step(
                        title: const Text('3. Scanning Pathogen Signatures'),
                        subtitle: currentStep == 2
                            ? Text(
                                subStatus,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  fontFamily: 'Inter',
                                ),
                              )
                            : null,
                        content: const SizedBox.shrink(),
                        isActive: currentStep >= 2,
                        state: currentStep > 2
                            ? StepState.complete
                            : StepState.indexed,
                      ),
                      Step(
                        title: const Text(
                          '4. Evaluating Antimicrobial Resistance',
                        ),
                        subtitle: currentStep == 3
                            ? Text(
                                subStatus,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                  fontFamily: 'Inter',
                                ),
                              )
                            : null,
                        content: const SizedBox.shrink(),
                        isActive: currentStep >= 3,
                        state: isComplete
                            ? StepState.complete
                            : StepState.indexed,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),
              isComplete
                  ? SizedBox(
                      width: 300,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () {
                          context.go('/clinical/directive');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: HelixColors.primary,
                        ),
                        child: const Text(
                          'Proceed to Results',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox(height: 56),
            ],
          ),
        ),
      ),
    );
  }
}
