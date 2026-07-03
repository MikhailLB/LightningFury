import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';

// ============================================================
// NET SENSOR — connectivity probe + change stream
// ============================================================
// Two layers of truth:
//   1. connectivity_plus interface list (fast, can false-negative
//      for a few hundred ms while a VPN tunnel is coming up)
//   2. a real DNS lookup (authoritative)
//
// Hardening (see gray_part_pitfalls):
//   • VPN / bluetooth / other count as live interfaces, otherwise a
//     healthy VPN session is misread as "offline".
//   • DNS timeout is a generous 7s: a genuine "no route" throws a
//     SocketException instantly, so the long timeout only helps the
//     slow-tunnel case and never delays a real outage.
// ============================================================

const Set<ConnectivityResult> _liveInterfaces = {
  ConnectivityResult.wifi,
  ConnectivityResult.mobile,
  ConnectivityResult.ethernet,
  ConnectivityResult.vpn,
  ConnectivityResult.bluetooth,
  ConnectivityResult.other,
};

// Rotate probe hosts so a single blocked domain can't wedge the check.
const List<String> _probeHosts = [
  'cloudflare.com',
  'apple.com',
  'google.com',
];

class NetSensor {
  final Connectivity _connectivity = Connectivity();

  Stream<List<ConnectivityResult>> get changes =>
      _connectivity.onConnectivityChanged;

  /// True when at least one live interface exists AND a DNS lookup
  /// against any probe host resolves.
  Future<bool> isOnline() async {
    final interfaces = await _connectivity.checkConnectivity();
    if (!interfaces.any(_liveInterfaces.contains)) return false;

    for (final host in _probeHosts) {
      try {
        final answer = await InternetAddress.lookup(host)
            .timeout(const Duration(seconds: 7));
        if (answer.isNotEmpty && answer.first.rawAddress.isNotEmpty) {
          return true;
        }
      } on SocketException {
        continue;
      } catch (_) {
        continue;
      }
    }
    return false;
  }
}
