import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:scout_ml/core/theme/app_theme.dart';
import 'package:scout_ml/data/models/player.dart';
import 'package:scout_ml/presentation/widgets/player_avatar.dart';

const _player = Player(
  id: 'p1',
  name: 'Alexis Mac Allister',
  club: 'Liverpool',
  position: 'Central Midfield',
  age: 26,
  stats: {},
  imageUrl: 'https://example.com/foto.jpg',
);

void main() {
  testWidgets('Avatar menampilkan inisial sebelum foto selesai dimuat', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(body: Center(child: PlayerAvatar(player: _player))),
      ),
    );

    // Frame pertama: foto belum ada, inisial sudah terlihat.
    expect(find.text('AA'), findsOneWidget);

    await tester.pumpAndSettle();
    // Bila unduhan gagal (mis. tanpa jaringan), inisial tetap dipertahankan.
    expect(find.text('AA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Avatar memakai inisial saat pemain tanpa foto', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: PlayerAvatar(
              player: Player(
                id: 'p2',
                name: 'Enzo Fernandez',
                club: 'Chelsea',
                position: 'Central Midfield',
                age: 24,
                stats: {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('EF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
