// Tests widget des combats de boss : choix d'équipe, intro
// versus, animations avec Passer, habileté qui gagne le combat,
// compétences payées en points, changements de sprite, victoire,
// défaite, reprise, et la carte de collection.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/battle/battle_engine.dart';
import 'package:french_writing_tutor/battle/bosses.dart';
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
import 'package:french_writing_tutor/screens/companion_bar.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:french_writing_tutor/session_snapshot.dart';
import 'package:french_writing_tutor/sprites/sprite_data.dart';
import 'package:french_writing_tutor/sprites/sprite_service.dart';
import 'package:french_writing_tutor/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  List<BattleSkill>? skillOrder,
  int battleSince = 10,
  List<String>? unlockedIds,
  String? companionId,
  int? skillPoints,
  String? earningSkill,
  BattleSnapshot? resumeSnapshot,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final ids = unlockedIds ?? [_fighter().id];
  SharedPreferences.setMockInitialValues({
    'hasProfile': true,
    'name': 'Jeremiah',
    'grade': 7,
    'stream': 'core',
    'sprite_initialized': true,
    'sprite_unlocked': [for (final id in ids) '$id|2026-12-01'],
    'sprite_battleSince': battleSince,
    'sprite_companion': ?companionId,
    'sprite_skillPoints': ?skillPoints,
    'sprite_battleEarningSkill': ?earningSkill,
    'sprite_lastSkill': ?earningSkill,
  });
  final prefs = await SharedPreferences.getInstance();
  final progress = ProgressService(prefs);
  final sprites = SpriteService(prefs, progress);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildGameTheme(),
      home: BattleScreen(
        progress: progress,
        sprites: sprites,
        tts: TtsService(),
        skillOrder: skillOrder,
        resumeSnapshot: resumeSnapshot,
      ),
    ),
  );
  await _pumpFrames(tester);
  return (progress: progress, sprites: sprites);
}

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

Future<void> _skipIfPresent(WidgetTester tester) async {
  final skip = find.text(battleSkip);
  if (skip.evaluate().isNotEmpty) {
    await tester.tap(skip.first);
    await _pumpFrames(tester);
  }
}

Future<void> _startBattle(WidgetTester tester) async {
  await _tapText(tester, battleStart);
  expect(find.text('VS'), findsOneWidget);
  expect(find.text(battleSkip), findsOneWidget);
  await _skipIfPresent(tester);
}

Future<void> _settleAttack(WidgetTester tester) async {
  await _skipIfPresent(tester);
  await tester.pump(const Duration(milliseconds: 1300));
  await _pumpFrames(tester);
}

Future<void> _tapSeeResult(WidgetTester tester) async {
  await _tapText(tester, battleSeeResult);
  await _skipIfPresent(tester);
  await tester.pump(const Duration(milliseconds: 1100));
  await _pumpFrames(tester);
}

VerbItem _visibleVerbItem(WidgetTester tester) {
  final items = _forProfile(verbItems, (i) => i.grade, (i) => i.stream);
  for (final item in items) {
    if (find.text(item.sentenceWithBlank).evaluate().isNotEmpty) return item;
  }
  throw StateError('no visible verb item');
}

Future<VerbItem> _answerVerb(WidgetTester tester, {required bool correct}) async {
  final item = _visibleVerbItem(tester);
  final option = correct
      ? item.answer
      : item.options.firstWhere((o) => o != item.answer);
  await _tapOption(tester, option);
  return item;
}

String _hp(int hp, int maxHp) => 'PV $hp / $maxHp';

BattleSnapshot _snapshot({
  required SpriteDef sprite,
  required int bossHp,
  required int partyHp,
  int bossMaxHp = 500,
  int bossAttack = 20,
  List<SpriteDef>? party,
  List<int>? partyHps,
  int activeIndex = 0,
  int rounds = 0,
}) {
  final partySprites = party ?? [sprite];
  return BattleSnapshot(
    wins: 0,
    bossTier: 1,
    bossMaxHp: bossMaxHp,
    bossAttack: bossAttack,
    bossSpriteId: bossSprites.first.id,
    earningSkillKey: 'verbes',
    partyIds: [for (final s in partySprites) s.id],
    partyHp: partyHps ?? [partyHp],
    activeIndex: activeIndex,
    bossHp: bossHp,
    rounds: rounds,
    correctStreak: 0,
    cursors: const {'verbes': 0},
  );
}

void main() {
  testWidgets('pick screen renders boss, party, verdicts, and meters', (tester) async {
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      unlockedIds: [_fighter().id, 'loup_ombre'],
      skillPoints: 3,
    );
    expect(find.text(battleBossLine(env.sprites.nextBoss)), findsOneWidget);
    expect(find.text(battlePickTitle), findsOneWidget);
    expect(find.text('${_fighter().name} • Commun'), findsOneWidget);
    expect(find.text(battleStart), findsOneWidget);
    expect(find.byType(PointsMeter), findsWidgets);
    expect(find.byType(StreakMeter), findsWidgets);
    expect(
      find.text(battleVerdictFavorite).evaluate().isNotEmpty ||
          find.text(battleVerdictEven).evaluate().isNotEmpty ||
          find.text(battleVerdictUnderdog).evaluate().isNotEmpty,
      isTrue,
    );
  });

  testWidgets('versus intro renders and Passer reaches the fight', (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.verbes]);
    await _tapText(tester, battleStart);
    expect(find.text('VS'), findsOneWidget);
    expect(find.textContaining(env.sprites.nextBoss.name), findsWidgets);
    expect(find.text(battleSkip), findsOneWidget);
    await _skipIfPresent(tester);
    expect(find.text('Manche 1 • Verbes'), findsOneWidget);
  });

  testWidgets('a correct verb answer reduces enemy HP, a wrong one player HP',
      (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.verbes]);
    final fighter = _fighter();
    final boss = env.sprites.nextBoss;
    await _startBattle(tester);

    expect(find.text(_hp(boss.maxHp, boss.maxHp)), findsOneWidget);
    expect(
      find.text(_hp(playerMaxHp(fighter.pv), playerMaxHp(fighter.pv))),
      findsOneWidget,
    );

    await _answerVerb(tester, correct: true);
    await _settleAttack(tester);
    final enemyHp = boss.maxHp - playerDamage(fighter.force);
    expect(find.text(_hp(enemyHp, boss.maxHp)), findsOneWidget);
    expect(find.textContaining('dégâts'), findsWidgets);

    await _tapText(tester, battleNextRound);
    await _answerVerb(tester, correct: false);
    await _settleAttack(tester);
    final playerHp =
        playerMaxHp(fighter.pv) - enemyDamage(boss.attack, fighter.defense);
    expect(find.text(_hp(playerHp, playerMaxHp(fighter.pv))), findsOneWidget);
  });

  testWidgets('winning reaches victory and records the reward', (tester) async {
    final fighter = _fighter();
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      resumeSnapshot: _snapshot(
        sprite: fighter,
        bossHp: playerDamage(fighter.force),
        partyHp: playerMaxHp(fighter.pv),
      ),
    );
    expect(find.text('Manche 1 • Verbes'), findsOneWidget);
    await _answerVerb(tester, correct: true);
    await _settleAttack(tester);
    expect(find.text(battleSeeResult), findsOneWidget);
    await _tapSeeResult(tester);

    expect(find.text(battleVictoryTitle), findsOneWidget);
    expect(find.text(battleVictoryCredit), findsOneWidget);
    expect(env.sprites.battleWins, 1);
    expect(env.sprites.stats.correctAnswers, 6);
    expect(env.sprites.battleCorrectSince, 0);
    expect(env.progress.prefs.getString(battleSnapshotKey), isNull);
  });

  testWidgets('losing reaches defeat and takes nothing away', (tester) async {
    final fighter = _fighter();
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      resumeSnapshot: _snapshot(sprite: fighter, bossHp: 500, partyHp: 1),
    );
    await _answerVerb(tester, correct: false);
    await _settleAttack(tester);
    expect(find.text(battleSeeResult), findsOneWidget);
    await _tapSeeResult(tester);

    expect(find.text(battleDefeatTitle), findsOneWidget);
    expect(find.text(battleDefeatNote), findsOneWidget);
    expect(env.sprites.battleWins, 0);
    expect(env.sprites.battleThreshold, 5);
    expect(env.sprites.unlockedCount, 1);
    expect(env.progress.prefs.getString(battleSnapshotKey), isNull);
  });

  testWidgets('earning skill sources every round', (tester) async {
    await _pumpBattle(tester, earningSkill: 'verbes');
    expect(find.text('Questions : Verbes'), findsOneWidget);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Verbes'), findsOneWidget);
    await _answerVerb(tester, correct: true);
    await _settleAttack(tester);
    await _tapText(tester, battleNextRound);
    expect(find.text('Manche 2 • Verbes'), findsOneWidget);
    await _answerVerb(tester, correct: false);
    await _settleAttack(tester);
    await _tapText(tester, battleNextRound);
    expect(find.text('Manche 3 • Verbes'), findsOneWidget);
  });

  testWidgets('skillOrder seam still rotates rounds', (tester) async {
    final env = await _pumpBattle(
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
    await _settleAttack(tester);
    final boss = env.sprites.nextBoss;
    expect(
      find.text(_hp(boss.maxHp - playerDamage(_fighter().force), boss.maxHp)),
      findsOneWidget,
    );

    await _tapText(tester, battleNextRound);
    expect(find.text('Manche 2 • Verbes'), findsOneWidget);
  });

  testWidgets('a dictation round plays and scores clean text', (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.dictee]);
    final items = _forProfile(dictationItems, (i) => i.grade, (i) => i.stream);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Dictée'), findsOneWidget);
    final boss = env.sprites.nextBoss;

    await tester.enterText(find.byType(TextField).first, items[0].text);
    await _pumpFrames(tester);
    await _tapText(tester, battleVerify);
    await _settleAttack(tester);
    await tester.drag(find.byType(ListView).first, const Offset(0, 2400));
    await _pumpFrames(tester);
    expect(
      find.text(_hp(boss.maxHp - playerDamage(_fighter().force), boss.maxHp)),
      findsOneWidget,
    );
  });

  testWidgets('a reading round plays one multiple choice question', (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.lecture]);
    final passages =
        _forProfile(readingPassages, (p) => p.grade, (p) => p.stream);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Lecture'), findsOneWidget);
    expect(find.text(passages[0].title), findsOneWidget);

    final question = passages[0].mcQuestions[0];
    await _tapText(tester, question.options[question.answerIndex]);
    await _tapText(tester, battleVerify);
    await _settleAttack(tester);
    final boss = env.sprites.nextBoss;
    expect(
      find.text(_hp(boss.maxHp - playerDamage(_fighter().force), boss.maxHp)),
      findsOneWidget,
    );
  });

  testWidgets('a vocabulary round marks the word known when correct', (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.vocabulaire]);
    final words = _forProfile(vocabWords, (w) => w.grade, (w) => w.stream);
    await _startBattle(tester);
    expect(find.text('Manche 1 • Vocabulaire'), findsOneWidget);
    expect(find.text(words[0].word), findsOneWidget);

    await _tapOption(tester, words[0].definition);
    await _settleAttack(tester);
    final boss = env.sprites.nextBoss;
    expect(
      find.text(_hp(boss.maxHp - playerDamage(_fighter().force), boss.maxHp)),
      findsOneWidget,
    );
    expect(env.progress.isKnown(words[0].id), isTrue);
  });

  testWidgets('a writing round accepts a sentence meeting the goal', (tester) async {
    final env = await _pumpBattle(tester, skillOrder: [BattleSkill.ecriture]);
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
    await _settleAttack(tester);
    final boss = env.sprites.nextBoss;
    expect(
      find.text(_hp(boss.maxHp - playerDamage(_fighter().force), boss.maxHp)),
      findsOneWidget,
    );
  });

  testWidgets('extra attempt prevents boss damage once and exhausts', (tester) async {
    final loup = spriteById('loup_ombre');
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      unlockedIds: [loup.id],
      companionId: loup.id,
      skillPoints: 5,
    );
    final boss = env.sprites.nextBoss;
    await _startBattle(tester);
    await _tapText(tester, skillButtonLabel(loup));
    expect(env.sprites.skillPoints, 4);

    await _answerVerb(tester, correct: false);
    expect(find.text(battleExtraLine), findsOneWidget);
    expect(
      find.text(_hp(playerMaxHp(loup.pv), playerMaxHp(loup.pv))),
      findsOneWidget,
    );
    expect(find.text(_hp(boss.maxHp, boss.maxHp)), findsOneWidget);

    await _answerVerb(tester, correct: true);
    await _settleAttack(tester);
    expect(
      find.text(_hp(boss.maxHp - playerDamage(loup.force), boss.maxHp)),
      findsOneWidget,
    );

    await _tapText(tester, battleNextRound);
    await _answerVerb(tester, correct: false);
    await _settleAttack(tester);
    final playerHp =
        playerMaxHp(loup.pv) - enemyDamage(boss.attack, loup.defense);
    expect(find.text(_hp(playerHp, playerMaxHp(loup.pv))), findsOneWidget);
  });

  testWidgets('shield blocks exactly one hit', (tester) async {
    final loup = spriteById('loup_fer');
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      unlockedIds: [loup.id],
      companionId: loup.id,
      skillPoints: 5,
    );
    final boss = env.sprites.nextBoss;
    await _startBattle(tester);
    await _tapText(tester, skillButtonLabel(loup));
    expect(env.sprites.skillPoints, 3);

    await _answerVerb(tester, correct: false);
    await _settleAttack(tester);
    expect(find.text(battleShieldLine), findsOneWidget);
    expect(
      find.text(_hp(playerMaxHp(loup.pv), playerMaxHp(loup.pv))),
      findsOneWidget,
    );

    await _tapText(tester, battleNextRound);
    await _answerVerb(tester, correct: false);
    await _settleAttack(tester);
    final playerHp =
        playerMaxHp(loup.pv) - enemyDamage(boss.attack, loup.defense);
    expect(find.text(_hp(playerHp, playerMaxHp(loup.pv))), findsOneWidget);
  });

  testWidgets('mend restores capped battle PV', (tester) async {
    final alpha = spriteById('alpha_ombre');
    final maxHp = playerMaxHp(alpha.pv);
    final startHp = maxHp - 60;
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      unlockedIds: [alpha.id],
      companionId: alpha.id,
      skillPoints: 5,
      resumeSnapshot: _snapshot(sprite: alpha, bossHp: 500, partyHp: startHp),
    );
    expect(find.text(_hp(startHp, maxHp)), findsOneWidget);
    await _tapText(tester, skillButtonLabel(alpha));
    final healed = startHp + (maxHp * 0.3).round();
    expect(find.text(_hp(healed > maxHp ? maxHp : healed, maxHp)), findsOneWidget);
    expect(env.sprites.skillPoints, 3);
  });

  testWidgets('hint removes one wrong verb option', (tester) async {
    final corbeau = spriteById('corbeau_nuit');
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      unlockedIds: [corbeau.id],
      companionId: corbeau.id,
      skillPoints: 5,
    );
    await _startBattle(tester);
    final item = _visibleVerbItem(tester);
    final wrong = item.options.where((o) => o != item.answer).toList();
    await _tapText(tester, skillButtonLabel(corbeau));
    expect(env.sprites.skillPoints, 4);
    expect(find.text(item.answer), findsOneWidget);
    final absent = wrong.where((o) => find.text(o).evaluate().isEmpty).length;
    expect(absent, 1);
  });

  testWidgets('hint places the first word in phrases', (tester) async {
    final corbeau = spriteById('corbeau_nuit');
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.phrases],
      unlockedIds: [corbeau.id],
      companionId: corbeau.id,
      skillPoints: 5,
    );
    await _startBattle(tester);
    await _tapText(tester, skillButtonLabel(corbeau));
    expect(env.sprites.skillPoints, 4);
    final placed = find.byWidgetPredicate((widget) {
      if (widget is! ActionChip) return false;
      final label = widget.label;
      return label is Text && label.data == 'Les' && widget.onPressed == null;
    });
    expect(placed, findsOneWidget);
    expect(find.text('Ta phrase va apparaître ici.'), findsNothing);
  });

  testWidgets('walkthrough guides then the round can be answered', (tester) async {
    final dragon = spriteById('dragon_tempete');
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      unlockedIds: [dragon.id],
      companionId: dragon.id,
      skillPoints: 5,
    );
    final boss = env.sprites.nextBoss;
    await _startBattle(tester);
    await _tapText(tester, skillButtonLabel(dragon));
    expect(find.text(walkthroughTitle), findsOneWidget);
    expect(find.textContaining('Lis la phrase entière'), findsOneWidget);
    await tester.tap(find.text(walkthroughCloseLabel));
    await _pumpFrames(tester);
    expect(env.sprites.skillPoints, 2);

    await _answerVerb(tester, correct: true);
    await _settleAttack(tester);
    expect(
      find.text(_hp(boss.maxHp - playerDamage(dragon.force), boss.maxHp)),
      findsOneWidget,
    );
  });

  testWidgets('battle swap brings in a party member with its own PV', (tester) async {
    final loup = spriteById('loup_ombre');
    final corbeau = spriteById('corbeau_nuit');
    final renard = spriteById('renard_braise');
    final env = await _pumpBattle(
      tester,
      skillOrder: [BattleSkill.verbes],
      unlockedIds: [loup.id, corbeau.id, renard.id],
      companionId: loup.id,
      skillPoints: 5,
    );
    final boss = env.sprites.nextBoss;
    await _tapText(tester, '${corbeau.name} • Commun');
    await _tapText(tester, '${renard.name} • Commun');
    expect(find.textContaining('3 sur 3'), findsOneWidget);
    await _startBattle(tester);

    await _answerVerb(tester, correct: false);
    await _settleAttack(tester);
    final loupHp =
        playerMaxHp(loup.pv) - enemyDamage(boss.attack, loup.defense);
    expect(find.text(_hp(loupHp, playerMaxHp(loup.pv))), findsOneWidget);

    await _tapText(tester, battleSwapLabel);
    expect(find.text(battleSwapTitle), findsOneWidget);
    await tester.tap(find.text('${corbeau.name} • Commun').last);
    await _pumpFrames(tester);
    await _skipIfPresent(tester);

    expect(find.text('Manche 2 • Verbes'), findsOneWidget);
    expect(
      find.text(_hp(playerMaxHp(corbeau.pv), playerMaxHp(corbeau.pv))),
      findsOneWidget,
    );
    expect(find.textContaining('${loup.name} • PV $loupHp'), findsOneWidget);
    expect(find.text(skillButtonLabel(corbeau)), findsOneWidget);
    expect(env.sprites.companionId, loup.id, reason: 'battle swap is party only');
  });

  testWidgets('collection offers the battle when one is ready', (tester) async {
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
      'sprite_battleEarningSkill': 'verbes',
      'sprite_lastSkill': 'verbes',
    });
    final prefs = await SharedPreferences.getInstance();
    final progress = ProgressService(prefs);
    final sprites = SpriteService(prefs, progress);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildGameTheme(),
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
    expect(find.text('Questions : Verbes'), findsOneWidget);
    expect(find.text(battleCardButton), findsOneWidget);

    await _tapText(tester, battleCardButton);
    expect(find.text(battlePickTitle), findsOneWidget);
  });

  testWidgets('collection shows battle progress when not ready', (tester) async {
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
        theme: buildGameTheme(),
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
