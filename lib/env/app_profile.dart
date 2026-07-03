import 'endpoints.dart';
import 'secrets.dart';

// ============================================================
// APP PROFILE — single source of truth for shell constants
// ============================================================
// Identity + tunables for the gray flow. Credentials resolve
// lazily through the masked resolvers in secrets.dart / endpoints.dart.
// ============================================================

class AppProfile {
  const AppProfile._();

  /// Play Store package name — must equal android applicationId.
  static const String packageName = 'com.titanlight.lightningfury';

  /// Store id (identical to packageName on Android).
  static const String storeListingId = 'com.titanlight.lightningfury';

  /// Human-readable name (notifications, User-Agent appname tag).
  static const String displayName = 'Lightning Fury';

  /// Compact tag appended to the User-Agent appname/ field.
  static const String uaAppName = 'LightningFury';

  /// iOS App Store numeric id — unused on Android.
  static const String storeNumericId = '';

  /// Config endpoint (masked in endpoints.dart).
  static String get gatewayUrl => configEndpoint;

  /// AppsFlyer Dev Key (masked in secrets.dart).
  static String get attributionKey => appsFlyerDevKey;

  /// Firebase sender id (masked in secrets.dart).
  static String get pushSenderId => firebaseSenderId;

  // ---- Timeouts / delays (seconds unless noted) ----

  /// How long a first launch waits for AppsFlyer attribution.
  static const int coldAttributionTimeout = 30;

  /// Shorter attribution wait for returning portal users.
  static const int warmAttributionTimeout = 10;

  /// Deep-link resolution window.
  static const int deepLinkTimeout = 5;

  /// Gateway POST timeout.
  static const int gatewayTimeout = 15;

  /// Delay before a GCD re-fetch when AppsFlyer returns false-organic.
  static const int organicRecheckDelay = 5;

  /// Notification promo re-show cooldown after "Skip" — 3 days.
  static const int alertCooldownSeconds = 3 * 24 * 60 * 60;

  /// Notification channel id (must match AndroidManifest meta-data).
  static const String alertChannelId = 'fury_alerts_channel';
  static const String alertChannelName = 'Fury Alerts';
}
