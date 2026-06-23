import 'package:flutter/material.dart';

import '../models/level.dart';
import '../theme.dart';
import 'game_screen.dart';
import 'web_screen.dart';

// ─────────────────────────────────────────────────────────────
// 1. MAIN MENU — logo + Play + links
// ─────────────────────────────────────────────────────────────

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  static const String privacyUrl =
      'https://lightningfury.com/privacy-policy.html';
  static const String supportUrl = 'https://lightningfury.com/support.html';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/bg.webp', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.deepNavy.withValues(alpha: 0.45),
                  AppColors.deepNavy.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                const Spacer(),
                Image.asset('assets/logo.webp', height: 130),
                const SizedBox(height: 8),
                const Text(
                  'Slide the tiles • Restore the gods',
                  style: TextStyle(
                    color: AppColors.lightGold,
                    fontSize: 13,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                _GoldButton(
                  label: 'PLAY',
                  icon: Icons.bolt,
                  onTap: () => Navigator.of(context).push(
                    _slide(const DifficultyScreen()),
                  ),
                ),
                const Spacer(),
                _BottomLinks(
                  privacyUrl: privacyUrl,
                  supportUrl: supportUrl,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 2. DIFFICULTY SELECTION
// ─────────────────────────────────────────────────────────────

class DifficultyScreen extends StatelessWidget {
  const DifficultyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/bg.webp', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.deepNavy.withValues(alpha: 0.55),
                  AppColors.deepNavy.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _ScreenHeader(title: 'Choose Difficulty'),
                const Spacer(),
                for (final d in kDifficulties) ...[
                  _DifficultyButton(
                    difficulty: d,
                    onTap: () => Navigator.of(context).push(
                      _slide(ImageSelectScreen(difficulty: d)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                const Spacer(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DifficultyButton extends StatelessWidget {
  const _DifficultyButton({required this.difficulty, required this.onTap});

  final Difficulty difficulty;
  final VoidCallback onTap;

  Color get _accentColor {
    switch (difficulty.label) {
      case 'Easy':
        return const Color(0xFF4CAF50);
      case 'Medium':
        return const Color(0xFFFF9800);
      default:
        return const Color(0xFFF44336);
    }
  }

  IconData get _icon {
    switch (difficulty.label) {
      case 'Easy':
        return Icons.wb_sunny_outlined;
      case 'Medium':
        return Icons.flash_on_outlined;
      default:
        return Icons.whatshot_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _accentColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: _accentColor.withValues(alpha: 0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(_icon, color: _accentColor, size: 28),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      difficulty.label,
                      style: TextStyle(
                        color: _accentColor,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '${difficulty.gridSize} × ${difficulty.gridSize} grid',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: _accentColor.withValues(alpha: 0.8),
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 3. IMAGE SELECTION
// ─────────────────────────────────────────────────────────────

class ImageSelectScreen extends StatelessWidget {
  const ImageSelectScreen({super.key, required this.difficulty});

  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/bg.webp', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.deepNavy.withValues(alpha: 0.55),
                  AppColors.deepNavy.withValues(alpha: 0.92),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _ScreenHeader(
                  title: 'Choose Your God',
                  subtitle:
                      '${difficulty.label}  •  ${difficulty.gridSize}×${difficulty.gridSize}',
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    child: Row(
                      children: [
                        for (final level in difficulty.levels) ...[
                          Expanded(child: _GodCard(level)),
                          if (level != difficulty.levels.last)
                            const SizedBox(width: 16),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GodCard extends StatelessWidget {
  const _GodCard(this.level);

  final GodLevel level;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        _slide(GameScreen(level: level)),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.gold, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: AppColors.electric.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(15),
          child: Column(
            children: [
              Expanded(
                child: Image.asset(
                  level.assetPath,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              ),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF0D1E40), Color(0xFF0A1530)],
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      level.godName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.lightGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        gradient: AppGradients.goldButton,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        'Play',
                        style: TextStyle(
                          color: AppColors.deepNavy,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Shared widgets
// ─────────────────────────────────────────────────────────────

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, color: AppColors.lightGold),
          ),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: AppColors.lightGold,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoldButton extends StatelessWidget {
  const _GoldButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: AppGradients.goldButton,
          borderRadius: BorderRadius.circular(50),
          boxShadow: [
            BoxShadow(
              color: AppColors.gold.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: AppColors.electric.withValues(alpha: 0.3),
              blurRadius: 30,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.deepNavy, size: 24),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.deepNavy,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomLinks extends StatelessWidget {
  const _BottomLinks({required this.privacyUrl, required this.supportUrl});

  final String privacyUrl;
  final String supportUrl;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LinkButton(
          icon: Icons.privacy_tip_outlined,
          label: 'Privacy Policy',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => WebScreen(
                title: 'Privacy Policy',
                url: privacyUrl,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        _LinkButton(
          icon: Icons.support_agent_outlined,
          label: 'Support',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => WebScreen(
                title: 'Support',
                url: supportUrl,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: AppColors.lightGold, size: 18),
      label: Text(
        label,
        style: const TextStyle(color: AppColors.lightGold, fontSize: 13),
      ),
      style: TextButton.styleFrom(
        backgroundColor: Colors.black.withValues(alpha: 0.3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.gold, width: 1),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Navigation helper
// ─────────────────────────────────────────────────────────────

PageRoute<T> _slide<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (context, animation, secondary) => page,
      transitionsBuilder: (context, animation, secondary, child) {
        final tween = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOut));
        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
