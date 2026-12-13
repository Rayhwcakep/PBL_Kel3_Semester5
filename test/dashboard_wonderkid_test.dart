import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/app.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/screens/player_detail_screen.dart';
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
  testWidgets('Kartu wonderkid menampilkan lima baris pemain U-21', (
    tester,
  ) async {
    await _pumpApp(tester);

    await _scrollTo(tester, find.text('Wonderkid'));

    expect(find.text('Wonderkid'), findsOneWidget);

    final provider = Provider.of<PlayerProvider>(
      tester.element(find.byType(ScoutApp)),
      listen: false,
    );
    final expected = provider.wonderkids();
    expect(expected, isNotEmpty);
    expect(expected.length, lessThanOrEqualTo(5));
    expect(find.text('U-21'), findsNWidgets(expected.length));

    for (final player in expected) {
      expect(player.age, lessThanOrEqualTo(21));
      expect(find.text(player.rating.toStringAsFixed(2)), findsWidgets);
    }
  });

  testWidgets('Baris wonderkid membuka dossier pemain', (tester) async {
    await _pumpApp(tester);

    await _scrollTo(tester, find.text('Wonderkid'));
    await tester.tap(find.text('U-21').first);
    await tester.pumpAndSettle();

    expect(find.byType(PlayerDetailScreen), findsOneWidget);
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

    await _scrollTo(tester, find.text('Wonderkid'));
    expect(tester.takeException(), isNull);

    await _scrollTo(tester, find.text('Daftar Pantauan'));

    expect(tester.takeException(), isNull);
    expect(find.text('Daftar Pantauan'), findsOneWidget);
  });

  test('wonderkids mengurutkan pemain umur 21 ke bawah menurut rating', () async {
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
    );

    await provider.loadPlayers();

    final wonderkids = provider.wonderkids();

    expect(wonderkids, isNotEmpty);
    expect(wonderkids.length, lessThanOrEqualTo(5));
    expect(wonderkids.every((p) => p.age <= 21), isTrue);
    for (var i = 1; i < wonderkids.length; i++) {
      expect(
        wonderkids[i - 1].rating,
        greaterThanOrEqualTo(wonderkids[i].rating),
      );
    }
  });

  test('wonderkids menghormati batas umur dan jumlah', () async {
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
    );

    await provider.loadPlayers();

    final limited = provider.wonderkids(maxAge: 19, limit: 3);

    expect(limited.length, lessThanOrEqualTo(3));
    expect(limited.every((p) => p.age <= 19), isTrue);
  });
}
