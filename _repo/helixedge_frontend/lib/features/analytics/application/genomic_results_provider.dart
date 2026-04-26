import 'package:flutter_riverpod/flutter_riverpod.dart';

class AlignmentResult {
  final String readId;
  final String coordinate;
  final double alignmentScore;
  final String alignedQuery;
  final String alignedRef;
  final String amrProfile;

  AlignmentResult({
    required this.readId,
    required this.coordinate,
    required this.alignmentScore,
    required this.alignedQuery,
    required this.alignedRef,
    required this.amrProfile,
  });
}

class GenomicResultsState {
  final double yieldRate;
  final double totalTimeSecs;
  final int kmerHits;
  final List<AlignmentResult> alignments;

  GenomicResultsState({
    this.yieldRate = 100.00,
    this.totalTimeSecs = 2032.62,
    this.kmerHits = 292,
    this.alignments = const [],
  });
}

final genomicResultsProvider = Provider<GenomicResultsState>((ref) {
  return GenomicResultsState(
    alignments: [
      AlignmentResult(
        readId: 'READ-001A',
        coordinate: 'chr1:1200-1450',
        alignmentScore: 99.8,
        alignedQuery: 'ATCGGCTA...',
        alignedRef: 'ATCGGCTA...',
        amrProfile: 'CLEAR',
      ),
      AlignmentResult(
        readId: 'READ-002B',
        coordinate: 'chr3:5500-5800',
        alignmentScore: 98.4,
        alignedQuery: 'GGCTAGCT...',
        alignedRef: 'GGCTAGCT...',
        amrProfile: 'WARN',
      ),
      AlignmentResult(
        readId: 'READ-003C',
        coordinate: 'chrX:8800-9100',
        alignmentScore: 100.0,
        alignedQuery: 'CTAGCTAG...',
        alignedRef: 'CTAGCTAG...',
        amrProfile: 'CRITICAL (CTX-M-15)',
      ),
    ],
  );
});
