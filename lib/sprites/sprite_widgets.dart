// Sprite rendering and celebration dialogs.
// Sprites keep their original 16 by 16 grids and designs. The
// painter renders each cell at 3 by 3 subpixels with shape aware
// corner smoothing, a bold near black outline, cel shading from
// the upper left, seams where palette colours meet, rim light in
// the sprite glow colour on upper edges, glowing cores with a
// soft halo, and an aura scaled by rarity. No image assets, fully
// offline.

import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'sprite_data.dart';

Color rarityColor(Rarity rarity) => rarityAccent(rarity);

/// One precomputed subpixel of a sprite render.
class _Subpixel {
  final int gx;
  final int gy;
  final Color base;
  final bool isGlow;
  final bool isOutline;
  final bool isRim;
  final bool isCore;

  const _Subpixel({
    required this.gx,
    required this.gy,
    required this.base,
    this.isGlow = false,
    this.isOutline = false,
    this.isRim = false,
    this.isCore = false,
  });
}

Color _shade(Color color, double factor) {
  if (factor >= 0) {
    return Color.lerp(color, Colors.white, factor.clamp(0.0, 1.0))!;
  }
  return Color.lerp(color, Colors.black, (-factor).clamp(0.0, 1.0))!;
}

/// Draws one sprite with the high fidelity renderer. Locked
/// sprites render as dark silhouettes with the same outline and
/// smoothing. Parameters drive animation: blink squashes and dims
/// glow cells, flash lays a white overlay, opacity fades the whole
/// sprite, auraPulse breathes the rarity aura.
class SpritePainter extends CustomPainter {
  final SpriteDef sprite;
  final bool silhouette;
  final double haloAlpha;
  final double blink;
  final double flash;
  final double opacity;
  final double auraPulse;

  const SpritePainter({
    required this.sprite,
    this.silhouette = false,
    this.haloAlpha = 0.55,
    this.blink = 0,
    this.flash = 0,
    this.opacity = 1,
    this.auraPulse = 0.5,
  });

  static const _silhouetteColor = Color(0xFF151A23);
  static const _outlineColor = Color(0xFF070A10);

  static final Map<String, List<_Subpixel>> _artCache = {};

  bool _filled(int x, int y) =>
      x >= 0 && x < 16 && y >= 0 && y < 16 && sprite.grid[y][x] != '.';

  String? _charAt(int x, int y) =>
      _filled(x, y) ? sprite.grid[y][x] : null;

  bool _isGlowChar(String ch) => sprite.palette[ch] == sprite.glow;

  /// Whether a subpixel survives corner smoothing: convex outer
  /// corners lose their corner subpixel so silhouettes read round
  /// instead of blocky.
  bool _subpixelFilled(int gx, int gy) {
    final cx = gx ~/ 3;
    final cy = gy ~/ 3;
    if (!_filled(cx, cy)) return false;
    final sx = gx % 3;
    final sy = gy % 3;
    final cornerX = sx == 0 || sx == 2;
    final cornerY = sy == 0 || sy == 2;
    if (cornerX && cornerY) {
      final dx = sx == 0 ? -1 : 1;
      final dy = sy == 0 ? -1 : 1;
      final sideXFilled = _filled(cx + dx, cy);
      final sideYFilled = _filled(cx, cy + dy);
      if (!sideXFilled && !sideYFilled) return false;
    }
    return true;
  }

  List<_Subpixel> _art() {
    final key = '${sprite.id}|$silhouette';
    final cached = _artCache[key];
    if (cached != null) return cached;
    final glowColor = Color(sprite.glow);
    final art = <_Subpixel>[];
    for (var gy = 0; gy < 48; gy++) {
      for (var gx = 0; gx < 48; gx++) {
        if (!_subpixelFilled(gx, gy)) continue;
        final cx = gx ~/ 3;
        final cy = gy ~/ 3;
        final sx = gx % 3;
        final sy = gy % 3;
        final ch = sprite.grid[cy][cx];
        final isGlow = !silhouette && _isGlowChar(ch);
        final edgeTop = !_subpixelFilled(gx, gy - 1);
        final edgeBottom = !_subpixelFilled(gx, gy + 1);
        final edgeLeft = !_subpixelFilled(gx - 1, gy);
        final edgeRight = !_subpixelFilled(gx + 1, gy);
        final isEdge = edgeTop || edgeBottom || edgeLeft || edgeRight;
        if (isEdge && !isGlow) {
          art.add(
            _Subpixel(
              gx: gx,
              gy: gy,
              base: _outlineColor,
              isOutline: true,
              isRim: edgeTop && !silhouette,
            ),
          );
          continue;
        }
        var base = silhouette
            ? _silhouetteColor
            : Color(sprite.palette[ch] ?? 0xFF000000);
        if (!silhouette && !isGlow) {
          final above = _charAt(cx, cy - 1);
          final below = _charAt(cx, cy + 1);
          final left = _charAt(cx - 1, cy);
          final right = _charAt(cx + 1, cy);
          var shade = 0.0;
          if (above != ch && sy == 1) shade += 0.16;
          if (left != ch && sx == 1) shade += 0.1;
          if (below != ch && sy == 1) shade -= 0.14;
          if (right != ch && sx == 1) shade -= 0.08;
          if (above == ch && sy == 0) shade += 0.03;
          if (below == ch && sy == 2) shade -= 0.03;
          base = _shade(base, shade);
          final seamTop = sy == 0 && above != null && above != ch;
          final seamBottom = sy == 2 && below != null && below != ch;
          final seamLeft = sx == 0 && left != null && left != ch;
          final seamRight = sx == 2 && right != null && right != ch;
          if (seamTop || seamBottom || seamLeft || seamRight) {
            base = _shade(base, -0.18);
          }
        }
        if (isGlow) {
          final core = sx == 1 && sy == 1;
          base = core
              ? Color.lerp(glowColor, Colors.white, 0.78)!
              : _shade(glowColor, 0.12);
          art.add(
            _Subpixel(gx: gx, gy: gy, base: base, isGlow: true, isCore: core),
          );
          continue;
        }
        art.add(_Subpixel(gx: gx, gy: gy, base: base));
      }
    }
    _artCache[key] = art;
    return art;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sub = size.width / 48;
    final paint = Paint()..style = PaintingStyle.fill;
    final glowColor = Color(sprite.glow);

    if (!silhouette) {
      final auraScale = switch (sprite.rarity) {
        Rarity.commun => 0.52,
        Rarity.rare => 0.66,
        Rarity.epique => 0.8,
        Rarity.legendaire => 0.96,
      };
      final auraAlpha = rarityGlowStrength(sprite.rarity) *
          haloAlpha *
          (0.65 + 0.5 * auraPulse.clamp(0.0, 1.0));
      final center = Offset(size.width / 2, size.height / 2);
      final radius = size.width * auraScale;
      final auraPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            glowColor.withValues(alpha: auraAlpha * opacity),
            glowColor.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, auraPaint);
    }

    final art = _art();
    if (!silhouette) {
      final haloPaint = Paint()..style = PaintingStyle.fill;
      for (final pixel in art) {
        if (!pixel.isCore) continue;
        final center = Offset((pixel.gx + 0.5) * sub, (pixel.gy + 0.5) * sub);
        haloPaint.color = glowColor.withValues(
          alpha: 0.28 * (1 - blink * 0.7) * opacity,
        );
        canvas.drawCircle(center, sub * 3.4, haloPaint);
      }
    }

    for (final pixel in art) {
      if (pixel.isGlow && blink > 0.55 && (pixel.gy % 3) != 1) {
        continue;
      }
      var color = pixel.base;
      if (pixel.isRim) {
        color = Color.lerp(_outlineColor, glowColor, 0.55)!;
      }
      if (pixel.isGlow) {
        color = _shade(color, -0.45 * blink.clamp(0.0, 1.0));
      }
      paint.color = color.withValues(alpha: opacity.clamp(0.0, 1.0));
      canvas.drawRect(
        Rect.fromLTWH(pixel.gx * sub, pixel.gy * sub, sub + 0.5, sub + 0.5),
        paint,
      );
    }

    if (flash > 0) {
      paint.color = Colors.white.withValues(
        alpha: (flash * 0.85).clamp(0.0, 1.0) * opacity.clamp(0.0, 1.0),
      );
      for (final pixel in art) {
        canvas.drawRect(
          Rect.fromLTWH(pixel.gx * sub, pixel.gy * sub, sub + 0.5, sub + 0.5),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SpritePainter old) =>
      old.sprite != sprite ||
      old.silhouette != silhouette ||
      old.haloAlpha != haloAlpha ||
      old.blink != blink ||
      old.flash != flash ||
      old.opacity != opacity ||
      old.auraPulse != auraPulse;
}

class SpriteView extends StatelessWidget {
  final SpriteDef sprite;
  final double size;
  final bool silhouette;
  final double haloAlpha;
  final double blink;
  final double flash;
  final double opacity;
  final double auraPulse;

  const SpriteView({
    super.key,
    required this.sprite,
    this.size = 96,
    this.silhouette = false,
    this.haloAlpha = 0.55,
    this.blink = 0,
    this.flash = 0,
    this.opacity = 1,
    this.auraPulse = 0.5,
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
          blink: blink,
          flash: flash,
          opacity: opacity,
          auraPulse: auraPulse,
        ),
      ),
    );
  }
}

/// Animation states a sprite can play. Idle loops. Attack, hurt,
/// faint, and victory play once, then idle resumes, except faint
/// which settles faded and tilted.
enum SpriteAnimState { idle, attack, hurt, faint, victory }

/// A sprite with living animation: idle bob, breathing scale,
/// periodic blink, and aura pulse, plus one shot attack lunges,
/// hurt flashes with decaying shake, faint drops, and victory hops.
class SpriteAnimView extends StatefulWidget {
  final SpriteDef sprite;
  final double size;
  final SpriteAnimState state;
  final bool silhouette;
  final bool flipX;

  /// Restarts one shot states when it changes, for repeated rounds.
  final int animKey;

  const SpriteAnimView({
    super.key,
    required this.sprite,
    this.size = 180,
    this.state = SpriteAnimState.idle,
    this.silhouette = false,
    this.flipX = false,
    this.animKey = 0,
  });

  @override
  State<SpriteAnimView> createState() => _SpriteAnimViewState();
}

class _SpriteAnimViewState extends State<SpriteAnimView>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _oneShotController;
  bool _oneShotDone = false;

  Duration get _oneShotDuration => switch (widget.state) {
        SpriteAnimState.attack => const Duration(milliseconds: 1200),
        SpriteAnimState.hurt => const Duration(milliseconds: 650),
        SpriteAnimState.faint => const Duration(milliseconds: 1000),
        SpriteAnimState.victory => const Duration(milliseconds: 1300),
        SpriteAnimState.idle => const Duration(milliseconds: 1),
      };

  @override
  void initState() {
    super.initState();
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
    _oneShotController = AnimationController(
      vsync: this,
      duration: _oneShotDuration,
    );
    _oneShotController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _oneShotDone = true);
      }
    });
    if (widget.state != SpriteAnimState.idle) {
      _oneShotController.forward();
    }
  }

  @override
  void didUpdateWidget(SpriteAnimView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state ||
        oldWidget.animKey != widget.animKey ||
        oldWidget.sprite != widget.sprite) {
      _oneShotDone = false;
      _oneShotController.duration = _oneShotDuration;
      _oneShotController.reset();
      if (widget.state != SpriteAnimState.idle) {
        _oneShotController.forward();
      }
    }
  }

  @override
  void dispose() {
    _idleController.dispose();
    _oneShotController.dispose();
    super.dispose();
  }

  double _blinkAt(double t) {
    final distance = (t - 0.88).abs();
    if (distance > 0.035) return 0;
    return 1 - distance / 0.035;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_idleController, _oneShotController]),
      builder: (context, _) {
        final idleT = _idleController.value;
        final bob = sin(idleT * 2 * pi) * widget.size * 0.022;
        final breathe = 1 + 0.02 * sin(idleT * 2 * pi);
        final blink = _blinkAt(idleT);
        final auraPulse = 0.5 + 0.5 * sin(idleT * 2 * pi);

        var offset = Offset(0, bob);
        var scaleX = breathe;
        var scaleY = breathe;
        var rotation = 0.0;
        var flash = 0.0;
        var opacity = 1.0;
        var effectiveBlink = blink;

        final direction = widget.flipX ? -1.0 : 1.0;
        final playing =
            widget.state != SpriteAnimState.idle && !_oneShotDone;
        final faintSettled =
            widget.state == SpriteAnimState.faint && _oneShotDone;
        if (faintSettled) {
          offset = Offset(0, widget.size * 0.1);
          rotation = 0.32 * direction;
          opacity = 0.45;
        } else if (playing) {
          final t = _oneShotController.value;
          switch (widget.state) {
            case SpriteAnimState.attack:
              final lunge = sin(min(t * 1.6, 1) * pi);
              offset = Offset(
                direction * lunge * widget.size * 0.22,
                bob - lunge * widget.size * 0.03,
              );
              scaleX = breathe * (1 + 0.14 * lunge);
              scaleY = breathe * (1 - 0.06 * lunge);
            case SpriteAnimState.hurt:
              final decay = 1 - t;
              flash = decay * 0.9;
              offset = Offset(
                sin(t * 46) * decay * widget.size * 0.05,
                bob,
              );
            case SpriteAnimState.faint:
              offset = Offset(0, bob + t * widget.size * 0.1);
              rotation = 0.32 * direction * t;
              opacity = 1 - 0.55 * t;
            case SpriteAnimState.victory:
              final hop = (sin(t * pi * 3)).abs() * (1 - t * 0.35);
              offset = Offset(0, bob - hop * widget.size * 0.09);
              scaleX = breathe * (1 + 0.05 * hop);
              scaleY = breathe * (1 + 0.05 * hop);
            case SpriteAnimState.idle:
              break;
          }
        }

        Widget spriteWidget = SpriteView(
          sprite: widget.sprite,
          size: widget.size * 0.88,
          silhouette: widget.silhouette,
          haloAlpha: 0.4 + 0.35 * auraPulse,
          blink: effectiveBlink,
          flash: flash,
          opacity: opacity,
          auraPulse: auraPulse,
        );
        if (widget.flipX) {
          spriteWidget = Transform.scale(scaleX: -1, child: spriteWidget);
        }
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Center(
            child: Transform.translate(
              offset: offset,
              child: Transform.rotate(
                angle: rotation,
                child: Transform.scale(
                  scaleX: scaleX,
                  scaleY: scaleY,
                  child: spriteWidget,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The sprite with its living animation. Kept for existing
/// callers: idle by default, victory hops for celebrations.
class AnimatedSpriteView extends StatelessWidget {
  final SpriteDef sprite;
  final double size;
  final SpriteAnimState state;
  final bool flipX;
  final int animKey;

  const AnimatedSpriteView({
    super.key,
    required this.sprite,
    this.size = 180,
    this.state = SpriteAnimState.idle,
    this.flipX = false,
    this.animKey = 0,
  });

  @override
  Widget build(BuildContext context) {
    return SpriteAnimView(
      sprite: sprite,
      size: size,
      state: state,
      flipX: flipX,
      animKey: animKey,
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
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: rarityGlowStrength(rarity) * 0.5),
            blurRadius: 8,
          ),
        ],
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
/// celebration never interrupts mid exercise. The new sprite
/// arrives with victory hops, then settles into idle.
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
            AnimatedSpriteView(
              sprite: sprite,
              size: 170,
              state: SpriteAnimState.victory,
            ),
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
            const SizedBox(height: 8),
            Text(
              'Compétence : ${sprite.skillNameFr}',
              textAlign: TextAlign.center,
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
