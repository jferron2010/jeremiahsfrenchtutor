// Sprite rendering and celebration dialogs. Sprites are drawn as
// crisp pixel rectangles, no image assets, fully offline.

import 'dart:math';

import 'package:flutter/material.dart';

import 'sprite_data.dart';

Color rarityColor(Rarity rarity) => switch (rarity) {
      Rarity.commun => const Color(0xFF9FB2CC),
      Rarity.rare => const Color(0xFF37F2E2),
      Rarity.epique => const Color(0xFFB26BFF),
      Rarity.legendaire => const Color(0xFFFFD23E),
    };

/// Draws one sprite. Locked sprites render as dark silhouettes.
/// Legendary sprites get a pixel glow halo in their glow color.
class SpritePainter extends CustomPainter {
  final SpriteDef sprite;
  final bool silhouette;
  final double haloAlpha;

  const SpritePainter({
    required this.sprite,
    this.silhouette = false,
    this.haloAlpha = 0.55,
  });

  static const _silhouetteColor = Color(0xFF151A23);

  bool _filled(int x, int y) =>
      x >= 0 && x < 16 && y >= 0 && y < 16 && sprite.grid[y][x] != '.';

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 16;
    final paint = Paint()..style = PaintingStyle.fill;

    Rect cellRect(int x, int y) =>
        Rect.fromLTWH(x * cell, y * cell, cell + 0.6, cell + 0.6);

    if (!silhouette && sprite.rarity == Rarity.legendaire) {
      paint.color = Color(sprite.glow).withValues(alpha: haloAlpha);
      for (var y = 0; y < 16; y++) {
        for (var x = 0; x < 16; x++) {
          if (_filled(x, y)) continue;
          final touches = _filled(x + 1, y) ||
              _filled(x - 1, y) ||
              _filled(x, y + 1) ||
              _filled(x, y - 1);
          if (touches) canvas.drawRect(cellRect(x, y), paint);
        }
      }
    }

    for (var y = 0; y < 16; y++) {
      for (var x = 0; x < 16; x++) {
        final ch = sprite.grid[y][x];
        if (ch == '.') continue;
        paint.color = silhouette
            ? _silhouetteColor
            : Color(sprite.palette[ch] ?? 0xFF000000);
        canvas.drawRect(cellRect(x, y), paint);
      }
    }
  }

  @override
  bool shouldRepaint(SpritePainter old) =>
      old.sprite != sprite ||
      old.silhouette != silhouette ||
      old.haloAlpha != haloAlpha;
}

class SpriteView extends StatelessWidget {
  final SpriteDef sprite;
  final double size;
  final bool silhouette;
  final double haloAlpha;

  const SpriteView({
    super.key,
    required this.sprite,
    this.size = 96,
    this.silhouette = false,
    this.haloAlpha = 0.55,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: SpritePainter(
          sprite: sprite,
          silhouette: silhouette,
          haloAlpha: haloAlpha,
        ),
      ),
    );
  }
}

/// The sprite with its idle animation: a gentle bob and a pulsing
/// glow. Used in the unlock dialog and the detail view.
class AnimatedSpriteView extends StatefulWidget {
  final SpriteDef sprite;
  final double size;

  const AnimatedSpriteView({
    super.key,
    required this.sprite,
    this.size = 180,
  });

  @override
  State<AnimatedSpriteView> createState() => _AnimatedSpriteViewState();
}

class _AnimatedSpriteViewState extends State<AnimatedSpriteView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = Color(widget.sprite.glow);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final bob = sin(t * 2 * pi) * 4;
        final pulse = 0.5 + 0.5 * sin(t * 2 * pi);
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: widget.size * 0.92,
                height: widget.size * 0.92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      glow.withValues(alpha: 0.16 + 0.18 * pulse),
                      glow.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, bob),
                child: SpriteView(
                  sprite: widget.sprite,
                  size: widget.size * 0.86,
                  haloAlpha: 0.35 + 0.4 * pulse,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class RarityChip extends StatelessWidget {
  final Rarity rarity;

  /// Shows the English rarity label on the translated stats page.
  final bool english;

  const RarityChip({super.key, required this.rarity, this.english = false});

  @override
  Widget build(BuildContext context) {
    final color = rarityColor(rarity);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        english ? rarity.labelEn : rarity.label,
        style: TextStyle(fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}

/// Shows the celebration dialog for each new sprite, one after the
/// other. Call after the exercise feedback is on screen so the
/// celebration never interrupts mid exercise.
Future<void> showUnlockDialogs(
  BuildContext context,
  List<SpriteDef> sprites,
) async {
  for (final sprite in sprites) {
    if (!context.mounted) return;
    final accomplishment = accomplishmentForSprite(sprite.id);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Nouveau sprite !', textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSpriteView(sprite: sprite, size: 170),
            const SizedBox(height: 8),
            Text(
              sprite.name,
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            RarityChip(rarity: sprite.rarity),
            const SizedBox(height: 12),
            Text(
              accomplishment.earnedFr,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Super !'),
          ),
        ],
      ),
    );
  }
}

/// Queues the celebration dialogs for the next frame, so the
/// exercise feedback is already on screen when they appear.
void celebrateUnlocks(BuildContext context, List<SpriteDef> unlocks) {
  if (unlocks.isEmpty) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) showUnlockDialogs(context, unlocks);
  });
}

/// One time summary for sprites granted by the retroactive pass.
Future<void> showRetroSummaryDialog(
  BuildContext context,
  List<SpriteDef> sprites, {
  required VoidCallback onSeeCollection,
}) async {
  if (!context.mounted || sprites.isEmpty) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text('Bonne nouvelle !', textAlign: TextAlign.center),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              sprites.length == 1
                  ? 'Tes progrès t\u2019ont déjà fait gagner un sprite !'
                  : 'Tes progrès t\u2019ont déjà fait gagner ${sprites.length} sprites !',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                for (final sprite in sprites)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SpriteView(sprite: sprite, size: 72),
                      const SizedBox(height: 4),
                      Text(sprite.name, textAlign: TextAlign.center),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Super !'),
        ),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pop();
            onSeeCollection();
          },
          child: const Text('Voir mes sprites'),
        ),
      ],
    ),
  );
}

const _frenchMonths = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// Formats a yyyy-mm-dd date key in French, for example
/// 2 décembre 2026.
String formatDateFr(String dateKey) {
  final parts = dateKey.split('-');
  if (parts.length != 3) return dateKey;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null || month < 1 || month > 12) {
    return dateKey;
  }
  return '$day ${_frenchMonths[month - 1]} $year';
}

const _englishMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Renders a yyyy-mm-dd key as an English date for the translated
/// stats page, for example December 2, 2026.
String formatDateEn(String dateKey) {
  final parts = dateKey.split('-');
  if (parts.length != 3) return dateKey;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null || month < 1 || month > 12) {
    return dateKey;
  }
  return '${_englishMonths[month - 1]} $day, $year';
}
