// lib/widgets/game_background.dart
import 'package:flutter/material.dart';

class GameBackground extends StatelessWidget {
  final Widget child;

  const GameBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topCenter,
          radius: 1.5,
          colors: [
            Color(0xFF1E88E5), // Φωτεινό μπλε κέντρο (σαν φως)
            Color(0xFF0D47A1), // Vargy Blue
            Color(0xFF000000), // Μαύρο στις γωνίες (Vignette)
          ],
          stops: [0.0, 0.6, 1.0],
        ),
      ),
      child: child,
    );
  }
}
