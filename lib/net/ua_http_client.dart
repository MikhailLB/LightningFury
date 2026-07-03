import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import '../env/app_profile.dart';
import '../env/cipher.dart';

// ============================================================
// UA HTTP CLIENT — real-device User-Agent wrapper
// ============================================================
// Every outbound request (gateway, GCD, push image download) is
// funneled through this client so the traffic mimics a real mobile
// Chrome/Safari session instead of a Dart runtime fingerprint.
//
// Per spec the UA string is extended with two trailing tags:
//     appid/<package>  appname/<name>
//
// The Chrome / WebKit version fragments are masked (cipher.dart)
// so they don't show up as obvious version strings under `strings`.
// ============================================================

// masked "132.0.6834.163"
const List<int> _chromeVer = <int>[
  0x09, 0x2c, 0xee, 0xcd, 0x42, 0xb6, 0x84, 0x1d, 0x40, 0x0f, 0x89, 0xf3,
  0x32, 0x64,
];

// masked "537.36"
const List<int> _webkitVer = <int>[
  0x0d, 0x2c, 0xeb, 0xcd, 0x41, 0xae,
];

String get _chrome => _chromeVer.isEmpty ? '132.0.6834.163' : reveal(_chromeVer);
String get _webkit => _webkitVer.isEmpty ? '537.36' : reveal(_webkitVer);

String get _uaTail =>
    ' appid/${AppProfile.packageName} appname/${AppProfile.uaAppName}';

class UaHttpClient extends http.BaseClient {
  UaHttpClient._();
  static final UaHttpClient instance = UaHttpClient._();

  final http.Client _delegate = http.Client();
  String _agent = 'Mozilla/5.0';

  String get userAgent => _agent;

  /// Resolve the real device UA once, before the app starts issuing requests.
  Future<void> warmUp() async {
    try {
      if (Platform.isAndroid) {
        final info = await DeviceInfoPlugin().androidInfo;
        final sdk = info.version.sdkInt;
        final build =
            info.display.isNotEmpty ? info.display : info.id;
        _agent = 'Mozilla/5.0 (Linux; Android $sdk; '
            '${info.brand} ${info.model} Build/$build) '
            'AppleWebKit/$_webkit (KHTML, like Gecko) '
            'Chrome/$_chrome Mobile Safari/$_webkit$_uaTail';
      } else {
        final info = await DeviceInfoPlugin().iosInfo;
        final osVer = info.systemVersion.replaceAll('.', '_');
        _agent = 'Mozilla/5.0 (iPhone; CPU iPhone OS $osVer like Mac OS X) '
            'AppleWebKit/$_webkit (KHTML, like Gecko) '
            'Version/${info.systemVersion} Mobile/15E148 Safari/$_webkit$_uaTail';
      }
    } catch (_) {
      _agent = 'Mozilla/5.0 (Linux; Android 14; Pixel 8 Build/UP1A.231005.007) '
          'AppleWebKit/$_webkit (KHTML, like Gecko) '
          'Chrome/$_chrome Mobile Safari/$_webkit$_uaTail';
    }
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers.putIfAbsent('User-Agent', () => _agent);
    return _delegate.send(request);
  }

  @override
  void close() => _delegate.close();
}

/// Convenience singleton alias.
final furyHttp = UaHttpClient.instance;
