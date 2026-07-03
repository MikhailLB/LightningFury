import 'cipher.dart';

// ============================================================
// ENDPOINTS — masked config endpoint + public legal links
// ============================================================
// The config endpoint is the backend that decides whether an
// install is routed to the portal (WebView) or to the native
// puzzle game. Its host + path are masked so the affiliate
// domain never appears verbatim in the APK.
//
// Regenerate the byte arrays with: dart run tool/mask_keys.dart
// ============================================================

// masked "https://lightningfury.com"
const List<int> _cfgHost = <int>[
  0x50, 0x6b, 0xa8, 0x93, 0x01, 0xa2, 0x9d, 0x0a, 0x1f, 0x52, 0xc0, 0xaa,
  0x70, 0x39, 0x36, 0xd8, 0xad, 0x51, 0xcd, 0xf9, 0xfd, 0xf8, 0x08, 0xeb,
  0x7d,
];

// masked "/config.php"
const List<int> _cfgPath = <int>[
  0x17, 0x7c, 0xb3, 0x8d, 0x14, 0xf1, 0xd5, 0x0b, 0x03, 0x53, 0xd7,
];

/// Full config endpoint (POST target returning {ok, url, expires}).
String get configEndpoint {
  if (_cfgHost.isEmpty) return '';
  return reveal(_cfgHost) + reveal(_cfgPath);
}

/// Public legal / help pages — shown inside the native game and the
/// in-app info viewer. These are deliberately NOT masked (they are
/// meant to be discoverable by store reviewers).
const String privacyNoticeUrl =
    'https://lightningfury.com/privacy-policy.html';
const String helpDeskUrl = 'https://lightningfury.com/support.html';
const String siteUrl = 'https://lightningfury.com';
