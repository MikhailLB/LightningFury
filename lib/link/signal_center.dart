import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../env/app_profile.dart';
import '../net/ua_http_client.dart';
import 'vault_store.dart';

// ============================================================
// SIGNAL CENTER — Firebase Messaging + local presentation
// ============================================================
// Push payloads may carry a `url`. Routing rule per spec:
//   • cold tap (app killed)  → getInitialMessage → STASH url; the
//     ignition gate consumes it on next boot
//   • warm tap (bg/fg)       → deliver via callback, do NOT persist
//     (push urls are one-shot; next launch uses the config url)
//
// Notification icon is the monochrome flame @drawable/ic_notification.
// If Firebase is not configured yet the whole thing degrades silently.
// ============================================================

@pragma('vm:entry-point')
Future<void> _bgHandler(RemoteMessage message) async {
  // OS renders the notification; tap handling happens on resume/boot.
}

class SignalCenter {
  final VaultStore _vault;
  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  FirebaseMessaging? _fcm;
  String? _token;
  bool _started = false;

  static const String _icon = '@drawable/ic_notification';

  /// Warm tap → load url live (no persistence).
  void Function(String url)? onLiveUrl;

  /// FCM token rotation → re-post config with the new token.
  void Function(String token)? onTokenRotated;

  SignalCenter(this._vault);

  String? get token => _token;

  Future<void> start() async {
    if (_started) return;
    try {
      await Firebase.initializeApp();
      _fcm = FirebaseMessaging.instance;

      FirebaseMessaging.onBackgroundMessage(_bgHandler);
      await _wireLocal();

      _token = await _fcm!.getToken();
      _fcm!.onTokenRefresh.listen((t) {
        _token = t;
        onTokenRotated?.call(t);
      });

      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_onWarmTap);

      final cold = await _fcm!.getInitialMessage();
      if (cold != null) _onColdTap(cold);

      _started = true;
    } catch (_) {
      // Firebase absent → push disabled, shell keeps working.
    }
  }

  Future<void> _wireLocal() async {
    const android = AndroidInitializationSettings(_icon);
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _local.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (resp) {
        final payload = resp.payload;
        if (payload == null) return;
        try {
          final data = jsonDecode(payload) as Map<String, dynamic>;
          final url = data['url'] as String?;
          if (url != null && url.isNotEmpty) onLiveUrl?.call(url);
        } catch (_) {}
      },
    );

    if (Platform.isAndroid) {
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          AppProfile.alertChannelId,
          AppProfile.alertChannelName,
          description: 'Lightning Fury alerts',
          importance: Importance.high,
        ),
      );
    }
  }

  /// Ask the OS for notification permission (called from the promo).
  /// Records a permanent block flag if the user hard-denies so the
  /// promo never nags again.
  Future<bool> askPermission() async {
    if (_fcm == null) return false;
    final settings = await _fcm!.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final status = settings.authorizationStatus;
    final granted = status == AuthorizationStatus.authorized ||
        status == AuthorizationStatus.provisional;
    await _vault.setAlertGranted(granted);
    if (status == AuthorizationStatus.denied) {
      await _vault.markAlertOsBlocked();
    }
    return granted;
  }

  void _onForeground(RemoteMessage message) async {
    final note = message.notification;
    if (note == null || !Platform.isAndroid) return;

    AndroidNotificationDetails? details;
    final imageUrl = note.android?.imageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      final bytes = await _fetchBytes(imageUrl);
      if (bytes != null) {
        details = AndroidNotificationDetails(
          AppProfile.alertChannelId,
          AppProfile.alertChannelName,
          importance: Importance.high,
          priority: Priority.high,
          icon: _icon,
          styleInformation: BigPictureStyleInformation(
            ByteArrayAndroidBitmap(bytes),
          ),
        );
      }
    }

    details ??= const AndroidNotificationDetails(
      AppProfile.alertChannelId,
      AppProfile.alertChannelName,
      importance: Importance.high,
      priority: Priority.high,
      icon: _icon,
    );

    await _local.show(
      note.hashCode,
      note.title,
      note.body,
      NotificationDetails(android: details),
      payload: message.data.isNotEmpty ? jsonEncode(message.data) : null,
    );
  }

  void _onColdTap(RemoteMessage message) {
    final url = message.data['url'] as String?;
    if (url != null && url.isNotEmpty) _vault.stashPushUrl(url);
  }

  void _onWarmTap(RemoteMessage message) {
    final url = message.data['url'] as String?;
    if (url != null && url.isNotEmpty) onLiveUrl?.call(url);
  }

  Future<Uint8List?> _fetchBytes(String url) async {
    try {
      final resp =
          await furyHttp.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) return resp.bodyBytes;
    } catch (_) {}
    return null;
  }
}
