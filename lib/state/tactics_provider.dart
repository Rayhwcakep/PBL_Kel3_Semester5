import 'package:flutter/foundation.dart';

import '../data/models/api_exception.dart';
import '../data/models/tactics_catalog.dart';
import '../data/repositories/scouting_repository.dart';

/// Memuat katalog preset taktik dari `GET /meta/tactics`.
///
/// Katalog ini menentukan peran apa saja yang tersedia untuk tiap arketipe,
/// sehingga layar Find by Tactic tidak lagi memakai daftar peran tetap yang
/// sama untuk semua posisi.
class TacticsProvider extends ChangeNotifier {
  TacticsProvider({ScoutingRepository? repository})
    : _repository = repository ?? ScoutingRepository();

  final ScoutingRepository _repository;

  TacticsCatalog? _catalog;
  bool _isLoading = false;
  String? _error;

  TacticsCatalog? get catalog => _catalog;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isReady => _catalog != null;

  /// Memuat katalog sekali saja; pemanggilan berikutnya tidak mengulang
  /// permintaan kecuali sebelumnya gagal.
  Future<void> load() async {
    if (_isLoading || _catalog != null) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _catalog = await _repository.getTactics();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (e) {
      _error = 'Terjadi kesalahan: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
