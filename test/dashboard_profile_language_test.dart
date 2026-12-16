import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/app.dart';
import 'package:scout_ml/data/models/player_summary.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/screens/profile_screen.dart';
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

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Beranda memakai judul bagian berbahasa Indonesia', (
    tester,
  ) async {
    await _pumpApp(tester);

    expect(find.text('Halo, Scout'), findsOneWidget);
    expect(find.text('Temukan rekrutan berikutnya'), findsOneWidget);
    expect(find.text('Aksi Cepat'), findsOneWidget);
    expect(find.text('Cari Berdasarkan Taktik'), findsOneWidget);
    expect(find.text('Cari Pemain Mirip'), findsOneWidget);
    expect(find.text('Bandingkan Pemain'), findsOneWidget);

    expect(find.text('Quick Actions'), findsNothing);
    expect(find.text('Rising Value'), findsNothing);
    expect(find.text('Your Shortlist'), findsNothing);
    expect(find.text('Live Delta'), findsNothing);
    expect(find.text('Database'), findsNothing);
    expect(find.text('Tier 1'), findsNothing);
    expect(find.text('Watched'), findsNothing);
    expect(find.text('Analyzed'), findsNothing);
    expect(find.text('In Shortlist'), findsNothing);

    await _scrollTo(tester, find.text('Wonderkid'));
    expect(find.text('Wonderkid'), findsOneWidget);
    expect(find.text('U-21'), findsWidgets);

    await _scrollTo(tester, find.text('Pemain Terbaik 2025/26'));
    expect(find.text('Pemain Terbaik 2025/26'), findsOneWidget);
    expect(find.text('RATING 0-10'), findsOneWidget);

    await _scrollTo(tester, find.text('Daftar Pantauan'));
    expect(find.text('Daftar Pantauan'), findsOneWidget);
    expect(find.text('Shortlist masih kosong'), findsOneWidget);
  });

  testWidgets('Notifikasi berisi keadaan nyata, bukan klaim pasar', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.byIcon(Icons.notifications_none));
    await tester.pumpAndSettle();

    expect(find.text('Pemberitahuan'), findsOneWidget);
    expect(find.text('Shortlist kamu masih kosong.'), findsOneWidget);
    expect(find.textContaining('Data terakhir dimuat:'), findsOneWidget);

    expect(find.text('ML Matching Engine Ready'), findsNothing);
    expect(find.text('Market Trends Updated'), findsNothing);
    expect(find.textContaining('bursa'), findsNothing);
    expect(find.textContaining('SHAP'), findsNothing);
  });

  testWidgets('Profil memakai label Pemain, Pantauan, dan Liga', (
    tester,
  ) async {
    await _pumpApp(tester);

    await tester.tap(find.byIcon(Icons.person_outline));
    await tester.pumpAndSettle();

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Kepala Pencari Bakat'), findsOneWidget);
    expect(find.text('Analis Scoutify'), findsOneWidget);

    expect(find.text('PEMAIN'), findsOneWidget);
    expect(find.text('PANTAUAN'), findsOneWidget);
    expect(find.text('LIGA'), findsOneWidget);

    expect(find.text('Database'), findsNothing);
    expect(find.text('Tier 1'), findsNothing);
    expect(find.text('Chief Scout'), findsNothing);
    expect(find.text('Scoutify Analyst'), findsNothing);

    await _scrollTo(tester, find.text('Tentang'));
    expect(find.textContaining('pembelajaran mesin'), findsOneWidget);
    expect(find.textContaining('machine learning'), findsNothing);
    expect(find.text('PBL Kelompok 4 · Semester 5'), findsOneWidget);
  });

  testWidgets('Profil hanya memuat kartu Tentang, tanpa Preferensi dan Server', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(
            create: (_) => PlayerProvider(
              repository: ScoutingRepository(
                service: _FixedSummaryService(
                  const PlayerSummary(totalPlayers: 1999, leagueCount: 7),
                ),
              ),
            ),
          ),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
        ],
        child: const MaterialApp(home: ProfileScreen(embedded: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tentang'), findsOneWidget);
    expect(find.text('Preferensi'), findsNothing);
    expect(find.text('Server'), findsNothing);
    expect(find.text('Ganti alamat server'), findsNothing);
    expect(find.text('Notifikasi pemain baru'), findsNothing);
  });

  testWidgets('Jumlah pemain di Profil diambil dari ringkasan dataset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Daftar yang sudah termuat sengaja kosong; angka harus tetap 1999.
    final provider = PlayerProvider(
      repository: ScoutingRepository(
        service: _FixedSummaryService(
          const PlayerSummary(totalPlayers: 1999, leagueCount: 7),
        ),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<PlayerProvider>.value(value: provider),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
        ],
        child: const MaterialApp(home: ProfileScreen(embedded: false)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1999'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('0'), findsOneWidget, reason: 'Hanya Pantauan yang kosong');
  });
}

/// Layanan contoh yang melaporkan ringkasan dataset tertentu.
class _FixedSummaryService extends MockScoutingService {
  _FixedSummaryService(this._summary);

  final PlayerSummary _summary;

  @override
  Future<PlayerSummary> fetchSummary() async => _summary;
}
