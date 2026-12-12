import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/app.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/widgets/player_cards.dart';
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

Future<void> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_app());
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Daftar wonderkid hanya berisi pemain umur 21 ke bawah', (
    tester,
  ) async {
    await _pumpApp(tester);

    await _scrollTo(tester, find.text('Nilai Pasar Naik'));

    expect(find.text('Nilai Pasar Naik'), findsOneWidget);
    expect(find.text('U21'), findsWidgets);

    final cards = tester.widgetList<RisingValueCard>(
      find.byType(RisingValueCard),
    );
    expect(cards, isNotEmpty);
    for (final card in cards) {
      expect(
        card.player.age,
        lessThanOrEqualTo(21),
        reason: '${card.player.name} berumur ${card.player.age} tahun',
      );
    }
  });

  testWidgets('Teks lama tiga kartu dan PITCH IQ tidak muncul', (
    tester,
  ) async {
    await _pumpApp(tester);

    for (final text in const ['Database', 'Tier 1', 'Watched', 'PITCH IQ']) {
      expect(
        find.text(text),
        findsNothing,
        reason: 'Teks lama "$text" masih tampil di beranda',
      );
    }
  });

  testWidgets('Beranda tidak overflow pada lebar 360 dp', (tester) async {
    await _pumpApp(tester, size: const Size(360, 800));

    expect(tester.takeException(), isNull);

    await _scrollTo(tester, find.text('Daftar Pantauan'));

    expect(tester.takeException(), isNull);
    expect(find.text('Daftar Pantauan'), findsOneWidget);
  });

  test('wonderkids hanya mengembalikan pemain umur 21 ke bawah', () async {
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
    );

    await provider.loadPlayers();

    expect(provider.wonderkids, isNotEmpty);
    expect(provider.wonderkids.every((p) => p.age <= 21), isTrue);
    expect(provider.wonderkids.length, lessThan(provider.players.length));
  });
}
