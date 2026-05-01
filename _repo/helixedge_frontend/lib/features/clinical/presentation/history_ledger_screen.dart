import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import '../../../shared/app_theme.dart';
import '../../../shared/database_service.dart';
import '../application/history_ledger_provider.dart';
import '../application/pdf_export_service.dart';

// ============================================================================
// Clinical History Ledger Screen — Production-ready
// ============================================================================
class HistoryLedgerScreen extends ConsumerStatefulWidget {
  const HistoryLedgerScreen({super.key});

  @override
  ConsumerState<HistoryLedgerScreen> createState() =>
      _HistoryLedgerScreenState();
}

class _HistoryLedgerScreenState extends ConsumerState<HistoryLedgerScreen> {
  bool _sortAscending = false;
  int _sortColumnIndex = 0;
  int _currentPage = 0;
  static const int _rowsPerPage = 10;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ledgerState = ref.watch(historyLedgerProvider);

    // Filter records by search query
    final filteredRecords = _searchQuery.isEmpty
        ? ledgerState.records
        : ledgerState.records.where((r) {
            final q = _searchQuery.toLowerCase();
            return r.batchUuidFull.toLowerCase().contains(q) ||
                r.batchUuidShort.toLowerCase().contains(q) ||
                r.clinicOriginId.toLowerCase().contains(q) ||
                r.operatorId.toLowerCase().contains(q) ||
                r.runMode.toLowerCase().contains(q) ||
                r.runCompletionState.toLowerCase().contains(q);
          }).toList();

    // Pagination
    final totalPages = (filteredRecords.length / _rowsPerPage).ceil();
    final startIdx = _currentPage * _rowsPerPage;
    final endIdx = (startIdx + _rowsPerPage).clamp(0, filteredRecords.length);
    final pageRecords = filteredRecords.sublist(startIdx, endIdx);

    return Scaffold(
      backgroundColor: HelixColors.clinicalOffWhite,
      body: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: ledgerState.isLoading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          color: HelixColors.primary,
                          strokeWidth: 2,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Loading clinical history...',
                          style: TextStyle(
                            color: HelixColors.slate500,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Clinical History Ledger',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: HelixColors.deepSlate,
                                    letterSpacing: -0.5,
                                  ),
                            ),
                            Row(
                              children: [
                                Text(
                                  '${filteredRecords.length} RECORDS',
                                  style: const TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontWeight: FontWeight.w500,
                                    color: HelixColors.slate400,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.refresh,
                                      color: HelixColors.slate400, size: 20),
                                  tooltip: 'Refresh from database',
                                  onPressed: () => ref
                                      .read(historyLedgerProvider.notifier)
                                      .refresh(),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'All past sequencing runs with batch identifiers, detection summaries, and audit trail.',
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: HelixColors.slate500,
                                    height: 1.5,
                                  ),
                        ),
                        const SizedBox(height: 20),

                        // ---- Statistics Banner ----
                        _buildStatsBanner(context, ledgerState.stats),
                        const SizedBox(height: 20),

                        // ---- Search Bar ----
                        _buildSearchBar(context),
                        const SizedBox(height: 20),

                        // ---- Data Table ----
                        if (filteredRecords.isEmpty)
                          _buildEmptyState(context)
                        else
                          Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(color: HelixColors.slate200),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12.0),
                              child: DataTable(
                                sortColumnIndex: _sortColumnIndex,
                                sortAscending: _sortAscending,
                                headingRowColor: WidgetStateProperty.all(
                                  HelixColors.slate50,
                                ),
                                headingTextStyle: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: HelixColors.slate500,
                                      fontSize: 10,
                                      letterSpacing: 0.5,
                                    ),
                                dataTextStyle: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: HelixColors.deepSlate,
                                    ),
                                columnSpacing: 24,
                                columns: [
                                  DataColumn(
                                    label: const Text('BATCH DATE & TIME'),
                                    onSort: (colIdx, asc) =>
                                        _onSort(colIdx, asc),
                                  ),
                                  const DataColumn(
                                      label: Text('RUN ID (SHORT)')),
                                  const DataColumn(
                                    label: Text('VIALS SEQUENCED'),
                                    numeric: true,
                                  ),
                                  const DataColumn(
                                    label: Text('TOTAL POSITIVES FOUND'),
                                  ),
                                  const DataColumn(
                                    label: Text('CRITICAL AMR ALERTS'),
                                  ),
                                  const DataColumn(
                                      label: Text('EXECUTION MODE')),
                                  const DataColumn(
                                      label: Text('RUN STATUS')),
                                  const DataColumn(label: Text('ACTIONS')),
                                ],
                                rows: pageRecords.map((record) {
                                  return _buildDataRow(context, record);
                                }).toList(),
                              ),
                            ),
                          ),

                        // ---- Pagination Controls ----
                        if (filteredRecords.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                'Page ${_currentPage + 1} of ${totalPages.clamp(1, 999)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: HelixColors.slate500,
                                    ),
                              ),
                              const SizedBox(width: 16),
                              IconButton(
                                icon: const Icon(
                                  Icons.chevron_left,
                                  color: HelixColors.slate400,
                                ),
                                onPressed: _currentPage > 0
                                    ? () => setState(() => _currentPage--)
                                    : null,
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.chevron_right,
                                  color: HelixColors.slate400,
                                ),
                                onPressed: _currentPage < totalPages - 1
                                    ? () => setState(() => _currentPage++)
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // Statistics Banner — aggregate QoL widget
  // ==========================================================================
  Widget _buildStatsBanner(BuildContext context, Map<String, int> stats) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HelixColors.slate200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatCell(context,
              label: 'Total Runs',
              value: '${stats['total_runs'] ?? 0}',
              icon: Icons.science_outlined,
              color: HelixColors.primary),
          _buildStatDivider(),
          _buildStatCell(context,
              label: 'Vials Processed',
              value: '${stats['total_vials'] ?? 0}',
              icon: Icons.biotech,
              color: HelixColors.deepSlate),
          _buildStatDivider(),
          _buildStatCell(context,
              label: 'Total Positives',
              value: '${stats['total_positives'] ?? 0}',
              icon: Icons.coronavirus,
              color: HelixColors.clinicalAmber),
          _buildStatDivider(),
          _buildStatCell(context,
              label: 'Critical AMR Alerts',
              value: '${stats['total_critical_amr'] ?? 0}',
              icon: Icons.warning_amber_rounded,
              color: HelixColors.softenedCrimson),
        ],
      ),
    );
  }

  Widget _buildStatCell(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'JetBrains Mono',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: HelixColors.slate500,
                fontSize: 10,
                letterSpacing: 0.3,
              ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      width: 1,
      height: 48,
      color: HelixColors.slate200,
    );
  }

  // ==========================================================================
  // Search Bar
  // ==========================================================================
  Widget _buildSearchBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: HelixColors.slate200),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (v) => setState(() {
          _searchQuery = v;
          _currentPage = 0;
        }),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: HelixColors.deepSlate,
            ),
        decoration: InputDecoration(
          hintText: 'Search by UUID, clinic, operator, mode...',
          hintStyle: const TextStyle(
            color: HelixColors.slate400,
            fontSize: 13,
          ),
          prefixIcon:
              const Icon(Icons.search, color: HelixColors.slate400, size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear,
                      color: HelixColors.slate400, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                      _currentPage = 0;
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  // ==========================================================================
  // Empty State
  // ==========================================================================
  Widget _buildEmptyState(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: HelixColors.slate200),
      ),
      child: Column(
        children: [
          Icon(Icons.inventory_2_outlined,
              size: 48, color: HelixColors.slate300),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty
                ? 'No records match your search.'
                : 'No sequencing runs recorded yet.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: HelixColors.slate500,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Try adjusting your search terms.'
                : 'Completed runs will appear here automatically.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: HelixColors.slate400,
                  fontStyle: FontStyle.italic,
                ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // Header
  // ==========================================================================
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
              GestureDetector(
                onTap: () => context.go('/dashboard'),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  child: Text(
                    'Dashboard',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          color: HelixColors.slate500,
                        ),
                  ),
                ),
              ),
              const SizedBox(width: 32),
              Container(
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  border: Border(
                    bottom:
                        BorderSide(color: HelixColors.primary, width: 2),
                  ),
                ),
                child: Text(
                  'History Ledger',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: HelixColors.deepSlate,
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

  // ==========================================================================
  // Data Row — with row color-coding
  // ==========================================================================
  DataRow _buildDataRow(BuildContext context, BatchRunRecord record) {
    final dateTime = DateTime.fromMillisecondsSinceEpoch(
      record.runTimestamp * 1000,
    );
    final dateStr =
        '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} '
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

    final hasCritical = record.amrAlertCount > 0;
    final hasPositives = record.totalPathogensFlagged > 0;

    // Row color-coding: crimson tint for critical AMR,
    // amber tint for positives, green tint for clean
    Color rowColor;
    if (hasCritical) {
      rowColor = HelixColors.softenedCrimson.withValues(alpha: 0.04);
    } else if (hasPositives) {
      rowColor = HelixColors.clinicalAmber.withValues(alpha: 0.04);
    } else {
      rowColor = HelixColors.emerald.withValues(alpha: 0.03);
    }

    return DataRow(
      color: WidgetStateProperty.all(rowColor),
      cells: [
        DataCell(
          Text(
            dateStr,
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 12,
            ),
          ),
        ),
        DataCell(
          Text(
            record.batchUuidShort,
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        DataCell(Text(record.totalBarcodesFound.toString())),
        DataCell(
          Text('${record.totalPathogensFlagged}/${record.totalSamples}'),
        ),
        DataCell(
          Text(
            '${record.amrAlertCount} Critical',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: hasCritical
                  ? HelixColors.softenedCrimson
                  : HelixColors.slate500,
            ),
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: record.runMode == 'Triage'
                  ? HelixColors.clinicalAmber.withValues(alpha: 0.1)
                  : HelixColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              record.runMode,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: record.runMode == 'Triage'
                    ? HelixColors.clinicalAmber
                    : HelixColors.primary,
              ),
            ),
          ),
        ),
        DataCell(
          Text(
            record.runCompletionState,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: record.runCompletionState == 'Completed'
                  ? HelixColors.emerald
                  : HelixColors.clinicalAmber,
            ),
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildActionButton(
                context,
                label: 'Reprint',
                icon: Icons.print,
                onPressed: () => _reprintPdf(record),
              ),
              const SizedBox(width: 4),
              _buildActionButton(
                context,
                label: 'Save PDF',
                icon: Icons.save_alt,
                onPressed: () => _savePdfToFile(record),
              ),
              const SizedBox(width: 4),
              _buildActionButton(
                context,
                label: 'Delete',
                icon: Icons.delete_outline,
                onPressed: () => _confirmDelete(context, record),
                isDanger: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
    bool isDanger = false,
  }) {
    return SizedBox(
      height: 28,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 14),
        label: Text(label, style: const TextStyle(fontSize: 10)),
        style: OutlinedButton.styleFrom(
          foregroundColor:
              isDanger ? HelixColors.softenedCrimson : HelixColors.slate500,
          side: BorderSide(
            color: isDanger
                ? HelixColors.softenedCrimson.withValues(alpha: 0.3)
                : HelixColors.slate300,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }

  // ==========================================================================
  // Actions
  // ==========================================================================
  Future<void> _reprintPdf(BatchRunRecord record) async {
    final pdfService = ref.read(pdfExportServiceProvider);
    final dbService = ref.read(databaseServiceProvider);

    // Fetch real barcode results from DB
    final results =
        await dbService.getBarcodeResultsForBatch(record.batchUuidFull);

    final metadata = _buildMetadataFromRecord(record);
    final success =
        await pdfService.spoolToPrinter(metadata: metadata, results: results);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? 'PDF spooled to printer.'
              : 'PDF generation failed. Check printer connection.'),
          backgroundColor: success ? HelixColors.emerald : HelixColors.softenedCrimson,
        ),
      );
    }
  }

  Future<void> _savePdfToFile(BatchRunRecord record) async {
    final pdfService = ref.read(pdfExportServiceProvider);
    final dbService = ref.read(databaseServiceProvider);

    final results =
        await dbService.getBarcodeResultsForBatch(record.batchUuidFull);
    final metadata = _buildMetadataFromRecord(record);

    // Save to Documents directory
    final docsDir = await getApplicationDocumentsDirectory();
    final fileName =
        'HelixEdge_Report_${record.batchUuidShort.replaceAll('.', '')}_${record.runTimestamp}.pdf';
    final filePath = '${docsDir.path}/$fileName';

    final success = await pdfService.savePdfToFile(
      filePath: filePath,
      metadata: metadata,
      results: results,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success
              ? 'PDF saved: $fileName'
              : 'Failed to save PDF.'),
          backgroundColor: success ? HelixColors.emerald : HelixColors.softenedCrimson,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _confirmDelete(BuildContext context, BatchRunRecord record) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Icon(Icons.delete_forever,
                color: HelixColors.softenedCrimson, size: 24),
            const SizedBox(width: 10),
            const Text('Delete Record'),
          ],
        ),
        content: Text(
          'This will permanently remove batch ${record.batchUuidShort} '
          'and all associated barcode results from the local database.\n\n'
          'This action cannot be undone.',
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
              ref
                  .read(historyLedgerProvider.notifier)
                  .deleteRecord(record.batchUuidFull);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: HelixColors.softenedCrimson,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  BatchReportMetadata _buildMetadataFromRecord(BatchRunRecord record) {
    final String executionModeString;
    switch (record.runMode) {
      case 'Triage':
        executionModeString =
            record.executionModeString ?? 'Triage Mode (Rapid/Finite)';
      case 'Lab':
        executionModeString =
            record.executionModeString ?? 'Lab Mode (Exhaustive/Parallel)';
      default:
        executionModeString = record.executionModeString ?? record.runMode;
    }

    return BatchReportMetadata(
      batchUuid: record.batchUuidFull,
      clinicOriginId: record.clinicOriginId,
      timestampStart: record.timestampStart ??
          DateTime.fromMillisecondsSinceEpoch(record.runTimestamp * 1000)
              .toIso8601String(),
      timestampEnd: record.timestampEnd ??
          DateTime.fromMillisecondsSinceEpoch(
                  record.runTimestamp * 1000 + 3600000)
              .toIso8601String(),
      executionModeString: executionModeString,
      operatorId: record.operatorId,
      softwareVersion:
          record.softwareVersion ?? 'HelixEdge v1.0.0-rc1 (build 2026.05)',
      deviceSerialNumber:
          record.deviceSerialNumber ?? 'ONT-MinION-Mk1B / USB3.1-Gen2',
    );
  }

  // ==========================================================================
  // Sorting
  // ==========================================================================
  void _onSort(int columnIndex, bool ascending) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _sortAscending = ascending;
    });
    ref.read(historyLedgerProvider.notifier).sortByDate(ascending: ascending);
  }
}
