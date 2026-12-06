// Tests v1.3.0 : sessions de 10, reprise automatique,
// compétences du compagnon, art des sprites, petits écrans,
// et recommencer la progression.


import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/battle/battle_engine.dart';
import 'package:french_writing_tutor/battle/bosses.dart';
import 'package:french_writing_tutor/content/reading.dart';
import 'package:french_writing_tutor/content/verbs.dart';
import 'package:french_writing_tutor/content/vocabulary.dart';
import 'package:french_writing_tutor/main.dart';
import 'package:french_writing_tutor/models.dart';
import 'package:french_writing_tutor/practice_run.dart';
import 'package:french_writing_tutor/screens/battle.dart';
import 'package:french_writing_tutor/screens/collection.dart';
import 'package:french_writing_tutor/screens/companion_bar.dart';
import 'package:french_writing_tutor/screens/practice.dart';
import 'package:french_writing_tutor/screens/writing_reading.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:french_writing_tutor/session_snapshot.dart';
import 'package:french_writing_tutor/skill_help.dart';
import 'package:french_writing_tutor/sprites/sprite_data.dart';
import 'package:french_writing_tutor/sprites/sprite_service.dart';
import 'package:french_writing_tutor/sprites/sprite_widgets.dart';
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
  return (progress: progress, sprites: SpriteService(prefs, progress));
}

Future<({ProgressService progress, SpriteService sprites})> _pumpScreen(
  WidgetTester tester,
  Widget Function(ProgressService progress, SpriteService sprites) build, {
  Map<String, Object> values = const {},
  Size size = const Size(800, 2400),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final env = await _env(values);
  await tester.pumpWidget(
    MaterialApp(theme: buildGameTheme(), home: build(env.progress, env.sprites)),
  );
  await _settle(tester);
  return env;
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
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
  await _pumpFrames(tester);
}

Map<String, Object> _spriteValues({
  List<String> unlocked = const ['loup_ombre'],
  String? companion,
  int points = 0,
}) {
  return {
    'sprite_initialized': true,
    'sprite_unlocked': [for (final id in unlocked) '$id|2026-12-01'],
    'sprite_companion': ?companion,
    'sprite_skillPoints': points,
  };
}

SessionSnapshot _phrasesSnapshot({int index = 0, int score = 0}) {
  return SessionSnapshot(
    skill: 'phrases',
    itemIds: List.filled(10, 's7c1'),
    index: index,
    score: score,
  );
}

Future<void> _answerSentence(WidgetTester tester) async {
  for (final word in ['Les', 'filles', 'sont', 'contentes']) {
    await tester.tap(find.text(word).first);
    await tester.pump();
  }
  await tester.tap(find.text('Vérifier'));
  await _dismissUnlocks(tester);
}

void main() {
  group('run builder', () {
    test('builds exactly 10 with no immediate repeats', () {
      final run = buildRun([1, 2], random: Random(7));
      expect(run.length, 10);
      for (var i = 1; i < run.length; i++) {
        expect(run[i], isNot(run[i - 1]));
      }
    });

    test('small pools cycle and large pools stay unique', () {
      expect(buildRun([9], random: Random(1)), everyElement(9));
      final large = buildRun(List.generate(20, (i) => i), random: Random(3));
      expect(large.length, 10);
      expect(large.toSet().length, 10);
    });

    test('reading session groups passages to exactly 10', () {
      final passages = readingPassages
          .where((p) => p.grade == GradeLevel.seven && p.stream == FrenchStream.core)
          .toList();
      final session = buildReadingSession(
        passages,
        startWith: passages.first,
        random: Random(5),
      );
      expect(session.length, 10);
      expect(session.take(5).every((q) => q.passage.id == passages.first.id), isTrue);
      expect(session.skip(5).every((q) => q.passage.id == passages[1].id), isTrue);
      expect(session[0].isMc, isTrue);
      expect(session[3].isMc, isFalse);
      expect(readingFullSetIncluded(session, passages.first), isTrue);
    });

    test('vocab pool prefers introduced unknown words', () async {
      final env = await _env({});
      await env.progress.markIntroduced(['v_amitie', 'v_fidele']);
      await env.progress.markKnown('v_fidele');
      final words = vocabWords
          .where((w) => w.grade == GradeLevel.seven && w.stream == FrenchStream.core)
          .toList();
      var pool = vocabQuizPool(
        words,
        introducedIds: env.progress.introducedWordIds,
        knownIds: env.progress.knownWordIds,
      );
      expect(pool.map((w) => w.id), ['v_amitie']);
      await env.progress.markKnown('v_amitie');
      pool = vocabQuizPool(
        words,
        introducedIds: env.progress.introducedWordIds,
        knownIds: env.progress.knownWordIds,
      );
      expect(pool.map((w) => w.id), ['v_amitie', 'v_fidele']);

      final word = words.firstWhere((w) => w.id == 'v_amitie');
      final choices = vocabDefinitionChoices(word, words, random: Random(2));
      expect(choices.length, 4);
      expect(choices.toSet().length, 4);
      expect(choices, contains(word.definition));
    });
  });

  group('snapshots', () {
    test('session and battle snapshots round trip', () async {
      final env = await _env({});
      final store = SnapshotStore(env.progress.prefs);
      await store.saveSession(_phrasesSnapshot(index: 3, score: 2));
      final session = store.loadSession();
      expect(session?.skill, 'phrases');
      expect(session?.index, 3);
      expect(session?.score, 2);
      expect(lastSavedAt(env.progress.prefs), isNotNull);

      final sprite = spriteById('loup_ombre');
      await store.saveBattle(
        BattleSnapshot(
          wins: 1,
          bossTier: 2,
          bossMaxHp: 500,
          bossAttack: 20,
          bossSpriteId: bossSprites.first.id,
          earningSkillKey: 'verbes',
          partyIds: [sprite.id],
          partyHp: [42],
          activeIndex: 0,
          bossHp: 123,
          rounds: 2,
          correctStreak: 1,
          shieldCharges: const {'0': 1},
          cursors: const {'verbes': 2},
        ),
      );
      final battle = store.loadBattle();
      expect(battle?.bossHp, 123);
      expect(battle?.partyHp, [42]);
      expect(battle?.rounds, 2);
      expect(battle?.shieldCharges, {'0': 1});
    });

    test('corrupt snapshots fall back without crashing', () async {
      final env = await _env({
        sessionSnapshotKey: '{pas json',
        battleSnapshotKey: '[1,2',
      });
      final store = SnapshotStore(env.progress.prefs);
      expect(store.loadSession(), isNull);
      expect(store.loadBattle(), isNull);
      expect(env.progress.prefs.getString(sessionSnapshotKey), isNull);
      expect(env.progress.prefs.getString(battleSnapshotKey), isNull);
    });

    test('auto save updates last saved and snapshot index', () async {
      final env = await _env({});
      final store = SnapshotStore(env.progress.prefs);
      await store.saveSession(_phrasesSnapshot(index: 2, score: 1));
      final firstSaved = lastSavedAt(env.progress.prefs);
      await Future<void>.delayed(const Duration(milliseconds: 2));
      await store.saveSession(_phrasesSnapshot(index: 3, score: 2));
      expect(store.loadSession()?.index, 3);
      expect(lastSavedAt(env.progress.prefs), isNotNull);
      expect(lastSavedAt(env.progress.prefs), isNot(firstSaved));
    });
  });

  group('walkthrough safety', () {
    test('verb walkthroughs guide without stating the answer', () {
      final items = verbItems
          .where((i) => i.grade == GradeLevel.seven && i.stream == FrenchStream.core);
      for (final item in items) {
        final text = verbesWalkthrough(item).allText.toLowerCase();
        expect(
          text.contains(item.answer.toLowerCase()),
          isFalse,
          reason: item.id,
        );
      }
    });
  });

  testWidgets('phrases resume starts at exercise 4 with score intact', (tester) async {
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(index: 3, score: 2),
      ),
    );
    expect(find.text('Phrases, 4 sur 10'), findsOneWidget);
    await _answerSentence(tester);
    await _tapText(tester, 'Phrase suivante');
    expect(find.text('Phrases, 5 sur 10'), findsOneWidget);
    final saved = SnapshotStore(env.progress.prefs).loadSession();
    expect(saved?.index, 4);
    expect(saved?.score, 3);
  });

  testWidgets('boundary restore presents the exercise unchecked', (tester) async {
    await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(index: 2, score: 1),
      ),
    );
    expect(find.text('Phrases, 3 sur 10'), findsOneWidget);
    expect(find.text('Ta phrase va apparaître ici.'), findsOneWidget);
    expect(find.textContaining('Bravo'), findsNothing);
    expect(find.textContaining('Pas tout à fait'), findsNothing);
  });

  testWidgets('lecture resume restores the saved question', (tester) async {
    final passage = readingPassages.firstWhere(
      (p) => p.grade == GradeLevel.seven && p.stream == FrenchStream.core,
    );
    final questions = <Map<String, Object?>>[
      for (var i = 0; i < passage.mcQuestions.length; i++)
        {'passageId': passage.id, 'mcIndex': i, 'shortIndex': null},
      for (var i = 0; i < passage.shortQuestions.length; i++)
        {'passageId': passage.id, 'mcIndex': null, 'shortIndex': i},
      for (var i = 0; i < 5; i++)
        {'passageId': passage.id, 'mcIndex': i % 3, 'shortIndex': null},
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
          index: 3,
          score: 2,
        ),
      ),
    );
    expect(find.text('Question 4 sur 10'), findsOneWidget);
    expect(find.text(passage.title), findsOneWidget);
    expect(find.text(passage.shortQuestions[0].question), findsOneWidget);
  });

  testWidgets('battle resume restores PV and can finish', (tester) async {
    final sprite = spriteById('loup_ombre');
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => BattleScreen(
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        skillOrder: const [BattleSkill.verbes],
        resumeSnapshot: BattleSnapshot(
          wins: 0,
          bossTier: 1,
          bossMaxHp: 500,
          bossAttack: 20,
          bossSpriteId: bossSprites.first.id,
          earningSkillKey: 'verbes',
          partyIds: [sprite.id],
          partyHp: [77],
          activeIndex: 0,
          bossHp: playerDamage(sprite.force),
          rounds: 2,
          correctStreak: 0,
          cursors: const {'verbes': 2},
        ),
      ),
      values: _spriteValues(unlocked: [sprite.id], companion: sprite.id),
    );
    expect(find.text('Manche 3 • Verbes'), findsOneWidget);
    expect(find.text('PV 77 / ${playerMaxHp(sprite.pv)}'), findsOneWidget);
    expect(find.text('PV ${playerDamage(sprite.force)} / 500'), findsOneWidget);

    final item = verbItems
        .where((i) => i.grade == GradeLevel.seven && i.stream == FrenchStream.core)
        .firstWhere((i) => find.text(i.sentenceWithBlank).evaluate().isNotEmpty);
    await tester.tap(find.widgetWithText(FilledButton, item.answer));
    await _pumpFrames(tester);
    final skip = find.text(battleSkip);
    if (skip.evaluate().isNotEmpty) await tester.tap(skip.first);
    await _pumpFrames(tester);
    await _tapText(tester, battleSeeResult);
    final faintSkip = find.text(battleSkip);
    if (faintSkip.evaluate().isNotEmpty) await tester.tap(faintSkip.first);
    await _pumpFrames(tester);
    expect(find.text(battleVictoryTitle), findsOneWidget);
    expect(env.sprites.battleWins, 1);
  });

  testWidgets('home shows companion, points, streak, and resume card', (tester) async {
    final sprite = spriteById('loup_ombre');
    await _pumpScreen(
      tester,
      (progress, sprites) => FrenchTutorApp(progress: progress, sprites: sprites),
      values: {
        ..._spriteValues(unlocked: [sprite.id], companion: sprite.id, points: 3),
        sessionSnapshotKey: jsonEncode(_phrasesSnapshot(index: 3, score: 2).toJson()),
      },
    );
    expect(find.text(sprite.name), findsWidgets);
    expect(find.byType(PointsMeter), findsWidgets);
    expect(find.byType(StreakMeter), findsWidgets);
    expect(find.text('Continuer'), findsOneWidget);
    expect(find.textContaining('Question 4 sur 10'), findsWidgets);
  });

  testWidgets('practice swap is allowed at start and persists companion', (tester) async {
    final loup = spriteById('loup_ombre');
    final corbeau = spriteById('corbeau_nuit');
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(),
      ),
      values: _spriteValues(
        unlocked: [loup.id, corbeau.id],
        companion: loup.id,
        points: 5,
      ),
    );
    expect(find.text(skillButtonLabel(loup)), findsOneWidget);
    await _tapText(tester, companionSwapLabel);
    expect(find.text(companionPickTitle), findsOneWidget);
    await tester.tap(find.text('${corbeau.name} • Commun').last);
    await _pumpFrames(tester);
    expect(env.sprites.companionId, corbeau.id);
    expect(find.text(skillButtonLabel(corbeau)), findsOneWidget);
  });

  testWidgets('practice swap is blocked after touching an unchecked exercise', (tester) async {
    final loup = spriteById('loup_ombre');
    final corbeau = spriteById('corbeau_nuit');
    await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(),
      ),
      values: _spriteValues(
        unlocked: [loup.id, corbeau.id],
        companion: loup.id,
        points: 5,
      ),
    );
    await tester.tap(find.text('Les').first);
    await tester.pump();
    final swapButton = find.widgetWithText(OutlinedButton, companionSwapLabel);
    final button = tester.widget<OutlinedButton>(swapButton);
    expect(button.onPressed, isNull);
  });

  testWidgets('practice extra attempt gives one more try before recording', (tester) async {
    final loup = spriteById('loup_ombre');
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(),
      ),
      values: _spriteValues(unlocked: [loup.id], companion: loup.id, points: 5),
    );
    await _tapText(tester, skillButtonLabel(loup));
    expect(env.sprites.skillPoints, 4);
    for (final word in ['filles', 'Les', 'sont', 'contentes']) {
      await tester.tap(find.text(word).first);
      await tester.pump();
    }
    await tester.tap(find.text('Vérifier'));
    await _pumpFrames(tester);
    expect(find.text('Deuxième chance ! Essaie encore.'), findsOneWidget);
    expect(env.progress.totalFor('phrases'), 0);
    await _tapText(tester, 'Essayer encore');
    await _answerSentence(tester);
    expect(env.progress.totalFor('phrases'), 1);
    expect(env.progress.correctFor('phrases'), 1);
  });

  testWidgets('practice hint places the first word', (tester) async {
    final corbeau = spriteById('corbeau_nuit');
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(),
      ),
      values: _spriteValues(
        unlocked: [corbeau.id],
        companion: corbeau.id,
        points: 5,
      ),
    );
    await _tapText(tester, skillButtonLabel(corbeau));
    expect(env.sprites.skillPoints, 4);
    final placed = find.byWidgetPredicate((widget) {
      if (widget is! ActionChip) return false;
      final label = widget.label;
      return label is Text && label.data == 'Les' && widget.onPressed == null;
    });
    expect(placed, findsOneWidget);
  });

  testWidgets('every sprite and boss renders in animation states', (tester) async {
    final sprites = [...spriteCatalog, ...bossSprites];
    for (final sprite in sprites) {
      for (final state in SpriteAnimState.values) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SpriteAnimView(
                  sprite: sprite,
                  size: 120,
                  state: state,
                  animKey: 1,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull, reason: '${sprite.id} $state');
      }
    }
    expect(SpriteAnimState.values, containsAll(<SpriteAnimState>[
      SpriteAnimState.idle,
      SpriteAnimState.attack,
      SpriteAnimState.hurt,
      SpriteAnimState.faint,
      SpriteAnimState.victory,
    ]));
  });

  testWidgets('key screens render at a small phone size without overflow', (tester) async {
    const small = Size(360, 640);
    await _pumpScreen(
      tester,
      (progress, sprites) => FrenchTutorApp(progress: progress, sprites: sprites),
      values: _spriteValues(points: 3),
      size: small,
    );
    expect(tester.takeException(), isNull);

    await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(),
      ),
      values: _spriteValues(points: 3),
      size: small,
    );
    expect(tester.takeException(), isNull);

    await _pumpScreen(
      tester,
      (progress, sprites) => BattleScreen(
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        skillOrder: const [BattleSkill.verbes],
      ),
      values: {
        ..._spriteValues(points: 3),
        'sprite_battleSince': 10,
      },
      size: small,
    );
    expect(tester.takeException(), isNull);

    await _pumpScreen(
      tester,
      (progress, sprites) => CollectionScreen(
        sprites: sprites,
        progress: progress,
        tts: TtsService(),
      ),
      values: _spriteValues(points: 3),
      size: small,
    );
    expect(tester.takeException(), isNull);

    await _pumpScreen(
      tester,
      (progress, sprites) => ReadingListScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
      ),
      values: _spriteValues(points: 3),
      size: small,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('restart requires RECOMMENCER and cancel keeps progress', (tester) async {
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => FrenchTutorApp(progress: progress, sprites: sprites),
      values: {
        ..._spriteValues(points: 4),
        'speechSpeed': 'normal',
        'sprite_battleWins': 2,
      },
    );
    await tester.tap(find.byIcon(Icons.settings));
    await _settle(tester);
    final restartButton = find.widgetWithText(
      OutlinedButton,
      'Recommencer la progression',
    );
    await tester.ensureVisible(restartButton);
    await tester.tap(restartButton);
    await _settle(tester);
    expect(find.text('Recommencer la progression ?'), findsOneWidget);

    final confirm = find.widgetWithText(FilledButton, 'Recommencer la progression');
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.tap(find.text('Annuler'));
    await _settle(tester);
    expect(env.sprites.unlockedCount, 1);
    expect(env.sprites.skillPoints, 4);

    await tester.ensureVisible(restartButton);
    await tester.tap(restartButton);
    await _settle(tester);
    await tester.enterText(find.byType(TextField).last, 'RECOMMENCER');
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await _settle(tester);

    expect(env.sprites.unlockedCount, 0);
    expect(env.sprites.skillPoints, 0);
    expect(env.sprites.battleWins, 0);
    expect(env.progress.profile.grade, GradeLevel.seven);
    expect(env.progress.profile.stream, FrenchStream.core);
    expect(env.progress.prefs.getString('speechSpeed'), 'normal');
    expect(find.text('Bonjour, Jeremiah!'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings));
    await _settle(tester);
    expect(find.textContaining('Progression enregistrée'), findsWidgets);
  });

  testWidgets('fresh start after restart earns the first sprite', (tester) async {
    final env = await _pumpScreen(
      tester,
      (progress, sprites) => SentenceScreen(
        profile: _profile,
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        resumeSnapshot: _phrasesSnapshot(),
      ),
      values: _spriteValues(points: 4),
    );
    await env.sprites.restartProgress();
    await _settle(tester);
    expect(env.sprites.unlockedCount, 0);
    await _answerSentence(tester);
    expect(env.sprites.isUnlocked('loup_ombre'), isTrue);
  });
}
