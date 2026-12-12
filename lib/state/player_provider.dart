import 'package:flutter/foundation.dart';

import '../data/models/api_exception.dart';
import '../data/models/player.dart';
import '../data/models/player_query.dart';
import '../data/models/player_summary.dart';
import '../data/repositories/scouting_repository.dart';

/// Memuat dan menyimpan daftar pemain pada dataset.
///
/// Daftar dimuat bertahap: [loadPlayers] mengambil halaman pertama,
/// [loadMore] menambah halaman berikutnya saat pengguna menggulir. Angka
/// ringkas beranda diambil terpisah lewat [loadSummary] supaya tidak perlu
/// mengunduh seluruh dataset hanya untuk menampilkan total.
class PlayerProvider extends ChangeNotifier {
  PlayerProvider({
    ScoutingRepository? repository,
    this.pageSize = defaultPageSize,
  }) : _repository = repository ?? ScoutingRepository();

  /// Jumlah pemain per halaman, sama dengan `DEFAULT_PAGE_SIZE` di backend.
  static const int defaultPageSize = 300;

  final ScoutingRepository _repository;

  /// Jumlah pemain yang diminta tiap halaman.
  final int pageSize;

  List<Player> _players = const [];
  PlayerQuery _filter = const PlayerQuery();
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  PlayerSummary? _summary;
  String? _error;
  DateTime? _lastLoadedAt;

  List<Player> get players => _players;
  bool get isLoading => _isLoading;

  /// `true` saat halaman berikutnya sedang diambil.
  bool get isLoadingMore => _isLoadingMore;

  /// `true` bila masih ada pemain yang belum dimuat.
  bool get hasMore => _hasMore;

  /// Angka ringkas dataset; `null` selama belum dimuat atau bila gagal.
  PlayerSummary? get summary => _summary;

  String? get error => _error;

  /// Waktu data terakhir berhasil dimuat, dipakai notifikasi beranda.
  DateTime? get lastLoadedAt => _lastLoadedAt;

  /// Daftar posisi unik dari dataset, dipakai untuk dropdown filter.
  List<String> get positions {
    final unique = _players.map((p) => p.position).toSet().toList()..sort();
    return unique;
  }

  /// Daftar liga unik dari pemain yang sudah termuat.
  List<String> get leagues {
    final unique =
        _players
            .map((p) => p.league)
            .where((l) => l.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return unique;
  }

  /// Pemain muda (umur 21 tahun ke bawah) dengan pertumbuhan nilai pasar
  /// tertinggi.
  ///
  /// Daftar ini dipakai bagian "Nilai Pasar Naik" di beranda dan menjadi
  /// daftar wonderkid: hanya pemain berumur 21 tahun ke bawah.
  List<Player> get wonderkids {
    final sorted = _players.where((p) => p.age <= 21).toList()
      ..sort((a, b) => b.trendPercent.compareTo(a.trendPercent));
    return sorted;
  }

  /// Nama lama untuk [wonderkids], dipakai bagian "Nilai Pasar Naik".
  List<Player> get risingValue => wonderkids;

  /// Pemain dengan rating musim tertinggi (untuk "Top Performers").
  ///
  /// [Player.rating] sudah dihitung backend dari statistik yang dibobot per
  /// peran dan dikoreksi menit bermain, jadi kiper dan pemain lapangan tidak
  /// dibandingkan lewat gol dan assist yang sama.
  List<Player> topPerformers({String? positionGroup, int limit = 5}) {
    final filtered = _players.where((p) {
      if (positionGroup == null) return true;
      return p.positionGroup == positionGroup;
    }).toList()..sort((a, b) => b.rating.compareTo(a.rating));
    return filtered.take(limit).toList();
  }

  Player? findById(String id) {
    for (final player in _players) {
      if (player.id == id) return player;
    }
    return null;
  }

  /// Memuat halaman pertama `GET /players`.
  ///
  /// Bila [filter] diisi, filter tersebut disimpan dan dipakai untuk
  /// permintaan berikutnya (mis. saat pull-to-refresh atau [loadMore]).
  Future<void> loadPlayers({PlayerQuery? filter}) async {
    if (_isLoading) return;
    if (filter != null) _filter = filter;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final page = await _repository.getPlayers(
        filter: _filter.paged(offset: 0, limit: pageSize),
      );
      _players = page;
      _hasMore = page.length == pageSize;
      _lastLoadedAt = DateTime.now();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambah halaman berikutnya ke [players].
  ///
  /// Tidak melakukan apa pun bila sedang memuat, belum pernah memuat, atau
  /// seluruh dataset sudah terkumpul.
  Future<void> loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;
    _isLoadingMore = true;
    _error = null;
    notifyListeners();

    try {
      final next = await _repository.getPlayers(
        filter: _filter.paged(offset: _players.length, limit: pageSize),
      );
      _players = [..._players, ...next];
      _hasMore = next.length == pageSize;
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  /// Memuat angka ringkas dataset (`GET /meta/summary`).
  ///
  /// Kegagalan diabaikan: angka ringkas hanya pelengkap, sedangkan daftar
  /// pemain tetap bisa dipakai.
  Future<void> loadSummary() async {
    try {
      _summary = await _repository.getSummary();
      notifyListeners();
    } catch (_) {
      // Biarkan angka lama (atau kosong) tetap tampil.
    }
  }

  /// Mencari pemain lewat `GET /players` tanpa mengubah daftar utama.
  ///
  /// Dipakai filter Discover agar penyaringan dikerjakan backend dan tidak
  /// mengganggu data yang sudah dimuat untuk halaman lain.
  Future<List<Player>> searchPlayers(PlayerQuery query) =>
      _repository.getPlayers(filter: query);
}
