// SOFT-DELETED: Legacy command center screen.
// Superseded by operational_dashboard_screen.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import '../../clinical/application/clinical_result_provider.dart';

// Stub providers for removed database_service types
final batchClinicalResultProvider =
    FutureProvider<List<ClinicalResult>>((ref) async => []);

class _TelemetryStub {
  final double cpuTemperature = 0;
  final int memoryUsageMb = 0;
  final double ssdIoThrouputMb = 0;
  final bool isThrottling = false;
}

final telemetryStreamProvider =
    StreamProvider<_TelemetryStub>((ref) => Stream.value(_TelemetryStub()));

class CommandCenter extends ConsumerStatefulWidget {
  const CommandCenter({super.key});

  @override
  ConsumerState<CommandCenter> createState() => _CommandCenterState();
}

class _CommandCenterState extends ConsumerState<CommandCenter> {
  final double maxSsdCapacityGb = 1024.0;
  double _rawStorageUsageGb = 0.0;
  bool _isPurging = false;

  @override
  void initState() {
    super.initState();
    _calculateStorageUsage();
  }

  Future<void> _calculateStorageUsage() async {
    try {
      final rawSignalDir = Directory(
        p.normalize(
          p.join(
            Directory.current.path,
            '..',
            'helixedge_core',
            'data',
            'raw_signal',
          ),
        ),
      );
      double totalSize = 0.0;
      if (await rawSignalDir.exists()) {
        await for (var entity in rawSignalDir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File && entity.path.endsWith('.pod5')) {
            totalSize += await entity.length();
          }
        }
      }
      setState(() {
        _rawStorageUsageGb = totalSize / (1024 * 1024 * 1024);
      });
    } catch (e) {
      // Ignored for UI
    }
  }

  Future<void> _purgeRawData() async {
    setState(() {
      _isPurging = true;
    });
    try {
      final rawSignalDir = Directory(
        p.normalize(
          p.join(
            Directory.current.path,
            '..',
            'helixedge_core',
            'data',
            'raw_signal',
          ),
        ),
      );
      if (await rawSignalDir.exists()) {
        await for (var entity in rawSignalDir.list(
          recursive: true,
          followLinks: false,
        )) {
          if (entity is File && entity.path.endsWith('.pod5')) {
            await entity.delete();
          }
        }
      }
      await _calculateStorageUsage();
    } catch (e) {
      // Ignored for UI
    } finally {
      setState(() {
        _isPurging = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('HELIXEDGE COMMAND CENTER')),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Column
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  right: BorderSide(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(
                      0.2,
                    ), // slate 300 replacement roughly
                    width: 1,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSectionHeader('ACTIVE COMPUTE'),
                  Expanded(flex: 1, child: _buildActiveCompute()),
                  const Divider(height: 1, thickness: 1),
                  _buildSectionHeader('UNRECONCILED RUNS'),
                  Expanded(flex: 2, child: _buildUnreconciledRuns()),
                ],
              ),
            ),
          ),
          // Right Column
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'HARDWARE HEALTH',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 24),
                  _buildTelemetryWidget(),
                  const SizedBox(height: 48),
                  Text(
                    'STORAGE ALLOCATION',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  _buildStorageTelemetry(),
                  const Spacer(),
                  ElevatedButton(
                    onPressed: _isPurging ? null : _purgeRawData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.error,
                      foregroundColor: Theme.of(context).colorScheme.onError,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                    ),
                    child: _isPurging
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text('[Purge Raw Sequence Data]'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }

  Widget _buildActiveCompute() {
    final activeRunAsync = ref.watch(clinicalResultProvider);

    return activeRunAsync.when(
      data: (result) {
        if (result.isComplete) {
          return const Center(child: Text('No active batch. Machine is idle.'));
        }
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _buildDataRow('PATIENT ID', result.patientId),
            _buildDataRow('PATHOGEN', result.pathogenIdentified),
            _buildDataRow('STATUS', result.statusMessage ?? 'In Progress...'),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).colorScheme.secondary,
              ),
              backgroundColor: Theme.of(
                context,
              ).colorScheme.onSurface.withOpacity(0.1),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  Widget _buildUnreconciledRuns() {
    final batchRunsAsync = ref.watch(batchClinicalResultProvider);

    return batchRunsAsync.when(
      data: (results) {
        final unreconciled = results
            .where((r) => r.patientId == 'UNKNOWN' || r.patientId.isEmpty)
            .toList();

        if (unreconciled.isEmpty) {
          return const Center(
            child: Text('Ledger is clear. No unreconciled runs.'),
          );
        }

        return ListView.separated(
          itemCount: unreconciled.length,
          separatorBuilder: (context, index) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final run = unreconciled[index];
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 8,
              ),
              title: Text(
                'Barcode Data Extracted',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Pathogen: ${run.pathogenIdentified}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                context.go('/reconciliation');
              },
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(child: Text('Error: $err')),
    );
  }

  Widget _buildTelemetryWidget() {
    final telemetryAsync = ref.watch(telemetryStreamProvider);
    return telemetryAsync.when(
      data: (telemetry) {
        return Column(
          children: [
            _buildDataRow(
              'CPU TEMP',
              '${telemetry.cpuTemperature.toStringAsFixed(1)} °C',
            ),
            _buildDataRow('MEM USAGE', '${telemetry.memoryUsageMb} MB'),
            _buildDataRow(
              'IO THROUGHPUT',
              '${telemetry.ssdIoThrouputMb.toStringAsFixed(2)} MB/s',
            ),
            _buildDataRow(
              'THROTTLING',
              telemetry.isThrottling ? 'ACTIVE' : 'NORMAL',
            ),
          ],
        );
      },
      loading: () => const CircularProgressIndicator(),
      error: (err, stack) => Text('Error: $err'),
    );
  }

  Widget _buildDataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(value, style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }

  Widget _buildStorageTelemetry() {
    final double usageRatio = (_rawStorageUsageGb / maxSsdCapacityGb).clamp(
      0.0,
      1.0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${_rawStorageUsageGb.toStringAsFixed(2)} GB',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(
              '${maxSsdCapacityGb.toStringAsFixed(0)} GB (HOST)',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 24,
          decoration: BoxDecoration(
            border: Border.all(color: Theme.of(context).primaryColor, width: 1),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: usageRatio,
            child: Container(color: Theme.of(context).primaryColor),
          ),
        ),
      ],
    );
  }
}
