import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/parallax.dart';
import 'package:flame/collisions.dart';
import 'package:flame/particles.dart';
import 'package:flutter/material.dart';

/// The main Game class. 
/// [PanDetector] allows us to track finger/mouse movement.
class CosmicOdysseyGame extends FlameGame with TapCallbacks, PanDetector, HasCollisionDetection {
  late Player ship;
  late double nextAsteroidSpawn = 0;
  int score = 0;
  late TextComponent scoreText;
  bool isGameOver = false;

  @override
  Future<void> onLoad() async {
    // 1. Setup Background
    // Note: Removed ParallaxImageData until real assets are added to pubspec.yaml
    
    // 2. Add Player
    ship = Player();
    add(ship);
    
    // 3. Add Score
    scoreText = TextComponent(
      text: 'Score: 0',
      position: Vector2(20, 40),
      textRenderer: TextPaint(
        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
      ),
    );
    add(scoreText);

    // 4. Simple Starfield Background (Procedural)
    add(StarField());
  }

  @override
  void update(double dt) {
    super.update(dt);
    
    // Spawn asteroids periodically
    nextAsteroidSpawn -= dt;
    if (nextAsteroidSpawn < 0) {
      add(Asteroid());
      nextAsteroidSpawn = 1.0 + Random().nextDouble(); // Random 1-2 seconds
    }
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (isGameOver) return;
    // Move ship with finger
    ship.position += info.delta.global;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (isGameOver) return;
    add(Bullet(position: ship.position.clone()..y -= 30));
  }

  void resetGame() {
    score = 0;
    scoreText.text = 'Score: 0';
    isGameOver = false;
    ship.position = Vector2(size.x / 2, size.y - 100);
    // Remove all existing asteroids and bullets
    children.whereType<Asteroid>().forEach((a) => a.removeFromParent());
    children.whereType<Bullet>().forEach((b) => b.removeFromParent());
    overlays.remove('GameOver');
    resumeEngine();
  }

  void triggerGameOver() {
    if (isGameOver) return;
    
    // Capture position before hiding ship
    final explosionPosition = ship.position.clone();
    
    isGameOver = true;
    
    // 1. Hide the ship (move it off screen)
    ship.position = Vector2(-200, -200);

    // 2. Create an explosion effect at the point of impact
    add(
      ParticleSystemComponent(
        particle: Particle.generate(
          count: 30,
          lifespan: 0.8,
          generator: (i) => AcceleratedParticle(
            acceleration: Vector2.random() * 400,
            speed: (Vector2.random() - Vector2(0.5, 0.5)) * 300,
            position: explosionPosition, 
            child: CircleParticle(
              radius: 1 + Random().nextDouble() * 3,
              paint: Paint()..color = i % 2 == 0 ? Colors.orangeAccent : Colors.white,
            ),
          ),
        ),
      ),
    );

    // Delay the actual pause and overlay slightly so we can see the explosion
    Future.delayed(const Duration(milliseconds: 500), () {
      if (isGameOver) {
        pauseEngine();
        overlays.add('GameOver');
      }
    });
  }
}

/// Procedural Background
class StarField extends Component with HasGameRef<CosmicOdysseyGame> {
  final Random _random = Random();
  late List<Offset> _stars;

  @override
  void onMount() {
    _stars = List.generate(100, (index) => Offset(
      _random.nextDouble() * gameRef.size.x,
      _random.nextDouble() * gameRef.size.y,
    ));
    super.onMount();
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = Colors.white.withOpacity(0.5);
    for (var star in _stars) {
      canvas.drawCircle(star, _random.nextDouble() * 1.5, paint);
    }
  }
}

/// Player Component
class Player extends PositionComponent with HasGameRef<CosmicOdysseyGame>, CollisionCallbacks {
  Player() : super(size: Vector2(50, 50), anchor: Anchor.center);

  @override
  void onMount() {
    position = Vector2(gameRef.size.x / 2, gameRef.size.y - 100);
    add(PolygonHitbox([
      Vector2(size.x / 2, 0),
      Vector2(size.x, size.y),
      Vector2(0, size.y),
    ]));
    super.onMount();
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    if (other is Asteroid && !gameRef.isGameOver) {
      gameRef.triggerGameOver();
    }
    super.onCollision(intersectionPoints, other);
  }

  @override
  void render(Canvas canvas) {
    // Let's draw a sleek spaceship shape using paths
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.cyanAccent, Colors.blueAccent.shade700],
      ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));

    final path = Path()
      ..moveTo(size.x / 2, 0) // Tip
      ..lineTo(size.x, size.y) // Bottom Right
      ..lineTo(size.x / 2, size.y * 0.8) // Mid bottom
      ..lineTo(0, size.y) // Bottom Left
      ..close();

    canvas.drawPath(path, paint);
    
    // Add a glow effect
    final glowPaint = Paint()
      ..color = Colors.cyanAccent.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawPath(path, glowPaint);
  }
}

/// Asteroid Component
class Asteroid extends PositionComponent with HasGameRef<CosmicOdysseyGame> {
  late double speed;
  late double rotationSpeed;

  Asteroid() : super(size: Vector2(40, 40), anchor: Anchor.center);

  @override
  void onMount() {
    final random = Random();
    // Random position at the top
    position = Vector2(random.nextDouble() * gameRef.size.x, -50);
    speed = 100 + random.nextDouble() * 150;
    rotationSpeed = random.nextDouble() * 2;
    add(CircleHitbox()); // Simple hitbox for asteroid
    super.onMount();
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y += speed * dt;
    angle += rotationSpeed * dt;

    // Remove if off screen
    if (position.y > gameRef.size.y + 50) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = Colors.grey.shade700;
    
    // Draw a "jagged" asteroid
    final path = Path();
    const points = 8;
    for (var i = 0; i < points; i++) {
      final angle = (i / points) * pi * 2;
      final dist = (size.x / 2) * (0.8 + Random(i).nextDouble() * 0.4);
      final x = size.x / 2 + cos(angle) * dist;
      final y = size.y / 2 + sin(angle) * dist;
      if (i == 0) path.moveTo(x, y);
      else path.lineTo(x, y);
    }
    path.close();
    
    canvas.drawPath(path, paint);
    
    // Shade
    canvas.drawPath(path, Paint()..color = Colors.black.withOpacity(0.2)..style = PaintingStyle.stroke..strokeWidth = 2);
  }
}

/// Bullet Component
class Bullet extends PositionComponent with HasGameRef<CosmicOdysseyGame>, CollisionCallbacks {
  Bullet({required Vector2 position}) : super(position: position, size: Vector2(4, 15), anchor: Anchor.center);

  @override
  void onMount() {
    add(RectangleHitbox());
    super.onMount();
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= 400 * dt; // Fast movement upwards
    if (position.y < -50) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()
      ..color = Colors.yellowAccent
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    canvas.drawRect(size.toRect(), paint);
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other) {
    if (other is Asteroid) {
      other.removeFromParent();
      removeFromParent();
      gameRef.score += 1;
      gameRef.scoreText.text = 'Score: ${gameRef.score}';
    }
    super.onCollision(intersectionPoints, other);
  }
}
