import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';
import 'menu_screen.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  late final AnimationController _barController;
  late final AnimationController _dotsController;
  bool _launching = false;

  @override
  void initState() {
    super.initState();
    // The loading screen may be shown in any orientation.
    allowAllOrientations();

    // The bar advances to 90% while assets warm up, then jumps to 100%
    // only in the moment right before we actually launch the menu.
    _barController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..forward();

    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _startLoading();
  }

  Future<void> _startLoading() async {
    // Simulated warm-up window for the progress animation.
    await Future<void>.delayed(const Duration(milliseconds: 2700));
    if (!mounted) return;

    // Fill the bar completely right before launching.
    setState(() => _launching = true);
    _barController.animateTo(1.0, duration: const Duration(milliseconds: 350));
    await Future<void>.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;

    await lockPortrait();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondary) => const MenuScreen(),
        transitionsBuilder: (context, anim, secondary, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _barController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.of(context).orientation == Orientation.portrait;
    final bgAsset = isPortrait
        ? 'assets/Vertical_LoadingScreen.webp'
        : 'assets/Horizontal_LoadingScreen.webp';

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(bgAsset, fit: BoxFit.cover),
          // Subtle bottom scrim so the progress UI stays readable.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black54],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 36),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _LoadingUI(
                    barController: _barController,
                    dotsController: _dotsController,
                    launching: _launching,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders the full loading UI block — adapts layout to orientation.
/// Portrait  → centered, full width
/// Landscape → left-aligned, constrained to 56% of screen width
class _LoadingUI extends StatelessWidget {
  const _LoadingUI({
    required this.barController,
    required this.dotsController,
    required this.launching,
  });

  final AnimationController barController;
  final AnimationController dotsController;
  final bool launching;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: constraints.maxWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _LoadingLabel(controller: dotsController),
              const SizedBox(height: 14),
              _ProgressBar(controller: barController),
              const SizedBox(height: 10),
              Transform.translate(
                offset: const Offset(-5, 0),
                child: AnimatedBuilder(
                  animation: barController,
                  builder: (context, _) {
                    final pct = (barController.value * 100).round();
                    return Text(
                      launching ? 'Ready!' : '$pct%',
                      style: const TextStyle(
                        color: AppColors.lightGold,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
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
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Loading',
              style: TextStyle(
                color: AppColors.white,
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
                  color: AppColors.white,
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
  const _ProgressBar({required this.controller});

  final AnimationController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        // Cap the natural animation at 90%; the final fill is driven
        // explicitly right before launch.
        final value = controller.isAnimating
            ? (controller.value * 0.9).clamp(0.0, 1.0)
            : controller.value;
        return LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            return Container(
              height: 18,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.gold, width: 1.5),
              ),
              child: Stack(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: w * value,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.electric, AppColors.lightGold],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.electric.withValues(alpha: 0.6),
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
      },
    );
  }
}
