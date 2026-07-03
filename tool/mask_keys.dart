// ignore_for_file: avoid_print
// ============================================================
// mask_keys.dart — secret masker for the Lightning Fury shell
// ============================================================
// Fill in the plaintext values below and run:
//
//     dart run tool/mask_keys.dart
//
// Copy the printed byte arrays into:
//   lib/env/endpoints.dart      → config endpoint host + path
//   lib/env/secrets.dart        → AppsFlyer key, Firebase sender id, GCD url
//   lib/net/ua_http_client.dart → Chrome / WebKit version fragments
//
// ⚠️ ALWAYS run through `dart run` (never a PowerShell loop): PowerShell
//    overflows 32-bit ints on Windows and emits corrupted bytes, which
//    later surface as "FormatException: Invalid HTTP header field value".
//
// The algorithm here MUST stay byte-for-byte identical to
// lib/env/cipher.dart (`reveal`). If you change the seed phrase in
// cipher.dart, mirror it in `_seedGlyphs` below and re-run.
// ============================================================

import 'dart:convert';

const List<int> _seedGlyphs = <int>[
  0x66, 0x75, 0x72, 0x79, 0x62, 0x30, 0x6C, 0x74, // "furyb0lt"
];

const int _wheelSize = 24;

List<int> _spinWheel() {
  var acc = 0x1F;
  for (final g in _seedGlyphs) {
    acc = (acc * 131 + g) & 0xFFFFFFFF;
  }
  final wheel = List<int>.filled(_wheelSize, 0);
  var state = acc == 0 ? 0x9E3779B1 : acc;
  for (var i = 0; i < _wheelSize; i++) {
    state = (state * 214013 + 2531011) & 0x7FFFFFFF;
    wheel[i] = (state >> 15) & 0xFF;
  }
  return wheel;
}

final List<int> _wheel = _spinWheel();

List<int> mask(String plain) {
  final raw = utf8.encode(plain);
  final out = List<int>.filled(raw.length, 0);
  for (var i = 0; i < raw.length; i++) {
    out[i] = (raw[i] ^ _wheel[i % _wheelSize] ^ ((i * 7) & 0x3F)) & 0xFF;
  }
  return out;
}

void _emit(String label, String value) {
  if (value.isEmpty) {
    print('// $label — (skipped, empty)');
    print('');
    return;
  }
  final bytes = mask(value);
  final body = bytes.map((b) => '0x${b.toRadixString(16).padLeft(2, '0')}').join(', ');
  print('// $label');
  print('const <int>[$body];');
  print('');
}

void main() {
  // ---- Config endpoint (split host + path for extra obfuscation) ----
  const endpointHost = 'https://lightningfury.com';
  const endpointPath = '/config.php';

  // ---- Filled in later (AppsFlyer + Firebase) ----
  const appsFlyerKey = 'gvz6raCsgHMfuhdcZkrVA4';
  const firebaseSenderId = '524443963026';
  const gcdHost = 'https://gcdsdk.appsflyer.com';
  const gcdPath = '/install_data/v4.0/';

  // ---- User-Agent version fragments ----
  const chromeVersion = '132.0.6834.163';
  const webkitVersion = '537.36';

  print('===== lib/env/endpoints.dart =====');
  _emit('config host', endpointHost);
  _emit('config path', endpointPath);

  print('===== lib/env/secrets.dart =====');
  _emit('appsflyer key', appsFlyerKey);
  _emit('firebase sender id', firebaseSenderId);
  _emit('gcd host', gcdHost);
  _emit('gcd path', gcdPath);

  print('===== lib/net/ua_http_client.dart =====');
  _emit('chrome version', chromeVersion);
  _emit('webkit version', webkitVersion);
}
