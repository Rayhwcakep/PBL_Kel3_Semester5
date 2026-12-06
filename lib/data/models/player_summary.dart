import 'json_value.dart';

/// Ringkasan dataset dari `GET /meta/summary`.
///
/// Beranda memakai angka ini, bukan menghitung dari daftar pemain, supaya
/// tidak perlu mengunduh seluruh dataset hanya untuk menampilkan total.
class PlayerSummary {
  const PlayerSummary({
    this.totalPlayers = 0,
    this.leagueCount = 0,
    this.leagues = const [],
    this.season = '',
  });

  /// Jumlah seluruh pemain di dataset.
  final int totalPlayers;

  /// Jumlah liga unik di dataset.
  final int leagueCount;

  /// Nama liga yang tersedia.
  final List<String> leagues;

  /// Musim dataset, mis. `2025/26`.
  final String season;

  factory PlayerSummary.fromJson(Map<String, dynamic> json) => PlayerSummary(
    totalPlayers: asInt(json['total_players']),
    leagueCount: asInt(json['league_count']),
    leagues: [
      for (final item in json['leagues'] as List? ?? const [])
        if (item is String) item,
    ],
    season: asString(json['season']),
  );
}
