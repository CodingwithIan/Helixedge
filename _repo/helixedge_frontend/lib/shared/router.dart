import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/global/presentation/boot_screen.dart';
import '../features/global/presentation/ingestion_screen.dart';
import '../features/global/presentation/history_screen.dart';
import '../features/clinical/presentation/clinical_progress_screen.dart';
import '../features/clinical/presentation/clinical_directive_screen.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'root',
);

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/boot',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const IngestionScreen()),
      GoRoute(path: '/boot', builder: (context, state) => const BootScreen()),
      GoRoute(path: '/clinical', builder: (context, state) => const IngestionScreen()),
      GoRoute(path: '/history', builder: (context, state) => const HistoryScreen()),
      GoRoute(path: '/clinical/progress', builder: (context, state) => const ClinicalProgressScreen()),
      GoRoute(path: '/clinical/directive', builder: (context, state) => const ClinicalDirectiveScreen()),
      GoRoute(
        path: '/analytics/telemetry',
        builder: (context, state) => const Scaffold(
          body: Center(child: Text('Analytics Telemetry Screen')),
        ),
      ),
    ],
  );
});
