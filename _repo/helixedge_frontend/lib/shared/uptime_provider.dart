import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final startupTimeProvider = Provider<DateTime>((ref) {
  return DateTime.now();
});

final uptimeProvider = StreamProvider<Duration>((ref) {
  final start = ref.watch(startupTimeProvider);
  return Stream.periodic(const Duration(seconds: 1), (count) {
    return DateTime.now().difference(start);
  });
});
