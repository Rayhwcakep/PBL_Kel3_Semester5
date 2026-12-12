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
///
/// Label dan deskripsi disalin dari backend supaya tes lebar layar memakai
/// teks sepanjang aslinya.
class _FakeTacticsService extends MockScoutingService {
  _FakeTacticsService() : super(latency: Duration.zero);

  static const _catalog = TacticsCatalog(
    archetypes: [
      TacticArchetypeInfo(
        archetype: 'GK',
        label: 'Kiper',
        presets: [
          TacticPreset(
            key: 'shot_stopper',
            label: 'Shot stopper',
            description: 'Banyak penyelamatan, persentase save tinggi.',
            targets: {'save_pct': 90, 'saves_p90': 80},
          ),
          TacticPreset(
            key: 'clean_sheet',
            label: 'Penjaga clean sheet',
            description: 'Jarang kebobolan, clean sheet tinggi.',
            targets: {'cs_pct': 90, 'ga_p90': 10},
          ),
        ],
      ),
      TacticArchetypeInfo(
        archetype: 'CB',
        label: 'Bek tengah',
        presets: [
          TacticPreset(
            key: 'stopper',
            label: 'Bek perebut bola',
            description: 'Tekel & intersep tinggi, tidak ikut menyerang.',
            targets: {'tklw_p90': 90, 'int_p90': 85},
          ),
          TacticPreset(
            key: 'cover',
            label: 'Bek penutup ruang',
            description: 'Intersep tinggi, sangat disiplin.',
            targets: {'int_p90': 90, 'tklw_p90': 65},
          ),
        ],
      ),
      TacticArchetypeInfo(
        archetype: 'FB',
        label: 'Bek sayap',
        presets: [
          TacticPreset(
            key: 'attacking_fullback',
            label: 'Bek sayap menyerang',
            description: 'Umpan silang & assist tinggi, aktif naik.',
            targets: {'crs_p90': 90, 'ast_p90': 80},
          ),
          TacticPreset(
            key: 'defensive_fullback',
            label: 'Bek sayap bertahan',
            description: 'Tekel & intersep tinggi, jarang naik.',
            targets: {'tklw_p90': 85, 'int_p90': 80},
          ),
        ],
      ),
      TacticArchetypeInfo(
        archetype: 'DM',
        label: 'Gelandang bertahan',
        presets: [
          TacticPreset(
            key: 'destroyer',
            label: 'Perusak serangan',
            description: 'Tekel & intersep tinggi, banyak pelanggaran taktis.',
            targets: {'tklw_p90': 90, 'int_p90': 90},
          ),
          TacticPreset(
            key: 'deep_playmaker',
            label: 'Playmaker dalam',
            description: 'Distribusi & assist dari belakang, tekel cukup.',
            targets: {'ast_p90': 85, 'crs_p90': 65},
          ),
        ],
      ),
      TacticArchetypeInfo(
        archetype: 'CM',
        label: 'Gelandang tengah',
        presets: [
          TacticPreset(
            key: 'box_to_box',
            label: 'Box-to-box',
            description: 'Seimbang: bertahan sekaligus menyumbang gol.',
            targets: {'tklw_p90': 70, 'npg_p90': 60},
          ),
          TacticPreset(
            key: 'ball_winner',
            label: 'Perebut bola',
            description: 'Tekel & intersep tinggi, jarang mencetak gol.',
            targets: {'tklw_p90': 90, 'int_p90': 90},
          ),
          TacticPreset(
            key: 'playmaker',
            label: 'Kreator serangan',
            description: 'Assist tinggi, sering dilanggar, tekel rendah.',
            targets: {'ast_p90': 90, 'crs_p90': 70},
          ),
        ],
      ),
      TacticArchetypeInfo(
        archetype: 'AM',
        label: 'Gelandang serang',
        presets: [
          TacticPreset(
            key: 'creator',
            label: 'Kreator',
            description: 'Assist & umpan silang tinggi, jadi target pelanggaran.',
            targets: {'ast_p90': 90, 'crs_p90': 75},
          ),
          TacticPreset(
            key: 'shadow_striker',
            label: 'Striker bayangan',
            description: 'Banyak tembakan & gol dari lini kedua.',
            targets: {'npg_p90': 85, 'sh_p90': 90},
          ),
        ],
      ),
      TacticArchetypeInfo(
        archetype: 'W',
        label: 'Pemain sayap',
        presets: [
          TacticPreset(
            key: 'wide_creator',
            label: 'Winger kreator',
            description: 'Umpan silang & assist tinggi, sering dilanggar.',
            targets: {'crs_p90': 90, 'ast_p90': 80},
          ),
          TacticPreset(
            key: 'inside_forward',
            label: 'Winger menusuk',
            description: 'Masuk ke dalam untuk menembak & mencetak gol.',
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
            description: 'Finisher di kotak penalti: gol & tembakan tinggi.',
            targets: {'npg_p90': 90, 'sh_p90': 80},
          ),
          TacticPreset(
            key: 'target_forward',
            label: 'Target man',
            description: 'Menahan bola, sering dilanggar, tumpuan serangan.',
            targets: {'fld_p90': 85, 'npg_p90': 70},
          ),
          TacticPreset(
            key: 'false_nine',
            label: 'False nine',
            description: 'Turun menjemput bola, lebih banyak membuat peluang.',
            targets: {'ast_p90': 90, 'crs_p90': 65},
          ),
        ],
      ),
    ],
  );

  @override
  Future<TacticsCatalog> fetchTactics() async => _catalog;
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
    expect(find.text('Winger menusuk'), findsOneWidget);
    expect(find.text('Poacher'), findsOneWidget);

    await tester.tap(find.text('GK'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Shot stopper'), findsOneWidget);
    expect(find.text('Winger menusuk'), findsNothing);
    expect(find.text('Poacher'), findsNothing);
  });

  testWidgets('Semua kelompok posisi muat di layar ponsel 360 dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    for (final group in tacticPositionGroups) {
      await tester.ensureVisible(find.text(group));
      await tester.pumpAndSettle();
      await tester.tap(find.text(group));
      await tester.pumpAndSettle();

      // Gulir sampai bawah supaya seluruh isi form ikut di-layout; overflow
      // hanya muncul pada widget yang benar-benar dibangun.
      for (var i = 0; i < 12; i++) {
        await tester.drag(
          find.byType(ListView).first,
          const Offset(0, -320),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
      }

      expect(
        tester.takeException(),
        isNull,
        reason: 'Kelompok posisi $group tidak boleh overflow',
      );

      // Kembali ke atas agar pill posisi bisa diketuk lagi.
      for (var i = 0; i < 12; i++) {
        await tester.drag(
          find.byType(ListView).first,
          const Offset(0, 320),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
      }
    }
  });
}
