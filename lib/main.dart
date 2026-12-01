// French writing tutor, grades 7 and 8, Ontario curriculum.
// Offline, no account, no ads. Built for Jeremiah, personal family use.

import 'package:flutter/material.dart';

import 'screens/home.dart';
import 'services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final progress = await ProgressService.load();
  runApp(FrenchTutorApp(progress: progress));
}

class FrenchTutorApp extends StatefulWidget {
  final ProgressService progress;

  const FrenchTutorApp({super.key, required this.progress});

  @override
  State<FrenchTutorApp> createState() => _FrenchTutorAppState();
}

class _FrenchTutorAppState extends State<FrenchTutorApp> {
  final TtsService _tts = TtsService();
  bool _setupDone = false;

  @override
  void initState() {
    super.initState();
    _setupDone = widget.progress.hasProfile;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tuteur de français',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      // On a wide desktop screen the app stays a centred column instead
      // of stretching across the whole window. On a phone the column
      // is wider than the screen, so nothing changes there. The builder
      // wraps the navigator, so every screen, including pushed ones,
      // gets the same treatment.
      builder: (context, child) {
        return Container(
          color: const Color(0xFFE3EFEA),
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
            child: child,
          ),
        );
      },
      home: _setupDone
          ? HomeScreen(progress: widget.progress, tts: _tts)
          : SetupScreen(
              progress: widget.progress,
              onDone: () => setState(() => _setupDone = true),
            ),
    );
  }
}
