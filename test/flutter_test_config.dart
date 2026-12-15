import 'dart:async';

import 'package:scout_ml/core/config/app_config.dart';

/// Semua widget test memakai data contoh agar tidak memanggil backend.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppConfig.setUseMockDataForTesting(true);
  await testMain();
}
