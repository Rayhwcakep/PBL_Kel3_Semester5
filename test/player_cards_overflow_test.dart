import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/data/models/player.dart';
import 'package:scout_ml/presentation/widgets/player_cards.dart';

/// Pemain dengan teks sepanjang mungkin: nama, klub, liga, nilai pasar besar,
/// dan tren tiga digit. Ini kasus terburuk untuk lebar kartu di ponsel.
Player _longPlayer() {
  return const Player(
    id: 'p1',
    name: 'Maximiliano Alexandrovic',
    club: 'Borussia Moenchengladbach',
    position: 'Attacking Midfield',
    positionShort: 'AM',
    league: 'Bundesliga Austria',
    age: 33,
    stats: {},
    marketValue: 200,
    trendPercent: 125,
    rating: 9.75,
  );
}

Widget _wrap(Widget child, {double textScale = 1.0}) {
  return MaterialApp(
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        body: Center(
          child: Padding(padding: const EdgeInsets.all(12), child: child),
        ),
      ),
    ),
  );
}

void _setScreen(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  // 320 dp hanya diuji pada skala teks normal; di bawah itu kartu memang
  // terlalu sempit untuk rating + dua tombol aksi sekaligus.
  const cases = [
    (width: 320.0, textScale: 1.0),
    (width: 360.0, textScale: 1.0),
    (width: 360.0, textScale: 1.15),
    (width: 360.0, textScale: 1.3),
  ];

  for (final testCase in cases) {
    final width = testCase.width;
    final textScale = testCase.textScale;
    final label =
        'lebar ${width.toInt()} dp, skala teks ${textScale.toStringAsFixed(2)}';

    testWidgets('Kartu hasil pencarian tidak overflow pada $label', (
      tester,
    ) async {
      _setScreen(tester, width);

      await tester.pumpWidget(
        _wrap(
          PlayerResultTile(
            player: _longPlayer(),
            rank: 12,
            onTap: () {},
            onShortlist: () {},
            onCompare: () {},
          ),
          textScale: textScale,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('€200 jt'), findsOneWidget);
    });

    testWidgets('Kartu mirip dengan skor kemiripan aman pada $label', (
      tester,
    ) async {
      _setScreen(tester, width);

      await tester.pumpWidget(
        _wrap(
          PlayerResultTile(
            player: _longPlayer(),
            similarity: 0.87,
            why: 'lebih: Assist +14 | kurang: Tekel -11 | kurang: Duel -8',
            onTap: () {},
            onCompare: () {},
          ),
          textScale: textScale,
        ),
      );

      expect(tester.takeException(), isNull);
    });
  }
}