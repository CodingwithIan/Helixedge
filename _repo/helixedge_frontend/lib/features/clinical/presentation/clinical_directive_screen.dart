// SOFT-DELETED: Legacy clinical directive screen.
// Superseded by pdf_export_service.dart and history_ledger_screen.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../shared/app_theme.dart';
import '../application/clinical_result_provider.dart';

class ClinicalDirectiveScreen extends ConsumerWidget {
  const ClinicalDirectiveScreen({super.key});

  Future<Uint8List> _generatePdf(dynamic result) {
    final pdf = pw.Document(version: PdfVersion.pdf_1_5, compress: true);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Row(
                    children: [
                      // Simulated Logo
                      pw.Container(
                        width: 32,
                        height: 32,
                        decoration: const pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          color: PdfColors.teal700,
                        ),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Text(
                        'HelixEdge Diagnostic Report',
                        style: pw.TextStyle(
                          color: PdfColors.black,
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  pw.Text(
                    'CONFIDENTIAL',
                    style: pw.TextStyle(
                      color: PdfColors.grey700,
                      fontSize: 12,
                      letterSpacing: 2.0,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 24),
              pw.Divider(color: PdfColors.grey300, thickness: 1.5),
              pw.SizedBox(height: 24),

              // Patient Info Section
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Patient Read ID',
                          style: pw.TextStyle(
                            color: PdfColors.grey600,
                            fontSize: 10,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          result.patientId ?? 'UNKNOWN',
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Timestamp',
                          style: pw.TextStyle(
                            color: PdfColors.grey600,
                            fontSize: 10,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          DateTime.now().toIso8601String().split('T')[0],
                          style: pw.TextStyle(
                            fontSize: 14,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 40),

              // Identified Pathogen
              pw.Text(
                'IDENTIFIED PATHOGEN',
                style: pw.TextStyle(
                  color: PdfColors.grey600,
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                result.pathogenIdentified,
                style: pw.TextStyle(
                  fontSize: 32,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),

              pw.SizedBox(height: 32),

              // Tables section
              pw.Text(
                'CLINICAL ANALYSIS DETAILS',
                style: pw.TextStyle(
                  color: PdfColors.grey600,
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              pw.SizedBox(height: 12),

              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300),
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColors.grey200,
                    ),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Metric',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Value',
                          style: pw.TextStyle(
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'Alignment Score',
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          '${(result.confidenceScore * 100).toStringAsFixed(1)}%',
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          'AMR Resistance Profile',
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(8),
                        child: pw.Text(
                          result.amrResistanceProfiles.isEmpty
                              ? 'Wildtype (Susceptible)'
                              : (result.amrResistanceProfiles as List<String>)
                                    .join(', '),
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),

              pw.Spacer(),

              // Footer
              pw.Divider(color: PdfColors.grey300),
              pw.SizedBox(height: 12),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Generated securely by HelixEdge OS',
                    style: pw.TextStyle(color: PdfColors.grey500, fontSize: 8),
                  ),
                  pw.Text(
                    'Page 1 of 1',
                    style: pw.TextStyle(color: PdfColors.grey500, fontSize: 8),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  void _showPdfPreview(BuildContext context, WidgetRef ref, dynamic result) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            width: 1000,
            height: 800,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: HelixColors.slate200),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'MEDICAL REPORT PREVIEW',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: HelixColors.deepSlate,
                            ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: HelixColors.slate500,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: PdfPreview(
                    build: (format) => _generatePdf(result),
                    canChangeOrientation: false,
                    canChangePageFormat: false,
                    canDebug: false,
                    initialPageFormat: PdfPageFormat.a4,
                    pdfFileName: 'clinical_report_${result.patientId}.pdf',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultAsync = ref.watch(clinicalResultProvider);

    return resultAsync.when(
      loading: () => const Scaffold(
        backgroundColor: HelixColors.backgroundLight,
        body: Center(
          child: CircularProgressIndicator(color: HelixColors.primary),
        ),
      ),
      error: (e, s) => Scaffold(
        backgroundColor: HelixColors.backgroundLight,
        body: Center(child: Text('Error: $e')),
      ),
      data: (result) {
        bool isCritical =
            result.pathogenIdentified != 'None Detected' &&
            result.pathogenIdentified != 'Analyzing Sequence...' &&
            result.pathogenIdentified != 'Pending...';
        String pathogen = result.pathogenIdentified;
        List<dynamic> guidelines = result.amrResistanceProfiles.isNotEmpty
            ? result.amrResistanceProfiles
            : ['Wildtype (Susceptible)'];

        final color = isCritical
            ? const Color(0xFFEF4444)
            : const Color(0xFF0D9488);

        return Scaffold(
          backgroundColor: HelixColors.backgroundLight,
          body: Center(
            child: SingleChildScrollView(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 800),
                child: Container(
                  width: 800,
                  padding: const EdgeInsets.all(40),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: HelixColors.slate300),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1A000000), // ~10% black
                        blurRadius: 32,
                        offset: Offset(0, 16),
                      ),
                      BoxShadow(
                        color: Color(0x0D000000), // ~5% black
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isCritical
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline,
                        size: 80,
                        color: color,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        pathogen,
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              color: color,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: HelixColors.slate300),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: HelixColors.slate50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: HelixColors.slate200),
                        ),
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CLINICAL DIRECTIVE & GUIDELINES',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: HelixColors.slate500,
                                    letterSpacing: 1.0,
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                            const SizedBox(height: 16),
                            ...guidelines.map(
                              (g) => Padding(
                                padding: const EdgeInsets.only(bottom: 12.0),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4.0),
                                      child: Icon(
                                        Icons.emergency,
                                        color: color,
                                        size: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        g.toString(),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyLarge
                                            ?.copyWith(
                                              color: HelixColors.deepSlate,
                                              height: 1.5,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 48),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                          onPressed: () {
                            // Navigate back to ingestion
                            context.go('/');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: HelixColors.primary,
                            elevation: 4,
                            shadowColor: HelixColors.primary.withValues(
                              alpha: 0.4,
                            ),
                          ),
                          child: const Text(
                            'Acknowledge & Clear',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: OutlinedButton(
                          onPressed: () =>
                              _showPdfPreview(context, ref, result),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: HelixColors.primary,
                              width: 2,
                            ),
                            backgroundColor: Colors.white,
                          ),
                          child: const Text(
                            'Preview & Export PDF',
                            style: TextStyle(
                              color: HelixColors.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
