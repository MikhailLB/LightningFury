class GodLevel {
  final String godName;
  final String assetPath;
  final int gridSize;
  final String difficultyLabel;

  const GodLevel({
    required this.godName,
    required this.assetPath,
    required this.gridSize,
    required this.difficultyLabel,
  });
}

class Difficulty {
  final String label;
  final int gridSize;
  final List<GodLevel> levels;

  const Difficulty({
    required this.label,
    required this.gridSize,
    required this.levels,
  });
}

const List<Difficulty> kDifficulties = [
  Difficulty(
    label: 'Easy',
    gridSize: 3,
    levels: [
      GodLevel(
        godName: 'Zeus',
        assetPath: 'assets/zeus.webp',
        gridSize: 3,
        difficultyLabel: 'Easy',
      ),
      GodLevel(
        godName: 'Athena',
        assetPath: 'assets/athena.webp',
        gridSize: 3,
        difficultyLabel: 'Easy',
      ),
    ],
  ),
  Difficulty(
    label: 'Medium',
    gridSize: 4,
    levels: [
      GodLevel(
        godName: 'Poseidon',
        assetPath: 'assets/poseidon.webp',
        gridSize: 4,
        difficultyLabel: 'Medium',
      ),
      GodLevel(
        godName: 'Artemis',
        assetPath: 'assets/artemis.webp',
        gridSize: 4,
        difficultyLabel: 'Medium',
      ),
    ],
  ),
  Difficulty(
    label: 'Hard',
    gridSize: 5,
    levels: [
      GodLevel(
        godName: 'Ares',
        assetPath: 'assets/ares.webp',
        gridSize: 5,
        difficultyLabel: 'Hard',
      ),
      GodLevel(
        godName: 'Aphrodite',
        assetPath: 'assets/aphrodite.webp',
        gridSize: 5,
        difficultyLabel: 'Hard',
      ),
    ],
  ),
];
