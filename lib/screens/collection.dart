// The sprite collection: every sprite in a grid, owned in color,
// locked as silhouettes with a hint. Tapping an owned sprite opens
// its detail view.

import 'package:flutter/material.dart';

import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';

class CollectionScreen extends StatelessWidget {
  final SpriteService sprites;

  const CollectionScreen({super.key, required this.sprites});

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

class SpriteDetailScreen extends StatelessWidget {
  final SpriteDef sprite;
  final String? earnedDateKey;

  const SpriteDetailScreen({
    super.key,
    required this.sprite,
    required this.earnedDateKey,
  });

  @override
  Widget build(BuildContext context) {
    final accomplishment = accomplishmentForSprite(sprite.id);
    return Scaffold(
      appBar: AppBar(title: Text(sprite.name)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(child: AnimatedSpriteView(sprite: sprite, size: 230)),
          const SizedBox(height: 16),
          Text(
            sprite.name,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Center(child: RarityChip(rarity: sprite.rarity)),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Comment tu l\u2019as gagné',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(accomplishment.earnedFr),
                  const SizedBox(height: 4),
                  Text('Le défi : ${accomplishment.hintFr}.'),
                  if (earnedDateKey != null) ...[
                    const SizedBox(height: 12),
                    Text('Gagné le ${formatDateFr(earnedDateKey!)}.'),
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
