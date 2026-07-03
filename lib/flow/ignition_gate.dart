import 'dart:io';
import 'package:flutter/material.dart';
import '../env/app_profile.dart';
import '../link/attribution_hub.dart';
import '../link/flow_mode.dart';
import '../link/signal_center.dart';
import '../link/vault_store.dart';
import '../net/gateway_client.dart';
import '../net/net_sensor.dart';
import '../main.dart' show lockPortrait;
import '../screens/menu_screen.dart';
import 'alert_opt_in_stage.dart';
import 'offline_stage.dart';
import 'portal_stage.dart' deferred as portal;

// ============================================================
// IGNITION GATE — boot orchestrator (gray/white router)
// ============================================================
// First screen the user sees. Runs the routing state machine while
// showing an image-based loading animation, then hands off to:
//   • PortalStage / AlertOptInStage  (approved installs → WebView)
//   • the native puzzle game          (declined / organic installs)
//   • OfflineStage                    (no connection)
//
// Uses a still-image loader (portrait/landscape webp) rather than a
// video splash — lighter, and a deliberately different fingerprint.
// ============================================================

class IgnitionGate extends StatefulWidget {
  final VaultStore vault;
  final NetSensor sensor;
  final AttributionHub attribution;
  final GatewayClient gateway;
  final SignalCenter signals;

  const IgnitionGate({
    super.key,
    required this.vault,
    required this.sensor,
    required this.attribution,
    required this.gateway,
    required this.signals,
  });

  @override
  State<IgnitionGate> createState() => _IgnitionGateState();
}

class _IgnitionGateState extends State<IgnitionGate>
    with TickerProviderStateMixin {
  late final AnimationController _dots;
  double _progress = 0.05;
  bool _handedOff = false;

  @override
  void initState() {
    super.initState();
    _dots = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _drive();
  }

  @override
  void dispose() {
    widget.signals.onTokenRotated = null;
    _dots.dispose();
    super.dispose();
  }

  String get _locale => Platform.localeName.replaceAll('-', '_');

  void _lift(double value) {
    if (mounted) setState(() => _progress = value);
  }

  Future<void> _drive() async {
    widget.signals.onTokenRotated = _onTokenRotated;
    await widget.signals.start().catchError((_) {});
    _lift(0.2);

    switch (widget.vault.flowMode) {
      case FlowMode.portal:
        await _resumePortal();
        break;
      case FlowMode.native:
        _lift(0.6);
        await Future.delayed(const Duration(milliseconds: 350));
        _enterGame();
        break;
      case FlowMode.undecided:
        await _firstLaunch();
        break;
    }
  }

  void _onTokenRotated(String token) async {
    final payload = await widget.attribution.assemblePayload(
      locale: _locale,
      pushToken: token,
    );
    widget.gateway.resolve(payload);
  }

  Future<void> _firstLaunch() async {
    if (!await widget.sensor.isOnline()) {
      _toOffline();
      return;
    }
    _lift(0.4);

    await widget.attribution.start();
    await Future.wait([
      widget.attribution.awaitConversion(),
      widget.attribution.awaitDeepLink(),
    ]);
    _lift(0.7);

    final payload = await widget.attribution.assemblePayload(
      locale: _locale,
      pushToken: widget.signals.token,
    );
    final verdict = await widget.gateway.resolve(payload);
    _lift(1.0);

    if (verdict.hasPortal) {
      await widget.vault.setFlowMode(FlowMode.portal);
      await Future.delayed(const Duration(milliseconds: 300));
      _enterPortal(verdict.portalUrl!);
    } else if (verdict.isServerDecision) {
      // Server explicitly said "no" (ok:false) → lock to native mode.
      await widget.vault.setFlowMode(FlowMode.native);
      await Future.delayed(const Duration(milliseconds: 300));
      _enterGame();
    } else {
      // Transport error (timeout, DNS, etc.) → keep undecided so the
      // next launch retries instead of permanently locking to game.
      await Future.delayed(const Duration(milliseconds: 300));
      _enterGame();
    }
  }

  Future<void> _resumePortal() async {
    if (!await widget.sensor.isOnline()) {
      _lift(1.0);
      _toOffline();
      return;
    }

    // A stashed push URL wins over everything else.
    final pushUrl = await widget.vault.takePushUrl();
    if (pushUrl != null) {
      _lift(1.0);
      _enterPortal(pushUrl);
      return;
    }

    _lift(0.5);
    final cached = await widget.gateway.cachedPortalUrl();

    await widget.attribution.start();
    await Future.wait([
      widget.attribution
          .awaitConversion(timeoutSeconds: AppProfile.warmAttributionTimeout),
      widget.attribution.awaitDeepLink(),
    ]);

    final payload = await widget.attribution.assemblePayload(
      locale: _locale,
      pushToken: widget.signals.token,
    );
    final verdict = await widget.gateway.resolve(payload);
    _lift(1.0);
    await Future.delayed(const Duration(milliseconds: 250));

    if (verdict.hasPortal) {
      _enterPortal(verdict.portalUrl!);
    } else if (cached != null) {
      _enterPortal(cached);
    } else {
      _toOffline();
    }
  }

  Future<void> _enterPortal(String url) async {
    if (_handedOff) return;
    _handedOff = true;

    await portal.loadLibrary();
    await portal.warmPortalEngine();
    if (!mounted) return;

    if (widget.vault.shouldOfferAlert) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => AlertOptInStage(
            vault: widget.vault,
            signals: widget.signals,
            sensor: widget.sensor,
            portalUrl: url,
          ),
        ),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => portal.PortalStage(
            url: url,
            vault: widget.vault,
            signals: widget.signals,
            sensor: widget.sensor,
          ),
        ),
      );
    }
  }

  Future<void> _enterGame() async {
    if (_handedOff) return;
    _handedOff = true;
    // The ignition gate already served the loading UI — jump straight
    // into the menu instead of stacking a second loading screen.
    await lockPortrait();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, _, _) => const MenuScreen(),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _toOffline() {
    if (_handedOff) return;
    _handedOff = true;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OfflineStage(
          rebuild: (_) => IgnitionGate(
            vault: widget.vault,
            sensor: widget.sensor,
            attribution: widget.attribution,
            gateway: widget.gateway,
            signals: widget.signals,
          ),
        ),
      ),
    );
  }

  List<Widget> _loadingBlock() {
    return [
      _LoadingLabel(controller: _dots),
      const SizedBox(height: 14),
      _ProgressBar(value: _progress),
      const SizedBox(height: 10),
      Text(
        _progress >= 1.0 ? 'Ready!' : '${(_progress * 100).round()}%',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Color(0xFFF7DD8E),
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final portraitMode =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final art = portraitMode
        ? 'assets/Vertical_LoadingScreen.webp'
        : 'assets/Horizontal_LoadingScreen.webp';

    return Scaffold(
      backgroundColor: const Color(0xFF0A1A3A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(art, fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const ColoredBox(color: Color(0xFF0A1A3A))),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black54],
              ),
            ),
          ),
          // left/right disabled so the block centers on the real screen
          // width and never shifts under the landscape camera cutout.
          SafeArea(
            left: false,
            right: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 36),
                child: SizedBox(
                  width: portraitMode
                      ? MediaQuery.of(context).size.width - 56
                      : MediaQuery.of(context).size.width * 0.5,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: _loadingBlock(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingLabel extends StatelessWidget {
  const _LoadingLabel({required this.controller});
  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final dotCount = 1 + (controller.value * 3).floor() % 3;
        final dots = '.' * dotCount;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Loading',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                shadows: [
                  Shadow(
                    color: Colors.black.withValues(alpha: 0.6),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 28,
              child: Text(
                dots,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        return Container(
          height: 18,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE8B84B), width: 1.5),
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                  width: w * value.clamp(0.0, 1.0),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6FB7FF), Color(0xFFF7DD8E)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF6FB7FF).withValues(alpha: 0.6),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
