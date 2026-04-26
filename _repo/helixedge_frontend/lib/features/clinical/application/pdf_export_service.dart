import 'package:flutter_riverpod/flutter_riverpod.dart';

class PdfExportService {
  Future<void> exportPdf() async {
    // Simulate generic PDF generation
    await Future.delayed(const Duration(seconds: 2));
  }
}

final pdfExportServiceProvider = Provider<PdfExportService>((ref) {
  return PdfExportService();
});
