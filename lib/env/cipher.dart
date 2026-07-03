import 'dart:convert';
import 'dart:typed_data';

// ============================================================
// CIPHER — position-aware XOR unmasker (Lightning Fury build)
// ============================================================
// Sensitive strings (config endpoint, AppsFlyer key, Firebase
// sender id, User-Agent fragments) never live as plain literals
// in the binary. They are stored as masked byte arrays produced
// by tool/mask_keys.dart and reconstructed here at runtime.
//
// This implementation is intentionally distinct from any sibling
// project: a 24-byte rolling key, its own multiplier/increment,
// a folded seed phrase and an extra per-index avalanche term.
//
// TO REKEY THIS APP:
//   1. change `_seedGlyphs` below to a fresh short phrase
//   2. re-run: dart run tool/mask_keys.dart
//   3. paste the printed arrays into endpoints.dart / secrets.dart
//      / ua_http_client.dart
// ============================================================

// ASCII codes of the seed phrase "furyb0lt" — unique per project.
const List<int> _seedGlyphs = <int>[
  0x66, 0x75, 0x72, 0x79, 0x62, 0x30, 0x6C, 0x74,
];

const int _wheelSize = 24;

Uint8List _spinWheel() {
  var acc = 0x1F;
  for (final g in _seedGlyphs) {
    acc = (acc * 131 + g) & 0xFFFFFFFF;
  }
  final wheel = Uint8List(_wheelSize);
  var state = acc == 0 ? 0x9E3779B1 : acc;
  for (var i = 0; i < _wheelSize; i++) {
    state = (state * 214013 + 2531011) & 0x7FFFFFFF;
    wheel[i] = (state >> 15) & 0xFF;
  }
  return wheel;
}

final Uint8List _wheel = _spinWheel();

/// Reconstructs a plain UTF-8 string from a masked byte array.
/// The masking transform is symmetric, so the same routine also
/// encodes (see tool/mask_keys.dart).
String reveal(List<int> masked) {
  if (masked.isEmpty) return '';
  final raw = Uint8List(masked.length);
  for (var i = 0; i < masked.length; i++) {
    raw[i] = (masked[i] ^ _wheel[i % _wheelSize] ^ ((i * 7) & 0x3F)) & 0xFF;
  }
  return utf8.decode(raw, allowMalformed: true);
}
