import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/app.dart';
import 'package:scout_ml/core/theme/app_colors.dart';
import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/presentation/screens/find_by_tactic_screen.dart';
import 'package:scout_ml/presentation/widgets/quick_action_card.dart';
import 'package:scout_ml/state/compare_provider.dart';
import 'package:scout_ml/state/feature_catalog_provider.dart';
import 'package:scout_ml/state/player_provider.dart';
import 'package:scout_ml/state/scouting_provider.dart';
import 'package:scout_ml/state/shortlist_provider.dart';
import 'package:scout_ml/state/tactics_provider.dart';
import 'package:scout_ml/state/theme_provider.dart';

void main() {
  testWidgets('Beranda Scoutify menampilkan sapaan dan nav island', (
    tester,
  ) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PlayerProvider()),
          ChangeNotifierProvider(create: (_) => ScoutingProvider()),
          ChangeNotifierProvider(create: (_) => FeatureCatalogProvider()),
          ChangeNotifierProvider(create: (_) => TacticsProvider()),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
          ChangeNotifierProvider(create: (_) => CompareProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: const ScoutApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Halo, Scout'), findsOneWidget);
    expect(find.text('Aksi Cepat'), findsOneWidget);
    expect(find.text('Cari Berdasarkan Taktik'), findsWidgets);
  });

  testWidgets('Kartu wonderkid memakai pemain yang sudah termuat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Halaman pertama hanya 5 pemain; kartu wonderkid mengikuti data yang
    // benar-benar termuat, bukan seluruh dataset.
    final playerProvider = PlayerProvider(pageSize: 5);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: playerProvider),
          ChangeNotifierProvider(create: (_) => ScoutingProvider()),
          ChangeNotifierProvider(create: (_) => FeatureCatalogProvider()),
          ChangeNotifierProvider(create: (_) => TacticsProvider()),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
          ChangeNotifierProvider(create: (_) => CompareProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: const ScoutApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    await tester.scrollUntilVisible(
      find.text('Wonderkid'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    // Menggulir sampai kartu wonderkid memicu pemuatan halaman berikutnya;
    // beri waktu agar permintaan tiruan selesai sebelum diperiksa.
    await tester.pump(const Duration(seconds: 1));

    final expected = playerProvider.wonderkids();
    expect(expected, isNotEmpty);
    expect(find.text('U-21'), findsNWidgets(expected.length));
    expect(find.text('Database'), findsNothing);
  });

  testWidgets('Tombol tema mengganti mode gelap ke terang', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PlayerProvider()),
          ChangeNotifierProvider(create: (_) => ScoutingProvider()),
          ChangeNotifierProvider(create: (_) => FeatureCatalogProvider()),
          ChangeNotifierProvider(create: (_) => TacticsProvider()),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
          ChangeNotifierProvider(create: (_) => CompareProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: const ScoutApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 1));
    expect(find.byIcon(Icons.light_mode_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    expect(find.text('Halo, Scout'), findsOneWidget);
  });

  testWidgets('Dashboard tidak overflow pada lebar ponsel', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PlayerProvider()),
          ChangeNotifierProvider(create: (_) => ScoutingProvider()),
          ChangeNotifierProvider(create: (_) => FeatureCatalogProvider()),
          ChangeNotifierProvider(create: (_) => TacticsProvider()),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
          ChangeNotifierProvider(create: (_) => CompareProvider()),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: const ScoutApp(),
      ),
    );

    await tester.pump(const Duration(seconds: 1));

    expect(tester.takeException(), isNull);
    expect(find.text('SCOUTIFY'), findsOneWidget);
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Halo, Scout'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.light_mode_outlined));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
  });

  testWidgets('Kartu hero Quick Action mengikuti tema terang dan gelap', (
    tester,
  ) async {
    Future<void> pumpHero(ThemeData theme) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: QuickActionCard(
              title: 'Find by Tactic',
              subtitle: 'Match squad shape & role',
              icon: Icons.format_shapes,
              hero: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Material heroMaterial() {
      return tester.widget<Material>(
        find
            .descendant(
              of: find.byType(QuickActionCard),
              matching: find.byType(Material),
            )
            .first,
      );
    }

    Text heroTitle() => tester.widget<Text>(find.text('Find by Tactic'));

    await pumpHero(AppTheme.dark);
    expect(heroMaterial().color, AppColors.forest);
    expect(heroTitle().style?.color, AppColors.onForest);

    await pumpHero(AppTheme.light);
    expect(heroMaterial().color, AppColors.primaryFixed);
    expect(heroMaterial().color, isNot(AppColors.forest));
    expect(heroTitle().style?.color, AppColors.forest);
  });

  testWidgets('Find by Tactic aman pada tema gelap dan terang', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => TacticsProvider(),
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const FindByTacticScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Find by Tactic'), findsOneWidget);
    expect(find.text('By Tactic'), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => TacticsProvider(),
        child: MaterialApp(
          theme: AppTheme.light,
          home: const FindByTacticScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Find by Tactic'), findsOneWidget);
  });
}
