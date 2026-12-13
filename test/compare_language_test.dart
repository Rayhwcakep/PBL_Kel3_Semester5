import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/data/mock/mock_players.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/screens/compare_screen.dart';
import 'package:scout_ml/state/compare_provider.dart';
import 'package:scout_ml/state/shortlist_provider.dart';

Future<CompareProvider> _readyProvider(WidgetTester tester) async {
  final compare = CompareProvider(
    repository: ScoutingRepository(
      service: MockScoutingService(latency: Duration.zero),
    ),
  );

  // Selesaikan analisis di zona async nyata; di dalam testWidgets timer palsu
  // tidak akan jalan sebelum ada pump.
  await tester.runAsync(() async {
    compare.add(mockPlayers[0]);
    compare.add(mockPlayers[1]);
    await compare.runCompare();
    await Future<void>.delayed(const Duration(milliseconds: 10));
  });

  expect(compare.report, isNotNull);
  return compare;
}

Future<List<String>> _pumpCompare(
  WidgetTester tester,
  CompareProvider compare,
  ThemeData theme,
) async {
  tester.view.physicalSize = const Size(390, 844);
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
        theme: theme,
        home: const CompareScreen(embedded: false),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));

  // Telusuri seluruh kartu supaya teks yang belum terlihat juga ikut
  // diperiksa; teks dikumpulkan tiap langkah karena kartu yang jauh di atas
  // akan dibuang dari pohon widget.
  final texts = <String>{};
  void collect() {
    texts.addAll(
      tester
          .widgetList<Text>(find.byType(Text))
          .map((widget) => widget.data ?? ''),
    );
  }

  collect();
  final scrollable = find.byType(Scrollable).first;
  for (var i = 0; i < 12; i++) {
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pump(const Duration(milliseconds: 50));
    collect();
  }

  return texts.toList();
}

void main() {
  for (final isDark in const [true, false]) {
    testWidgets(
      'Layar Compare memakai bahasa awam (tema ${isDark ? 'gelap' : 'terang'})',
      (tester) async {
      final compare = await _readyProvider(tester);
      final texts = await _pumpCompare(
        tester,
        compare,
        isDark ? AppTheme.dark : AppTheme.light,
      );

      expect(tester.takeException(), isNull);

      for (final label in const [
        'Perbandingan Radar',
        'Peringkat dibanding pemain Liga Top 5 Eropa',
        'Angka Berdampingan',
        'Profil Berdampingan',
        'Konteks pertandingan',
        'Ringkasan',
      ]) {
        expect(
          texts,
          contains(label),
          reason: 'Label "$label" tidak tampil di layar Compare',
        );
      }

      for (final old in const [
        'Tactical Radar Comparison',
        'Head to Head',
        'Percentile rankings against Top 5 European League players',
        'Matchday Context',
        'AI Comparative',
      ]) {
        expect(
          texts,
          isNot(contains(old)),
          reason: 'Teks lama "$old" masih tampil di layar Compare',
        );
      }

      final lower = texts.map((text) => text.toLowerCase()).toList();
      expect(
        lower.any((text) => text.contains('percentile')),
        isFalse,
        reason: 'Kata "percentile" masih tampil di layar Compare',
      );
      expect(
        lower.any((text) => RegExp(r'\bai\b').hasMatch(text)),
        isFalse,
        reason: 'Kata "AI" masih tampil di layar Compare',
      );
    });
  }
}
