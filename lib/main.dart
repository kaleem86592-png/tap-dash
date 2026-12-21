import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'high_score_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: GameScreen(),
  ));
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final HighScoreStorage _storage = HighScoreStorage();
  late final TapDashGame game;

  int score = 0;
  int highScore = 0;
  bool isGameOver = false;

  @override
  void initState() {
    super.initState();
    game = TapDashGame(
      onScoreChange: (newScore) async {
        final best = await _storage.saveIfHigher(newScore);
        if (!mounted) return;
        setState(() {
          score = newScore;
          highScore = best;
        });
      },
      onGameOver: () async {
        final best = await _storage.saveIfHigher(score);
        if (!mounted) return;
        setState(() {
          highScore = best;
          isGameOver = true;
        });
      },
    );
    _loadInitialBest();
  }

  Future<void> _loadInitialBest() async {
    final saved = await _storage.loadHighScore();
    if (!mounted) return;
    setState(() => highScore = saved);
  }

  void _restartGame() {
    setState(() {
      score = 0;
      isGameOver = false;
    });
    game.resetGame();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: Stack(
        children: [
          GameWidget(game: game),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Score: $score',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Best: $highScore',
                    style: const TextStyle(
                      color: Colors.amber,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isGameOver)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  color: const Color(0xFF1E293B),
                  margin: const EdgeInsets.all(24),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Game Over',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Score: $score  |  Best: $highScore',
                          style: const TextStyle(color: Colors.amber, fontSize: 18),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _restartGame,
                          child: const Text('Play Again'),
                        ),
                      ],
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

class TapDashGame extends FlameGame with PanDetector {
  TapDashGame({
    required this.onScoreChange,
    required this.onGameOver,
  });

  final void Function(int) onScoreChange;
  final VoidCallback onGameOver;

  late RectangleComponent player;
  final Random rng = Random();
  double spawnTimer = 0;
  int score = 0;
  int missed = 0;
  bool gameOver = false;

  @override
  Future<void> onLoad() async {
    player = RectangleComponent(
      size: Vector2(80, 26),
      position: Vector2(size.x / 2 - 40, size.y - 100),
      paint: Paint()..color = Colors.amber,
    );
    add(player);
  }

  void resetGame() {
    score = 0;
    missed = 0;
    spawnTimer = 0;
    gameOver = false;
    children.whereType<FallingCoin>().toList().forEach((c) => c.removeFromParent());
    resumeEngine();
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (gameOver) return;
    player.position.x = (player.position.x + info.delta.global.x)
        .clamp(0, size.x - player.size.x);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (gameOver) return;

    spawnTimer += dt;
    if (spawnTimer > 0.75) {
      spawnTimer = 0;
      add(
        FallingCoin(
          position: Vector2(rng.nextDouble() * max(1, size.x - 34), -34),
          onCatch: () {
            score += 1;
            onScoreChange(score);
          },
          onMiss: () {
            missed += 1;
            if (missed >= 3) {
              gameOver = true;
              pauseEngine();
              onGameOver();
            }
          },
        ),
      );
    }
  }
}

class FallingCoin extends RectangleComponent with HasGameReference<TapDashGame> {
  FallingCoin({
    required super.position,
    required this.onCatch,
    required this.onMiss,
  }) : super(
          size: Vector2(34, 34),
          paint: Paint()..color = Colors.cyanAccent,
        );

  final VoidCallback onCatch;
  final VoidCallback onMiss;

  @override
  void update(double dt) {
    super.update(dt);
    position.y += 260 * dt;
    if (toRect().overlaps(game.player.toRect())) {
      onCatch();
      removeFromParent();
    } else if (position.y > game.size.y) {
      onMiss();
      removeFromParent();
    }
  }
}
