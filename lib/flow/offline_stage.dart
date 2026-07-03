import 'package:flutter/material.dart';

// ============================================================
// OFFLINE STAGE — connection-lost screen with retry
// ============================================================
// Full-bleed themed artwork (portrait / landscape variants) plus a
// single retry action that rebuilds whatever screen handed us the
// `rebuild` closure (the ignition gate or the portal).
//
// Design is image-first (distinct from the icon-only sibling apps):
// the artwork carries the message, the button just re-runs the flow.
// ============================================================

class OfflineStage extends StatefulWidget {
  final WidgetBuilder rebuild;

  const OfflineStage({super.key, required this.rebuild});

  @override
  State<OfflineStage> createState() => _OfflineStageState();
}

class _OfflineStageState extends State<OfflineStage>
    with SingleTickerProviderStateMixin {
  bool _busy = false;
  late final AnimationController _breathe;

  @override
  void initState() {
    super.initState();
    _breathe = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _breathe.dispose();
    super.dispose();
  }

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: widget.rebuild),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final portrait =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final art = portrait
        ? 'assets/Vertical_Nowifi_Screen.webp'
        : 'assets/Horizontal_Nowifi_Screen.webp';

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
                colors: [Colors.transparent, Colors.black87],
              ),
            ),
          ),
          // left/right disabled so the button centers on the real screen
          // width and never shifts under the landscape camera cutout.
          SafeArea(
            left: false,
            right: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 28),
                child: SizedBox(
                  width: portrait ? size.width - 80 : size.width * 0.4,
                  child:
                      _RetryBar(busy: _busy, pulse: _breathe, onTap: _retry),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RetryBar extends StatelessWidget {
  const _RetryBar({
    required this.busy,
    required this.pulse,
    required this.onTap,
  });

  final bool busy;
  final Animation<double> pulse;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        final glow = 0.35 + pulse.value * 0.4;
        return GestureDetector(
          onTap: busy ? null : onTap,
          child: Container(
            height: 58,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: busy
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xFF6FB7FF), Color(0xFFE8B84B)],
                    ),
              color: busy ? Colors.white12 : null,
              borderRadius: BorderRadius.circular(14),
              boxShadow: busy
                  ? const []
                  : [
                      BoxShadow(
                        color: const Color(0xFF6FB7FF).withValues(alpha: glow),
                        blurRadius: 22,
                        spreadRadius: 1,
                      ),
                    ],
            ),
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.6,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(Color(0xFFF7DD8E)),
                      ),
                    )
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt, color: Color(0xFF0A1A3A), size: 24),
                        SizedBox(width: 8),
                        Text(
                          'Try Again',
                          style: TextStyle(
                            color: Color(0xFF0A1A3A),
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}
