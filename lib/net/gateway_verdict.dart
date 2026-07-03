// ============================================================
// GATEWAY VERDICT — parsed backend decision
// ============================================================
// Wraps the config endpoint JSON: {ok, url, expires, message}.
//   ok=true  + url  → route to portal (WebView)
//   ok=false        → route to native game (only if server said so)
//
// isServerDecision distinguishes a real server "no" (ok=false)
// from a transport failure — so FlowMode.native is only locked in
// when the backend explicitly rejects the install, never on timeout
// or network errors.
// ============================================================

class GatewayVerdict {
  final bool approved;
  final String? portalUrl;
  final String? note;
  final int? expiresAt;

  /// True when the response came from the server (HTTP 200).
  /// False when it's a local failure (timeout, DNS error, etc.).
  final bool isServerDecision;

  const GatewayVerdict({
    required this.approved,
    required this.isServerDecision,
    this.portalUrl,
    this.note,
    this.expiresAt,
  });

  bool get hasPortal => approved && (portalUrl?.isNotEmpty ?? false);

  factory GatewayVerdict.fromMap(Map<String, dynamic> map) {
    return GatewayVerdict(
      approved: map['ok'] == true,
      isServerDecision: true,
      portalUrl: map['url'] as String?,
      note: map['message'] as String?,
      expiresAt: map['expires'] is int
          ? map['expires'] as int
          : int.tryParse('${map['expires'] ?? ''}'),
    );
  }

  factory GatewayVerdict.failure(String reason) => GatewayVerdict(
        approved: false,
        isServerDecision: false,
        note: reason,
      );
}
