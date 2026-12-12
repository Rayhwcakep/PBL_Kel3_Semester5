import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/app.dart';
import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/data/mock/mock_players.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/screens/compare_screen.dart';
import 'package:scout_ml/state/compare_provider.dart';
import 'package:scout_ml/state/feature_catalog_provider.dart';
import 'package:scout_ml/state/player_provider.dart';
import 'package:scout_ml/state/scouting_provider.dart';
import 'package:scout_ml/state/shortlist_provider.dart';
import 'package:scout_ml/state/theme_provider.dart';

Widget _app() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => PlayerProvider()),
      ChangeNotifierProvider(create: (_) => ScoutingProvider()),
      ChangeNotifierProvider(create: (_) => FeatureCatalogProvider()),
      ChangeNotifierProvider(create: (_) => ShortlistProvider()),
      ChangeNotifierProvider(create: (_) => CompareProvider()),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: const ScoutApp(),
  );
}

Future<void> _pumpApp(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_app());
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

List<String> _visibleTexts(WidgetTester tester) {
  return tester
      .widgetList<Text>(find.byType(Text))
      .map((widget) => widget.data ?? '')
      .toList();
}

void main() {
  testWidgets('Beranda tidak memuat jargon KNN, SHAP, atau ML', (tester) async {
    await _pumpApp(tester);

    final texts = _visibleTexts(tester).map((t) => t.toUpperCase()).toList();

    for (final jargon in const ['KNN', 'SHAP', 'ML ']) {
      expect(
        texts.any((text) => text.contains(jargon)),
        isFalse,
        reason: 'Istilah "$jargon" masih tampil di beranda',
      );
    }
  });

  testWidgets('Kartu Compare tidak memuat istilah dorongan nilai', (
    tester,
  ) async {
    final compare = CompareProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
    );
    // Selesaikan analisis di zona async nyata; di dalam testWidgets timer
    // palsu tidak akan jalan sebelum ada pump.
    await tester.runAsync(() async {
      compare.add(mockPlayers[0]);
      compare.add(mockPlayers[1]);
      await compare.runCompare();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });

    expect(compare.isLoading, isFalse);
    expect(compare.report, isNotNull);

    // Permukaan uji dibuat lebar agar kartu perbandingan tidak overflow saat
    // diperiksa; uji overflow 360 dp ada di dashboard_wonderkid_test.dart.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: compare),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const CompareScreen(embedded: false),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Telusuri seluruh kartu perbandingan supaya teks yang belum terlihat
    // juga ikut diperiksa. Pakai pump tetap, bukan pumpAndSettle, agar tidak
    // menunggu animasi yang berulang tanpa henti.
    final scrollable = find.byType(Scrollable).first;
    for (var i = 0; i < 12; i++) {
      await tester.drag(scrollable, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 50));
    }

    final texts = _visibleTexts(
      tester,
    ).map((t) => t.toLowerCase()).toList();

    expect(
      texts.any((text) => text.contains('dorongan nilai')),
      isFalse,
      reason: 'Kartu Compare masih memuat istilah "dorongan nilai"',
    );
  });
}
