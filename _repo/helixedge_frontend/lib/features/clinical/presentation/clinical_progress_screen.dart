import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../../../shared/engine_service.dart';
import '../application/pipeline_progress_provider.dart';

class ClinicalProgressScreen extends ConsumerStatefulWidget {
  const ClinicalProgressScreen({super.key});

  @override
  ConsumerState<ClinicalProgressScreen> createState() =>
      _ClinicalProgressScreenState();
}

class _ClinicalProgressScreenState
    extends ConsumerState<ClinicalProgressScreen> {
  final ScrollController _scrollController = ScrollController();
  final List<String> _logs = [];
  StreamSubscription<String>? _logSubscription;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final engine = ref.read(engineServiceProvider);
      setState(() {
        _logs.addAll(engine.currentLog);
      });

      _logSubscription = engine.outputStream.listen((log) {
        if (log != "[SYSTEM_COMPLETE]" && mounted) {
          setState(() {
            _logs.add(log);
          });
          Future.delayed(const Duration(milliseconds: 50), _scrollToBottom);
        }
      });
      ref.read(pipelineProgressProvider.notifier).startPipeline();
    });
  }

  @override
  void dispose() {
    _logSubscription?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(pipelineProgressProvider);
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

              // Terminal Output Simulator
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF334155)),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _logs.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Text(
                          _logs[index],
                          style: const TextStyle(
                            fontFamily: 'JetBrains Mono',
                            color: Color(0xFF10B981),
                            fontSize: 12,
                          ),
                        ),
                      );
                    },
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
