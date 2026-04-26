import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Global Screens
import '../features/global/presentation/boot_screen.dart';
import '../features/global/presentation/ingestion_screen.dart';
import '../features/global/presentation/history_screen.dart';
import '../features/global/presentation/error_screen.dart';
import '../features/global/presentation/system_error_screen.dart';
import '../features/global/presentation/secure_sync_screen.dart';

// Clinical Screens
import '../features/clinical/presentation/clinical_progress_screen.dart';
import '../features/clinical/presentation/clinical_directive_screen.dart';

// Analytics Screens
import '../features/analytics/presentation/pipeline_telemetry_screen.dart';
import '../features/analytics/presentation/genomic_telemetry_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

final GlobalKey<NavigatorState> _analyticsNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'analytics');

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/boot',
    errorBuilder: (context, state) => ErrorScreen(error: state.error),
    routes: [
      GoRoute(path: '/', builder: (context, state) => const IngestionScreen()),
      GoRoute(path: '/boot', builder: (context, state) => const BootScreen()),
      GoRoute(
        path: '/clinical',
        builder: (context, state) => const IngestionScreen(),
      ),
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryScreen(),
      ),
      GoRoute(
        path: '/clinical/progress',
        builder: (context, state) => const ClinicalProgressScreen(),
      ),
      GoRoute(
        path: '/clinical/directive',
        builder: (context, state) => const ClinicalDirectiveScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return Scaffold(body: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _analyticsNavigatorKey,
            routes: [
              GoRoute(
                path: '/analytics/telemetry',
                builder: (context, state) => const PipelineTelemetryScreen(),
              ),
              GoRoute(
                path: '/analytics/results',
                builder: (context, state) => const GenomicTelemetryScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/sync',
        builder: (context, state) => const SecureSyncScreen(),
      ),
      GoRoute(
        path: '/system_error',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return SystemErrorScreen(
            errorType: extra?['errorType'] ?? ErrorType.unhandled,
            message: extra?['message'],
          );
        },
      ),
    ],
  );
});
