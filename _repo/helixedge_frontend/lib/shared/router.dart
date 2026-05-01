import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Production Screens
import '../features/global/presentation/boot_screen.dart';
import '../features/global/presentation/system_error_screen.dart';
import '../features/dashboard/presentation/operational_dashboard_screen.dart';
import '../features/clinical/presentation/history_ledger_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/boot',
    errorBuilder: (context, state) => SystemErrorScreen(
      errorType: ErrorType.unhandled,
      message: state.error?.toString(),
    ),
    routes: [
      // Boot Gateway — hardware probe & execution mode selection
      GoRoute(
        path: '/boot',
        builder: (context, state) => const BootScreen(),
      ),

      // Operational Dashboard — pre-run ingestion + active telemetry
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const OperationalDashboardScreen(),
      ),

      // Clinical History Ledger — paginated batch run history
      GoRoute(
        path: '/history',
        builder: (context, state) => const HistoryLedgerScreen(),
      ),

      // System Error — catch-all error display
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
