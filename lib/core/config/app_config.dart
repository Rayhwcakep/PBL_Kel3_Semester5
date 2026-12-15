import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Konfigurasi global aplikasi.
///
/// [defaultBaseUrl] adalah alamat backend publik. Untuk demo lokal, alamat
/// server bisa diganti lewat halaman Profil tanpa build ulang; nilai yang
/// dipilih pengguna disimpan di perangkat.
class AppConfig {
  const AppConfig._();

  /// Alamat bawaan backend publik (tanpa trailing slash).
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://scoutify-api-production.up.railway.app',
  );

  /// Prefix versi API. Samakan dengan yang didaftarkan di FastAPI.
  static const String apiPrefix = '/api/v1';

  /// Timeout permintaan HTTP.
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 30);

  static const String _storageKey = 'scoutify_api_base_url';

  static const bool _useMockDataFromEnv = bool.fromEnvironment(
    'USE_MOCK',
    defaultValue: false,
  );
  static bool? _useMockDataOverride;

  /// Bila `true`, aplikasi memakai data contoh lokal dan tidak memanggil
  /// backend. Nilai bawaan `false`: aplikasi memakai backend publik.
  static bool get useMockData => _useMockDataOverride ?? _useMockDataFromEnv;

  /// Dipakai test agar tidak memanggil backend sungguhan.
  @visibleForTesting
  static void setUseMockDataForTesting(bool value) {
    _useMockDataOverride = value;
  }

  static String _baseUrl = defaultBaseUrl;

  /// Alamat dasar backend yang sedang dipakai (tanpa trailing slash).
  static String get baseUrl => _baseUrl;

  /// `true` bila alamat server masih alamat bawaan.
  static bool get isUsingDefaultBaseUrl => _baseUrl == defaultBaseUrl;

  /// Memuat alamat server yang pernah disimpan pengguna.
  static Future<void> loadSavedBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      if (saved != null && isValidBaseUrl(saved)) {
        _baseUrl = normalizeBaseUrl(saved);
      }
    } catch (e) {
      debugPrint('Gagal memuat alamat server: $e');
    }
  }

  /// Menyimpan alamat server baru agar dipakai pada permintaan berikutnya.
  static Future<void> setBaseUrl(String value) async {
    final normalized = normalizeBaseUrl(value);
    if (!isValidBaseUrl(normalized)) {
      throw ArgumentError.value(value, 'value', 'Alamat server tidak valid');
    }
    _baseUrl = normalized;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, normalized);
    } catch (e) {
      debugPrint('Gagal menyimpan alamat server: $e');
    }
  }

  /// Mengembalikan alamat server ke alamat bawaan.
  static Future<void> resetBaseUrl() async {
    _baseUrl = defaultBaseUrl;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (e) {
      debugPrint('Gagal menghapus alamat server: $e');
    }
  }

  /// Membuang spasi, trailing slash, dan prefix `/api/v1` yang ikut tertulis.
  static String normalizeBaseUrl(String value) {
    var url = value.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    if (url.endsWith(apiPrefix)) {
      url = url.substring(0, url.length - apiPrefix.length);
    }
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  /// Alamat server harus memakai http/https dan memiliki host.
  static bool isValidBaseUrl(String value) {
    final uri = Uri.tryParse(normalizeBaseUrl(value));
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}
