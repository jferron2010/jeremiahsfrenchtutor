// Shared finish screen for ten exercise sessions, with the boss
// battle card when a battle is ready.

import 'package:flutter/material.dart';

import '../services.dart';
import '../sprites/sprite_service.dart';
import '../theme.dart';
import 'battle.dart';

class SessionFinishScreen extends StatelessWidget {
  final String title;
  final String scoreText;
  final SpriteService sprites;
  final ProgressService progress;
  final TtsService tts;
  final VoidCallback onRestart;
  final VoidCallback? onReturn;
  final String returnLabel;

  const SessionFinishScreen({
    super.key,
    required this.title,
    required this.scoreText,
    required this.sprites,
    required this.progress,
    required this.tts,
    required this.onRestart,
    this.onReturn,
    this.returnLabel = 'Retour à l\u2019accueil',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GameCard(
            accent: GamePalette.gold,
            glowStrength: 0.35,
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, size: 64, color: GamePalette.gold),
                const SizedBox(height: 16),
                Text(
                  'Bravo, tu as terminé!',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  scoreText,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onRestart,
                  child: const Text('Recommencer'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onReturn ?? () => Navigator.of(context).pop(),
                  child: Text(returnLabel),
                ),
              ],
            ),
          ),
          if (sprites.battleAvailable) ...[
            const SizedBox(height: 16),
            BattleReadyCard(sprites: sprites, progress: progress, tts: tts),
          ],
        ],
      ),
    );
  }
}

/// Session progress bar across ten exercises, with points and
/// streak meters handled by the companion bar.
class SessionProgress extends StatelessWidget {
  final int index;
  final bool checked;

  const SessionProgress({super.key, required this.index, required this.checked});

  @override
  Widget build(BuildContext context) {
    final done = index + (checked ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MeterBar(value: done / 10, color: GamePalette.neonCyan, height: 12),
        const SizedBox(height: 4),
        Text(
          'Progression : $done sur 10',
          style: const TextStyle(color: GamePalette.muted),
        ),
      ],
    );
  }
}
