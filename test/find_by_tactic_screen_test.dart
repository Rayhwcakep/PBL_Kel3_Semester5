import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/data/models/tactics_catalog.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/presentation/screens/find_by_tactic_screen.dart';
import 'package:scout_ml/state/scouting_provider.dart';
import 'package:scout_ml/state/tactics_provider.dart';

/// Katalog tiruan yang bentuknya sama dengan `GET /meta/tactics`.
class _FakeTacticsService extends MockScoutingService {
  _FakeTacticsService() : super(latency: Duration.zero);

  @override
  Future<TacticsCatalog> fetchTactics() async {
    return const TacticsCatalog(
      archetypes: [
        TacticArchetypeInfo(
          archetype: 'GK',
          label: 'Kiper',
          presets: [
            TacticPreset(
              key: 'shot_stopper',
              label: 'Shot Stopper',
              description: 'Fokus penyelamatan.',
              targets: {'save_pct': 90, 'cs_pct': 70},
            ),
          ],
        ),
        TacticArchetypeInfo(
          archetype: 'W',
          label: 'Pemain sayap',
          presets: [
            TacticPreset(
              key: 'inside_forward',
              label: 'Inside Forward',
              description: 'Memotong ke dalam.',
              targets: {'npg_p90': 85, 'sh_p90': 90},
            ),
          ],
        ),
        TacticArchetypeInfo(
          archetype: 'ST',
          label: 'Striker',
          presets: [
            TacticPreset(
              key: 'poacher',
              label: 'Poacher',
              description: 'Hidup di kotak penalti.',
              targets: {'npg_p90': 94, 'sh_p90': 86},
            ),
          ],
        ),
      ],
    );
  }
}

Widget _app() {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => TacticsProvider(
          repository: ScoutingRepository(service: _FakeTacticsService()),
        ),
      ),
      ChangeNotifierProvider(create: (_) => ScoutingProvider()),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: const FindByTacticScreen(),
    ),
  );
}

void main() {
  testWidgets('Kiper hanya mendapat peran kiper, bukan peran sayap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    // Grup FW memuat peran sayap dan striker.
    expect(find.text('Inside Forward'), findsOneWidget);
    expect(find.text('Poacher'), findsOneWidget);

    await tester.tap(find.text('GK'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Shot Stopper'), findsOneWidget);
    expect(find.text('Inside Forward'), findsNothing);
    expect(find.text('Poacher'), findsNothing);
  });
}
