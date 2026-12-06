// Tests des combats de boss : mathématiques de combat contre les
// vraies plages de statistiques, seuils d'équilibre à 70 pour cent
// de précision, comptage du déclencheur, victoires et défaites,
// crédit de progression par la logique de déblocage existante,
// migration depuis une sauvegarde v1.1.0, validité de l'art des
// boss, et la règle sans tiret.

import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/battle/battle_engine.dart';
import 'package:french_writing_tutor/battle/bosses.dart';
import 'package:french_writing_tutor/models.dart';
import 'package:french_writing_tutor/screens/battle.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:french_writing_tutor/sprites/sprite_data.dart';
import 'package:french_writing_tutor/sprites/sprite_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<SpriteDef> _byRarity(Rarity rarity) =>
    spriteCatalog.where((s) => s.rarity == rarity).toList();

SpriteDef _strongest(List<SpriteDef> sprites) =>
    sprites.reduce((a, b) => a.puissance >= b.puissance ? a : b);

SpriteDef _weakest(List<SpriteDef> sprites) =>
    sprites.reduce((a, b) => a.puissance <= b.puissance ? a : b);

List<SpriteDef> _ranked(List<SpriteDef> sprites) =>
    List<SpriteDef>.of(sprites)
      ..sort((a, b) => b.puissance.compareTo(a.puissance));

Future<SpriteService> _service(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues({
    'hasProfile': true,
    'name': 'Jeremiah',
    'grade': 7,
    'stream': 'core',
    'sprite_initialized': true,
    ...values,
  });
  final prefs = await SharedPreferences.getInstance();
  final progress = ProgressService(prefs);
  return SpriteService(prefs, progress);
}

String _unlockEntry(String spriteId) => '$spriteId|2026-12-01';

void main() {
  group('combat math', () {
    test('player damage comes from Force', () {
      expect(playerDamage(30), 8);
      expect(playerDamage(48), 12);
      expect(playerDamage(98), 25);
      expect(playerDamage(1), 4, reason: 'damage never drops below 4');
    });

    test('signature bonus comes from Force', () {
      expect(signatureBonus(48), 16);
      expect(signatureBonus(98), 33);
    });

    test('player HP pool comes from the PV stat', () {
      expect(playerMaxHp(42), 126);
      expect(playerMaxHp(98), 294);
    });

    test('defense reduces boss damage', () {
      expect(enemyDamage(12, 30), 9);
      expect(enemyDamage(38, 44), 24);
      expect(enemyDamage(78, 88), 21);
      expect(enemyDamage(78, 0), 78, reason: 'no defense takes full damage');
      expect(enemyDamage(2, 100), 2, reason: 'damage never drops below 2');
    });

    test('signature fires on every third correct in a row', () {
      final sprite = _strongest(_byRarity(Rarity.commun));
      final battle = BattleState(sprite: sprite, boss: bossForWins(sprite, 0));
      expect(battle.answer(true).signatureFired, isFalse);
      expect(battle.answer(true).signatureFired, isFalse);
      final third = battle.answer(true);
      expect(third.signatureFired, isTrue);
      expect(
        third.damage,
        playerDamage(sprite.force) + signatureBonus(sprite.force),
      );
      expect(battle.correctStreak, 0, reason: 'streak resets after firing');
    });

    test('a wrong answer resets the signature streak', () {
      final sprite = _strongest(_byRarity(Rarity.commun));
      final battle = BattleState(sprite: sprite, boss: bossForWins(sprite, 0));
      battle.answer(true);
      battle.answer(true);
      battle.answer(false);
      expect(battle.answer(true).signatureFired, isFalse);
      expect(battle.correctStreak, 1);
    });
  });

  group('boss peg', () {
    test('peg is the third strongest earned sprite', () {
      final weak = _weakest(_byRarity(Rarity.commun));
      final rare = _strongest(_byRarity(Rarity.rare));
      final epique = _strongest(_byRarity(Rarity.epique));
      final legendaire = _strongest(_byRarity(Rarity.legendaire));
      expect(pegSpriteFor([weak, legendaire, rare, epique]).id, rare.id);
    });

    test('peg falls back to the weakest with fewer than three earned', () {
      final weak = _weakest(_byRarity(Rarity.commun));
      final strong = _strongest(_byRarity(Rarity.epique));
      expect(pegSpriteFor([strong, weak]).id, weak.id);
      expect(pegSpriteFor([strong]).id, strong.id);
    });

    test('peg falls back to the weakest Commun with none earned', () {
      expect(pegSpriteFor(const []).id, _weakest(_byRarity(Rarity.commun)).id);
    });

    test('boss ladder names and sprites follow wins', () {
      final peg = _strongest(_byRarity(Rarity.rare));
      expect(bossForWins(peg, 0).tier, 1);
      expect(bossForWins(peg, 0).sprite.id, bossSprites.first.id);
      expect(bossForWins(peg, 9).tier, 10);
      expect(bossForWins(peg, 9).sprite.id, bossSprites.last.id);
      expect(bossForWins(peg, 10).tier, 11);
      expect(bossForWins(peg, 10).sprite.id, bossSprites.last.id);
    });

    test('escalation grows PV and attack by about 5 percent per tier', () {
      final peg = _strongest(_byRarity(Rarity.epique));
      for (var wins = 0; wins < 12; wins++) {
        final a = bossForWins(peg, wins);
        final b = bossForWins(peg, wins + 1);
        expect(b.maxHp, greaterThan(a.maxHp), reason: 'tier ${a.tier}');
        expect(b.attack, greaterThan(a.attack), reason: 'tier ${a.tier}');
        expect(b.maxHp / a.maxHp, closeTo(1.05, 0.02), reason: 'tier ${a.tier}');
        expect(b.attack / a.attack, closeTo(1.05, 0.03), reason: 'tier ${a.tier}');
      }
    });

    test('a stronger peg makes a stronger boss', () {
      final weakBoss = bossForWins(_weakest(_byRarity(Rarity.commun)), 0);
      final strongBoss = bossForWins(_strongest(_byRarity(Rarity.legendaire)), 0);
      expect(strongBoss.maxHp, greaterThan(weakBoss.maxHp));
      expect(strongBoss.attack, greaterThan(weakBoss.attack));
    });
  });

  group('party balance at 70 percent accuracy', () {
    final collections = <String, List<SpriteDef>>{
      'commons': _byRarity(Rarity.commun),
      'commons and rares': [
        ..._byRarity(Rarity.commun),
        ..._byRarity(Rarity.rare),
      ],
      'without legendaries':
          spriteCatalog.where((s) => s.rarity != Rarity.legendaire).toList(),
      'full catalog': spriteCatalog,
    };

    test('top three wins, peg party is near even, solo peg loses', () {
      for (final entry in collections.entries) {
        final ranked = _ranked(entry.value);
        final peg = pegSpriteFor(entry.value);
        final boss = bossForWins(peg, 0);
        final top3 = simulatePartyBattle(ranked.take(3).toList(), boss);
        expect(top3.won, isTrue, reason: '${entry.key} top three');

        final pegParty = simulatePartyBattle(
          [ranked[2], ranked[3], ranked[4]],
          boss,
        );
        final nearEven = pegParty.won
            ? pegParty.partyHpRemaining / pegParty.partyHpMax <= 0.15
            : pegParty.bossDamageRatio >= 0.85;
        expect(nearEven, isTrue, reason: '${entry.key} peg party');

        final soloPeg = simulatePartyBattle([peg], boss);
        expect(soloPeg.won, isFalse, reason: '${entry.key} solo peg');
      }
    });

    test('escalation bites the same collection at later tiers', () {
      for (final collection in [
        spriteCatalog.where((s) => s.rarity != Rarity.legendaire).toList(),
        spriteCatalog,
      ]) {
        final ranked = _ranked(collection);
        final peg = pegSpriteFor(collection);
        final tier1 = simulatePartyBattle(
          ranked.take(3).toList(),
          bossForWins(peg, 0),
        );
        final tier8 = simulatePartyBattle(
          ranked.take(3).toList(),
          bossForWins(peg, 7),
        );
        expect(tier1.won, isTrue);
        expect(tier8.won, isFalse);
        expect(tier8.bossDamageRatio, lessThan(tier1.bossDamageRatio));
        expect(tier8.partyHpRemaining, lessThan(tier1.partyHpRemaining));
      }
    });

    test('perfect play always wins', () {
      final peg = pegSpriteFor(spriteCatalog);
      final weakest = _weakest(_byRarity(Rarity.commun));
      expect(
        simulateBattle(weakest, bossForWins(peg, 9), correctPer20: 20),
        isTrue,
      );
      final ranked = _ranked(spriteCatalog);
      expect(
        simulatePartyBattle(
          ranked.take(3).toList(),
          bossForWins(peg, 7),
          correctPer20: 20,
        ).won,
        isTrue,
      );
    });

    test('verdicts read the solo simulation margin', () {
      final peg = pegSpriteFor(spriteCatalog);
      final boss = bossForWins(peg, 0);
      expect(battleVerdictFor(peg, boss), BattleVerdict.egal);
      expect(
        battleVerdictFor(_weakest(_byRarity(Rarity.commun)), boss),
        BattleVerdict.desavantage,
      );
    });
  });

  group('party state', () {
    test('swap brings in a fighter with its own PV', () {
      final ranked = _ranked(spriteCatalog);
      final battle = BattleState.party(
        partySprites: ranked.take(3).toList(),
        boss: bossForWins(ranked[2], 0),
      );
      battle.party[1].hp = 77;
      expect(battle.swapTo(1), isTrue);
      expect(battle.playerHp, 77);
      expect(battle.sprite.id, ranked[1].id);
    });

    test('fainted sprites cannot return and loss waits for the whole party', () {
      final ranked = _ranked(spriteCatalog);
      final battle = BattleState.party(
        partySprites: ranked.take(3).toList(),
        boss: bossForWins(ranked[2], 0),
      );
      battle.party[0].hp = 1;
      final firstFaint = battle.answer(false);
      expect(firstFaint.activeFainted, isTrue);
      expect(battle.over, isFalse);
      expect(battle.swapTo(0), isFalse, reason: 'fainted cannot re enter');
      expect(battle.swapTo(1), isTrue);

      battle.party[1].hp = 1;
      final secondFaint = battle.answer(false);
      expect(secondFaint.activeFainted, isTrue);
      expect(battle.over, isFalse);
      expect(battle.swapTo(2), isTrue);

      battle.party[2].hp = 1;
      final lastFaint = battle.answer(false);
      expect(lastFaint.activeFainted, isTrue);
      expect(battle.over, isTrue);
      expect(battle.won, isFalse);
      expect(battle.standingCount, 0);
    });

    test('shielded wrong answers deal no damage', () {
      final sprite = _strongest(_byRarity(Rarity.rare));
      final battle = BattleState(sprite: sprite, boss: bossForWins(sprite, 0));
      final event = battle.answer(false, shielded: true);
      expect(event.damage, 0);
      expect(battle.playerHp, battle.playerHpMax);
      expect(battle.over, isFalse);
    });
  });

  group('win and lose outcomes', () {
    test('correct answers bring the boss to zero and win', () {
      final sprite = _strongest(_byRarity(Rarity.legendaire));
      final battle = BattleState(sprite: sprite, boss: bossForWins(sprite, 0));
      BattleEvent? event;
      while (!battle.over) {
        event = battle.answer(true);
      }
      expect(battle.won, isTrue);
      expect(battle.enemyHp, 0);
      expect(event!.battleOver, isTrue);
      expect(event.playerWon, isTrue);
    });

    test('wrong answers bring the sprite to zero and lose', () {
      final sprite = _weakest(_byRarity(Rarity.commun));
      final battle = BattleState(sprite: sprite, boss: bossForWins(sprite, 9));
      BattleEvent? event;
      while (!battle.over) {
        event = battle.answer(false);
      }
      expect(battle.won, isFalse);
      expect(battle.playerHp, 0);
      expect(event!.playerWon, isFalse);
    });

    test('answers after the battle ends change nothing', () {
      final sprite = _strongest(_byRarity(Rarity.legendaire));
      final battle = BattleState(sprite: sprite, boss: bossForWins(sprite, 0));
      while (!battle.over) {
        battle.answer(true);
      }
      final hp = battle.playerHp;
      final event = battle.answer(false);
      expect(battle.playerHp, hp);
      expect(event.damage, 0);
    });
  });

  group('earning skill capture', () {
    test('crossing in verbes sets the earning skill to verbes', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 9,
      });
      sprites.recordAnswer(true, skill: 'verbes');
      expect(sprites.battleAvailable, isTrue);
      expect(sprites.battleEarningSkillKey, 'verbes');
      expect(sprites.lastSkillKey, 'verbes');
      expect(sprites.prefs.getString('sprite_battleEarningSkill'), 'verbes');
    });

    test('counting across skills captures the crossing skill', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 8,
      });
      sprites.recordAnswer(true, skill: 'phrases');
      expect(sprites.battleAvailable, isFalse);
      expect(sprites.battleEarningSkillKey, isNull);
      expect(sprites.lastSkillKey, 'phrases');
      sprites.recordAnswer(true, skill: 'dictee');
      expect(sprites.battleAvailable, isTrue);
      expect(sprites.battleEarningSkillKey, 'dictee');
    });

    test('battle answers never capture or move the last skill', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
        'sprite_lastSkill': 'phrases',
      });
      sprites.recordBattleAnswer(true);
      sprites.recordBattleDictation(clean: true, exact: true);
      expect(sprites.battleCorrectSince, 10);
      expect(sprites.lastSkillKey, 'phrases');
      expect(sprites.prefs.getString('sprite_battleEarningSkill'), isNull);
      expect(sprites.battleEarningSkillKey, 'phrases');
    });

    test('loss keeps the earning skill and win clears it', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
        'sprite_battleEarningSkill': 'verbes',
        'sprite_lastSkill': 'verbes',
      });
      sprites.recordBattleLoss();
      expect(sprites.battleEarningSkillKey, 'verbes');
      for (var i = 0; i < 5; i++) {
        sprites.recordAnswer(true, skill: 'phrases');
      }
      expect(sprites.battleAvailable, isTrue);
      expect(sprites.battleEarningSkillKey, 'verbes');
      sprites.recordBattleWin();
      expect(sprites.prefs.getString('sprite_battleEarningSkill'), isNull);
      expect(sprites.battleEarningSkillKey, isNull);
    });

    test('v1.2.0 migration falls back to last skill or rotation', () async {
      final noLast = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
      });
      expect(noLast.battleAvailable, isTrue);
      expect(noLast.battleEarningSkillKey, isNull);

      final withLast = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
        'sprite_lastSkill': 'lecture',
      });
      expect(withLast.battleEarningSkillKey, 'lecture');

      final stored = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
        'sprite_battleEarningSkill': 'ecriture',
        'sprite_lastSkill': 'phrases',
      });
      expect(stored.battleEarningSkillKey, 'ecriture');
    });
  });

  group('skill points economy', () {
    test('points land at 3 and 5 clean answers, then restart', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
      });
      sprites.recordAnswer(true, skill: 'phrases');
      sprites.recordAnswer(true, skill: 'phrases');
      expect(sprites.skillPoints, 0, reason: 'no point at 2');
      expect(sprites.cleanStreak, 2);
      sprites.recordAnswer(true, skill: 'phrases');
      expect(sprites.skillPoints, 1);
      expect(sprites.cleanStreak, 3);
      sprites.recordAnswer(true, skill: 'phrases');
      expect(sprites.skillPoints, 1);
      expect(sprites.cleanStreak, 4);
      sprites.recordAnswer(true, skill: 'phrases');
      expect(sprites.skillPoints, 2);
      expect(sprites.cleanStreak, 0, reason: 'counter restarts after 5');
    });

    test('wrong, retried, and assisted answers break the streak', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
      });
      sprites.recordAnswer(true, skill: 'verbes');
      sprites.recordAnswer(true, skill: 'verbes');
      sprites.recordAnswer(false, skill: 'verbes');
      expect(sprites.cleanStreak, 0);
      expect(sprites.skillPoints, 0);

      sprites.recordAnswer(true, skill: 'verbes');
      sprites.recordAnswer(true, skill: 'verbes');
      sprites.recordAnswer(true, skill: 'verbes', retried: true);
      expect(sprites.cleanStreak, 0);
      expect(sprites.skillPoints, 0);

      sprites.recordAnswer(true, skill: 'verbes');
      sprites.recordAnswer(true, skill: 'verbes');
      sprites.recordAnswer(true, skill: 'verbes', assisted: true);
      expect(sprites.cleanStreak, 0);
      expect(sprites.skillPoints, 0);
    });

    test('dictation points need an exact first check', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
      });
      sprites.recordDictationSentence(clean: true, exact: false);
      expect(sprites.cleanStreak, 0);
      sprites.recordDictationSentence(clean: true, exact: true);
      expect(sprites.cleanStreak, 1);
      sprites.recordDictationSentence(clean: true, exact: true, retried: true);
      expect(sprites.cleanStreak, 0);
    });

    test('bank caps at 5, persists, and spending is guarded', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_skillPoints': 5,
        'sprite_cleanStreak': 4,
      });
      sprites.recordAnswer(true, skill: 'phrases');
      expect(sprites.skillPoints, 5, reason: 'bank cap');
      expect(sprites.cleanStreak, 0);

      final prefs = await SharedPreferences.getInstance();
      final rebuilt = SpriteService(prefs, ProgressService(prefs));
      expect(rebuilt.skillPoints, 5);
      expect(rebuilt.spendSkillPoints(SpriteSkillKind.walkthrough), isTrue);
      expect(rebuilt.skillPoints, 2);
      expect(rebuilt.spendSkillPoints(SpriteSkillKind.mend), isTrue);
      expect(rebuilt.skillPoints, 0);
      expect(rebuilt.spendSkillPoints(SpriteSkillKind.hint), isFalse);
      expect(rebuilt.skillPoints, 0);
      expect(rebuilt.canAffordSkill(SpriteSkillKind.hint), isFalse);
    });

    test('battle answers earn points without feeding the trigger', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
      });
      sprites.recordBattleAnswer(true);
      sprites.recordBattleAnswer(true);
      sprites.recordBattleAnswer(true);
      expect(sprites.skillPoints, 1);
      expect(sprites.battleCorrectSince, 10);
    });

    test('skill costs match the points table', () {
      expect(SpriteService.skillCost(SpriteSkillKind.hint), 1);
      expect(SpriteService.skillCost(SpriteSkillKind.extraAttempt), 1);
      expect(SpriteService.skillCost(SpriteSkillKind.shield), 2);
      expect(SpriteService.skillCost(SpriteSkillKind.mend), 2);
      expect(SpriteService.skillCost(SpriteSkillKind.walkthrough), 3);
    });
  });

  group('battle trigger and rewards', () {
    test('a battle opens after 10 correct answers', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
      });
      expect(sprites.battleAvailable, isFalse);
      for (var i = 0; i < 9; i++) {
        sprites.recordAnswer(true);
      }
      expect(sprites.battleAvailable, isFalse);
      expect(sprites.battleCorrectNeeded, 1);
      sprites.recordAnswer(true);
      expect(sprites.battleAvailable, isTrue);
    });

    test('no battle without an earned sprite', () async {
      final sprites = await _service({'sprite_battleSince': 25});
      expect(sprites.battleAvailable, isFalse);
    });

    test('battle answers do not feed the next trigger', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
      });
      sprites.recordBattleAnswer(true);
      expect(sprites.battleCorrectSince, 10);
      expect(sprites.stats.correctAnswers, 1, reason: 'practice still counts');
    });

    test('a win grants 5 credit and resets the counter to 10', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_battleSince': 10,
        'sprite_correctAnswers': 20,
      });
      sprites.recordBattleWin();
      expect(sprites.battleWins, 1);
      expect(sprites.stats.correctAnswers, 25);
      expect(sprites.battleCorrectSince, 0);
      expect(sprites.battleThreshold, 10);
      expect(sprites.nextBoss.tier, 2);
    });

    test('win credit advances milestones through the unlock logic',
        () async {
      final sprites = await _service({
        'sprite_correctAnswers': 46,
        'sprite_unlocked': <String>[],
      });
      final granted = sprites.recordBattleWin();
      expect(sprites.stats.correctAnswers, 51);
      final milestone = spriteForAccomplishment('correct_50');
      expect(sprites.isUnlocked(milestone.id), isTrue);
      expect(granted.map((s) => s.id), contains(milestone.id));
    });

    test('a loss takes nothing away and retries after 5 correct', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_bestRun': 7,
        'sprite_battleSince': 10,
        'sprite_battleWins': 2,
      });
      sprites.recordBattleLoss();
      expect(sprites.battleWins, 2, reason: 'wins are kept');
      expect(sprites.unlockedCount, 1, reason: 'sprites are kept');
      expect(sprites.stats.bestRun, 7, reason: 'streaks are kept');
      expect(sprites.battleThreshold, 5);
      expect(sprites.battleAvailable, isFalse);
      for (var i = 0; i < 5; i++) {
        sprites.recordAnswer(true);
      }
      expect(sprites.battleAvailable, isTrue);
      expect(sprites.nextBoss.tier, 3, reason: 'same boss waits for a rematch');
    });

    test('chosen sprite persists and defaults to the strongest', () async {
      final weak = _weakest(_byRarity(Rarity.commun));
      final strong = _strongest(_byRarity(Rarity.epique));
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(weak.id), _unlockEntry(strong.id)],
      });
      expect(sprites.defaultBattleSprite!.id, strong.id);
      await sprites.setBattleChosenSprite(weak.id);
      expect(sprites.defaultBattleSprite!.id, weak.id);
    });

    test('writing rounds feed battle capture and paragraphs once', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
      });
      sprites.recordWritingRound(
        promptId: 'p1',
        fullyPassed: false,
        targetPassed: true,
        sentenceCount: 2,
        text: 'Je joue dehors parce que je suis content. Je ris aussi.',
      );
      expect(sprites.stats.paragraphsWritten, 1);
      expect(sprites.battleCorrectSince, 0);
      expect(sprites.stats.correctAnswers, 0);

      sprites.recordWritingRound(
        promptId: 'p1',
        fullyPassed: true,
        targetPassed: true,
        sentenceCount: 2,
        text: 'Je joue dehors parce que je suis content. Je ris aussi.',
      );
      expect(sprites.stats.paragraphsWritten, 1, reason: 'same text once');
      expect(sprites.battleCorrectSince, 1);
      expect(sprites.stats.correctAnswers, 1);
      expect(sprites.lastSkillKey, 'ecriture');

      sprites.recordWritingRound(
        promptId: 'p1',
        fullyPassed: true,
        targetPassed: true,
        sentenceCount: 2,
        text: 'Je cours dehors parce que je suis content. Je chante aussi.',
      );
      expect(sprites.stats.paragraphsWritten, 2);
      expect(sprites.battleCorrectSince, 2);
    });

    test('new sprite milestones unlock through the service', () async {
      final milestone = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_correctAnswers': 399,
      });
      final granted = milestone.recordAnswer(true, skill: 'phrases');
      expect(granted.map((s) => s.id), contains('sanglier_cendre'));

      final perfect = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
      });
      perfect.recordSetFinished('phrases', perfect: true);
      perfect.recordSetFinished('verbes', perfect: true);
      final third = perfect.recordSetFinished('dictee', perfect: true);
      expect(third.map((s) => s.id), contains('hibou_archives'));
      perfect.recordSetFinished('lecture', perfect: true);
      perfect.recordSetFinished('ecriture', perfect: true);
      final sixth = perfect.recordSetFinished('vocabulaire', perfect: true);
      expect(sixth.map((s) => s.id), contains('sphinx_etoiles'));

      final days = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
        'sprite_practiceDays': [
          for (var i = 1; i <= 13; i++)
            '2025-01-${i.toString().padLeft(2, '0')}',
        ],
      });
      final dayGrant = days.recordAnswer(false, skill: 'phrases');
      expect(dayGrant.map((s) => s.id), contains('licorne_brume'));
    });
  });

  group('save migration', () {
    test('a v1.1.0 save loads with battles starting fresh', () async {
      final sprites = await _service({
        'sprite_correctAnswers': 120,
        'sprite_unlocked': [
          _unlockEntry(spriteCatalog.first.id),
          _unlockEntry(spriteCatalog[1].id),
        ],
        'sprite_bestRun': 9,
      });
      expect(sprites.battleCorrectSince, 0);
      expect(sprites.battleThreshold, 10);
      expect(sprites.battleWins, 0);
      expect(sprites.battleChosenSpriteId, isNull);
      expect(sprites.battleAvailable, isFalse);
      expect(
        sprites.stats.correctAnswers,
        120,
        reason: 'existing totals are untouched',
      );
      for (var i = 0; i < 10; i++) {
        sprites.recordAnswer(true);
      }
      expect(sprites.battleAvailable, isTrue);
    });
  });

  group('writing round checks', () {
    test('a sentence meeting the goal with capital and end mark passes', () {
      expect(
        writingRoundCorrect(
          'Utilise parce que pour expliquer.',
          'Je suis content parce que je joue dehors.',
        ),
        isTrue,
      );
    });

    test('missing the goal fails even with capital and end mark', () {
      expect(
        writingRoundCorrect(
          'Utilise parce que pour expliquer.',
          'Je joue dehors avec mon ami.',
        ),
        isFalse,
      );
    });

    test('session rounds also need at least two sentences', () {
      expect(
        writingSessionCorrect(
          'Utilise parce que pour expliquer.',
          'Je suis content parce que je joue dehors.',
        ),
        isFalse,
      );
      expect(
        writingSessionCorrect(
          'Utilise parce que pour expliquer.',
          'Je suis content parce que je joue dehors. Je ris avec mon ami.',
        ),
        isTrue,
      );
    });

    test('missing capital or end mark fails', () {
      expect(
        writingRoundCorrect(
          'Utilise parce que pour expliquer.',
          'je suis content parce que je joue dehors.',
        ),
        isFalse,
      );
      expect(
        writingRoundCorrect(
          'Utilise parce que pour expliquer.',
          'Je suis content parce que je joue dehors',
        ),
        isFalse,
      );
    });
  });

  group('boss art', () {
    test('ten bosses with valid 16 by 16 grids and glowing pixels', () {
      expect(bossSprites.length, 10);
      final ids = <String>{};
      for (final boss in bossSprites) {
        expect(ids.add(boss.id), isTrue, reason: boss.id);
        expect(boss.grid.length, 16, reason: boss.id);
        var glowSeen = false;
        for (final row in boss.grid) {
          expect(row.length, 16, reason: boss.id);
          for (final ch in row.split('')) {
            if (ch == '.') continue;
            expect(boss.palette.containsKey(ch), isTrue, reason: boss.id);
            if (boss.palette[ch] == boss.glow) glowSeen = true;
          }
        }
        expect(glowSeen, isTrue, reason: '${boss.id} needs glowing pixels');
      }
    });

    test('bosses never collide with collectible sprites or unlocks', () {
      final catalogIds = spriteCatalog.map((s) => s.id).toSet();
      final accomplishmentIds = accomplishments.map((a) => a.id).toSet();
      for (final boss in bossSprites) {
        expect(catalogIds.contains(boss.id), isFalse, reason: boss.id);
        expect(
          accomplishmentIds.contains(boss.accomplishmentId),
          isFalse,
          reason: boss.id,
        );
      }
    });
  });

  group('no dash rule', () {
    test('battle strings carry no dashes', () {
      for (final s in allBattleStrings()) {
        expect(s.contains('-'), isFalse, reason: s);
        expect(s.contains('\u2014'), isFalse, reason: s);
        expect(s.contains('\u2013'), isFalse, reason: s);
      }
    });

    test('boss names and moves carry no dashes', () {
      for (final boss in bossSprites) {
        expect(boss.name.contains('-'), isFalse, reason: boss.name);
        expect(boss.moveName.contains('-'), isFalse, reason: boss.moveName);
        expect(
          boss.moveDescription.contains('-'),
          isFalse,
          reason: boss.moveDescription,
        );
      }
    });
  });

  group('profile sanity', () {
    test('the test profile is grade 7 core', () async {
      final sprites = await _service({});
      expect(sprites.progress.profile.grade, GradeLevel.seven);
      expect(sprites.progress.profile.stream, FrenchStream.core);
    });
  });
}
