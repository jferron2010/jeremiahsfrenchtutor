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
      final battle = BattleState(sprite: sprite, boss: bossForWins(0));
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
      final battle = BattleState(sprite: sprite, boss: bossForWins(0));
      battle.answer(true);
      battle.answer(true);
      battle.answer(false);
      expect(battle.answer(true).signatureFired, isFalse);
      expect(battle.correctStreak, 1);
    });
  });

  group('boss scaling', () {
    test('tiers run 1 to 10 then scale gently', () {
      expect(bossForWins(0).tier, 1);
      expect(bossForWins(0).maxHp, 60);
      expect(bossForWins(9).tier, 10);
      expect(bossForWins(9).maxHp, 600);
      expect(bossForWins(9).attack, 74);
      final eleven = bossForWins(10);
      expect(eleven.tier, 11);
      expect(eleven.maxHp, 642);
      expect(eleven.attack, 78);
      expect(eleven.sprite.id, bossSprites.last.id);
      expect(bossForWins(15).attack, 98);
    });

    test('boss HP and attack grow every tier', () {
      for (var wins = 0; wins < 20; wins++) {
        final a = bossForWins(wins);
        final b = bossForWins(wins + 1);
        expect(b.maxHp, greaterThan(a.maxHp), reason: 'tier ${a.tier}');
        expect(b.attack, greaterThan(a.attack), reason: 'tier ${a.tier}');
      }
    });
  });

  group('balance at 70 percent accuracy', () {
    test('every Commun sprite beats Boss 1', () {
      for (final sprite in _byRarity(Rarity.commun)) {
        expect(
          simulateBattle(sprite, bossForWins(0)),
          isTrue,
          reason: sprite.name,
        );
      }
    });

    test('no Commun sprite can outlast Boss 5', () {
      for (final sprite in _byRarity(Rarity.commun)) {
        expect(
          simulateBattle(sprite, bossForWins(4)),
          isFalse,
          reason: sprite.name,
        );
      }
    });

    test('a mid Rare beats Boss 5 but not Boss 7', () {
      final rares = _byRarity(Rarity.rare)
        ..sort((a, b) => a.puissance.compareTo(b.puissance));
      final mid = rares[rares.length ~/ 2];
      expect(simulateBattle(mid, bossForWins(4)), isTrue, reason: mid.name);
      expect(simulateBattle(mid, bossForWins(6)), isFalse, reason: mid.name);
    });

    test('every Épique beats Boss 7', () {
      for (final sprite in _byRarity(Rarity.epique)) {
        expect(
          simulateBattle(sprite, bossForWins(6)),
          isTrue,
          reason: sprite.name,
        );
      }
    });

    test('the top tier needs a strong Épique or better', () {
      final epiqs = _byRarity(Rarity.epique);
      expect(simulateBattle(_weakest(epiqs), bossForWins(9)), isFalse);
      expect(simulateBattle(_strongest(epiqs), bossForWins(9)), isTrue);
      for (final sprite in _byRarity(Rarity.legendaire)) {
        expect(
          simulateBattle(sprite, bossForWins(9)),
          isTrue,
          reason: sprite.name,
        );
      }
    });

    test('the strongest Légendaire keeps winning past tier 10', () {
      final best = _strongest(_byRarity(Rarity.legendaire));
      expect(simulateBattle(best, bossForWins(11)), isTrue);
    });

    test('perfect play always wins, even with the weakest Commun', () {
      final weakest = _weakest(_byRarity(Rarity.commun));
      expect(
        simulateBattle(weakest, bossForWins(9), correctPer20: 20),
        isTrue,
      );
    });
  });

  group('win and lose outcomes', () {
    test('correct answers bring the boss to zero and win', () {
      final sprite = _strongest(_byRarity(Rarity.legendaire));
      final battle = BattleState(sprite: sprite, boss: bossForWins(0));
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
      final battle = BattleState(sprite: sprite, boss: bossForWins(9));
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
      final battle = BattleState(sprite: sprite, boss: bossForWins(0));
      while (!battle.over) {
        battle.answer(true);
      }
      final hp = battle.playerHp;
      final event = battle.answer(false);
      expect(battle.playerHp, hp);
      expect(event.damage, 0);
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

    test('a qualified paragraph counts toward the battle trigger', () async {
      final sprites = await _service({
        'sprite_unlocked': [_unlockEntry(spriteCatalog.first.id)],
      });
      sprites.recordParagraph(
        promptId: 'p1',
        qualified: true,
        text: 'Un texte assez long pour compter.',
      );
      expect(sprites.battleCorrectSince, 1);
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
