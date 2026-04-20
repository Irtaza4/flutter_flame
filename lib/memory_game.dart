import 'package:flame/components.dart';
import 'package:flame/game.dart';

class MemoryGame extends FlameGame {
  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;

    add(
      TextComponent(
        text: 'My First Card Game',
        position: Vector2(80, 40),
      ),
    );
  }
}