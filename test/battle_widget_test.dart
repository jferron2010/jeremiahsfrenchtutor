// Tests widget des combats de boss : l'écran de choix s'affiche,
// une bonne réponse réduit les PV du boss, une mauvaise réponse
// réduit les PV du sprite, une victoire complète atteint l'écran
// de victoire et enregistre la récompense, une défaite complète
// atteint l'écran de défaite sans rien enlever, la rotation des
// habiletés avance, et chaque habileté joue une manche. La
// collection offre le combat quand il est prêt.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/battle/battle_engine.dart';
import 'package:french_writing_tutor/content/dictation.dart';
import 'package:french_writing_tutor/content/reading.dart';
import 'package:french_writing_tutor/content/sentences.dart';
import 'package:french_writing_tutor/content/verbs.dart';
import 'package:french_writing_tutor/content/vocabulary.dart';
import 'package:french_writing_tutor/content/writing.dart';
import 'package:french_writing_tutor/feedback.dart';
import 'package:french_writing_tutor/models.dart';
import 'package:french_writing_tutor/screens/battle.dart';
import 'package:french_writing_tutor/screens/collection.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:french_writing_tutor/sprites/sprite_data.dart';
import 'package:french_writing_tutor/sprites/sprite_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Le sprite Commun avec la plus grande Force, pour des dégâts
/// prévisibles.
SpriteDef _fighter() {
  final commons = spriteCatalog.where((s) => s.rarity == Rarity.commun);
  return commons.reduce((a, b) => a.force >= b.force ? a : b);
}

List<T> _forProfile<T>(
  List<T> items,
  GradeLevel Function(T) gradeOf,
  FrenchStream Function(T) streamOf,
) =>
    items
        .where((i) =>
            gradeOf(i) == GradeLevel.seven && streamOf(i) == FrenchStream.core)
        .toList();

Future<({ProgressService progress, SpriteService sprites})> _pumpBattle(
  WidgetTester tester, {
  required List<BattleSkill> skillOrder,
  int battleSince = 10,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({
    'hasProfile': true,
    'name': 'Jeremiah',
    'grade': 7,
    'stream': 'core',
    'sprite_initialized': true,
    'sprite_unlocked': ['${_fighter().id}|2026-12-01'],
    'sprite_battleSince': battleSince,
  });
  final prefs = await SharedPreferences.getInstance();
  final progress = ProgressService(prefs);
  final sprites = SpriteService(prefs, progress);
  await tester.pumpWidget(
    MaterialApp(
      home: BattleScreen(
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        skillOrder: skillOrder,
      ),
    ),
  );
  await _pumpFrames(tester);
  return (progress: progress, sprites: sprites);
}

/// Pompe les images à la main : les animations de sprites se
/// répètent sans fin, donc pumpAndSettle ne finirait jamais.
Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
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

Future<void> _tapOption(WidgetTester tester, String option) async {
  final finder = find.widgetWithText(FilledButton, option);
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(finder);
  await _pumpFrames(tester);
}

Future<void> _startBattle(WidgetTester tester) => _tapText(tester, battleStart);

void main() {
  testWidgets('pick screen renders boss and fighter choices', (tester) async {
    await _pumpBattle(tester, skillOrder: [BattleSkill.verbes]);
    expect(find.text('Boss 1 : Chien de ferraille'), findsOneWidget);
    expect(find.text(battlePickTitle), findsOneWidget);
    expect(find.text('${_fighter().name} • Commun'), findsOneWidget);
    expect(find.text(battleStart), findsOneWidget);
  });

  testWidgets('a correct verb answer reduces enemy HP, a wrong one player HP',
      (tester) async {
    await _pumpBattle(tester, skillOrder: [BattleSkill.verbes]);
    final fighter = _fighter();
    final items = _forProfile(verbItems, (i) => i.grade, (i) => i.stream);
    await _startBattle(tester);

    expect(find.text('PV 60 / 60'), findsOneWidget);
    expect(
      find.text('PV ${playerMaxHp(fighter.pv)} / ${playerMaxHp(fighter.pv)}'),
      findsOneWidget,
    );

    await _tapOption(tester, items[0].answer);
    final enemyHp = 60 - playerDamage(fighter.force);
    expect(find.text('PV $enemyHp / 60'), findsOneWidget);
    expect(find.textContaining('dégâts'), findsWidgets);

    await _tapText(tester, battleNextRound);
    final wrong = items[1].options.firstWhere((o) => o != items[1].answer);
    await _tapOption(tester, wrong);
    final playerHp =
        playerMaxHp(fighter.pv) - enemyDamage(12, fighter.defense);
    expect(
      find.text('PV $playerHp / ${playerMaxHp(fighter.pv)}'),
      findsOneWidget,
    );
  });

  testWidgets('winning reaches victory and records the reward',
      (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.verbes]);
    final items = _forProfile(verbItems, (i) => i.grade, (i) => i.stream);
    await _startBattle(tester);

    // Dégâts 12, 12, attaque spéciale 28, puis 12 : le Boss 1
    // tombe à la quatrième bonne réponse.
    for (var round = 0; round < 4; round++) {
      await _tapOption(tester, items[round % items.length].answer);
      if (round < 3) await _tapText(tester, battleNextRound);
    }
    expect(find.text(battleSeeResult), findsOneWidget);
    await _tapText(tester, battleSeeResult);

    expect(find.text(battleVictoryTitle), findsOneWidget);
    expect(find.text(battleVictoryCredit), findsOneWidget);
    expect(env.sprites.battleWins, 1);
    expect(env.sprites.stats.correctAnswers, 9);
    expect(env.sprites.battleCorrectSince, 0);
  });

  testWidgets('losing reaches defeat and takes nothing away',
      (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.verbes]);
    final items = _forProfile(verbItems, (i) => i.grade, (i) => i.stream);
    await _startBattle(tester);

    for (var round = 0; round < 16; round++) {
      final item = items[round % items.length];
      final wrong = item.options.firstWhere((o) => o != item.answer);
      await _tapOption(tester, wrong);
      if (find.text(battleSeeResult).evaluate().isNotEmpty) break;
      await _tapText(tester, battleNextRound);
    }
    expect(find.text(battleSeeResult), findsOneWidget);
    await _tapText(tester, battleSeeResult);

    expect(find.text(battleDefeatTitle), findsOneWidget);
    expect(find.text(battleDefeatNote), findsOneWidget);
    expect(env.sprites.battleWins, 0);
    expect(env.sprites.battleThreshold, 5);
    expect(env.sprites.unlockedCount, 1, reason: 'le sprite combattant reste');
  });

  testWidgets('rotation moves from phrases to verbes', (tester) async {
    await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.phrases, BattleSkill.verbes],
    );
    final items = _forProfile(sentenceItems, (i) => i.grade, (i) => i.stream);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Phrases'), findsOneWidget);

    final words =
        items[0].correct.replaceAll(RegExp(r'[.!?]$'), '').split(' ');
    for (final word in words) {
      final chip = find.widgetWithText(ActionChip, word).first;
      await tester.scrollUntilVisible(
        chip,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(chip);
      await tester.pump();
    }
    await _tapText(tester, battleVerify);
    expect(find.text('PV 48 / 60'), findsOneWidget);

    await _tapText(tester, battleNextRound);
    expect(find.text('Manche 2 • Verbes'), findsOneWidget);
  });

  testWidgets('a dictation round plays and scores clean text', (tester) async {
    await _pumpBattle(tester, skillOrder: [BattleSkill.dictee]);
    final items = _forProfile(dictationItems, (i) => i.grade, (i) => i.stream);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Dictée'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, items[0].text);
    await _pumpFrames(tester);
    await _tapText(tester, battleVerify);
    expect(find.text('PV 48 / 60'), findsOneWidget);
  });

  testWidgets('a reading round plays one multiple choice question',
      (tester) async {
    await _pumpBattle(tester, skillOrder: [BattleSkill.lecture]);
    final passages =
        _forProfile(readingPassages, (p) => p.grade, (p) => p.stream);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Lecture'), findsOneWidget);
    expect(find.text(passages[0].title), findsOneWidget);

    final question = passages[0].mcQuestions[0];
    await _tapText(tester, question.options[question.answerIndex]);
    await _tapText(tester, battleVerify);
    expect(find.text('PV 48 / 60'), findsOneWidget);
  });

  testWidgets('a vocabulary round marks the word known when correct',
      (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.vocabulaire]);
    final words = _forProfile(vocabWords, (w) => w.grade, (w) => w.stream);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Vocabulaire'), findsOneWidget);
    expect(find.text(words[0].word), findsOneWidget);

    await _tapOption(tester, words[0].definition);
    expect(find.text('PV 48 / 60'), findsOneWidget);
    expect(env.progress.isKnown(words[0].id), isTrue);
  });

  testWidgets('a writing round accepts a sentence meeting the goal',
      (tester) async {
    await _pumpBattle(tester, skillOrder: [BattleSkill.ecriture]);
    final prompts = _forProfile(writingPrompts, (p) => p.grade, (p) => p.stream)
        .where((p) => p.targets.any((t) => checkTarget(t, '', '') != null))
        .toList();
    final target = prompts[0]
        .targets
        .firstWhere((t) => checkTarget(t, '', '') != null);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Écriture'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField).first,
      _sentenceForTarget(target),
    );
    await _pumpFrames(tester);
    await _tapText(tester, battleVerify);
    expect(find.text('PV 48 / 60'), findsOneWidget);
  });

  testWidgets('collection offers the battle when one is ready',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'hasProfile': true,
      'name': 'Jeremiah',
      'grade': 7,
      'stream': 'core',
      'sprite_initialized': true,
      'sprite_unlocked': ['${_fighter().id}|2026-12-01'],
      'sprite_battleSince': 10,
    });
    final prefs = await SharedPreferences.getInstance();
    final progress = ProgressService(prefs);
    final sprites = SpriteService(prefs, progress);
    await tester.pumpWidget(
      MaterialApp(
        home: CollectionScreen(
          sprites: sprites,
          progress: progress,
          tts: TtsService(),
        ),
      ),
    );
    await _pumpFrames(tester);
    expect(find.text(battleCardTitle), findsOneWidget);
    expect(find.textContaining('Le boss 1 est prêt'), findsOneWidget);
    expect(find.text(battleCardButton), findsOneWidget);

    await _tapText(tester, battleCardButton);
    expect(find.text(battlePickTitle), findsOneWidget);
  });

  testWidgets('collection shows battle progress when not ready',
      (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'hasProfile': true,
      'name': 'Jeremiah',
      'grade': 7,
      'stream': 'core',
      'sprite_initialized': true,
      'sprite_unlocked': ['${_fighter().id}|2026-12-01'],
      'sprite_battleSince': 3,
    });
    final prefs = await SharedPreferences.getInstance();
    final progress = ProgressService(prefs);
    final sprites = SpriteService(prefs, progress);
    await tester.pumpWidget(
      MaterialApp(
        home: CollectionScreen(
          sprites: sprites,
          progress: progress,
          tts: TtsService(),
        ),
      ),
    );
    await _pumpFrames(tester);
    expect(
      find.textContaining('Réponds encore à 7 questions correctement'),
      findsOneWidget,
    );
    expect(find.text(battleCardButton), findsNothing);
  });
}

/// Une phrase qui réussit le but, selon le mot clé que
/// checkTarget reconnaît, dans le même ordre que checkTarget.
String _sentenceForTarget(String target) {
  final t = target.toLowerCase();
  if (t.contains('passé composé')) return "Hier, j'ai joué dehors avec mon ami.";
  if (t.contains('imparfait')) return "Quand j'étais petit, je jouais dehors.";
  if (t.contains('conditionnel')) return 'Je voudrais jouer dehors demain.';
  if (t.contains('futur')) return 'Demain, je jouerai dehors avec mon ami.';
  if (t.contains('superlatif')) return "C'est le plus beau jour de ma vie.";
  if (t.contains("d'abord")) return "D'abord, je mange mon déjeuner.";
  if (t.contains('ensuite')) return "Ensuite, je vais à l'école.";
  if (t.contains('enfin')) return 'Enfin, je rentre à la maison.';
  if (t.contains('tu devrais')) return 'Tu devrais étudier ce soir.';
  if (t.contains('il faut')) return 'Il faut étudier ce soir.';
  if (t.contains('je pense que')) return 'Je pense que ce film est bon.';
  if (t.contains('selon moi')) return 'Selon moi, ce film est bon.';
  if (t.contains('parce que')) {
    return 'Je suis content parce que je joue dehors.';
  }
  if (t.contains('plus-que-parfait')) {
    return "J'avais fini mes devoirs avant le souper.";
  }
  if (t.contains('discours rapporté')) return 'Il dit que le film est bon.';
  throw StateError('no test sentence for target: $target');
}
