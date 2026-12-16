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
    final expected = provider.wonderkids;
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

    await provider.loadRanking();

    final wonderkids = provider.wonderkids;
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

  test('loadRanking mengisi Pemain Terbaik untuk tiap kelompok posisi', () async {
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
    );

    await provider.loadRanking();

    // Data contoh hanya memuat pemain lapangan, jadi kiper diperiksa terpisah.
    for (final group in const ['FW', 'MF', 'DF']) {
      final ranked = provider.topPerformers(group);
      expect(ranked, isNotEmpty, reason: 'Kelompok $group kosong');
      expect(ranked.every((p) => p.positionGroup == group), isTrue);
      for (var i = 1; i < ranked.length; i++) {
        expect(
          ranked[i - 1].rating,
          greaterThanOrEqualTo(ranked[i].rating),
        );
      }
    }

    // Kelompok tanpa pemain cukup kosong, bukan melempar error.
    expect(provider.topPerformers('GK'), isEmpty);
  });

  test('peringkat tidak berubah saat halaman berikutnya masuk', () async {
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
      // Halaman pertama hanya 3 pemain: peringkat harus tetap dari seluruh
      // dataset, bukan dari yang sudah dimuat.
      pageSize: 3,
    );

    await provider.loadPlayers();
    await provider.loadRanking();
    final before = provider.topPerformers('FW').map((p) => p.id).toList();
    final wonderkidsBefore = provider.wonderkids.map((p) => p.id).toList();

    await provider.loadMore();

    expect(provider.topPerformers('FW').map((p) => p.id).toList(), before);
    expect(provider.wonderkids.map((p) => p.id).toList(), wonderkidsBefore);
  });
}
