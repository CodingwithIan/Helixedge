import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../shared/app_theme.dart';
import '../application/boot_sequence_provider.dart';

class HexagonLogoPainter extends CustomPainter {
  final Color color;
  HexagonLogoPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    final path = Path();
    // Replicating: d="M21 16V8a2 2 0 0 0-1-1.73l-7-4a2 2 0 0 0-2 0l-7 4A2 2 0 0 0 3 8v8a2 2 0 0 0 1 1.73l7 4a2 2 0 0 0 2 0l7-4A2 2 0 0 0 21 16z"
    // Using a simpler direct hexagon for the given bounding box scale (24x24)
    final w = size.width;
    final h = size.height;

    // Manual point mapping from SVG 24x24 coordinates to canvas scale
    double scaleX = w / 24.0;
    double scaleY = h / 24.0;

    path.moveTo(21 * scaleX, 16 * scaleY);
    path.lineTo(21 * scaleX, 8 * scaleY);
    // arc a2 2 0 0 0 -1 -1.73 roughly:
    path.quadraticBezierTo(21 * scaleX, 5 * scaleY, 20 * scaleX, 4.27 * scaleY);
    path.lineTo(13 * scaleX, 0.27 * scaleY);
    path.quadraticBezierTo(
      12 * scaleX,
      -0.3 * scaleY,
      11 * scaleX,
      0.27 * scaleY,
    );
    path.lineTo(4 * scaleX, 4.27 * scaleY);
    path.quadraticBezierTo(3 * scaleX, 5 * scaleY, 3 * scaleX, 8 * scaleY);
    path.lineTo(3 * scaleX, 16 * scaleY);
    path.quadraticBezierTo(3 * scaleX, 19 * scaleY, 4 * scaleX, 19.73 * scaleY);
    path.lineTo(11 * scaleX, 23.73 * scaleY);
    path.quadraticBezierTo(
      12 * scaleX,
      24.3 * scaleY,
      13 * scaleX,
      23.73 * scaleY,
    );
    path.lineTo(20 * scaleX, 19.73 * scaleY);
    path.quadraticBezierTo(21 * scaleX, 19 * scaleY, 21 * scaleX, 16 * scaleY);
    path.close();

    // Plus inside: M12 8v8, M8 12h8
    path.moveTo(12 * scaleX, 8 * scaleY);
    path.lineTo(12 * scaleX, 16 * scaleY);
    path.moveTo(8 * scaleX, 12 * scaleY);
    path.lineTo(16 * scaleX, 12 * scaleY);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class BootScreen extends ConsumerStatefulWidget {
  const BootScreen({super.key});
  @override
  ConsumerState<BootScreen> createState() => _BootScreenState();
}

enum AppMode { clinical, analytics }

class _BootScreenState extends ConsumerState<BootScreen> {
  AppMode selectedMode = AppMode.clinical; // 0 for Mode A, 1 for Mode B

  @override
  Widget build(BuildContext context) {
    final bootStep = ref.watch(bootSequenceProvider);

    return Scaffold(
      backgroundColor: HelixColors.slate50,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 672),
            padding: const EdgeInsets.symmetric(
              vertical: 48.0,
              horizontal: 64.0,
            ),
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo Section
                Container(
                  width: 48,
                  height: 48,
                  margin: const EdgeInsets.only(bottom: 24.0),
                  child: CustomPaint(
                    painter: HexagonLogoPainter(color: HelixColors.primary),
                  ),
                ),

                // Status Indicator
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 8.0,
                  ),
                  margin: const EdgeInsets.only(bottom: 24.0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(9999.0),
                    border: Border.all(color: HelixColors.slate200),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: bootStep == BootStep.complete
                              ? HelixColors.emerald
                              : HelixColors.clinicalAmber,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        bootStep == BootStep.complete
                            ? 'System Ready (Offline Mode)'
                            : 'Initializing System...',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: HelixColors.slate500,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),

                Text(
                  'HelixEdge Initialization',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: HelixColors.deepSlate,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 32),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Select Operating Mode',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: HelixColors.slate500,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Operating Modes
                Row(
                  children: [
                    Expanded(
                      child: _buildModeCard(
                        context,
                        mode: AppMode.clinical,
                        title: 'Mode A',
                        subtitle: 'Rapid Triage',
                        description:
                            'Quick ingestion and critical anomaly detection.',
                        isSelected: selectedMode == AppMode.clinical,
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: _buildModeCard(
                        context,
                        mode: AppMode.analytics,
                        title: 'Mode B',
                        subtitle: 'Lab Analytics',
                        description:
                            'Deep phylogenetic analysis and variant exploration.',
                        isSelected: selectedMode == AppMode.analytics,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Launch Button
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: bootStep == BootStep.complete
                        ? () {
                            if (selectedMode == AppMode.analytics) {
                              context.go('/analytics/telemetry');
                            } else {
                              context.go('/clinical');
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: HelixColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Launch Selected Mode',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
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

  Widget _buildModeCard(
    BuildContext context, {
    required AppMode mode,
    required String title,
    required String subtitle,
    required String description,
    required bool isSelected,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          selectedMode = mode;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isSelected
              ? HelixColors.primary.withValues(alpha: 0.05)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? HelixColors.primary : HelixColors.slate200,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? HelixColors.primary
                        : HelixColors.slate500,
                  ),
                ),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? HelixColors.primary
                          : HelixColors.slate300,
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? Center(
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: HelixColors.primary,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: HelixColors.deepSlate,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: HelixColors.slate500,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
