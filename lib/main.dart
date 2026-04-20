import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'memory_game.dart';

void main() {
  runApp(
    GameWidget(
      game: MemoryGame(),
    ),
  );
}