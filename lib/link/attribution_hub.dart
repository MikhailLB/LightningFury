import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:appsflyer_sdk/appsflyer_sdk.dart';
import 'package:flutter/foundation.dart';
import '../env/app_profile.dart';
import '../env/secrets.dart';
import '../net/ua_http_client.dart';

// ============================================================
// ATTRIBUTION HUB — AppsFlyer install + deep-link collector
// ============================================================
// Boots the SDK, gathers conversion / deep-link / app-open data,
// then assembles the payload the gateway needs to route the user.
//
// False-organic guard: AppsFlyer occasionally reports af_status =
// "Organic" on the very first callback for a genuinely paid install.
// When that happens we wait, then re-pull the truth via the GCD API
// and prefer whichever data arrived last.
//
// Attribution fields are forwarded verbatim — never filtered — plus
// a fixed set of device-side fields the backend always expects.
// ============================================================

class AttributionHub {
  AppsflyerSdk? _sdk;

  Map<String, dynamic>? _conversion;
  Map<String, dynamic>? _deepLink;
  Map<String, dynamic>? _appOpen;

  final Completer<Map<String, dynamic>> _conversionReady = Completer();
  final Completer<void> _deepLinkReady = Completer();
  bool _started = false;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final key = AppProfile.attributionKey;
    if (key.isEmpty) {
      // No dev key yet — mark completers so the flow doesn't stall.
      _finishConversion(<String, dynamic>{});
      _finishDeepLink();
      return;
    }

    final options = AppsFlyerOptions(
      afDevKey: key,
      appId: AppProfile.storeNumericId,
      showDebug: kDebugMode,
      timeToWaitForATTUserAuthorization: 10,
    );

    _sdk = AppsflyerSdk(options);

    _sdk!.onInstallConversionData((data) async {
      // AppsFlyer sometimes fires this twice in quick succession; the
      // first delivery wins and locks the completer.
      if (_conversionReady.isCompleted) return;

      final raw = _unwrap(data);
      if (kDebugMode) {
        debugPrint('[AttributionHub] onInstallConversionData => $raw');
      }

      // A device without Google Play Services (or with GAID disabled)
      // returns {status: failure, data: "..."} instead of real
      // attribution. Drop those wrapper fields so we never POST them
      // to the gateway — they're not attribution.
      final payload = _isFailure(raw)
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(raw);

      if (payload.isEmpty || payload['af_status'] == 'Organic') {
        await Future.delayed(
            Duration(seconds: AppProfile.organicRecheckDelay));
        final fresh = await _recheckViaGcd();
        _conversion = fresh ?? payload;
      } else {
        _conversion = payload;
      }
      _finishConversion(_conversion!);
    });

    _sdk!.onAppOpenAttribution((data) {
      _appOpen = _unwrap(data);
    });

    _sdk!.onDeepLinking((DeepLinkResult result) {
      final click = result.deepLink?.clickEvent;
      if (click != null) {
        _deepLink = Map<String, dynamic>.from(click);
      }
      _finishDeepLink();
    });

    await _sdk!.initSdk(
      registerConversionDataCallback: true,
      registerOnAppOpenAttributionCallback: true,
      registerOnDeepLinkingCallback: true,
    );
  }

  Map<String, dynamic> _unwrap(dynamic data) {
    if (data is Map) {
      final status = data['status'];
      // Failure envelopes look like {status: failure, data: "..."}
      // where `data` is a string, NOT the attribution map. Keep the
      // envelope so the caller can detect it.
      if (status == 'failure') return Map<String, dynamic>.from(data);
      final inner = data['payload'] ?? data['data'] ?? data;
      if (inner is Map) return Map<String, dynamic>.from(inner);
    }
    return <String, dynamic>{};
  }

  bool _isFailure(Map<String, dynamic> map) => map['status'] == 'failure';

  void _finishConversion(Map<String, dynamic> data) {
    if (!_conversionReady.isCompleted) _conversionReady.complete(data);
  }

  void _finishDeepLink() {
    if (!_deepLinkReady.isCompleted) _deepLinkReady.complete();
  }

  Future<String?> deviceId() async {
    if (_sdk == null) return null;
    try {
      return await _sdk!.getAppsFlyerUID();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _recheckViaGcd() async {
    try {
      final uid = await deviceId();
      if (uid == null) return null;
      final appId =
          Platform.isIOS ? AppProfile.storeNumericId : AppProfile.packageName;
      final url = buildGcdUrl(appId, uid);
      if (url.isEmpty) return null;

      final response = await furyHttp.get(
        Uri.parse(url),
        headers: {'authorization': 'Bearer ${AppProfile.attributionKey}'},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  Future<Map<String, dynamic>> awaitConversion({int? timeoutSeconds}) {
    final seconds = timeoutSeconds ?? AppProfile.coldAttributionTimeout;
    return _conversionReady.future.timeout(
      Duration(seconds: seconds),
      onTimeout: () => <String, dynamic>{},
    );
  }

  Future<void> awaitDeepLink() {
    return _deepLinkReady.future.timeout(
      Duration(seconds: AppProfile.deepLinkTimeout),
      onTimeout: () {},
    );
  }

  /// Merges attribution + deep link + app-open data, then layers the
  /// mandatory device-side fields on top.
  Future<Map<String, dynamic>> assemblePayload({
    required String locale,
    String? pushToken,
  }) async {
    final payload = <String, dynamic>{};
    payload.addAll(_conversion ?? const {});
    _deepLink?.forEach((k, v) => payload.putIfAbsent(k, () => v));
    _appOpen?.forEach((k, v) => payload.putIfAbsent(k, () => v));

    payload['af_id'] = await deviceId() ?? '';
    payload['bundle_id'] = AppProfile.packageName;
    payload['os'] = Platform.isAndroid ? 'Android' : 'iOS';
    payload['store_id'] = AppProfile.storeListingId;
    payload['locale'] = locale;

    if (pushToken != null && pushToken.isNotEmpty) {
      payload['push_token'] = pushToken;
    }
    if (AppProfile.pushSenderId.isNotEmpty) {
      payload['firebase_project_id'] = AppProfile.pushSenderId;
    }

    if (kDebugMode) {
      debugPrint('[AttributionHub] payload => ${jsonEncode(payload)}');
    }
    return payload;
  }
}
