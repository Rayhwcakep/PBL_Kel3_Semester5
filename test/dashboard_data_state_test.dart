import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/app.dart';
import 'package:scout_ml/data/models/api_exception.dart';
import 'package:scout_ml/data/models/player.dart';
import 'package:scout_ml/data/models/player_query.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/widgets/loading_view.dart';
import 'package:scout_ml/state/compare_provider.dart';
import 'package:scout_ml/state/feature_catalog_provider.dart';
import 'package:scout_ml/state/player_provider.dart';
import 'package:scout_ml/state/scouting_provider.dart';
import 'package:scout_ml/state/shortlist_provider.dart';
import 'package:scout_ml/state/theme_provider.dart';

/// Layanan tiruan yang bisa diatur gagal atau berhasil.
class _FlakyService extends MockScoutingService {
  _FlakyService() : super(latency: Duration.zero);

  bool fail = true;

  @override
  Future<List<Player>> fetchPlayers({PlayerQuery? filter}) async {
    if (fail) throw const ApiException('Backend tidak dapat dihubungi.');
    return super.fetchPlayers(filter: filter);
  }
}

Widget _app(MockScoutingService service) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => PlayerProvider(
          repository: ScoutingRepository(service: service),
        ),
      ),
      ChangeNotifierProvider(create: (_) => ScoutingProvider()),
      ChangeNotifierProvider(create: (_) => FeatureCatalogProvider()),
      ChangeNotifierProvider(create: (_) => ShortlistProvider()),
      ChangeNotifierProvider(create: (_) => CompareProvider()),
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
    ],
    child: const ScoutApp(),
  );
}

Future<void> _pumpApp(WidgetTester tester, MockScoutingService service) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(_app(service));
}

Future<void> _scrollToWonderkid(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Wonderkid'),
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Pemuatan pertama menampilkan LoadingView, bukan angka palsu', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      MockScoutingService(latency: const Duration(seconds: 2)),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.text('Memuat data pemain...'), findsOneWidget);
    expect(find.text('Wonderkid'), findsNothing);
    expect(find.text('1.999'), findsNothing);
    expect(find.text('1999'), findsNothing);

    // Selesaikan pemuatan agar tidak ada timer yang tertinggal.
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(LoadingView), findsNothing);
    expect(find.text('Aksi Cepat'), findsOneWidget);

    await _scrollToWonderkid(tester);
    expect(find.text('Wonderkid'), findsOneWidget);
  });

  testWidgets('Error menampilkan pesan gagal tanpa angka cadangan', (
    tester,
  ) async {
    final service = _FlakyService();
    await _pumpApp(tester, service);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat data pemain'), findsOneWidget);
    expect(find.text('Backend tidak dapat dihubungi.'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    // Daftar dan angka cadangan tidak boleh tampil saat backend mati.
    expect(find.text('Wonderkid'), findsNothing);
    expect(find.text('1.999'), findsNothing);
    expect(find.text('1999'), findsNothing);
    expect(find.text('Database'), findsNothing);
    expect(find.text('Tier 1'), findsNothing);
    expect(find.text('Watched'), findsNothing);
  });

  testWidgets('Tombol Coba lagi memuat ulang dan menghapus pesan error', (
    tester,
  ) async {
    final service = _FlakyService();
    await _pumpApp(tester, service);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat data pemain'), findsOneWidget);

    service.fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat data pemain'), findsNothing);

    await _scrollToWonderkid(tester);
    expect(find.text('Wonderkid'), findsOneWidget);
  });

  testWidgets('Pull-to-refresh tetap memuat ulang setelah error', (
    tester,
  ) async {
    final service = _FlakyService();
    await _pumpApp(tester, service);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat data pemain'), findsOneWidget);

    service.fail = false;
    await tester.drag(find.byType(ListView).first, const Offset(0, 320));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Gagal memuat data pemain'), findsNothing);

    await _scrollToWonderkid(tester);
    expect(find.text('Wonderkid'), findsOneWidget);
  });
}
