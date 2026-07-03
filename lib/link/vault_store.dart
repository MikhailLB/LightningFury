import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'flow_mode.dart';

// ============================================================
// VAULT STORE — persistence for the gray flow
// ============================================================
// Plain flags live in SharedPreferences; URLs live in encrypted
// secure storage so a rooted device can't trivially read the
// affiliate endpoint out of prefs XML.
// ============================================================

class VaultStore {
  static const _kFlow = 'fl_mode';
  static const _kPortalUrl = 'fl_portal_url'; // secure
  static const _kPortalExpiry = 'fl_portal_exp';
  static const _kAlertCooldown = 'fl_alert_cd';
  static const _kAlertGranted = 'fl_alert_ok';
  static const _kAlertOsBlocked = 'fl_alert_blocked';
  static const _kPushUrl = 'fl_push_url'; // secure

  late final SharedPreferences _prefs;
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  Future<void> boot() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ---- Flow mode ----

  FlowMode get flowMode => FlowMode.parse(_prefs.getString(_kFlow));

  Future<void> setFlowMode(FlowMode mode) =>
      _prefs.setString(_kFlow, mode.token);

  // ---- Portal URL (secure) + expiry ----

  Future<String?> readPortalUrl() => _secure.read(key: _kPortalUrl);

  Future<void> writePortalUrl(String url) =>
      _secure.write(key: _kPortalUrl, value: url);

  int? get portalExpiry => _prefs.getInt(_kPortalExpiry);

  Future<void> setPortalExpiry(int ts) => _prefs.setInt(_kPortalExpiry, ts);

  bool get isPortalExpired {
    final exp = portalExpiry;
    if (exp == null) return true;
    return _nowSec() >= exp;
  }

  // ---- Alert (push permission) promo ----

  bool get alertGranted => _prefs.getBool(_kAlertGranted) ?? false;

  Future<void> setAlertGranted(bool value) =>
      _prefs.setBool(_kAlertGranted, value);

  /// Set once the OS permanently refuses the system dialog. Without
  /// this flag the promo would reappear after the cooldown and the
  /// "Accept" button would silently do nothing.
  bool get alertOsBlocked => _prefs.getBool(_kAlertOsBlocked) ?? false;

  Future<void> markAlertOsBlocked() =>
      _prefs.setBool(_kAlertOsBlocked, true);

  Future<void> pushAlertCooldown(int seconds) =>
      _prefs.setInt(_kAlertCooldown, _nowSec() + seconds);

  int? get _alertCooldownUntil => _prefs.getInt(_kAlertCooldown);

  bool get shouldOfferAlert {
    if (alertGranted) return false;
    if (alertOsBlocked) return false;
    final until = _alertCooldownUntil;
    if (until == null) return true;
    return _nowSec() >= until;
  }

  // ---- One-shot push URL (secure) ----

  Future<void> stashPushUrl(String? url) async {
    if (url == null) {
      await _secure.delete(key: _kPushUrl);
    } else {
      await _secure.write(key: _kPushUrl, value: url);
    }
  }

  Future<String?> takePushUrl() async {
    final url = await _secure.read(key: _kPushUrl);
    if (url != null) await _secure.delete(key: _kPushUrl);
    return url;
  }

  int _nowSec() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
}
