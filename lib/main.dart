// French writing tutor, grades 7 and 8, Ontario curriculum.
// Offline, no account, no ads. Built for Jeremiah, personal family use.

import 'package:flutter/material.dart';

import 'screens/home.dart';
import 'services.dart';
import 'sprites/sprite_service.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final progress = await ProgressService.load();
  final sprites = SpriteService(progress.prefs, progress);
  runApp(FrenchTutorApp(progress: progress, sprites: sprites));
}

class FrenchTutorApp extends StatefulWidget {
  final ProgressService progress;
  final SpriteService? sprites;

  const FrenchTutorApp({super.key, required this.progress, this.sprites});

  @override
  State<FrenchTutorApp> createState() => _FrenchTutorAppState();
}

class _FrenchTutorAppState extends State<FrenchTutorApp> {
  final TtsService _tts = TtsService();
  late final SpriteService _sprites;
  bool _setupDone = false;

  @override
  void initState() {
    super.initState();
    _sprites = widget.sprites ??
        SpriteService(widget.progress.prefs, widget.progress);
    _setupDone = widget.progress.hasProfile;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tuteur de français',
      debugShowCheckedModeBanner: false,
      theme: buildGameTheme(),
      // On a wide desktop screen the app stays a centred column instead
      // of stretching across the whole window. On a phone the column
      // is wider than the screen, so nothing changes there. The builder
      // wraps the navigator, so every screen, including pushed ones,
      // gets the same treatment.
      builder: (context, child) {
        return Stack(
          children: [
            const Positioned.fill(child: GameBackground()),
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 780),
                child: child,
              ),
            ),
          ],
        );
      },
      home: _setupDone
          ? HomeScreen(progress: widget.progress, tts: _tts, sprites: _sprites)
          : SetupScreen(
              progress: widget.progress,
              onDone: () => setState(() => _setupDone = true),
            ),
    );
  }
}
