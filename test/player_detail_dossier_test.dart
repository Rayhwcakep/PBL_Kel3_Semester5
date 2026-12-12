import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/data/mock/mock_players.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/screens/player_detail_screen.dart';
import 'package:scout_ml/presentation/widgets/scout_card.dart';
import 'package:scout_ml/state/compare_provider.dart';
import 'package:scout_ml/state/player_provider.dart';
import 'package:scout_ml/state/shortlist_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final yamal = mockPlayers.firstWhere((player) => player.id == 'p001');
  final repository = ScoutingRepository(
    service: MockScoutingService(latency: Duration.zero),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpDossier(WidgetTester tester, ThemeData theme) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => PlayerProvider()),
          ChangeNotifierProvider(create: (_) => ShortlistProvider()),
          ChangeNotifierProvider(create: (_) => CompareProvider()),
        ],
        child: MaterialApp(
          theme: theme,
          home: PlayerDetailScreen(player: yamal, repository: repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('AI Scout Dossier'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  for (final themeName in ['tema gelap', 'tema terang']) {
    testWidgets('kartu dossier memakai bahasa awam pada $themeName', (
      tester,
    ) async {
      final theme = themeName == 'tema gelap' ? AppTheme.dark : AppTheme.light;
      await pumpDossier(tester, theme);

      expect(tester.takeException(), isNull);
      expect(find.text('AI Scout Dossier'), findsOneWidget);
      expect(find.text('Gaya main'), findsOneWidget);
      expect(find.text('Kelebihan'), findsOneWidget);
      expect(find.text('Yang perlu dilatih'), findsOneWidget);
      expect(find.textContaining('Paling kuat '), findsOneWidget);

      final dossier = find.ancestor(
        of: find.text('AI Scout Dossier'),
        matching: find.byType(ScoutCard),
      );
      expect(dossier, findsOneWidget);
      expect(
        find.descendant(
          of: dossier,
          matching: find.textContaining('Regenerate'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: dossier, matching: find.textContaining('skor ')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: dossier,
          matching: find.textContaining('Recommended'),
        ),
        findsNothing,
      );
      expect(
        find.descendant(of: dossier, matching: find.textContaining('Tier')),
        findsNothing,
      );

      final verdict =
          find
              .descendant(of: dossier, matching: find.text('Layak direkrut'))
              .evaluate()
              .isNotEmpty ||
          find
              .descendant(
                of: dossier,
                matching: find.text('Perlu dipertimbangkan lagi'),
              )
              .evaluate()
              .isNotEmpty;
      expect(verdict, isTrue);
    });
  }
}
