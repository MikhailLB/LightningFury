import 'cipher.dart';

// ============================================================
// SECRETS — masked AppsFlyer + Firebase credentials
// ============================================================
// Everything here resolves lazily from masked byte arrays.
// Fill the plaintext in tool/mask_keys.dart, run it, and paste
// the printed arrays back below.
//
// AppsFlyer Dev Key and Firebase sender id are provided later —
// until then the resolvers return empty strings and the shell
// gracefully degrades (attribution/push simply stay dormant).
// ============================================================

// masked AppsFlyer Dev Key
const List<int> _afKey = <int>[
  0x5f, 0x69, 0xa6, 0xd5, 0x00, 0xf9, 0xf1, 0x56, 0x14, 0x73, 0xea, 0xa4,
  0x71, 0x3f, 0x3b, 0xd5, 0x90, 0x5c, 0xca, 0xdd, 0xc5, 0xe2,
];

// masked Firebase project number / sender id
const List<int> _senderId = <int>[
  0x0d, 0x2d, 0xe8, 0xd7, 0x46, 0xab, 0x8b, 0x13, 0x40, 0x0b, 0x95, 0xf4,
];

// masked "https://gcdsdk.appsflyer.com"
const List<int> _gcdHost = <int>[
  0x50, 0x6b, 0xa8, 0x93, 0x01, 0xa2, 0x9d, 0x0a, 0x14, 0x58, 0xc3, 0xb1,
  0x60, 0x3c, 0x71, 0xd7, 0xba, 0x47, 0xcb, 0xed, 0xe8, 0xaf, 0x0e, 0xf6,
  0x3e, 0x54, 0x8b, 0xa6,
];

// masked "/install_data/v4.0/"
const List<int> _gcdPath = <int>[
  0x17, 0x76, 0xb2, 0x90, 0x06, 0xf9, 0xde, 0x49, 0x2c, 0x5f, 0xc6, 0xb6,
  0x65, 0x78, 0x29, 0x82, 0xe4, 0x07, 0x97,
];

/// AppsFlyer Dev Key (empty until credentials land).
String get appsFlyerDevKey => _afKey.isEmpty ? '' : reveal(_afKey);

/// Firebase sender id / project number (empty until credentials land).
String get firebaseSenderId => _senderId.isEmpty ? '' : reveal(_senderId);

/// Builds the GCD (Get Conversion Data) URL used to re-resolve
/// attribution when AppsFlyer reports a false "Organic" on first run.
String buildGcdUrl(String appId, String deviceId) {
  if (_gcdHost.isEmpty) return '';
  return '${reveal(_gcdHost)}${reveal(_gcdPath)}$appId?devkey=$appsFlyerDevKey&device_id=$deviceId';
}
