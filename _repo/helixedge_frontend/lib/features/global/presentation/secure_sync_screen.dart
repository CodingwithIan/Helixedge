import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../application/sync_provider.dart';

class SecureSyncScreen extends ConsumerWidget {
  const SecureSyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncProvider);
    final inProgress =
        syncState.currentStage != SyncStage.idle &&
        syncState.currentStage != SyncStage.complete;

    return Scaffold(
      backgroundColor: HelixColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Secure Telemetry Uplink (Anonymized)'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/'),
        ),
      ),
      body: Center(
        child: Container(
          width: 800,
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HelixColors.slate300),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Pending Epidemiological Reports',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: HelixColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              if (syncState.pendingReports.isEmpty)
                const Text('No pending reports to sync.')
              else
                ...syncState.pendingReports.map(
                  (report) => Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.description,
                          color: HelixColors.slate500,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          report,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 32),
              if (inProgress ||
                  syncState.currentStage == SyncStage.complete) ...[
                const LinearProgressIndicator(color: HelixColors.primary),
                const SizedBox(height: 24),
                _buildChecklist(context, syncState.currentStage),
              ],
              const SizedBox(height: 48),
              if (syncState.currentStage == SyncStage.idle &&
                  syncState.pendingReports.isNotEmpty)
                ElevatedButton(
                  onPressed: () {
                    ref.read(syncProvider.notifier).establishUplink();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HelixColors.primary,
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text(
                    'Establish Secure Uplink',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              if (syncState.currentStage == SyncStage.complete)
                ElevatedButton(
                  onPressed: () => context.go('/'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: HelixColors.primary,
                    minimumSize: const Size.fromHeight(56),
                  ),
                  child: const Text(
                    'Return to Home',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChecklist(BuildContext context, SyncStage stage) {
    bool isHandshakeOn = stage.index >= SyncStage.handshake.index;
    bool isEncryptingOn = stage.index >= SyncStage.encrypting.index;
    bool isUploadingOn = stage.index >= SyncStage.uploading.index;
    bool isVerifyingOn = stage.index >= SyncStage.verifying.index;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ChecklistItem(
          label: 'Handshake',
          isDone: stage.index > SyncStage.handshake.index,
          isActive: isHandshakeOn,
        ),
        _ChecklistItem(
          label: 'Encrypting Payload',
          isDone: stage.index > SyncStage.encrypting.index,
          isActive: isEncryptingOn,
        ),
        _ChecklistItem(
          label: 'Uploading',
          isDone: stage.index > SyncStage.uploading.index,
          isActive: isUploadingOn,
        ),
        _ChecklistItem(
          label: 'Verifying Hash',
          isDone: stage.index > SyncStage.verifying.index,
          isActive: isVerifyingOn,
        ),
      ],
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  final String label;
  final bool isDone;
  final bool isActive;

  const _ChecklistItem({
    required this.label,
    required this.isDone,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(
            isDone
                ? Icons.check_box
                : (isActive
                      ? Icons.check_box_outline_blank
                      : Icons.square_outlined),
            color: isDone
                ? HelixColors.primary
                : (isActive ? HelixColors.primary : HelixColors.slate300),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: isActive ? Colors.black : HelixColors.slate400,
            ),
          ),
        ],
      ),
    );
  }
}
