import 'package:flutter_test/flutter_test.dart';

import 'package:scout_ml/core/config/app_config.dart';

void main() {
  test('alamat bawaan adalah backend publik, bukan alamat emulator', () {
    expect(AppConfig.defaultBaseUrl, startsWith('https://'));
    expect(AppConfig.defaultBaseUrl, isNot(contains('10.0.2.2')));
    expect(AppConfig.useMockData, isTrue); // dipaksa mock oleh flutter_test_config
  });

  test('normalisasi alamat membuang slash dan prefix /api/v1', () {
    expect(
      AppConfig.normalizeBaseUrl(' https://contoh.com/api/v1/ '),
      'https://contoh.com',
    );
    expect(AppConfig.normalizeBaseUrl('http://192.168.1.5:8000///'), 'http://192.168.1.5:8000');
  });

  test('validasi alamat server menolak teks kosong dan skema lain', () {
    expect(AppConfig.isValidBaseUrl(''), isFalse);
    expect(AppConfig.isValidBaseUrl('contoh.com'), isFalse);
    expect(AppConfig.isValidBaseUrl('ftp://contoh.com'), isFalse);
    expect(AppConfig.isValidBaseUrl('https://contoh.com'), isTrue);
    expect(AppConfig.isValidBaseUrl('http://127.0.0.1:8000'), isTrue);
  });
}
