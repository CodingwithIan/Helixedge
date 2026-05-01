// SOFT-DELETED: Legacy ingestion screen.
// Superseded by the Boot Gateway + Operational Dashboard flow.
// This file is NOT reachable via the router but retained for reference.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../../../shared/app_theme.dart';
import '../application/ingestion_state_provider.dart';

// Stub for the removed telemetryStreamProvider
class _LegacyTelemetryStub {
  final double cpuTemperature = 0;
  final int memoryUsageMb = 0;
  final double ssdIoThrouputMb = 0;
  final bool isThrottling = false;
}
final telemetryStreamProvider =
    StreamProvider<_LegacyTelemetryStub>((ref) => Stream.value(_LegacyTelemetryStub()));

class HardwareConnectionNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle(bool status) => state = status;
}

final hardwareConnectionProvider =
    NotifierProvider<HardwareConnectionNotifier, bool>(
      () => HardwareConnectionNotifier(),
    );

class ManualFileNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void setFile(String? name) => state = name;
}

final manualFileProvider = NotifierProvider<ManualFileNotifier, String?>(
  () => ManualFileNotifier(),
);

class IngestionScreen extends ConsumerStatefulWidget {
  const IngestionScreen({super.key});

  @override
  ConsumerState<IngestionScreen> createState() => _IngestionScreenState();
}

class _IngestionScreenState extends ConsumerState<IngestionScreen> {
  final TextEditingController _patientIdController = TextEditingController();
  final TextEditingController _clinicController = TextEditingController();
  String? _selectedSampleType;

  @override
  void dispose() {
    _patientIdController.dispose();
    _clinicController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HelixColors.clinicalOffWhite,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Container(
                    color: Colors.white,
                    child: Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 64.0,
                                vertical: 64.0,
                              ),
                              child: _buildFormContent(context),
                            ),
                          ),
                        ),
                        Container(width: 1, color: HelixColors.slate300),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Container(
                    color: HelixColors.clinicalOffWhite,
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 64.0,
                          vertical: 64.0,
                        ),
                        child: _buildQueueSummary(context),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _buildTelemetryFooter(ref),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      height: 48,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: HelixColors.slate300)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(
                Icons.science_outlined,
                color: HelixColors.deepSlate,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'HELIXEDGE',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: HelixColors.deepSlate,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: HelixColors.primary, width: 2),
                  ),
                ),
                child: Text(
                  'Dashboard',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: HelixColors.deepSlate,
                  ),
                ),
              ),
              const SizedBox(width: 32),
              Container(
                height: 48,
                alignment: Alignment.center,
                child: GestureDetector(
                  onTap: () => context.go('/history'),
                  child: Text(
                    'History Ledger',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: HelixColors.slate500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: HelixColors.emerald,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'SYSTEM ONLINE',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: HelixColors.slate500,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFormContent(BuildContext context) {
    final isConnected = ref.watch(hardwareConnectionProvider);
    final manualFile = ref.watch(manualFileProvider);

    return Container(
      constraints: const BoxConstraints(maxWidth: 512),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sample Ingestion',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: HelixColors.deepSlate,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter patient identifiers and configure initial sequence parameters.\nEnsure hardware is physically connected before initialization.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: HelixColors.slate500,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 48),

          // Hardware Connection Status
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isConnected
                  ? HelixColors.emerald.withValues(alpha: 0.1)
                  : HelixColors.clinicalAmber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isConnected
                    ? HelixColors.emerald
                    : HelixColors.clinicalAmber,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isConnected
                      ? Icons.check_circle
                      : Icons.warning_amber_rounded,
                  color: isConnected
                      ? HelixColors.emerald
                      : HelixColors.clinicalAmber,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isConnected
                            ? 'Hardware Ready: MinION connected'
                            : 'Hardware Not Detected',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isConnected
                              ? HelixColors.emerald
                              : HelixColors.clinicalAmber,
                        ),
                      ),
                      if (!isConnected && manualFile != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            'Manual Override: $manualFile',
                            style: const TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 12,
                              color: HelixColors.slate500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (!isConnected)
                  OutlinedButton(
                    onPressed: () async {
                      final result = await FilePicker.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['pod5', 'fastq'],
                      );

                      if (result != null && result.files.single.path != null) {
                        ref
                            .read(manualFileProvider.notifier)
                            .setFile(result.files.single.path!);
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HelixColors.clinicalAmber,
                      side: const BorderSide(color: HelixColors.clinicalAmber),
                    ),
                    child: const Text('Manual File Override'),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          // Form Elements
          _buildPatientIdField(context),
          const SizedBox(height: 32),
          _buildSampleTypeField(context),
          const SizedBox(height: 32),
          _buildOriginClinicField(context),

          const SizedBox(height: 32),

          // Execution Profile Selection
          _buildExecutionProfileToggle(context),

          const SizedBox(height: 48),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: (isConnected || manualFile != null)
                  ? () {
                      // Keep the original state logic to mock selection for demo
                      ref
                          .read(ingestionStateProvider.notifier)
                          .selectPayload(
                            manualFile ??
                                'data/raw_signal/FBA61650_90b40ed4_5cd9d70b_0.pod5',
                          );
                      context.go('/clinical/progress');
                    }
                  : null,
              icon: const Icon(Icons.bolt, size: 20),
              label: const Text('INITIALIZE SEQUENCE'),
              style: ElevatedButton.styleFrom(
                backgroundColor: HelixColors.primary,
                foregroundColor: Colors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.zero,
                ),
                textStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExecutionProfileToggle(BuildContext context) {
    final currentProfile = ref.watch(ingestionStateProvider).executionProfile;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'EXECUTION PROFILE',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: HelixColors.slate500,
            fontWeight: FontWeight.w600,
            fontSize: 10,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: HelixColors.slate50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: HelixColors.slate200),
          ),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => ref
                      .read(ingestionStateProvider.notifier)
                      .setExecutionProfile(ExecutionProfile.triage),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: currentProfile == ExecutionProfile.triage
                          ? Colors.white
                          : Colors.transparent,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(8),
                      ),
                      border: currentProfile == ExecutionProfile.triage
                          ? Border.all(color: HelixColors.primary, width: 2)
                          : Border.all(color: Colors.transparent, width: 2),
                      boxShadow: currentProfile == ExecutionProfile.triage
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.bolt,
                              size: 18,
                              color: currentProfile == ExecutionProfile.triage
                                  ? HelixColors.primary
                                  : HelixColors.slate400,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '⚡ Triage Mode',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        currentProfile ==
                                            ExecutionProfile.triage
                                        ? HelixColors.primary
                                        : HelixColors.slate500,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Limits compute to conserve battery and thermal headroom.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: HelixColors.slate500,
                                fontSize: 11,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => ref
                      .read(ingestionStateProvider.notifier)
                      .setExecutionProfile(ExecutionProfile.lab),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: currentProfile == ExecutionProfile.lab
                          ? Colors.white
                          : Colors.transparent,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(8),
                      ),
                      border: currentProfile == ExecutionProfile.lab
                          ? Border.all(color: HelixColors.primary, width: 2)
                          : Border.all(color: Colors.transparent, width: 2),
                      boxShadow: currentProfile == ExecutionProfile.lab
                          ? [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.science,
                              size: 18,
                              color: currentProfile == ExecutionProfile.lab
                                  ? HelixColors.primary
                                  : HelixColors.slate400,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '🔬 Lab Mode',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color:
                                        currentProfile == ExecutionProfile.lab
                                        ? HelixColors.primary
                                        : HelixColors.slate500,
                                  ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Saturates all available CPU cores and memory for maximum throughput.',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: HelixColors.slate500,
                                fontSize: 11,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPatientIdField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PATIENT ID',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: HelixColors.slate500,
            fontWeight: FontWeight.w600,
            fontSize: 10,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: HelixColors.slate300),
          ),
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0),
                child: Icon(Icons.badge_outlined, color: HelixColors.slate400),
              ),
              Expanded(
                child: TextField(
                  controller: _patientIdController,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: HelixColors.deepSlate,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'e.g. PT-9921',
                    hintStyle: TextStyle(color: HelixColors.slate300),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 20),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSampleTypeField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SAMPLE TYPE',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: HelixColors.slate500,
            fontWeight: FontWeight.w600,
            fontSize: 10,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 64,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: HelixColors.slate300),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedSampleType,
              hint: Text(
                'Select physical specimen type...',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: HelixColors.slate500),
              ),
              icon: const Icon(Icons.unfold_more, color: HelixColors.slate400),
              items: const [
                DropdownMenuItem(value: 'blood', child: Text('Blood (Whole)')),
                DropdownMenuItem(value: 'plasma', child: Text('Plasma')),
                DropdownMenuItem(value: 'sputum', child: Text('Sputum')),
                DropdownMenuItem(
                  value: 'swab',
                  child: Text('Nasopharyngeal Swab'),
                ),
              ],
              onChanged: (String? value) {
                setState(() {
                  _selectedSampleType = value;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOriginClinicField(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ORIGIN CLINIC (OPTIONAL)',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: HelixColors.slate500,
            fontWeight: FontWeight.w600,
            fontSize: 10,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: HelixColors.slate300),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _clinicController,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: HelixColors.deepSlate),
            decoration: const InputDecoration(
              hintText: 'e.g. Ward B',
              hintStyle: TextStyle(color: HelixColors.slate300),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQueueSummary(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ACTIVE LOCAL QUEUE',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: HelixColors.slate500,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
            const Text(
              '2 RECORDS',
              style: TextStyle(
                fontFamily: 'JetBrains Mono',
                fontWeight: FontWeight.w500,
                color: HelixColors.slate400,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 32),

        // Processing Item
        Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: HelixColors.slate300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PT-8842',
                            style: TextStyle(
                              fontFamily: 'JetBrains Mono',
                              color: HelixColors.deepSlate,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Blood (Whole)',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: HelixColors.slate500,
                                  fontSize: 12,
                                ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: HelixColors.slate50,
                          border: Border.all(color: HelixColors.slate200),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.sync,
                              size: 14,
                              color: HelixColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'SEQUENCING',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontSize: 10,
                                    color: HelixColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 4,
                    width: double.infinity,
                    color: HelixColors.slate200,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: 0.65,
                      child: Container(color: HelixColors.primary),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 4, color: HelixColors.primary),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Pending Item
        Stack(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: HelixColors.slate300),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PT-8843',
                            style: TextStyle(
                              fontFamily: 'JetBrains Mono',
                              color: HelixColors.deepSlate,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sputum',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: HelixColors.slate500,
                                  fontSize: 12,
                                ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: HelixColors.slate50,
                          border: Border.all(color: HelixColors.slate200),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.hourglass_empty,
                              size: 14,
                              color: HelixColors.slate400,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'PENDING HARDWARE',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontSize: 10,
                                    color: HelixColors.slate500,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 4, color: HelixColors.slate300),
            ),
          ],
        ),

        const SizedBox(height: 32),
        const Divider(color: HelixColors.slate200),
        const SizedBox(height: 24),

        const Text(
          '> LOCAL CACHE: 4.2GB FREE\n> OFFLINE MODE ACTIVE\n> LAST SYNC: 14H AGO',
          style: TextStyle(
            fontFamily: 'JetBrains Mono',
            height: 1.6,
            color: HelixColors.slate400,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildTelemetryFooter(WidgetRef ref) {
    final telemetryAsync = ref.watch(telemetryStreamProvider);
    return Container(
      height: 32,
      color: HelixColors.deepSlate,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'HELIXEDGE DAEMON LOG: LISTENING...',
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              color: HelixColors.slate400,
              fontSize: 10,
            ),
          ),
          telemetryAsync.when(
            data: (data) => Row(
              children: [
                _buildTelemetryItem(
                  'CPU TEMP',
                  '${data.cpuTemperature.toStringAsFixed(1)}°C',
                  isWarning: data.isThrottling,
                ),
                const SizedBox(width: 24),
                _buildTelemetryItem(
                  'RAM',
                  '${data.memoryUsageMb} MB',
                  isWarning: data.memoryUsageMb > 3500,
                ),
                const SizedBox(width: 24),
                _buildTelemetryItem(
                  'I/O',
                  '${data.ssdIoThrouputMb.toStringAsFixed(1)} MB/S',
                ),
              ],
            ),
            loading: () => const Text(
              'LOADING TELEMETRY...',
              style: TextStyle(
                fontFamily: 'JetBrains Mono',
                color: Colors.white,
                fontSize: 10,
              ),
            ),
            error: (err, _) => const Text(
              'TELEMETRY FAULT',
              style: TextStyle(
                fontFamily: 'JetBrains Mono',
                color: HelixColors.softenedCrimson,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryItem(
    String label,
    String value, {
    bool isWarning = false,
  }) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: const TextStyle(
            fontFamily: 'JetBrains Mono',
            color: HelixColors.slate400,
            fontSize: 10,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'JetBrains Mono',
            color: isWarning ? HelixColors.clinicalAmber : HelixColors.emerald,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
