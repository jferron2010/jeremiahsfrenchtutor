// Companion presence, skill controls, sprite picker, and the
// walkthrough dialog shared by practice and battle screens.

import 'package:flutter/material.dart';

import '../skill_help.dart';
import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';
import '../theme.dart';

const String companionSwapLabel = 'Changer de sprite';
const String companionBattleOnlyNote = 'Combat seulement.';
const String companionPickTitle = 'Choisis ton compagnon';
const String companionCurrentLabel = 'Compagnon actuel';
const String companionChooseLabel = 'Choisir comme compagnon';
const String skillReadyLabel = 'Prêt !';
const String walkthroughTitle = 'Guide pas à pas';
const String walkthroughCloseLabel = 'Je vais essayer';
const String companionCheerCorrect = 'Super, continue comme ça !';
const String companionCheerWrong = 'Continue, tu vas y arriver.';

String skillButtonLabel(SpriteDef sprite) {
  final cost = SpriteService.skillCost(sprite.skillKind);
  return '${sprite.skillNameFr} • $cost ${cost > 1 ? 'points' : 'point'}';
}

/// Opens the sprite picker over earned sprites, showing stats and
/// skill in French. Returns the chosen sprite id, or null.
Future<String?> showSpritePicker(
  BuildContext context, {
  required SpriteService sprites,
  String? currentId,
  String title = companionPickTitle,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 420,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final sprite in sprites.earnedRanked)
              Card(
                color: sprite.id == currentId
                    ? GamePalette.panelAlt
                    : GamePalette.panel,
                child: ListTile(
                  leading: SpriteView(sprite: sprite, size: 52),
                  title: Text('${sprite.name} • ${sprite.rarity.label}'),
                  subtitle: Text(
                    'Force ${sprite.force} • Défense ${sprite.defense} • PV ${sprite.pv}\n'
                    'Compétence : ${sprite.skillNameFr} • ${SpriteService.skillCost(sprite.skillKind)} ${SpriteService.skillCost(sprite.skillKind) > 1 ? 'points' : 'point'}'
                    '${sprite.id == currentId ? '\n$companionCurrentLabel' : ''}',
                  ),
                  trailing: sprite.id == currentId
                      ? const Icon(Icons.check_circle, color: GamePalette.gold)
                      : null,
                  onTap: () => Navigator.of(context).pop(sprite.id),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
      ],
    ),
  );
}

/// Shows guided walkthrough steps in French with English lines.
/// The walkthrough guides without stating the final answer.
/// [onReplay] adds a listen again button for dictation rounds.
Future<void> showWalkthroughDialog(
  BuildContext context,
  WalkthroughContent content, {
  VoidCallback? onReplay,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(walkthroughTitle),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < content.frenchSteps.length; i++) ...[
              Text('${i + 1}. ${content.frenchSteps[i]}'),
              const SizedBox(height: 8),
            ],
            const Divider(),
            for (final step in content.englishSteps) ...[
              Text(
                'In English: $step',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 6),
            ],
            if (onReplay != null) ...[
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: onReplay,
                icon: const Icon(Icons.volume_up),
                label: const Text('Écouter lentement'),
              ),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(walkthroughCloseLabel),
        ),
      ],
    ),
  );
}

/// The companion strip on practice screens: sprite reacting to
/// answers, skill button with cost, point bank, clean streak, and
/// the swap button. Swap enables only between questions.
class CompanionBar extends StatelessWidget {
  final SpriteService sprites;
  final bool canSwap;
  final bool skillEnabled;
  final bool skillArmed;
  final VoidCallback? onSkillTap;
  final VoidCallback? onSwapTap;
  final String? reactionLine;
  final SpriteAnimState reactionState;

  const CompanionBar({
    super.key,
    required this.sprites,
    required this.canSwap,
    required this.skillEnabled,
    this.skillArmed = false,
    this.onSkillTap,
    this.onSwapTap,
    this.reactionLine,
    this.reactionState = SpriteAnimState.idle,
  });

  @override
  Widget build(BuildContext context) {
    final companion = sprites.companionSprite;
    if (companion == null) {
      return GameCard(
        accent: GamePalette.border,
        glowStrength: 0.05,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Gagne ton premier sprite pour avoir un compagnon.'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                PointsMeter(points: sprites.skillPoints),
                StreakMeter(streak: sprites.cleanStreak),
              ],
            ),
          ],
        ),
      );
    }
    final battleOnly = !companion.skillPracticeUsable;
    return GameCard(
      accent: rarityAccent(companion.rarity),
      glowStrength: rarityGlowStrength(companion.rarity) * 0.5,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedSpriteView(
                sprite: companion,
                size: 74,
                state: reactionState,
                animKey: reactionLine?.hashCode ?? 0,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      companion.name,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      reactionLine ?? 'Ton compagnon est avec toi.',
                      style: const TextStyle(color: GamePalette.muted),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        PointsMeter(points: sprites.skillPoints),
                        StreakMeter(streak: sprites.cleanStreak),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: skillEnabled ? onSkillTap : null,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  skillArmed
                      ? '${companion.skillNameFr} • $skillReadyLabel'
                      : skillButtonLabel(companion),
                ),
              ),
              OutlinedButton.icon(
                onPressed: canSwap ? onSwapTap : null,
                icon: const Icon(Icons.swap_horiz),
                label: const Text(companionSwapLabel),
              ),
              if (battleOnly)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    companionBattleOnlyNote,
                    style: TextStyle(color: GamePalette.muted),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
