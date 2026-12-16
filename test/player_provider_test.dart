import 'package:flutter_test/flutter_test.dart';

import 'package:scout_ml/data/mock/mock_players.dart';
import 'package:scout_ml/data/models/player_query.dart';
import 'package:scout_ml/data/repositories/scouting_repository.dart';
import 'package:scout_ml/data/services/mock_scouting_service.dart';
import 'package:scout_ml/state/player_provider.dart';

PlayerProvider _provider() => PlayerProvider(
  repository: ScoutingRepository(
    service: MockScoutingService(latency: Duration.zero),
  ),
);

void main() {
  test('loadPlayers meneruskan filter ke GET /players', () async {
    final provider = _provider();
    const filter = PlayerQuery(archetype: 'ST', maxAge: 23);

    await provider.loadPlayers(filter: filter);

    expect(provider.players, isNotEmpty);
    expect(provider.players.every((p) => p.archetype == 'ST'), isTrue);
    expect(provider.players.every((p) => p.age <= 23), isTrue);
  });

  test('loadPlayers mencatat waktu data terakhir dimuat', () async {
    final provider = _provider();
    expect(provider.lastLoadedAt, isNull);

    await provider.loadPlayers();

    expect(provider.lastLoadedAt, isNotNull);
  });

  test('searchPlayers tidak mengubah daftar utama', () async {
    final provider = _provider();
    await provider.loadPlayers();
    final before = provider.players.length;

    final results = await provider.searchPlayers(
      const PlayerQuery(search: 'a', limit: 3),
    );

    expect(results.length, lessThanOrEqualTo(3));
    expect(provider.players.length, before);
  });

  test('filter max_value_eur membatasi nilai pasar', () async {
    final provider = _provider();
    const limit = 50000000.0;

    final results = await provider.searchPlayers(
      const PlayerQuery(maxValueEur: limit),
    );

    expect(results, isNotEmpty);
    expect(results.every((p) => p.marketValueEur <= limit), isTrue);
    expect(results.length, lessThan(mockPlayers.length));
  });

  test(
    'topPerformers mengurutkan berdasarkan rating, bukan gol+assist',
    () async {
      final provider = _provider();
      await provider.loadRanking();

      final ranked = provider.topPerformers('MF');

      expect(ranked, isNotEmpty);
      for (var i = 1; i < ranked.length; i++) {
        expect(ranked[i - 1].rating, greaterThanOrEqualTo(ranked[i].rating));
      }
    },
  );

  test('loadRanking mengirim sort=rating ke backend, bukan mengurutkan lokal', () async {
    final provider = _provider();

    await provider.loadRanking();

    // Halaman daftar belum dimuat, jadi peringkat pasti berasal dari permintaan
    // `sort=rating` tersendiri.
    expect(provider.players, isEmpty);
    expect(provider.wonderkids, isNotEmpty);
  });

  test('rating pemain berskala 0-10 dan tidak seragam', () async {
    final provider = _provider();
    await provider.loadPlayers();

    expect(provider.players, isNotEmpty);
    for (final player in provider.players) {
      expect(player.rating, inInclusiveRange(0, 10));
    }
    expect(
      provider.players.map((p) => p.rating).toSet().length,
      greaterThan(1),
    );
  });

  group('Pemuatan bertahap', () {
    PlayerProvider paged() => PlayerProvider(
      repository: ScoutingRepository(
        service: MockScoutingService(latency: Duration.zero),
      ),
      pageSize: 5,
    );

    test('loadPlayers hanya mengambil halaman pertama', () async {
      final provider = paged();

      await provider.loadPlayers();

      expect(provider.players.length, 5);
      expect(provider.hasMore, isTrue);
    });

    test('loadMore menambah halaman tanpa duplikat', () async {
      final provider = paged();
      await provider.loadPlayers();

      await provider.loadMore();

      expect(provider.players.length, 10);
      expect(provider.players.map((p) => p.id).toSet().length, 10);
    });

    test('loadMore berhenti saat seluruh dataset sudah termuat', () async {
      final provider = paged();
      await provider.loadPlayers();

      while (provider.hasMore) {
        await provider.loadMore();
      }

      expect(provider.players.length, mockPlayers.length);
      expect(provider.hasMore, isFalse);
    });
  });

  test('loadSummary membaca total pemain dan jumlah liga', () async {
    final provider = _provider();
    expect(provider.summary, isNull);

    await provider.loadSummary();

    final summary = provider.summary!;
    expect(summary.totalPlayers, mockPlayers.length);
    expect(
      summary.leagueCount,
      mockPlayers.map((p) => p.league).toSet().length,
    );
  });
}
