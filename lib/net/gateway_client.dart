import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../env/app_profile.dart';
import '../link/vault_store.dart';
import 'gateway_verdict.dart';
import 'ua_http_client.dart';

// ============================================================
// GATEWAY CLIENT — config endpoint caller
// ============================================================
// Posts the attribution payload and interprets the verdict:
//   • approved + url → cache url/expiry in the vault, return it
//   • declined       → return as-is (caller flips to native mode)
//   • transport error→ return failure (caller falls back to cache)
//
// An expired-but-cached URL is still preferable to a blank screen,
// so the fallback resolver ignores expiry.
// ============================================================

class GatewayClient {
  final VaultStore _vault;

  GatewayClient(this._vault);

  Future<GatewayVerdict> resolve(Map<String, dynamic> payload) async {
    final endpoint = AppProfile.gatewayUrl;
    if (endpoint.isEmpty) {
      if (kDebugMode) debugPrint('[GatewayClient] endpoint is empty');
      return GatewayVerdict.failure('no-endpoint');
    }

    try {
      if (kDebugMode) {
        debugPrint('[GatewayClient] POST $endpoint');
        debugPrint('[GatewayClient] body=${jsonEncode(payload)}');
      }
      final response = await furyHttp
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(Duration(seconds: AppProfile.gatewayTimeout));

      if (kDebugMode) {
        debugPrint('[GatewayClient] status=${response.statusCode} '
            'body=${response.body}');
      }

      if (response.statusCode != 200) {
        return GatewayVerdict.failure('http-${response.statusCode}');
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final verdict = GatewayVerdict.fromMap(decoded);

      if (verdict.hasPortal) {
        await _vault.writePortalUrl(verdict.portalUrl!);
        if (verdict.expiresAt != null) {
          await _vault.setPortalExpiry(verdict.expiresAt!);
        }
      }
      return verdict;
    } catch (e) {
      if (kDebugMode) debugPrint('[GatewayClient] transport error: $e');
      return GatewayVerdict.failure(e.toString());
    }
  }

  /// Last known portal URL (may be expired — still better than nothing).
  Future<String?> cachedPortalUrl() => _vault.readPortalUrl();
}
