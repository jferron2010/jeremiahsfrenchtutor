// The sprite collection: every sprite in a grid, owned in color,
// locked as silhouettes with a hint. Tapping an owned sprite opens
// its detail view.

import 'package:flutter/material.dart';

import '../services.dart';
import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';
import 'battle.dart';

class CollectionScreen extends StatelessWidget {
  final SpriteService sprites;
  final ProgressService progress;
  final TtsService tts;

  const CollectionScreen({
    super.key,
    required this.sprites,
    required this.progress,
    required this.tts,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes sprites')),
      body: ListenableBuilder(
        listenable: sprites,
        builder: (context, _) {
          final owned = sprites.unlockedCount;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Tu as $owned sprite${owned > 1 ? 's' : ''} sur ${spriteCatalog.length}.',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  'Pratique ton français pour gagner les sprites cachés.',
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: _BattleCard(
                  sprites: sprites,
                  progress: progress,
                  tts: tts,
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 170,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.64,
                  ),
                  itemCount: spriteCatalog.length,
                  itemBuilder: (context, i) =>
                      _SpriteCell(sprite: spriteCatalog[i], sprites: sprites),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BattleCard extends StatelessWidget {
  final SpriteService sprites;
  final ProgressService progress;
  final TtsService tts;

  const _BattleCard({
    required this.sprites,
    required this.progress,
    required this.tts,
  });

  @override
  Widget build(BuildContext context) {
    final boss = sprites.nextBoss;
    final available = sprites.battleAvailable;
    final String subtitle;
    if (sprites.unlockedCount == 0) {
      subtitle = battleCardNoSprites;
    } else if (available) {
      subtitle = '${battleCardReady(boss)}\n${battleWinsLine(sprites.battleWins)}';
    } else {
      subtitle =
          '${battleCardProgress(sprites.battleCorrectNeeded, boss)}\n${battleWinsLine(sprites.battleWins)}';
    }
    return Card(
      color: const Color(0xFF141824),
      child: ListTile(
        leading: Transform.scale(
          scaleX: -1,
          child: SpriteView(sprite: boss.sprite, size: 52),
        ),
        title: const Text(
          battleCardTitle,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: Colors.white70),
        ),
        trailing: available
            ? FilledButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BattleScreen(
                      progress: progress,
                      sprites: sprites,
                      tts: tts,
                    ),
                  ),
                ),
                child: const Text(battleCardButton),
              )
            : null,
      ),
    );
  }
}

class _SpriteCell extends StatelessWidget {
  final SpriteDef sprite;
  final SpriteService sprites;

  const _SpriteCell({required this.sprite, required this.sprites});

  @override
  Widget build(BuildContext context) {
    final owned = sprites.isUnlocked(sprite.id);
    final accomplishment = accomplishmentForSprite(sprite.id);
    final color = rarityColor(sprite.rarity);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (owned) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SpriteDetailScreen(
                  sprite: sprite,
                  sprites: sprites,
                  earnedDateKey: sprites.earnedDateKey(sprite.id),
                ),
              ),
            );
          } else {
            showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Sprite secret', textAlign: TextAlign.center),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SpriteView(sprite: sprite, size: 130, silhouette: true),
                    const SizedBox(height: 12),
                    RarityChip(rarity: sprite.rarity),
                    const SizedBox(height: 12),
                    Text(
                      'Pour le gagner : ${accomplishment.hintFr}.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
                actionsAlignment: MainAxisAlignment.center,
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Je vais essayer !'),
                  ),
                ],
              ),
            );
          }
        },
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: color.withValues(alpha: owned ? 0.7 : 0.3)),
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SpriteView(sprite: sprite, size: 78, silhouette: !owned),
              const SizedBox(height: 6),
              if (owned) ...[
                Flexible(
                  child: Text(
                    sprite.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 4),
                RarityChip(rarity: sprite.rarity),
              ] else ...[
                Flexible(
                  child: Text(
                    accomplishment.hintFr,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 4),
                RarityChip(rarity: sprite.rarity),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class SpriteDetailScreen extends StatefulWidget {
  final SpriteDef sprite;
  final SpriteService sprites;
  final String? earnedDateKey;

  const SpriteDetailScreen({
    super.key,
    required this.sprite,
    required this.sprites,
    required this.earnedDateKey,
  });

  @override
  State<SpriteDetailScreen> createState() => _SpriteDetailScreenState();
}

class _SpriteDetailScreenState extends State<SpriteDetailScreen> {
  late bool _english;

  @override
  void initState() {
    super.initState();
    _english = widget.sprites.statsEnglish;
  }

  Future<void> _toggleLanguage() async {
    final next = !_english;
    setState(() => _english = next);
    await widget.sprites.setStatsEnglish(next);
  }

  @override
  Widget build(BuildContext context) {
    final sprite = widget.sprite;
    final english = _english;
    final accomplishment = accomplishmentForSprite(sprite.id);
    final name = english ? sprite.nameEn : sprite.name;
    return Scaffold(
      appBar: AppBar(title: Text(name)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(child: AnimatedSpriteView(sprite: sprite, size: 230)),
          const SizedBox(height: 16),
          Text(
            name,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Center(child: RarityChip(rarity: sprite.rarity, english: english)),
          const SizedBox(height: 14),
          Center(
            child: FilledButton.tonalIcon(
              onPressed: _toggleLanguage,
              icon: const Icon(Icons.translate),
              label: Text(english ? 'Traduire en français' : 'Translate to English'),
            ),
          ),
          const SizedBox(height: 24),
          _StatsCard(sprite: sprite, english: english),
          const SizedBox(height: 16),
          _MoveCard(sprite: sprite, english: english),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    english ? 'How you earned it' : 'Comment tu l\u2019as gagné',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(english ? accomplishment.earnedEn : accomplishment.earnedFr),
                  const SizedBox(height: 4),
                  Text(
                    english
                        ? 'The challenge: ${accomplishment.hintEn}.'
                        : 'Le défi : ${accomplishment.hintFr}.',
                  ),
                  if (widget.earnedDateKey != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      english
                          ? 'Earned on ${formatDateEn(widget.earnedDateKey!)}.'
                          : 'Gagné le ${formatDateFr(widget.earnedDateKey!)}.',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Force, Défense, and PV bars with numbers, plus the total.
class _StatsCard extends StatelessWidget {
  final SpriteDef sprite;
  final bool english;

  const _StatsCard({required this.sprite, required this.english});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              english ? 'Statistics' : 'Statistiques',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            _StatBar(
              label: english ? 'Strength' : 'Force',
              value: sprite.force,
              color: const Color(0xFFFF8A3D),
            ),
            const SizedBox(height: 10),
            _StatBar(
              label: english ? 'Defense' : 'Défense',
              value: sprite.defense,
              color: const Color(0xFF18B8C9),
            ),
            const SizedBox(height: 10),
            _StatBar(
              label: english ? 'HP' : 'PV',
              value: sprite.pv,
              color: const Color(0xFF4CAF50),
            ),
            const SizedBox(height: 12),
            Text(
              english ? 'Power: ${sprite.puissance}' : 'Puissance : ${sprite.puissance}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBar extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _StatBar({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 82,
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: 14, color: color.withValues(alpha: 0.18)),
                FractionallySizedBox(
                  widthFactor: value / 100,
                  child: Container(height: 14, color: color),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          width: 40,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

/// The sprite's signature fighting move. Flavor only.
class _MoveCard extends StatelessWidget {
  final SpriteDef sprite;
  final bool english;

  const _MoveCard({required this.sprite, required this.english});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              english ? 'Special Attack' : 'Attaque spéciale',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              english ? sprite.moveNameEn : sprite.moveName,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Color.lerp(Color(sprite.glow), Colors.black, 0.35),
                  ),
            ),
            const SizedBox(height: 6),
            Text(english ? sprite.moveDescriptionEn : sprite.moveDescription),
          ],
        ),
      ),
    );
  }
}
