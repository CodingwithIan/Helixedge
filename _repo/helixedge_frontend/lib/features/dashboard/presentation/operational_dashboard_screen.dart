import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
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
  bool _isCompletionRunning = false;

  // Completed run data — populated when engine finishes, shown on results screen
  List<BarcodeResult>? _completedResults;
  BatchReportMetadata? _completedMetadata;
  String? _completedBatchUuid;
  String? _completedExecutionMode;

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
    final isRunCompleted = hwState == HwState.hwStateCompleted;

    // Listen for active → completed transition.
    ref.listen<HwState>(hardwareTelemetryProvider, (previous, next) {
      if (previous == HwState.hwStateActive &&
          next == HwState.hwStateCompleted &&
          !_isCompletionRunning) {
        _onRunCompleted();
      }
    });

    // Determine which view to show
    Widget body;
    if (isRunCompleted && _completedResults != null) {
      body = _buildResultsScreen(context);
    } else if (isRunActive) {
      body = _buildActiveRunDashboard(context);
    } else {
      body = _buildPreRunForm(context, preRun);
    }

    return Scaffold(
      backgroundColor: HelixColors.clinicalOffWhite,
      body: Column(
        children: [
          _buildHeader(context, hwState),
          Expanded(child: body),
        ],
      ),
    );
  }

  // ==========================================================================
  // Run completion handler — prepares data for the results screen
  // ==========================================================================
  Future<void> _onRunCompleted() async {
    if (_isCompletionRunning) return;
    _isCompletionRunning = true;

    try {
      final preRun = ref.read(preRunIngestionProvider);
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

      // 1. Fetch barcode results from SQLite
      List<BarcodeResult> results = [];
      try {
        results = await dbService.getBarcodeResultsForBatch(batchUuid);
      } catch (_) {}

      // Build metadata
      final metadata = BatchReportMetadata(
        batchUuid: batchUuid,
        clinicOriginId: preRun.clinicOriginId,
        timestampStart: (_runStartTime ?? now).toIso8601String(),
        timestampEnd: now.toIso8601String(),
        executionModeString: executionModeString,
        operatorId: preRun.operatorId,
      );

      // Compute summary counts
      final positiveCount = results.where((r) => r.isPositive).length;
      final criticalCount = results
          .expand((r) => r.amrMarkersArray)
          .where((a) => a.isCritical)
          .length;

      // 2. Persist batch run record to SQLite
      try {
        await ref.read(historyLedgerProvider.notifier).addRecord(
          BatchRunRecord(
            runTimestamp: now.millisecondsSinceEpoch ~/ 1000,
            batchUuidShort: 'UUID-${batchUuid.length >= 4 ? batchUuid.substring(0, 4) : batchUuid}...',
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
      } catch (_) {}

      // 3. Store results for the results screen (don't auto-save PDF)
      if (mounted) {
        setState(() {
          _completedResults = results;
          _completedMetadata = metadata;
          _completedBatchUuid = batchUuid;
          _completedExecutionMode = executionMode;
          _isCompletionRunning = false;
        });
      } else {
        _isCompletionRunning = false;
      }
    } catch (e) {
      _isCompletionRunning = false;
    }
  }

  // ==========================================================================
  // User action: Save PDF with file picker
  // ==========================================================================
  Future<void> _savePdfAs() async {
    if (_completedMetadata == null || _completedResults == null) return;

    final pdfService = ref.read(pdfExportServiceProvider);
    final defaultName = 'HelixEdge_BatchReport_${_completedBatchUuid ?? "report"}';

    // 1. Show filename dialog
    final filenameController = TextEditingController(text: '$defaultName.pdf');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Batch Report PDF'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter a filename for the report:',
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                color: HelixColors.slate500,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: filenameController,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: 'report.pdf',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear, size: 16),
                  onPressed: () => filenameController.clear(),
                ),
              ),
              style: const TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.folder_open, size: 16),
            label: const Text('Choose Location'),
            style: ElevatedButton.styleFrom(
              backgroundColor: HelixColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // 2. Pick directory
    try {
      final dirPath = await FilePicker.getDirectoryPath(
        dialogTitle: 'Select save location',
      );

      if (dirPath != null) {
        var filename = filenameController.text.trim();
        if (filename.isEmpty) filename = '$defaultName.pdf';
        if (!filename.endsWith('.pdf')) filename = '$filename.pdf';

        final filePath = '$dirPath/$filename';
        final saved = await pdfService.savePdfToFile(
          filePath: filePath,
          metadata: _completedMetadata!,
          results: _completedResults!,
        );
        if (mounted && saved) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('PDF saved to: $filePath'),
              backgroundColor: HelixColors.emerald,
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save PDF. Please try again.'),
            backgroundColor: HelixColors.softenedCrimson,
          ),
        );
      }
    }
    filenameController.dispose();
  }

  // ==========================================================================
  // User action: Quick save to Documents
  // ==========================================================================
  Future<void> _quickSavePdf() async {
    if (_completedMetadata == null || _completedResults == null) return;

    final pdfService = ref.read(pdfExportServiceProvider);
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final pdfDir = Directory('${appDir.path}/helixedge_reports');
      if (!pdfDir.existsSync()) {
        pdfDir.createSync(recursive: true);
      }
      final pdfPath = '${pdfDir.path}/HelixEdge_BatchReport_${_completedBatchUuid}.pdf';
      final saved = await pdfService.savePdfToFile(
        filePath: pdfPath,
        metadata: _completedMetadata!,
        results: _completedResults!,
      );
      if (mounted && saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF saved to: $pdfPath'),
            backgroundColor: HelixColors.emerald,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (_) {}
  }

  // ==========================================================================
  // User action: Start a new run (reset state)
  // ==========================================================================
  void _startNewRun() {
    setState(() {
      _completedResults = null;
      _completedMetadata = null;
      _completedBatchUuid = null;
      _completedExecutionMode = null;
      _runStartTime = null;
    });
    ref.read(liveResultsProvider.notifier).clear();
    _clinicController.clear();
    _operatorController.clear();
    ref
        .read(hardwareTelemetryProvider.notifier)
        .setHwState(HwState.hwStateReady);
  }

  // ==========================================================================
  // Results Screen — shown after sequencing completes
  // ==========================================================================
  Widget _buildResultsScreen(BuildContext context) {
    final results = _completedResults ?? [];
    final positiveCount = results.where((r) => r.isPositive).length;
    final negativeCount = results.length - positiveCount;
    final criticalCount = results
        .expand((r) => r.amrMarkersArray)
        .where((a) => a.isCritical)
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Completion Banner ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: HelixColors.emerald.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: HelixColors.emerald.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: HelixColors.emerald.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: HelixColors.emerald,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SEQUENCING RUN COMPLETE',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: HelixColors.emerald,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Batch ${_completedBatchUuid ?? "N/A"} • ${_completedExecutionMode ?? "Triage"} Mode • ${results.length} barcodes processed',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: HelixColors.deepSlate,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Summary Statistics ──
          Row(
            children: [
              _buildStatCard(
                context,
                label: 'Total Barcodes',
                value: '${results.length}',
                icon: Icons.qr_code_2,
                color: HelixColors.primary,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                context,
                label: 'Pathogens Detected',
                value: '$positiveCount',
                icon: Icons.coronavirus_outlined,
                color: positiveCount > 0
                    ? HelixColors.softenedCrimson
                    : HelixColors.emerald,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                context,
                label: 'Negative / Clean',
                value: '$negativeCount',
                icon: Icons.verified_outlined,
                color: HelixColors.emerald,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                context,
                label: 'Critical AMR',
                value: '$criticalCount',
                icon: Icons.warning_amber,
                color: criticalCount > 0
                    ? HelixColors.softenedCrimson
                    : HelixColors.slate400,
              ),
            ],
          ),
          const SizedBox(height: 32),

          // ── Results Table ──
          _buildSectionLabel(context, 'BARCODE RESULTS'),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: HelixColors.slate200),
            ),
            child: Column(
              children: [
                // Table header
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: HelixColors.slate50,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12),
                    ),
                    border: const Border(
                      bottom: BorderSide(color: HelixColors.slate200),
                    ),
                  ),
                  child: Row(
                    children: [
                      _tableHeader(context, 'BARCODE ID', flex: 2),
                      _tableHeader(context, 'PATHOGEN', flex: 3),
                      _tableHeader(context, 'CONFIDENCE', flex: 1),
                      _tableHeader(context, 'AMR MARKERS', flex: 3),
                      _tableHeader(context, 'DIRECTIVE', flex: 3),
                      _tableHeader(context, 'STATUS', flex: 1),
                    ],
                  ),
                ),
                // Rows
                if (results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'No barcode results recorded for this batch.',
                      style: TextStyle(
                        color: HelixColors.slate400,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                else
                  ...results.map((r) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: r.isPositive
                          ? HelixColors.softenedCrimson.withValues(alpha: 0.03)
                          : Colors.white,
                      border: const Border(
                        bottom: BorderSide(
                          color: HelixColors.slate200, width: 0.5,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            r.barcodeIdentifier,
                            style: const TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: HelixColors.deepSlate,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            r.primaryPathogenName,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: r.isPositive
                                  ? HelixColors.softenedCrimson
                                  : HelixColors.emerald,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            '${r.pathogenConfidencePct.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 11,
                              color: HelixColors.deepSlate,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Wrap(
                            spacing: 4,
                            children: r.amrMarkersArray.map((a) =>
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: a.isCritical
                                      ? HelixColors.softenedCrimson
                                          .withValues(alpha: 0.1)
                                      : HelixColors.slate200,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  a.isCritical
                                      ? '[CRITICAL] ${a.name}'
                                      : a.name,
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: a.isCritical
                                        ? HelixColors.softenedCrimson
                                        : HelixColors.slate500,
                                  ),
                                ),
                              ),
                            ).toList(),
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(
                            r.clinicalDirectiveText,
                            style: const TextStyle(
                              fontSize: 10,
                              fontStyle: FontStyle.italic,
                              color: HelixColors.slate500,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 2,
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: r.isPositive
                                  ? HelixColors.softenedCrimson
                                      .withValues(alpha: 0.1)
                                  : HelixColors.emerald.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              r.isPositive ? 'POS' : 'NEG',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: r.isPositive
                                    ? HelixColors.softenedCrimson
                                    : HelixColors.emerald,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // ── Action Buttons ──
          _buildSectionLabel(context, 'REPORT ACTIONS'),
          const SizedBox(height: 12),
          Row(
            children: [
              // Save PDF As...
              Expanded(
                child: _buildActionButton(
                  context,
                  icon: Icons.save_as_outlined,
                  label: 'Save PDF As...',
                  description: 'Choose filename and location',
                  color: HelixColors.primary,
                  onTap: _savePdfAs,
                ),
              ),
              const SizedBox(width: 16),
              // Quick Save
              Expanded(
                child: _buildActionButton(
                  context,
                  icon: Icons.download_outlined,
                  label: 'Quick Save',
                  description: 'Save to Documents/helixedge_reports/',
                  color: HelixColors.emerald,
                  onTap: _quickSavePdf,
                ),
              ),
              const SizedBox(width: 16),
              // View History
              Expanded(
                child: _buildActionButton(
                  context,
                  icon: Icons.history,
                  label: 'View History',
                  description: 'Open the Clinical History Ledger',
                  color: HelixColors.slate500,
                  onTap: () => context.go('/history'),
                ),
              ),
              const SizedBox(width: 16),
              // Start New Run
              Expanded(
                child: _buildActionButton(
                  context,
                  icon: Icons.replay,
                  label: 'Start New Run',
                  description: 'Reset and begin a new sequencing batch',
                  color: HelixColors.clinicalAmber,
                  onTap: _startNewRun,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: HelixColors.slate200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 16, color: color),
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
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: HelixColors.slate200),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: HelixColors.deepSlate,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: HelixColors.slate400,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
              Image.asset(
                'assets/images/logo.png',
                width: 24,
                height: 24,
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
          _buildLiveResultsFeed(context),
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
  // Live Results Feed — shows barcode results as they arrive from the engine
  // ==========================================================================
  Widget _buildLiveResultsFeed(BuildContext context) {
    final liveResults = ref.watch(liveResultsProvider);

    if (liveResults.isEmpty) {
      return Container(
        width: double.infinity,
        height: 180,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.0),
          border: Border.all(color: HelixColors.slate200),
        ),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: HelixColors.slate200)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.biotech, size: 16, color: HelixColors.slate400),
                  const SizedBox(width: 8),
                  Text(
                    'LIVE BARCODE RESULTS',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: HelixColors.deepSlate,
                    ),
                  ),
                ],
              ),
            ),
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: HelixColors.primary,
                      ),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Awaiting barcode results from engine...',
                      style: TextStyle(
                        color: HelixColors.slate400,
                        fontStyle: FontStyle.italic,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: HelixColors.slate200),
      ),
      child: Column(
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: HelixColors.slate200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.biotech, size: 16, color: HelixColors.primary),
                    const SizedBox(width: 8),
                    Text(
                      'LIVE BARCODE RESULTS',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: HelixColors.deepSlate,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: HelixColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${liveResults.length} processed',
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: HelixColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Table header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: HelixColors.slate50,
              border: const Border(bottom: BorderSide(color: HelixColors.slate200)),
            ),
            child: Row(
              children: [
                _tableHeader(context, 'READ ID', flex: 2),
                _tableHeader(context, 'PATHOGEN', flex: 3),
                _tableHeader(context, 'SCORE', flex: 1),
                _tableHeader(context, 'AMR PROFILE', flex: 3),
                _tableHeader(context, 'STATUS', flex: 1),
              ],
            ),
          ),
          // Result rows
          ...liveResults.reversed.take(12).map((r) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: HelixColors.slate200, width: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    r.readId,
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: HelixColors.deepSlate,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    r.pathogen,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: r.isPositive
                          ? HelixColors.softenedCrimson
                          : HelixColors.emerald,
                    ),
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Text(
                    '${r.confidence.toStringAsFixed(0)}%',
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 11,
                      color: HelixColors.deepSlate,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    r.amrProfile.length > 30
                        ? '${r.amrProfile.substring(0, 30)}...'
                        : r.amrProfile,
                    style: TextStyle(
                      fontSize: 10,
                      color: r.amrProfile.contains('Mutation')
                          ? HelixColors.softenedCrimson
                          : HelixColors.slate500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Expanded(
                  flex: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: r.isPositive
                          ? HelixColors.softenedCrimson.withValues(alpha: 0.1)
                          : HelixColors.emerald.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      r.isPositive ? 'POS' : 'NEG',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: r.isPositive
                            ? HelixColors.softenedCrimson
                            : HelixColors.emerald,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )),
          if (liveResults.length > 12)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                '... and ${liveResults.length - 12} more results',
                style: const TextStyle(
                  color: HelixColors.slate400,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tableHeader(BuildContext context, String text, {int flex = 1}) {
    return Expanded(
      flex: flex,
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: HelixColors.slate500,
          fontWeight: FontWeight.w700,
          fontSize: 9,
          letterSpacing: 0.5,
        ),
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
    final profile = preRun.executionMode.toLowerCase();

    // Clear previous live results
    ref.read(liveResultsProvider.notifier).clear();

    // Wire the live results callback
    engine.onLiveResult = (json) {
      if (mounted) {
        ref.read(liveResultsProvider.notifier).addFromJson(json);
      }
    };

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
