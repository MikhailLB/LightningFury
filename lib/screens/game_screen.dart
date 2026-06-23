import 'dart:math';

import 'package:flutter/material.dart';

import '../models/level.dart';
import '../theme.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.level});

  final GodLevel level;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late int n;
  late int blankId;
  late List<int> board; // board[position] = tileId
  int moves = 0;
  bool solved = false;
  bool showPreview = false;
  final Random _rng = Random();

  @override
  void initState() {
    super.initState();
    n = widget.level.gridSize;
    blankId = n * n - 1;
    _newGame();
  }

  void _newGame() {
    board = List<int>.generate(n * n, (i) => i);
    moves = 0;
    solved = false;
    _shuffle();
    setState(() {});
  }

  void _shuffle() {
    // Shuffle by performing random legal moves so the puzzle is always
    // solvable. Repeat until it is not accidentally already solved.
    final int iterations = n * n * 60;
    do {
      int last = -1;
      for (int i = 0; i < iterations; i++) {
        final blankPos = board.indexOf(blankId);
        final neighbors = _neighborsOf(blankPos)
            .where((p) => p != last)
            .toList();
        final pick = neighbors[_rng.nextInt(neighbors.length)];
        last = blankPos;
        board[blankPos] = board[pick];
        board[pick] = blankId;
      }
    } while (_isSolved());
  }

  List<int> _neighborsOf(int pos) {
    final row = pos ~/ n;
    final col = pos % n;
    final res = <int>[];
    if (row > 0) res.add(pos - n);
    if (row < n - 1) res.add(pos + n);
    if (col > 0) res.add(pos - 1);
    if (col < n - 1) res.add(pos + 1);
    return res;
  }

  bool _isSolved() {
    for (int i = 0; i < board.length; i++) {
      if (board[i] != i) return false;
    }
    return true;
  }

  void _tapTile(int tileId) {
    if (solved) return;
    final pos = board.indexOf(tileId);
    final blankPos = board.indexOf(blankId);
    if (!_neighborsOf(pos).contains(blankPos)) return;

    setState(() {
      board[blankPos] = tileId;
      board[pos] = blankId;
      moves++;
      if (_isSolved()) {
        solved = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/bg.webp', fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.deepNavy.withValues(alpha: 0.82),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _Header(
                  godName: widget.level.godName,
                  difficulty: widget.level.difficultyLabel,
                  moves: moves,
                  onBack: () => Navigator.of(context).pop(),
                ),
                Expanded(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final boardSize = min(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          );
                          return _Board(
                            boardSize: boardSize,
                            n: n,
                            board: board,
                            blankId: blankId,
                            asset: widget.level.assetPath,
                            solved: solved,
                            showPreview: showPreview,
                            onTapTile: _tapTile,
                          );
                        },
                      ),
                    ),
                  ),
                ),
                _Controls(
                  showPreview: showPreview,
                  onTogglePreview: (v) => setState(() => showPreview = v),
                  onRestart: _newGame,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
          if (solved)
            _WinOverlay(
              level: widget.level,
              moves: moves,
              onPlayAgain: _newGame,
              onMenu: () => Navigator.of(context).pop(),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.godName,
    required this.difficulty,
    required this.moves,
    required this.onBack,
  });

  final String godName;
  final String difficulty;
  final int moves;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back, color: AppColors.lightGold),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  godName,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  difficulty,
                  style: const TextStyle(
                    color: AppColors.lightGold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.gold, width: 1),
            ),
            child: Column(
              children: [
                Text(
                  '$moves',
                  style: const TextStyle(
                    color: AppColors.lightGold,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'MOVES',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 10,
                    letterSpacing: 1.5,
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

class _Board extends StatelessWidget {
  const _Board({
    required this.boardSize,
    required this.n,
    required this.board,
    required this.blankId,
    required this.asset,
    required this.solved,
    required this.showPreview,
    required this.onTapTile,
  });

  final double boardSize;
  final int n;
  final List<int> board;
  final int blankId;
  final String asset;
  final bool solved;
  final bool showPreview;
  final ValueChanged<int> onTapTile;

  @override
  Widget build(BuildContext context) {
    final cell = boardSize / n;

    return Container(
      width: boardSize,
      height: boardSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppColors.electric.withValues(alpha: 0.35),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: Stack(
          children: [
            // Faint full-image hint behind the tiles, or full preview.
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: showPreview ? 1.0 : 0.12,
                duration: const Duration(milliseconds: 250),
                child: Image.asset(asset, fit: BoxFit.cover),
              ),
            ),
            if (!showPreview)
              for (int tileId = 0; tileId < n * n; tileId++)
                if (tileId != blankId || solved)
                  _buildTile(tileId, cell),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(int tileId, double cell) {
    final pos = board.indexOf(tileId);
    final row = pos ~/ n;
    final col = pos % n;

    // Where this tile's fragment lives in the original image.
    final srcRow = tileId ~/ n;
    final srcCol = tileId % n;

    // Shift the full image so that the correct fragment lands at (0,0)
    // inside the clipped tile area.
    final dx = -srcCol * cell;
    final dy = -srcRow * cell;

    return AnimatedPositioned(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      left: col * cell,
      top: row * cell,
      width: cell,
      height: cell,
      child: GestureDetector(
        onTap: () => onTapTile(tileId),
        child: Padding(
          padding: const EdgeInsets.all(1.2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // OverflowBox breaks free from the tight constraints that
                // Stack(expand) imposes, then Transform.translate crops the
                // correct fragment of the full image into view.
                ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: boardSize,
                    maxWidth: boardSize,
                    minHeight: boardSize,
                    maxHeight: boardSize,
                    child: Transform.translate(
                      offset: Offset(dx, dy),
                      child: Image.asset(
                        asset,
                        width: boardSize,
                        height: boardSize,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.25),
                      width: 0.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.showPreview,
    required this.onTogglePreview,
    required this.onRestart,
  });

  final bool showPreview;
  final ValueChanged<bool> onTogglePreview;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ControlButton(
            icon: showPreview ? Icons.visibility_off : Icons.visibility,
            label: showPreview ? 'Hide' : 'Preview',
            // Hold to peek: press shows, release hides.
            onTapDown: () => onTogglePreview(true),
            onTapUp: () => onTogglePreview(false),
          ),
          const SizedBox(width: 16),
          _ControlButton(
            icon: Icons.refresh,
            label: 'Shuffle',
            onTapDown: onRestart,
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onTapDown,
    this.onTapUp,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTapDown;
  final VoidCallback? onTapUp;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => onTapDown(),
      onTapUp: onTapUp == null ? null : (_) => onTapUp!(),
      onTapCancel: onTapUp,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          gradient: AppGradients.goldButton,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.deepNavy, size: 20),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.deepNavy,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WinOverlay extends StatelessWidget {
  const _WinOverlay({
    required this.level,
    required this.moves,
    required this.onPlayAgain,
    required this.onMenu,
  });

  final GodLevel level;
  final int moves;
  final VoidCallback onPlayAgain;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.75),
      child: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Victory!',
                  style: TextStyle(
                    color: AppColors.lightGold,
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${level.godName} restored',
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.gold, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.electric.withValues(alpha: 0.5),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: Image.asset(
                      level.assetPath,
                      width: 220,
                      height: 220,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Solved in $moves moves',
                  style: const TextStyle(
                    color: AppColors.lightGold,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ControlButton(
                      icon: Icons.replay,
                      label: 'Play Again',
                      onTapDown: onPlayAgain,
                    ),
                    const SizedBox(width: 16),
                    _ControlButton(
                      icon: Icons.home,
                      label: 'Menu',
                      onTapDown: onMenu,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
