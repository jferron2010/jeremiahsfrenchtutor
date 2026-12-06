// Widget tests: every screen opens and every ten exercise
// session type works end to end.


import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/content/reading.dart';
import 'package:french_writing_tutor/content/vocabulary.dart';
import 'package:french_writing_tutor/main.dart';
import 'package:french_writing_tutor/models.dart';
import 'package:french_writing_tutor/screens/practice.dart';
import 'package:french_writing_tutor/screens/writing_reading.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:french_writing_tutor/session_snapshot.dart';
import 'package:french_writing_tutor/sprites/sprite_service.dart';
import 'package:french_writing_tutor/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle(WidgetTester tester) async {
  // The game background and idle sprites animate forever, so tests
  // advance a bounded amount of fake time instead of pumpAndSettle.
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const _profile = Profile(
  name: 'Jeremiah',
  grade: GradeLevel.seven,
  stream: FrenchStream.core,
);

Future<({ProgressService progress, SpriteService sprites})> _env(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues({
    'hasProfile': true,
    'name': 'Jeremiah',
    'grade': 7,
    'stream': 'core',
    ...values,
  });
  final prefs = await SharedPreferences.getInstance();
  final progress = ProgressService(prefs);
  final sprites = SpriteService(prefs, progress);
  return (progress: progress, sprites: sprites);
}

Future<void> _pumpHome(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final env = await _env({});
  await tester.pumpWidget(
    FrenchTutorApp(progress: env.progress, sprites: env.sprites),
  );
  await _settle(tester);
}

Future<({ProgressService progress, SpriteService sprites})> _pumpScreen(
  WidgetTester tester,
  Widget Function(ProgressService progress, SpriteService sprites) build, {
  Map<String, Object> values = const {},
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final env = await _env(values);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildGameTheme(),
      home: build(env.progress, env.sprites),
    ),
  );
  await _settle(tester);
  return env;
}

Future<void> _tapTile(WidgetTester tester, String title) async {
  final tile = find.widgetWithText(ListTile, title);
  await tester.scrollUntilVisible(tile, 100);
  await tester.tap(tile);
  await _settle(tester);
  final replace = find.text('Remplacer');
  if (replace.evaluate().isNotEmpty) {
    await tester.tap(replace);
    await _settle(tester);
  }
}

Future<void> _dismissUnlocks(WidgetTester tester) async {
  var quietRounds = 0;
  for (var i = 0; i < 40 && quietRounds < 4; i++) {
    await tester.pump(const Duration(milliseconds: 300));
    final button = find.widgetWithText(FilledButton, 'Super !');
    if (button.evaluate().isEmpty) {
      quietRounds++;
    } else {
      quietRounds = 0;
      await tester.ensureVisible(button);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(button, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
    }
  }
  await _settle(tester);
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(finder);
  await _settle(tester);
}

SessionSnapshot _snapshot(String skill, String itemId, {int index = 0, int score = 0}) {
  return SessionSnapshot(
    skill: skill,
    itemIds: List.filled(10, itemId),
    index: index,
    score: score,
  );
}

void main() {
  testWidgets('setup flow saves the profile and shows home', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final progress = ProgressService(prefs);
    await tester.pumpWidget(FrenchTutorApp(progress: progress));
    await _settle(tester);

    expect(find.text('Bienvenue!'), findsOneWidget);
    expect(find.text('Commencer'), findsOneWidget);
    await tester.tap(find.text('Commencer'));
    await _settle(tester);

    expect(find.text('Bonjour, Jeremiah!'), findsOneWidget);
    expect(find.textContaining('7e année'), findsOneWidget);
  });

  testWidgets('home shows all six skill tiles and each opens', (tester) async {
    await _pumpHome(tester);
    const tiles = {
      'Construire des phrases': 'Phrases, 1 sur 10',
      'Conjuguer les verbes': 'Verbes, 1 sur 10',
      'Dictée': 'Dictée, 1 sur 10',
      'Écrire un paragraphe': 'Écriture, 1 sur 10',
      'Lecture et compréhension': 'Lecture et compréhension',
      'Mes mots': 'Mes mots',
    };
    for (final entry in tiles.entries) {
      await _tapTile(tester, entry.key);
      expect(find.text(entry.value), findsWidgets);
      await tester.pageBack();
      await _settle(tester);
    }
  });

  testWidgets('sentence building accepts the right order', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _snapshot('phrases', 's7c1'),
      ),
    );
    expect(find.text('Phrases, 1 sur 10'), findsOneWidget);
    for (final word in ['Les', 'filles', 'sont', 'contentes']) {
      await tester.tap(find.text(word).first);
      await tester.pump();
    }
    await tester.tap(find.text('Vérifier'));
    await _dismissUnlocks(tester);
    expect(find.textContaining('Bravo'), findsOneWidget);
    expect(find.text('Les filles sont contentes.'), findsOneWidget);
  });

  testWidgets('sentence building rejects the wrong order', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _snapshot('phrases', 's7c1'),
      ),
    );
    for (final word in ['filles', 'Les', 'sont', 'contentes']) {
      await tester.tap(find.text(word).first);
      await tester.pump();
    }
    await tester.tap(find.text('Vérifier'));
    await _settle(tester);
    expect(find.textContaining('Pas tout à fait'), findsOneWidget);
  });

  testWidgets('phrases session finishes with a score over 10', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _snapshot('phrases', 's7c1'),
      ),
    );
    for (var exercise = 0; exercise < 10; exercise++) {
      for (final word in ['Les', 'filles', 'sont', 'contentes']) {
        await tester.tap(find.text(word).first);
        await tester.pump();
      }
      await tester.tap(find.text('Vérifier'));
      await _dismissUnlocks(tester);
      await _tapText(tester, exercise < 9 ? 'Phrase suivante' : 'Voir mon score');
    }
    expect(find.text('Bravo, tu as terminé!'), findsOneWidget);
    expect(find.text('10 bonnes réponses sur 10.'), findsOneWidget);
    expect(find.text('Questions : Phrases'), findsOneWidget);
    expect(find.text('Combattre'), findsOneWidget);
  });

  testWidgets('verb exercise accepts the right form', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => VerbScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _snapshot('verbes', 'v7c1'),
      ),
    );
    expect(find.text('Verbes, 1 sur 10'), findsOneWidget);
    await tester.tap(find.text('est allée'));
    await _dismissUnlocks(tester);
    expect(find.textContaining('Bravo'), findsOneWidget);
  });

  testWidgets('verb exercise rejects the wrong form', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => VerbScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _snapshot('verbes', 'v7c1'),
      ),
    );
    await tester.tap(find.text('a allée'));
    await _settle(tester);
    expect(find.textContaining('La bonne réponse est'), findsOneWidget);
  });

  testWidgets('dictation accepts an exact transcription', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => DictationScreen(
        profile: _profile,
        progress: progress,
        tts: TtsService(),
        sprites: sprites,
        resumeSnapshot: _snapshot('dictee', 'd7c1'),
      ),
    );
    expect(find.text('Dictée, 1 sur 10'), findsOneWidget);
    expect(find.text('Écouter la phrase'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'Je mange une pomme rouge dans la cuisine.',
    );
    await tester.pump();
    await tester.tap(find.text('Vérifier'));
    await _dismissUnlocks(tester);
    expect(find.text('Ta phrase, mot par mot.'), findsOneWidget);
  });

  testWidgets('writing round passes with two sentences and the target', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => WritingScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: SessionSnapshot(
          skill: 'ecriture',
          itemIds: List.filled(10, 'w7c3'),
          targets: List.filled(10, 'Utilise il faut et un infinitif'),
          index: 0,
          score: 0,
        ),
      ),
    );
    expect(find.text('Écriture, 1 sur 10'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField),
      'Il faut écouter en classe. Il faut aider les autres.',
    );
    await tester.pump();
    await tester.tap(find.text('Vérifier mon texte'));
    await _dismissUnlocks(tester);
    expect(find.textContaining('4 réussites sur 4'), findsOneWidget);
  });

  testWidgets('reading session answers ten questions and finishes', (tester) async {
    final passages = readingPassages
        .where((p) => p.grade == GradeLevel.seven && p.stream == FrenchStream.core)
        .toList();
    final questions = <Map<String, Object?>>[
      for (final passage in passages.take(2)) ...[
        for (var i = 0; i < passage.mcQuestions.length; i++)
          {'passageId': passage.id, 'mcIndex': i, 'shortIndex': null},
        for (var i = 0; i < passage.shortQuestions.length; i++)
          {'passageId': passage.id, 'mcIndex': null, 'shortIndex': i},
      ],
    ];
    await _pumpScreen(
      tester,
      (progress, sprites) => ReadingSessionScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: SessionSnapshot(
          skill: 'lecture',
          itemIds: [for (final q in questions) q['passageId'] as String],
          lectureQuestions: questions,
          index: 0,
          score: 0,
        ),
      ),
    );
    expect(find.text('Question 1 sur 10'), findsOneWidget);
    expect(find.text('Mon meilleur ami'), findsOneWidget);

    var questionNumber = 0;
    for (final passage in passages.take(2)) {
      for (final question in passage.mcQuestions) {
        questionNumber++;
        await _tapText(tester, question.options[question.answerIndex]);
        await _tapText(tester, 'Vérifier');
        await _dismissUnlocks(tester);
        expect(find.text('Bonne réponse!'), findsOneWidget);
        await _tapText(
          tester,
          questionNumber < 10 ? 'Question suivante' : 'Voir mon score',
        );
      }
      for (final question in passage.shortQuestions) {
        questionNumber++;
        await tester.enterText(
          find.byType(TextField).first,
          question.keywords.first,
        );
        await tester.pump();
        await _tapText(tester, 'Vérifier');
        await _dismissUnlocks(tester);
        expect(find.text('Bonne réponse!'), findsOneWidget);
        await _tapText(
          tester,
          questionNumber < 10 ? 'Question suivante' : 'Voir mon score',
        );
      }
    }
    expect(find.text('10 bonnes réponses sur 10.'), findsOneWidget);
    expect(find.text('Questions : Lecture'), findsOneWidget);
  });

  testWidgets('vocabulary quiz marks a correct word known', (tester) async {
    final word = vocabWords.firstWhere((w) => w.id == 'v_amitie');
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => VocabScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: SessionSnapshot(
          skill: 'vocabulaire',
          itemIds: List.filled(10, word.id),
          index: 0,
          score: 0,
          choiceSeed: 42,
        ),
      ),
    );
    expect(find.text('Vocabulaire, 1 sur 10'), findsOneWidget);
    expect(find.text(word.word), findsOneWidget);
    await _tapText(tester, word.definition);
    await _dismissUnlocks(tester);
    expect(find.textContaining('Bravo'), findsOneWidget);
    expect(env.progress.isKnown(word.id), isTrue);
    await _tapText(tester, 'Mot suivant');
    expect(find.text('Vocabulaire, 2 sur 10'), findsOneWidget);
  });

  testWidgets('vocabulary filters show the empty state when nothing is due', (tester) async {
    await _pumpHome(tester);
    await _tapTile(tester, 'Mes mots');

    expect(find.text("l'amitié"), findsOneWidget);
    await tester.tap(find.text('À revoir'));
    await _settle(tester);
    expect(find.textContaining('Aucun mot ici pour le moment'), findsOneWidget);
  });

  testWidgets('settings change the grade shown on home', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.byIcon(Icons.settings));
    await _settle(tester);

    await tester.tap(find.text('8e année'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    expect(find.textContaining('8e année'), findsOneWidget);
  });

  testWidgets('settings save the speech speed', (tester) async {
    await _pumpHome(tester);
    await tester.tap(find.byIcon(Icons.settings));
    await _settle(tester);

    expect(find.text('Vitesse de la voix'), findsOneWidget);
    expect(find.text('Lente'), findsOneWidget);
    await tester.tap(find.text('Normale'));
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('speechSpeed'), 'normal');
  });
}
