import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../../../shared/database_service.dart';
import '../../../shared/engine_service.dart';
import '../../global/application/boot_sequence_provider.dart';
import '../../clinical/application/pdf_export_service.dart';
import '../../clinical/application/history_ledger_provider.dart';
import '../application/operational_telemetry_provider.dart';

// ============================================================================
// Operational Dashboard Screen
// ============================================================================
class OperationalDashboardScreen extends ConsumerStatefulWidget {
  const OperationalDashboardScreen({super.key});

  @override
  ConsumerState<OperationalDashboardScreen> createState() =>
      _OperationalDashboardScreenState();
}

class _OperationalDashboardScreenState
    extends ConsumerState<OperationalDashboardScreen> {
  final _clinicController = TextEditingController();
  final _operatorController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  DateTime? _runStartTime;

  @override
  void dispose() {
    _clinicController.dispose();
    _operatorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hwState = ref.watch(hardwareTelemetryProvider);
    final preRun = ref.watch(preRunIngestionProvider);
    final isRunActive = hwState == HwState.hwStateActive;

    // -----------------------------------------------------------------
    // PHASE 3 DIRECTIVE 3: Async spooling on completion
    // Listen for active → completed transition.
    // -----------------------------------------------------------------
    ref.listen<HwState>(hardwareTelemetryProvider, (previous, next) {
      if (previous == HwState.hwStateActive &&
          next == HwState.hwStateCompleted) {
        _onRunCompleted();
      }
    });

    return Scaffold(
      backgroundColor: HelixColors.clinicalOffWhite,
      body: Column(
        children: [
          _buildHeader(context, hwState),
          Expanded(
            child: isRunActive
                ? _buildActiveRunDashboard(context)
                : _buildPreRunForm(context, preRun),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // Phase 3 Directive 3: Auto-print and reset on run completion
  // ==========================================================================
  Future<void> _onRunCompleted() async {
    final preRun = ref.read(preRunIngestionProvider);
    final pdfService = ref.read(pdfExportServiceProvider);
    final dbService = ref.read(databaseServiceProvider);
    final now = DateTime.now();
    final batchUuid = preRun.batchUuid ?? 'UNKNOWN';
    final executionMode = preRun.executionMode;

    // Map execution mode to spec string
    final String executionModeString;
    switch (executionMode) {
      case 'Triage':
        executionModeString = 'Triage Mode (Rapid/Finite)';
      case 'Lab':
        executionModeString = 'Lab Mode (Exhaustive/Parallel)';
      default:
        executionModeString = executionMode;
    }

    // 1. Fetch barcode results from the SQLite database
    //    (written by the Rust backend during the run)
    List<BarcodeResult> results = await dbService.getBarcodeResultsForBatch(batchUuid);

    // Compute summary counts
    final positiveCount = results.where((r) => r.isPositive).length;
    final criticalCount = results
        .expand((r) => r.amrMarkersArray)
        .where((a) => a.isCritical)
        .length;

    // Build metadata
    final metadata = BatchReportMetadata(
      batchUuid: batchUuid,
      clinicOriginId: preRun.clinicOriginId,
      timestampStart: (_runStartTime ?? now).toIso8601String(),
      timestampEnd: now.toIso8601String(),
      executionModeString: executionModeString,
      operatorId: preRun.operatorId,
    );

    // 2. Spool PDF to OS print dialog (non-blocking)
    pdfService.spoolToPrinter(metadata: metadata, results: results);

    // 3. Persist batch run record to SQLite and refresh ledger
    await ref.read(historyLedgerProvider.notifier).addRecord(
      BatchRunRecord(
        runTimestamp: now.millisecondsSinceEpoch ~/ 1000,
        batchUuidShort: 'UUID-${batchUuid.substring(0, 4)}...',
        batchUuidFull: batchUuid,
        totalBarcodesFound: results.length,
        totalSamples: preRun.multiplexCount,
        totalPathogensFlagged: positiveCount,
        amrAlertCount: criticalCount,
        runMode: executionMode,
        runCompletionState: 'Completed',
        clinicOriginId: preRun.clinicOriginId,
        operatorId: preRun.operatorId,
        timestampStart: (_runStartTime ?? now).toIso8601String(),
        timestampEnd: now.toIso8601String(),
        executionModeString: executionModeString,
      ),
    );

    // 4. Flush Riverpod telemetry state
    ref.invalidate(operationalTelemetryProvider);
    ref.invalidate(preRunIngestionProvider);

    // 5. Reset hw_state to ready and clear form controllers
    ref
        .read(hardwareTelemetryProvider.notifier)
        .setHwState(HwState.hwStateReady);
    _clinicController.clear();
    _operatorController.clear();
    _runStartTime = null;

    // 6. Show completion snackbar
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Batch $batchUuid completed. PDF spooled. Record saved.'),
          backgroundColor: HelixColors.emerald,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // ==========================================================================
  // Header Bar
  // ==========================================================================
  Widget _buildHeader(BuildContext context, HwState hwState) {
    final hwInfo = hwStateInfoMap[hwState]!;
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
              GestureDetector(
                onLongPress: _simulateCompletion,
                child: Text(
                  'HELIXEDGE',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1,
                    color: HelixColors.deepSlate,
                  ),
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
                  'Operational Dashboard',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: HelixColors.deepSlate,
                  ),
                ),
              ),
              const SizedBox(width: 32),
              GestureDetector(
                onTap: () => context.go('/history'),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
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
                decoration: BoxDecoration(
                  color: hwInfo.unlocksStart || hwInfo.routesToDashboard
                      ? HelixColors.emerald
                      : HelixColors.clinicalAmber,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                hwInfo.label.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: HelixColors.slate500,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // DIRECTIVE 1: Pre-Run Ingestion Form (The Blind Run)
  // ==========================================================================
  Widget _buildPreRunForm(BuildContext context, PreRunIngestionState preRun) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32.0),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.all(48.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: HelixColors.slate200),
            boxShadow: [
              BoxShadow(
                color: HelixColors.deepSlate.withValues(alpha: 0.05),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Pre-Run Ingestion',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: HelixColors.deepSlate,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Complete all fields before initiating the sequencing run.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: HelixColors.slate500,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),

                // clinic_origin_id
                _buildFieldLabel(context, 'SAMPLE ORIGIN CLINIC'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _clinicController,
                  hintText: 'e.g. Ward B - General',
                  maxLength: 50,
                  onChanged: (v) => ref
                      .read(preRunIngestionProvider.notifier)
                      .setClinicOriginId(v),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    if (v.length > 50) return 'Max 50 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // operator_id
                _buildFieldLabel(context, 'ATTENDING TECHNICIAN ID'),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _operatorController,
                  hintText: 'e.g. TECH-0042',
                  maxLength: 20,
                  onChanged: (v) => ref
                      .read(preRunIngestionProvider.notifier)
                      .setOperatorId(v),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Required';
                    if (v.length > 20) return 'Max 20 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // multiplex_count
                _buildFieldLabel(
                  context,
                  'ESTIMATED NUMBER OF MULTIPLEXED VIALS',
                ),
                const SizedBox(height: 8),
                _buildMultiplexDropdown(context, preRun.multiplexCount),
                const SizedBox(height: 40),

                // Initiate Run Button — with confirmation dialog
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: preRun.isValid
                        ? () => _showInitiateConfirmation(context)
                        : null,
                    icon: const Icon(Icons.bolt, size: 20),
                    label: const Text('INITIATE SEQUENCING RUN'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HelixColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      elevation: 0,
                      textStyle:
                          Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.0,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: HelixColors.slate500,
        fontWeight: FontWeight.w600,
        fontSize: 10,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required int maxLength,
    required ValueChanged<String> onChanged,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: HelixColors.slate300),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: TextFormField(
        controller: controller,
        maxLength: maxLength,
        onChanged: onChanged,
        validator: validator,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: HelixColors.deepSlate,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: HelixColors.slate300),
          border: InputBorder.none,
          isDense: true,
          counterText: '',
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildMultiplexDropdown(BuildContext context, int currentValue) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: HelixColors.slate300),
        borderRadius: BorderRadius.circular(4.0),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          value: currentValue,
          icon: const Icon(Icons.unfold_more, color: HelixColors.slate400),
          items: List.generate(
            24,
            (i) => DropdownMenuItem(
              value: i + 1,
              child: Text(
                '${i + 1} vial${i == 0 ? "" : "s"}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: HelixColors.deepSlate,
                ),
              ),
            ),
          ),
          onChanged: (v) {
            if (v != null) {
              ref.read(preRunIngestionProvider.notifier).setMultiplexCount(v);
            }
          },
        ),
      ),
    );
  }

  // ==========================================================================
  // Active Run Dashboard (Post-Initiation)
  // ==========================================================================
  Widget _buildActiveRunDashboard(BuildContext context) {
    final telemetry = ref.watch(operationalTelemetryProvider);
    final preRun = ref.watch(preRunIngestionProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Batch UUID bar
          if (preRun.batchUuid != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 24.0),
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 10.0,
              ),
              decoration: BoxDecoration(
                color: HelixColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(
                  color: HelixColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.fingerprint,
                    color: HelixColors.primary,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'BATCH UUID: ',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: HelixColors.slate500,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    preRun.batchUuid!,
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: HelixColors.deepSlate,
                    ),
                  ),
                ],
              ),
            ),

          // ----------------------------------------------------------------
          // DIRECTIVE 2: Operational & Hardware Telemetry Grid
          // ----------------------------------------------------------------
          _buildSectionLabel(context, 'OPERATIONAL & HARDWARE TELEMETRY'),
          const SizedBox(height: 16),
          _buildTelemetryGrid(context, telemetry),

          // Thermal Mitigation Warning
          if (telemetry.thermalThrottleState) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: HelixColors.clinicalAmber.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8.0),
                border: Border.all(
                  color: HelixColors.clinicalAmber.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.thermostat,
                    color: HelixColors.clinicalAmber,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Thermal Mitigation Status',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: HelixColors.clinicalAmber,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Thermal limit reached. Alignment threads paused. Data ingestion continuing safely.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: HelixColors.deepSlate,
                                height: 1.5,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 40),

          // ----------------------------------------------------------------
          // DIRECTIVE 3: Biological Yield Placeholders
          // ----------------------------------------------------------------
          _buildSectionLabel(context, 'BIOLOGICAL YIELD'),
          const SizedBox(height: 16),
          _buildBiologicalYieldPlaceholders(context),
        ],
      ),
    );
  }

  // ==========================================================================
  // Telemetry Grid
  // ==========================================================================
  Widget _buildTelemetryGrid(
    BuildContext context,
    OperationalTelemetry telemetry,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: HelixColors.slate200),
      ),
      child: Column(
        children: [
          // Row 1
          Row(
            children: [
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'Time Elapsed',
                  value: _formatDuration(telemetry.timeElapsed),
                  icon: Icons.timer_outlined,
                ),
              ),
              _verticalDivider(),
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'Signal Chunks Processed',
                  value: telemetry.chunksProcessed.toString(),
                  icon: Icons.memory,
                ),
              ),
              _verticalDivider(),
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'Reads per Minute (RPM)',
                  value: telemetry.readsPerMinute.toStringAsFixed(1),
                  icon: Icons.speed,
                ),
              ),
            ],
          ),
          _horizontalDivider(),
          // Row 2
          Row(
            children: [
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'Translocation Speed',
                  value:
                      '${telemetry.translocationSpeed.toStringAsFixed(1)} bases/s',
                  icon: Icons.trending_up,
                ),
              ),
              _verticalDivider(),
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'CPU Junction Temperature',
                  value: '${telemetry.cpuCoreTemperature} °C',
                  icon: Icons.thermostat,
                  isWarning: telemetry.isCpuOverheating,
                ),
              ),
              _verticalDivider(),
              Expanded(
                child: _buildTelemetryMemoryCell(
                  context,
                  label: 'Engine Memory Footprint',
                  currentGb: telemetry.ramAllocationActiveGb,
                  capGb: OperationalTelemetry.memoryCapGb,
                  icon: Icons.developer_board,
                ),
              ),
            ],
          ),
          _horizontalDivider(),
          // Row 3
          Row(
            children: [
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'Compressed RAM Buffer',
                  value:
                      '${telemetry.zramSwapUtilizationMb.toStringAsFixed(1)} MB',
                  icon: Icons.data_usage,
                ),
              ),
              _verticalDivider(),
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'SSD Buffer Remaining',
                  value:
                      '${telemetry.ssdCacheRemainingGb.toStringAsFixed(2)} GB',
                  icon: Icons.storage,
                ),
              ),
              _verticalDivider(),
              // Empty cell for balanced grid
              Expanded(
                child: _buildTelemetryCell(
                  context,
                  label: 'Thermal Mitigation Status',
                  value: telemetry.thermalThrottleState
                      ? 'ACTIVE'
                      : 'NOMINAL',
                  icon: Icons.shield_outlined,
                  isWarning: telemetry.thermalThrottleState,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryCell(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    bool isWarning = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isWarning
                    ? HelixColors.clinicalAmber
                    : HelixColors.slate400,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: HelixColors.slate500,
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isWarning
                  ? HelixColors.clinicalAmber
                  : HelixColors.deepSlate,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTelemetryMemoryCell(
    BuildContext context, {
    required String label,
    required double currentGb,
    required double capGb,
    required IconData icon,
  }) {
    final ratio = (currentGb / capGb).clamp(0.0, 1.0);
    final isOverThreshold = currentGb > (capGb * 0.85);

    return Container(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: HelixColors.slate400),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: HelixColors.slate500,
                    fontWeight: FontWeight.w600,
                    fontSize: 10,
                    letterSpacing: 0.3,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${currentGb.toStringAsFixed(2)} GB',
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isOverThreshold
                  ? HelixColors.clinicalAmber
                  : HelixColors.deepSlate,
            ),
          ),
          const SizedBox(height: 6),
          // Visual cap bar
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: HelixColors.slate200,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: ratio,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isOverThreshold
                            ? HelixColors.clinicalAmber
                            : HelixColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '/ ${capGb.toStringAsFixed(1)} GB',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: HelixColors.slate400,
                  fontSize: 9,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1, height: 80, color: HelixColors.slate200);
  }

  Widget _horizontalDivider() {
    return Container(
      width: double.infinity,
      height: 1,
      color: HelixColors.slate200,
    );
  }

  // ==========================================================================
  // DIRECTIVE 3: Biological Yield Placeholders
  // ==========================================================================
  Widget _buildBiologicalYieldPlaceholders(BuildContext context) {
    return Column(
      children: [
        // Nanopore Channel Status — placeholder for 512-grid array
        _buildPlaceholderCard(
          context,
          title: 'Nanopore Channel Status',
          description: 'Placeholder for the 512-grid array visualization.',
          icon: Icons.grid_on,
          height: 220,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            // Read Quality (Q-Scores)
            Expanded(
              child: _buildPlaceholderCard(
                context,
                title: 'Read Quality (Q-Scores)',
                description:
                    'Placeholder for the Phred score histogram.',
                icon: Icons.bar_chart,
                height: 200,
              ),
            ),
            const SizedBox(width: 16),
            // Organism Taxonomy Distribution
            Expanded(
              child: _buildPlaceholderCard(
                context,
                title: 'Organism Taxonomy Distribution',
                description:
                    'Placeholder for the sunburst chart.',
                icon: Icons.donut_large,
                height: 200,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlaceholderCard(
    BuildContext context, {
    required String title,
    required String description,
    required IconData icon,
    required double height,
  }) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: HelixColors.slate200),
      ),
      child: Column(
        children: [
          // Card header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 14.0,
            ),
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: HelixColors.slate200),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: HelixColors.slate400),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: HelixColors.deepSlate,
                  ),
                ),
              ],
            ),
          ),
          // Placeholder body
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 40, color: HelixColors.slate300),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: HelixColors.slate400,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // Section Label
  // ==========================================================================
  Widget _buildSectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: HelixColors.slate500,
        fontSize: 11,
        letterSpacing: 0.5,
      ),
    );
  }

  // ==========================================================================
  // Confirmation Dialog — QoL: prevent accidental run starts
  // ==========================================================================
  void _showInitiateConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded,
                color: HelixColors.clinicalAmber, size: 24),
            const SizedBox(width: 10),
            const Text('Confirm Run Initiation'),
          ],
        ),
        content: const Text(
          'This will lock the device for sequencing. '
          'Ensure the flow cell is inserted and all vials are loaded.\n\n'
          'Do you wish to proceed?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Cancel',
                style: TextStyle(color: HelixColors.slate500)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              if (_formKey.currentState?.validate() ?? false) {
                _runStartTime = DateTime.now();
                ref.read(preRunIngestionProvider.notifier).initiateRun();
                ref
                    .read(hardwareTelemetryProvider.notifier)
                    .setHwState(HwState.hwStateActive);

                // Invoke the Rust engine with the correct payload and profile
                _startEngine();
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: HelixColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Initiate Run'),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // Engine Invocation — starts the Rust backend with the correct payload
  // ==========================================================================
  Future<void> _startEngine() async {
    final engine = ref.read(engineServiceProvider);
    final preRun = ref.read(preRunIngestionProvider);
    final profile = preRun.executionMode.toLowerCase(); // 'triage' or 'lab'

    // Determine payload: manual file override or default live stream path
    final payload = preRun.payloadFilePath ??
        'data/raw_signal/live_stream.pod5';

    // Run engine in background — it will write barcode_results to SQLite
    // When the process completes, transition hw state to completed
    engine.runEngine(
      payload,
      executionProfile: profile,
      batchUuid: preRun.batchUuid,
    ).then((_) {
      if (mounted) {
        final hwState = ref.read(hardwareTelemetryProvider);
        if (hwState == HwState.hwStateActive) {
          ref
              .read(hardwareTelemetryProvider.notifier)
              .setHwState(HwState.hwStateCompleted);
        }
      }
    });
  }

  // ==========================================================================
  // Simulate Completion — debug trigger (long-press HELIXEDGE logo)
  // ==========================================================================
  void _simulateCompletion() {
    final hwState = ref.read(hardwareTelemetryProvider);
    if (hwState == HwState.hwStateActive) {
      ref
          .read(hardwareTelemetryProvider.notifier)
          .setHwState(HwState.hwStateCompleted);
    }
  }

  // ==========================================================================
  // Utilities
  // ==========================================================================
  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}
