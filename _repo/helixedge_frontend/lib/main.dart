import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'shared/router.dart';
import 'shared/app_theme.dart';
import 'features/dashboard/application/operational_telemetry_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  // Query system RAM and set dynamic memory ceiling for the engine.
  await OperationalTelemetry.initSystemMemoryCap();
  runApp(const ProviderScope(child: HelixEdgeApp()));
}

class HelixEdgeApp extends ConsumerWidget {
  const HelixEdgeApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'HelixEdge',
      theme: HelixTheme.lightTheme,
      darkTheme: HelixTheme.darkTheme,
      themeMode: ThemeMode.light, // Default to light based on the design
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
