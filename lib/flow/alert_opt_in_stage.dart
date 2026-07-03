import 'package:flutter/material.dart';
import '../env/app_profile.dart';
import '../link/signal_center.dart';
import '../link/vault_store.dart';
import '../net/net_sensor.dart';
import 'portal_stage.dart' deferred as portal;

// ============================================================
// ALERT OPT-IN STAGE — push permission promo
// ============================================================
// Shown once before the portal opens (unless already granted / OS-
// blocked / still in cooldown). Two actions:
//   Accept → trigger the system dialog, then continue
//   Skip   → start a 3-day cooldown, then continue
// Either way we always proceed to the portal afterwards.
//
// Button styling intentionally reworked from sibling apps: a
// rectangular bolt-gradient primary + a ghost/outline secondary.
// ============================================================

class AlertOptInStage extends StatefulWidget {
  final VaultStore vault;
  final SignalCenter signals;
  final NetSensor sensor;
  final String portalUrl;

  const AlertOptInStage({
    super.key,
    required this.vault,
    required this.signals,
    required this.sensor,
    required this.portalUrl,
  });

  @override
  State<AlertOptInStage> createState() => _AlertOptInStageState();
}

class _AlertOptInStageState extends State<AlertOptInStage> {
  bool _leaving = false;

  Future<void> _accept() async {
    final granted = await widget.signals.askPermission();
    if (!granted) {
      await widget.vault.pushAlertCooldown(AppProfile.alertCooldownSeconds);
    }
    await _openPortal();
  }

  Future<void> _skip() async {
    await widget.vault.pushAlertCooldown(AppProfile.alertCooldownSeconds);
    await _openPortal();
  }

  Future<void> _openPortal() async {
    if (_leaving) return;
    _leaving = true;
    await portal.loadLibrary();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => portal.PortalStage(
          url: widget.portalUrl,
          vault: widget.vault,
          signals: widget.signals,
          sensor: widget.sensor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final portraitMode =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final art = portraitMode
        ? 'assets/Vertical_Notifications_Screen.webp'
        : 'assets/Horizontal_Notifications_Screen.webp';

    return Scaffold(
      backgroundColor: Colors.black,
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
          // left/right disabled so the buttons center on the real screen
          // width (the true center falls between Accept and Skip).
          SafeArea(
            left: false,
            right: false,
            child: portraitMode
                ? Padding(
                    padding: EdgeInsets.only(
                      left: 32,
                      right: 32,
                      bottom: size.height * 0.07,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _AcceptButton(onTap: _accept),
                        const SizedBox(height: 14),
                        _SkipButton(onTap: _skip),
                      ],
                    ),
                  )
                : Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: EdgeInsets.only(bottom: size.height * 0.06),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: size.width * 0.22,
                            height: 44,
                            child:
                                _AcceptButton(onTap: _accept, compact: true),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            width: size.width * 0.22,
                            height: 44,
                            child: _SkipButton(onTap: _skip, compact: true),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AcceptButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool compact;
  const _AcceptButton({required this.onTap, this.compact = false});

  @override
  State<_AcceptButton> createState() => _AcceptButtonState();
}

class _AcceptButtonState extends State<_AcceptButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sheen;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    _sheen = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _sheen.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _sheen,
        builder: (context, _) => AnimatedScale(
          scale: _down ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(vertical: widget.compact ? 0 : 18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6FB7FF), Color(0xFFE8B84B)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE8B84B)
                      .withValues(alpha: 0.3 + _sheen.value * 0.35),
                  blurRadius: 16 + _sheen.value * 14,
                  spreadRadius: _sheen.value * 2,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.notifications_active,
                      color: Color(0xFF0A1A3A), size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Accept',
                    style: TextStyle(
                      color: const Color(0xFF0A1A3A),
                      fontSize: widget.compact ? 16 : 19,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkipButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool compact;
  const _SkipButton({required this.onTap, this.compact = false});

  @override
  State<_SkipButton> createState() => _SkipButtonState();
}

class _SkipButtonState extends State<_SkipButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 90),
        width: double.infinity,
        padding: EdgeInsets.symmetric(vertical: widget.compact ? 0 : 13),
        decoration: BoxDecoration(
          color: _down ? Colors.white24 : Colors.white10,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white38, width: 1.2),
        ),
        child: Center(
          child: Text(
            'Skip',
            style: TextStyle(
              color: Colors.white.withValues(alpha: _down ? 0.7 : 0.92),
              fontSize: widget.compact ? 15 : 17,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ),
      ),
    );
  }
}
