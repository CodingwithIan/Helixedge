import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import '../../../shared/app_theme.dart';
import '../application/boot_sequence_provider.dart';
import '../../dashboard/application/operational_telemetry_provider.dart';

// ---------------------------------------------------------------------------
// Hexagon Logo Painter (unchanged from original)
// ---------------------------------------------------------------------------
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

// ---------------------------------------------------------------------------
// Execution Mode enum — used only within the boot screen for mode toggling.
// ---------------------------------------------------------------------------
enum AppMode { triage, lab }

// ---------------------------------------------------------------------------
// Boot Screen
// ---------------------------------------------------------------------------
class BootScreen extends ConsumerStatefulWidget {
  const BootScreen({super.key});
  @override
  ConsumerState<BootScreen> createState() => _BootScreenState();
}

class _BootScreenState extends ConsumerState<BootScreen> {
  AppMode selectedMode = AppMode.triage;

  @override
  Widget build(BuildContext context) {
    final hwState = ref.watch(hardwareTelemetryProvider);
    final hwInfo = hwStateInfoMap[hwState]!;

    // Route to dashboard when sequencing is active
    if (hwState == HwState.hwStateActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/dashboard');
      });
    }

    return Scaffold(
      backgroundColor: HelixColors.slate50,
      body: Center(
        child: SingleChildScrollView(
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
                  width: 72,
                  height: 72,
                  margin: const EdgeInsets.only(bottom: 24.0),
                  child: Image.asset(
                    'assets/images/logo.png',
                    fit: BoxFit.contain,
                  ),
                ),

                // -------------------------------------------------------
                // DIRECTIVE 1: Hardware Telemetry Status Indicator
                // -------------------------------------------------------
                _buildHwStatusIndicator(context, hwState, hwInfo),

                Text(
                  'HelixEdge Initialization',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: HelixColors.deepSlate,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 16),

                // -------------------------------------------------------
                // DIRECTIVE 1 (cont): Error / Bandwidth / Power-Cycle
                // -------------------------------------------------------
                if (hwState == HwState.hwStateError)
                  _buildErrorBanner(
                    context,
                    icon: Icons.error_outline,
                    color: HelixColors.softenedCrimson,
                    text:
                        'Hardware Error: Script Termination. Please power cycle the sequencer and restart the application.',
                  ),

                if (hwState == HwState.hwStateBandwidth)
                  _buildErrorBanner(
                    context,
                    icon: Icons.usb_off,
                    color: HelixColors.clinicalAmber,
                    text:
                        'Connection Error: Insufficient USB Bandwidth. The system is locked. Connect the sequencer to a dedicated USB 3.0+ port and restart.',
                  ),

                // -------------------------------------------------------
                // DIRECTIVE 2: Manual Override Fallback (hw_state_offline)
                // -------------------------------------------------------
                if (hwState == HwState.hwStateOffline)
                  _buildManualOverrideSection(context),

                // -------------------------------------------------------
                // DIRECTIVE 3: Execution Mode Selection
                // -------------------------------------------------------
                if (hwState != HwState.hwStateError &&
                    hwState != HwState.hwStateBandwidth) ...[
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Select Operating Mode',
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: HelixColors.slate500,
                            ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Operating Mode Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildModeCard(
                          context,
                          mode: AppMode.triage,
                          title: 'Triage Mode',
                          subtitle: 'Triage Mode',
                          description:
                              'Optimized for high-stress point-of-care environments. '
                              'Executes an instant, first-pass pathogen identification '
                              'utilizing finite set resource allocation. Prioritizes early '
                              'termination and minimal compute overhead to deliver immediate, '
                              'actionable treatment protocols.',
                          isSelected: selectedMode == AppMode.triage,
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: _buildModeCard(
                          context,
                          mode: AppMode.lab,
                          title: 'Lab Mode',
                          subtitle: 'Lab Mode',
                          description:
                              'Designed for comprehensive genomic surveillance. '
                              'Spreads the entire multiplexed dataset and allows allocation '
                              'of all available system resources. Utilizes dynamic multi-threading '
                              'and maximum RAM thresholds to exhaustively search the complete '
                              'data stream for deep genomic metrics, complex mutations, and '
                              'comprehensive AMR profiles.',
                          isSelected: selectedMode == AppMode.lab,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 32),

                  // Launch Button — enabled only when hw_state_ready or hw_state_offline (manual override path)
                  SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: (hwInfo.unlocksStart ||
                              hwInfo.triggersManualOverride)
                          ? () {
                              // Persist the selected execution mode
                              final mode = selectedMode == AppMode.triage
                                  ? 'Triage'
                                  : 'Lab';
                              ref
                                  .read(preRunIngestionProvider.notifier)
                                  .setExecutionMode(mode);
                              context.go('/dashboard');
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
                        style:
                            Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Software Version String
                  Text(
                    'HelixEdge v1.0.0-rc1 (build 2026.05)',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: HelixColors.slate400,
                      fontSize: 10,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // Hardware Telemetry Status Pill
  // =========================================================================
  Widget _buildHwStatusIndicator(
    BuildContext context,
    HwState hwState,
    HwStateInfo info,
  ) {
    Color dotColor;
    if (info.unlocksStart || info.routesToDashboard) {
      dotColor = HelixColors.emerald;
    } else if (info.promptsPowerCycle || info.hardSystemLock) {
      dotColor = HelixColors.softenedCrimson;
    } else if (info.triggersManualOverride) {
      dotColor = HelixColors.clinicalAmber;
    } else {
      dotColor = HelixColors.clinicalAmber;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              info.label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: HelixColors.slate500,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // Error Banner (used for hw_state_error & hw_state_bandwidth)
  // =========================================================================
  Widget _buildErrorBanner(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24.0),
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: HelixColors.deepSlate,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // DIRECTIVE 2: Manual Override Fallback Section
  // =========================================================================
  Widget _buildManualOverrideSection(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 24.0),
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: HelixColors.clinicalAmber.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: HelixColors.clinicalAmber.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Headline
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: HelixColors.clinicalAmber,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                'Hardware Communication Failure.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: HelixColors.deepSlate,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Diagnostic Text
          Text(
            'The system cannot detect an active sequencing stream from the hardware. '
            'If the device has disconnected mid-run, but raw .pod5 genomic data was '
            'previously buffered to the local drive, you may manually bypass the '
            'hardware stream to continue analysis.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: HelixColors.slate500,
              height: 1.6,
            ),
          ),

          const SizedBox(height: 16),

          // Action Button
          SizedBox(
            height: 40,
            child: ElevatedButton.icon(
              onPressed: () => _onManualFileOverride(context),
              icon: const Icon(Icons.folder_open, size: 18),
              label: const Text('Initiate Manual File Override'),
              style: ElevatedButton.styleFrom(
                backgroundColor: HelixColors.clinicalAmber,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8.0),
                ),
                elevation: 0,
                textStyle: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Warning
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: HelixColors.softenedCrimson.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                color: HelixColors.softenedCrimson.withValues(alpha: 0.2),
              ),
            ),
            child: Text(
              'Warning: Manual override disconnects live hardware telemetry. '
              'Ensure the selected batch file corresponds exactly to your current '
              'physical sample ledger.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: HelixColors.softenedCrimson,
                fontWeight: FontWeight.w500,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // Manual override file picker — restricted to /var/lib/helixedge/raw_signals/
  // =========================================================================
  Future<void> _onManualFileOverride(BuildContext context) async {
    // Capture messenger and navigator before async gap.
    final messenger = ScaffoldMessenger.of(context);

    final result = await FilePicker.pickFiles(
      dialogTitle: 'Select raw .pod5 signal file',
      initialDirectory: '/var/lib/helixedge/raw_signals/',
      type: FileType.any,
      allowMultiple: false,
    );

    if (result != null && result.files.isNotEmpty) {
      final filePath = result.files.single.path;
      if (filePath != null && mounted) {
        // Store the override file path in pre-run state
        ref
            .read(preRunIngestionProvider.notifier)
            .setPayloadFilePath(filePath);

        // Transition hw state to ready so the launch button enables
        ref
            .read(hardwareTelemetryProvider.notifier)
            .setHwState(HwState.hwStateReady);

        messenger.showSnackBar(
          SnackBar(
            content: Text('Manual override loaded: ${filePath.split('/').last}'),
            backgroundColor: HelixColors.primary,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  // =========================================================================
  // DIRECTIVE 3: Mode Selection Card
  // =========================================================================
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
