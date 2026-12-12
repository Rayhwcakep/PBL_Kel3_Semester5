import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/screens/player_picker_screen.dart';
import 'package:scout_ml/state/player_provider.dart';

void main() {
  Future<void> pumpPicker(
    WidgetTester tester, {
    required PlayerProvider provider,
    String initialQuery = '',
  }) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<PlayerProvider>.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.dark,
          home: PlayerPickerScreen(initialQuery: initialQuery),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('kata kunci awal dicari ke backend, bukan halaman pertama', (
    tester,
  ) async {
    // Halaman pertama hanya tiga pemain; William Saliba ada di luar itu.
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
      pageSize: 3,
    );

    await pumpPicker(tester, provider: provider, initialQuery: 'saliba');

    expect(tester.takeException(), isNull);
    expect(find.text('William Saliba'), findsOneWidget);
  });

  testWidgets('tanpa kata kunci menampilkan daftar yang sudah termuat', (
    tester,
  ) async {
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
      pageSize: 3,
    );

    await pumpPicker(tester, provider: provider);

    expect(tester.takeException(), isNull);
    expect(find.text('Lamine Yamal'), findsOneWidget);
    expect(find.text('William Saliba'), findsNothing);
  });
}
