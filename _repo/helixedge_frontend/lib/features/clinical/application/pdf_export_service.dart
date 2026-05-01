import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// ---------------------------------------------------------------------------
// Data model for a single barcode result block
//
// Field identifiers aligned to newdoc.md Section 4.2:
//   barcode_identifier, primary_pathogen_name, pathogen_confidence_pct,
//   amr_markers_array, clinical_directive_text, average_read_depth
// ---------------------------------------------------------------------------
class BarcodeResult {
  /// barcode_identifier — Bold, Large Font (e.g., "BARCODE 04").
  final String barcodeIdentifier;

  /// primary_pathogen_name — Crimson if pathogenic, Emerald if sterile.
  final String primaryPathogenName;

  /// Whether pathogenic (true) or sterile (false).
  final bool isPositive;

  /// pathogen_confidence_pct — Percentage in parentheses.
  final double pathogenConfidencePct;

  /// amr_markers_array — Bulleted list, [CRITICAL] prefix if critical.
  final List<AmrEntry> amrMarkersArray;

  /// clinical_directive_text — Italicized, prominent text block.
  final String clinicalDirectiveText;

  /// average_read_depth — Small font, secondary text positioning.
  final int averageReadDepth;

  const BarcodeResult({
    required this.barcodeIdentifier,
    required this.primaryPathogenName,
    required this.isPositive,
    required this.pathogenConfidencePct,
    required this.amrMarkersArray,
    required this.clinicalDirectiveText,
    required this.averageReadDepth,
  });
}

class AmrEntry {
  final String name;
  final bool isCritical;
  const AmrEntry({required this.name, this.isCritical = false});
}

// ---------------------------------------------------------------------------
// Batch Report Metadata
//
// Field identifiers aligned to newdoc.md Section 4.1:
//   batch_uuid, clinic_origin_id, timestamp_start, timestamp_end,
//   execution_mode_string, operator_id, software_version,
//   device_serial_number
// ---------------------------------------------------------------------------
class BatchReportMetadata {
  /// batch_uuid — Cryptographic uniqueness to the batch file.
  final String batchUuid;

  /// clinic_origin_id — Identifies the facility for epidemiological tracking.
  final String clinicOriginId;

  /// timestamp_start — Formatted strictly as ISO 8601.
  final String timestampStart;

  /// timestamp_end — Formatted strictly as ISO 8601.
  final String timestampEnd;

  /// execution_mode_string — "Triage Mode (Rapid/Finite)" or
  /// "Lab Mode (Exhaustive/Parallel)".
  final String executionModeString;

  /// operator_id — Ensures personnel accountability.
  final String operatorId;

  /// software_version — Tracks algorithmic state utilized.
  final String softwareVersion;

  /// device_serial_number — Traceability to the physical MinION peripheral.
  final String deviceSerialNumber;

  const BatchReportMetadata({
    required this.batchUuid,
    required this.clinicOriginId,
    required this.timestampStart,
    required this.timestampEnd,
    required this.executionModeString,
    required this.operatorId,
    this.softwareVersion = 'HelixEdge v1.0.0-rc1 (build 2026.05)',
    this.deviceSerialNumber = 'ONT-MinION-Mk1B / USB3.1-Gen2',
  });
}

// ---------------------------------------------------------------------------
// PDF Export Service
// ---------------------------------------------------------------------------
class PdfExportService {
  /// Generate the Master Batch Report PDF and return its bytes.
  Future<Uint8List> generateBatchReport({
    required BatchReportMetadata metadata,
    required List<BarcodeResult> results,
  }) async {
    // Load logo from assets for PDF embedding
    pw.MemoryImage? logoImage;
    try {
      final logoBytes = await rootBundle.load('assets/images/logo.png');
      logoImage = pw.MemoryImage(logoBytes.buffer.asUint8List());
    } catch (_) {
      // Logo load failure is non-fatal — PDF renders without it
    }

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildPageHeader(context, logoImage: logoImage),
        footer: (context) => _buildPageFooter(context, metadata),
        build: (context) => [
          // Title with logo
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              if (logoImage != null)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(right: 12),
                  child: pw.Image(logoImage, width: 36, height: 36),
                ),
              pw.Expanded(
                child: pw.Text(
                  'HELIXEDGE: MULTIPLEXED GENOMIC SURVEILLANCE\nMASTER BATCH REPORT',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                  ),
                  textAlign: pw.TextAlign.center,
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // Header Metadata Block
          _buildMetadataBlock(metadata),
          pw.SizedBox(height: 24),
          pw.Divider(thickness: 1),
          pw.SizedBox(height: 16),

          // Results Grid — loop through each barcode
          if (results.isEmpty)
            pw.Center(
              child: pw.Padding(
                padding: const pw.EdgeInsets.all(40),
                child: pw.Text(
                  'No barcode results detected for this batch.',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontStyle: pw.FontStyle.italic,
                    color: PdfColors.grey600,
                  ),
                ),
              ),
            )
          else
            ...results.expand((result) => [
              _buildBarcodeResultBlock(result),
              pw.SizedBox(height: 8),
              _buildAnalogBridge(),
              pw.SizedBox(height: 20),
              pw.Divider(thickness: 0.5, color: PdfColors.grey400),
              pw.SizedBox(height: 16),
            ]),
        ],
      ),
    );

    return pdf.save();
  }

  /// Spool the PDF to the OS print dialog via the `printing` package.
  /// Returns true if successful, false if an error occurred.
  Future<bool> spoolToPrinter({
    required BatchReportMetadata metadata,
    required List<BarcodeResult> results,
  }) async {
    try {
      await Printing.layoutPdf(
        name: 'HelixEdge_BatchReport_${metadata.batchUuid}',
        onLayout: (_) => generateBatchReport(
          metadata: metadata,
          results: results,
        ),
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Save the PDF directly to a file path (for USB export / Save-to-File).
  Future<bool> savePdfToFile({
    required String filePath,
    required BatchReportMetadata metadata,
    required List<BarcodeResult> results,
  }) async {
    try {
      final bytes = await generateBatchReport(
        metadata: metadata,
        results: results,
      );
      final file = File(filePath);
      await file.writeAsBytes(bytes);
      return true;
    } catch (e) {
      return false;
    }
  }

  // =========================================================================
  // Page Header / Footer
  // =========================================================================
  pw.Widget _buildPageHeader(pw.Context context, {pw.MemoryImage? logoImage}) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Row(
            children: [
              if (logoImage != null) ...[  
                pw.Image(logoImage, width: 16, height: 16),
                pw.SizedBox(width: 6),
              ],
              pw.Text(
                'HELIXEDGE',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
          pw.Text(
            'CONFIDENTIAL - CLINICAL USE ONLY',
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.red700,
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildPageFooter(
    pw.Context context,
    BatchReportMetadata metadata,
  ) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 16),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Batch: ${metadata.batchUuid}',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // Header Metadata Block — Labels per newdoc.md Section 4.1
  // =========================================================================
  pw.Widget _buildMetadataBlock(BatchReportMetadata metadata) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _metaRow('Batch Run UUID:', metadata.batchUuid),
          _metaRow('Origin Clinic:', metadata.clinicOriginId),
          _metaRow('Run Initiated:', metadata.timestampStart),
          _metaRow('Run Terminated:', metadata.timestampEnd),
          _metaRow('Execution Mode:', metadata.executionModeString),
          _metaRow('Attending Technician ID:', metadata.operatorId),
          _metaRow('Software Baseline Definition:', metadata.softwareVersion),
          _metaRow('Hardware Fingerprint:', metadata.deviceSerialNumber),
        ],
      ),
    );
  }

  pw.Widget _metaRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 200,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey700,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 9),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // Barcode Result Block — Fields per newdoc.md Section 4.2
  // =========================================================================
  pw.Widget _buildBarcodeResultBlock(BarcodeResult result) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // barcode_identifier — Bold, Large Font (e.g., "BARCODE 04")
          pw.Text(
            result.barcodeIdentifier,
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
              font: pw.Font.courier(),
              fontBold: pw.Font.courierBold(),
            ),
          ),
          pw.SizedBox(height: 8),

          // primary_pathogen_name — Crimson (#EF4444) if pathogenic,
          // Emerald (#10B981) if sterile
          pw.Row(
            children: [
              pw.Text(
                'Pathogen Detected: ',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                result.primaryPathogenName,
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: result.isPositive
                      ? PdfColor.fromHex('#EF4444')
                      : PdfColor.fromHex('#10B981'),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 4),

          // pathogen_confidence_pct — Percentage in parentheses
          pw.Text(
            'Detection Confidence: (${(result.pathogenConfidencePct * 100).toStringAsFixed(1)}%)',
            style: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 8),

          // amr_markers_array — Bulleted list, [CRITICAL] prefix if critical
          pw.Text(
            'AMR Profile:',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 4),
          if (result.amrMarkersArray.isEmpty)
            pw.Text(
              '  * No resistance markers detected',
              style: const pw.TextStyle(
                fontSize: 8,
                color: PdfColors.green700,
              ),
            )
          else
            ...result.amrMarkersArray.map(
              (amr) => pw.Padding(
                padding: const pw.EdgeInsets.only(left: 8, bottom: 2),
                child: pw.Text(
                  amr.isCritical
                      ? '[CRITICAL] * ${amr.name}'
                      : '* ${amr.name}',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: amr.isCritical
                        ? pw.FontWeight.bold
                        : pw.FontWeight.normal,
                    color: amr.isCritical
                        ? PdfColor.fromHex('#EF4444')
                        : PdfColors.grey800,
                  ),
                ),
              ),
            ),
          pw.SizedBox(height: 8),

          // clinical_directive_text — Italicized, prominent text block
          pw.Text(
            'Recommended Action:',
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            result.clinicalDirectiveText,
            style: pw.TextStyle(
              fontSize: 9,
              fontStyle: pw.FontStyle.italic,
              color: PdfColors.grey800,
            ),
          ),
          pw.SizedBox(height: 8),

          // average_read_depth — Small font, secondary text positioning
          pw.Text(
            'Read Depth / QC: ${result.averageReadDepth}',
            style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // The Analog Bridge — Section 4.3, exact text labels
  // =========================================================================
  pw.Widget _buildAnalogBridge() {
    const labelStyle = pw.TextStyle(fontSize: 9);

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
        color: PdfColors.grey100,
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Center(
            child: pw.Text(
              '--- ANALOG PATIENT RECONCILIATION ---',
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Clinical Patient ID / Name: ______________________________________________________',
            style: labelStyle,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Age: _____ Sex: _____ Primary Symptom: __________________________________________',
            style: labelStyle,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Attending Physician / Medic: ______________________________________________________',
            style: labelStyle,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Paper Ledger Reference Page: ______________________________________________________',
            style: labelStyle,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Date of Physical Ledger Entry: ____________________________________________________',
            style: labelStyle,
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Medic / Officer Signature: ________________________________________________________',
            style: labelStyle,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Riverpod Provider
// ---------------------------------------------------------------------------
final pdfExportServiceProvider = Provider<PdfExportService>((ref) {
  return PdfExportService();
});

// ---------------------------------------------------------------------------
// Helper: Build metadata from current Riverpod state
// execution_mode_string must print exact spec text:
//   "Triage Mode (Rapid/Finite)" or "Lab Mode (Exhaustive/Parallel)"
// ---------------------------------------------------------------------------
BatchReportMetadata buildMetadataFromState(
  dynamic preRun, {
  required String executionMode,
  DateTime? runInitiated,
  DateTime? runTerminated,
}) {
  // Map short mode label to spec-mandated execution_mode_string
  final String executionModeString;
  switch (executionMode) {
    case 'Triage':
      executionModeString = 'Triage Mode (Rapid/Finite)';
    case 'Lab':
      executionModeString = 'Lab Mode (Exhaustive/Parallel)';
    default:
      executionModeString = executionMode;
  }

  return BatchReportMetadata(
    batchUuid: preRun.batchUuid ?? 'UNKNOWN',
    clinicOriginId: preRun.clinicOriginId,
    timestampStart: (runInitiated ?? DateTime.now()).toIso8601String(),
    timestampEnd: (runTerminated ?? DateTime.now()).toIso8601String(),
    executionModeString: executionModeString,
    operatorId: preRun.operatorId,
  );
}
