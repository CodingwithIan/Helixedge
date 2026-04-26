import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../application/history_provider.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);

    return Scaffold(
      backgroundColor: HelixColors.backgroundLight,
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.go('/')),
        title: const Text('Clinical History'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(32.0),
        child: ListView.separated(
          itemCount: history.length,
          separatorBuilder: (context, index) =>
              const Divider(color: HelixColors.slate300),
          itemBuilder: (context, index) {
            final record = history[index];
            return ListTile(
              title: Text(
                record.sampleId,
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text('${record.date} • ${record.pathogen}'),
              trailing: Text(record.status),
              onTap: () => context.go('/clinical/directive'),
            );
          },
        ),
      ),
    );
  }
}
