// Dark arcade game theme shared by every screen.
// Deep navy backgrounds, electric neon accents, rarity colours
// used consistently for borders, glows, and labels. Exercise text
// always sits on solid panels with high contrast, never directly
// over the animated background texture.

import 'dart:math';

import 'package:flutter/material.dart';

import 'sprites/sprite_data.dart';

/// Palette constants for the game theme.
class GamePalette {
  static const Color background = Color(0xFF0B0F1A);
  static const Color panel = Color(0xFF161E33);
  static const Color panelAlt = Color(0xFF1E2A47);
  static const Color panelDeep = Color(0xFF10172A);
  static const Color neonCyan = Color(0xFF37F2E2);
  static const Color neonBlue = Color(0xFF40C4FF);
  static const Color neonViolet = Color(0xFFB26BFF);
  static const Color gold = Color(0xFFFFD23E);
  static const Color green = Color(0xFF69F0AE);
  static const Color red = Color(0xFFFF5252);
  static const Color orange = Color(0xFFFF8A3D);
  static const Color text = Color(0xFFF4F7FF);
  static const Color muted = Color(0xFFB9C4DE);
  static const Color border = Color(0xFF2E3D63);
}

/// The accent colour for a rarity, used everywhere rarity shows.
Color rarityAccent(Rarity rarity) => switch (rarity) {
      Rarity.commun => const Color(0xFF9FB2CC),
      Rarity.rare => GamePalette.neonBlue,
      Rarity.epique => GamePalette.neonViolet,
      Rarity.legendaire => GamePalette.gold,
    };

/// Glow strength by rarity, for card shadows and auras.
double rarityGlowStrength(Rarity rarity) => switch (rarity) {
      Rarity.commun => 0.18,
      Rarity.rare => 0.3,
      Rarity.epique => 0.45,
      Rarity.legendaire => 0.62,
    };

/// Builds the app theme: dark arcade surfaces, chunky headings,
/// glowing buttons, readable body text.
ThemeData buildGameTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: GamePalette.neonCyan,
    brightness: Brightness.dark,
  ).copyWith(
    surface: GamePalette.panel,
    onSurface: GamePalette.text,
    primary: GamePalette.neonCyan,
    onPrimary: const Color(0xFF06231F),
    secondary: GamePalette.neonViolet,
    error: GamePalette.red,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: GamePalette.panel,
    appBarTheme: const AppBarTheme(
      backgroundColor: GamePalette.panelDeep,
      foregroundColor: GamePalette.text,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: GamePalette.text,
        fontSize: 20,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.4,
      ),
    ),
    cardTheme: CardThemeData(
      color: GamePalette.panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: GamePalette.border, width: 1.4),
      ),
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        color: GamePalette.text,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.3,
      ),
      headlineMedium: TextStyle(
        color: GamePalette.text,
        fontWeight: FontWeight.w900,
        letterSpacing: 0.3,
      ),
      titleLarge: TextStyle(
        color: GamePalette.text,
        fontWeight: FontWeight.w800,
      ),
      titleMedium: TextStyle(
        color: GamePalette.text,
        fontWeight: FontWeight.w800,
      ),
      titleSmall: TextStyle(
        color: GamePalette.text,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(color: GamePalette.text, fontSize: 16),
      bodyMedium: TextStyle(color: GamePalette.text, fontSize: 15),
      bodySmall: TextStyle(color: GamePalette.muted, fontSize: 13),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        foregroundColor: GamePalette.neonCyan,
        side: const BorderSide(color: GamePalette.neonCyan, width: 1.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: GamePalette.neonCyan,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: GamePalette.panelAlt,
      labelStyle: const TextStyle(color: GamePalette.text),
      side: const BorderSide(color: GamePalette.border),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: GamePalette.panelDeep,
      labelStyle: const TextStyle(color: GamePalette.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: GamePalette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: GamePalette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: GamePalette.neonCyan, width: 2),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: GamePalette.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: GamePalette.border, width: 1.4),
      ),
    ),
    listTileTheme: const ListTileThemeData(
      textColor: GamePalette.text,
      iconColor: GamePalette.neonCyan,
    ),
  );
}

/// A game card: solid panel, neon border, soft outer glow.
class GameCard extends StatelessWidget {
  final Widget child;
  final Color? accent;
  final double glowStrength;
  final EdgeInsetsGeometry padding;

  const GameCard({
    super.key,
    required this.child,
    this.accent,
    this.glowStrength = 0.22,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? GamePalette.neonCyan;
    return Container(
      decoration: BoxDecoration(
        color: GamePalette.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.65), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: glowStrength),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// A glowing meter bar for PV, progress, and stat fills.
class MeterBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;

  const MeterBar({
    super.key,
    required this.value,
    this.color = GamePalette.neonCyan,
    this.height = 14,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final fillColor = clamped <= 0.25 && color == GamePalette.green
        ? GamePalette.red
        : color;
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: Container(
        height: height,
        color: GamePalette.panelDeep,
        child: FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: clamped,
          child: Container(
            decoration: BoxDecoration(
              color: fillColor,
              boxShadow: [
                BoxShadow(
                  color: fillColor.withValues(alpha: 0.55),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The skill point bank as five glowing pips.
class PointsMeter extends StatelessWidget {
  final int points;
  final int cap;

  const PointsMeter({super.key, required this.points, this.cap = 5});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            'Points : $points',
            style: const TextStyle(
              color: GamePalette.text,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        for (var i = 0; i < cap; i++)
          Container(
            width: 14,
            height: 14,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < points ? GamePalette.gold : GamePalette.panelDeep,
              border: Border.all(
                color: i < points ? GamePalette.gold : GamePalette.border,
              ),
              boxShadow: i < points
                  ? [
                      BoxShadow(
                        color: GamePalette.gold.withValues(alpha: 0.6),
                        blurRadius: 7,
                      ),
                    ]
                  : const [],
            ),
          ),
      ],
    );
  }
}

/// The clean streak as a flame meter toward the next point.
class StreakMeter extends StatelessWidget {
  final int streak;

  const StreakMeter({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    final towardNext = streak < 3 ? streak / 3 : (streak - 3) / 2;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.local_fire_department,
          color: streak > 0 ? GamePalette.orange : GamePalette.muted,
          size: 22,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            'Série propre : $streak',
            style: const TextStyle(
              color: GamePalette.text,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 54,
          child: MeterBar(
            value: towardNext.clamp(0.0, 1.0),
            color: GamePalette.orange,
            height: 8,
          ),
        ),
      ],
    );
  }
}

/// A circular progress ring with a percent label, for skill cards.
class ProgressRing extends StatelessWidget {
  final double value;
  final Color color;
  final double size;

  const ProgressRing({
    super.key,
    required this.value,
    this.color = GamePalette.neonCyan,
    this.size = 52,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: clamped,
              strokeWidth: 5,
              backgroundColor: GamePalette.panelDeep,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          Text(
            '${(clamped * 100).round()}%',
            style: const TextStyle(
              color: GamePalette.text,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Slow drifting grid and particles behind every screen. One
/// shared widget with a RepaintBoundary and a capped particle
/// count. Static when animations are disabled.
class GameBackground extends StatefulWidget {
  const GameBackground({super.key});

  @override
  State<GameBackground> createState() => _GameBackgroundState();
}

class _GameBackgroundState extends State<GameBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.of(context).disableAnimations;
    return RepaintBoundary(
      child: Container(
        color: GamePalette.background,
        child: disableAnimations
            ? CustomPaint(painter: _BackgroundPainter(0), size: Size.infinite)
            : AnimatedBuilder(
                animation: _controller,
                builder: (context, _) => CustomPaint(
                  painter: _BackgroundPainter(_controller.value),
                  size: Size.infinite,
                ),
              ),
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  final double t;

  const _BackgroundPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = GamePalette.neonCyan.withValues(alpha: 0.05)
      ..strokeWidth = 1;
    const spacing = 44.0;
    final drift = (t * spacing) % spacing;
    for (var x = -spacing + drift; x < size.width + spacing; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = -spacing + drift * 0.6; y < size.height + spacing; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final rng = Random(42);
    final particlePaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 36; i++) {
      final baseX = rng.nextDouble() * size.width;
      final baseY = rng.nextDouble() * size.height;
      final phase = rng.nextDouble();
      final y = (baseY - t * 60 * (0.4 + phase)) % size.height;
      final alpha = 0.05 + 0.09 * (0.5 + 0.5 * sin((t + phase) * 2 * pi));
      particlePaint.color = (i.isEven
              ? GamePalette.neonCyan
              : GamePalette.neonViolet)
          .withValues(alpha: alpha);
      canvas.drawCircle(Offset(baseX, y < 0 ? y + size.height : y), 2.2, particlePaint);
    }
  }

  @override
  bool shouldRepaint(_BackgroundPainter old) => old.t != t;
}
