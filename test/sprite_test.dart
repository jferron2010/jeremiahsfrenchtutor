// Sprite catalog, accomplishment rules, and service behaviour:
// grants at thresholds, no double grants, retroactive credit, and
// distinct practice day counting.

import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/content/reading.dart';
import 'package:french_writing_tutor/content/writing.dart';
import 'package:french_writing_tutor/models.dart';
import 'package:french_writing_tutor/services.dart';
import 'package:french_writing_tutor/sprites/sprite_data.dart';
import 'package:french_writing_tutor/sprites/sprite_service.dart';
import 'package:french_writing_tutor/sprites/sprite_stats.dart';
import 'package:french_writing_tutor/sprites/sprite_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _content = ProfileContent(
  readingIds: ['r1', 'r2'],
  vocabIds: ['w1', 'w2', 'w3'],
  writingPromptIds: ['p1', 'p2'],
);

Future<SpriteService> _service(
  Map<String, Object> values, {
  DateTime Function()? now,
}) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final progress = ProgressService(prefs);
  return SpriteService(prefs, progress, now: now);
}

Map<String, Object> _freshProfile() => {
      'hasProfile': true,
      'name': 'Jeremiah',
      'grade': 7,
      'stream': 'core',
    };

void main() {
  group('catalog', () {
    test('has 26 sprites with the designed rarity spread', () {
      expect(spriteCatalog.length, 26);
      int count(Rarity r) => spriteCatalog.where((s) => s.rarity == r).length;
      expect(count(Rarity.commun), 8);
      expect(count(Rarity.rare), 8);
      expect(count(Rarity.epique), 6);
      expect(count(Rarity.legendaire), 4);
    });

    test('every grid is 16 by 16 with valid palette characters', () {
      for (final sprite in spriteCatalog) {
        expect(sprite.grid.length, 16, reason: sprite.id);
        for (final row in sprite.grid) {
          expect(row.length, 16, reason: '${sprite.id} row "$row"');
          for (final ch in row.split('')) {
            expect(
              ch == '.' || sprite.palette.containsKey(ch),
              isTrue,
              reason: '${sprite.id} uses unknown palette char $ch',
            );
          }
        }
        expect(sprite.palette.length, greaterThanOrEqualTo(3), reason: sprite.id);
      }
    });

    test('accomplishments and sprites map one to one', () {
      expect(accomplishments.length, spriteCatalog.length);
      final spriteIds = spriteCatalog.map((s) => s.id).toSet();
      final accomplishmentIds = accomplishments.map((a) => a.id).toSet();
      expect(spriteIds.length, spriteCatalog.length);
      expect(accomplishmentIds.length, accomplishments.length);
      for (final a in accomplishments) {
        expect(spriteIds, contains(a.spriteId), reason: a.id);
        expect(spriteById(a.spriteId).accomplishmentId, a.id, reason: a.id);
        expect(a.hintFr, isNotEmpty, reason: a.id);
        expect(a.earnedFr, isNotEmpty, reason: a.id);
      }
      final names = spriteCatalog.map((s) => s.name).toSet();
      expect(names.length, spriteCatalog.length);
    });

    test('rarity labels are French', () {
      expect(Rarity.commun.label, 'Commun');
      expect(Rarity.rare.label, 'Rare');
      expect(Rarity.epique.label, 'Épique');
      expect(Rarity.legendaire.label, 'Légendaire');
    });

    test('every sprite has stats in range and a signature move', () {
      final moveNames = <String>{};
      for (final sprite in spriteCatalog) {
        for (final stat in [sprite.force, sprite.defense, sprite.pv]) {
          expect(stat, inInclusiveRange(1, 100), reason: sprite.id);
        }
        expect(sprite.puissance, sprite.force + sprite.defense + sprite.pv);
        expect(sprite.moveName, isNotEmpty, reason: sprite.id);
        expect(sprite.moveDescription, isNotEmpty, reason: sprite.id);
        moveNames.add(sprite.moveName);
      }
      expect(moveNames.length, spriteCatalog.length);
    });

    test('average stat total ascends with rarity', () {
      double average(Rarity r) {
        final sprites = spriteCatalog.where((s) => s.rarity == r).toList();
        return sprites.map((s) => s.puissance).reduce((a, b) => a + b) / sprites.length;
      }

      expect(average(Rarity.commun), lessThan(average(Rarity.rare)));
      expect(average(Rarity.rare), lessThan(average(Rarity.epique)));
      expect(average(Rarity.epique), lessThan(average(Rarity.legendaire)));
    });

    test('every sprite and accomplishment has English content', () {
      for (final sprite in spriteCatalog) {
        expect(sprite.nameEn, isNotEmpty, reason: sprite.id);
        expect(sprite.moveNameEn, isNotEmpty, reason: sprite.id);
        expect(sprite.moveDescriptionEn, isNotEmpty, reason: sprite.id);
      }
      for (final a in accomplishments) {
        expect(a.hintEn, isNotEmpty, reason: a.id);
        expect(a.earnedEn, isNotEmpty, reason: a.id);
      }
      expect(Rarity.commun.labelEn, 'Common');
      expect(Rarity.rare.labelEn, 'Rare');
      expect(Rarity.epique.labelEn, 'Epic');
      expect(Rarity.legendaire.labelEn, 'Legendary');
    });
  });

  group('evaluation', () {
    test('correct answer thresholds grant in order', () {
      final stats = SpriteStats();
      expect(evaluateAccomplishments(stats, _content), isEmpty);
      stats.correctAnswers = 1;
      expect(evaluateAccomplishments(stats, _content), {'first_correct'});
      stats.correctAnswers = 10;
      expect(
        evaluateAccomplishments(stats, _content),
        {'first_correct', 'correct_10'},
      );
      stats.correctAnswers = 300;
      expect(
        evaluateAccomplishments(stats, _content),
        containsAll(
          ['first_correct', 'correct_10', 'correct_50', 'correct_150', 'correct_300'],
        ),
      );
    });

    test('runs, days, and vocabulary thresholds', () {
      final stats = SpriteStats()
        ..bestRun = 10
        ..practiceDays = {'2026-12-01', '2026-12-02', '2026-12-04'}
        ..everKnownWords = {'w1', 'w2', 'w3'};
      final earned = evaluateAccomplishments(stats, _content);
      expect(
        earned,
        containsAll(['run_3', 'run_5', 'run_10', 'days_3', 'vocab_3', 'vocab_all']),
      );
      expect(earned, isNot(contains('days_10')));
      expect(earned, isNot(contains('vocab_8')));
    });

    test('reading all needs the actual passages, legacy only helps first', () {
      final stats = SpriteStats()..legacyReadingFinished = 1;
      var earned = evaluateAccomplishments(stats, _content);
      expect(earned, contains('first_reading'));
      expect(earned, isNot(contains('reading_all')));
      stats.readingFinishedIds = {'r1', 'r2'};
      earned = evaluateAccomplishments(stats, _content);
      expect(earned, contains('reading_all'));
    });

    test('complete level needs every part', () {
      final stats = SpriteStats()
        ..setsFinished = {'phrases', 'verbes', 'dictee'}
        ..paragraphPromptIds = {'p1', 'p2'}
        ..readingFinishedIds = {'r1'};
      expect(
        evaluateAccomplishments(stats, _content),
        isNot(contains('complete_level')),
      );
      stats.readingFinishedIds.add('r2');
      expect(evaluateAccomplishments(stats, _content), contains('complete_level'));
    });
  });

  group('service grants', () {
    test('first correct answer unlocks the shadow wolf once', () async {
      final sprites = await _service(_freshProfile());
      expect(sprites.unlockedCount, 0);
      final first = sprites.recordAnswer(true);
      expect(first.map((s) => s.id), ['loup_ombre']);
      expect(sprites.isUnlocked('loup_ombre'), isTrue);
      final again = sprites.recordAnswer(true);
      expect(again, isEmpty);
      expect(sprites.unlockedCount, 1);
    });

    test('wrong answers reset the run but never revoke sprites', () async {
      final sprites = await _service(_freshProfile());
      sprites.recordAnswer(true);
      sprites.recordAnswer(true);
      final third = sprites.recordAnswer(true);
      expect(third.map((s) => s.id), contains('chauve_souris_lame'));
      sprites.recordAnswer(false);
      expect(sprites.stats.currentRun, 0);
      expect(sprites.stats.bestRun, 3);
      expect(sprites.isUnlocked('chauve_souris_lame'), isTrue);
      expect(sprites.stats.correctAnswers, 3);
    });

    test('dictation flow unlocks raven, knight, then phoenix', () async {
      final sprites = await _service(_freshProfile());
      final first = sprites.recordDictationSentence(clean: true);
      expect(first.map((s) => s.id), contains('corbeau_nuit'));
      final set = sprites.recordSetFinished('dictee', perfect: true);
      expect(set.map((s) => s.id), contains('chevalier_maudit'));
      sprites.recordSetFinished('dictee', perfect: true);
      final third = sprites.recordSetFinished('dictee', perfect: true);
      expect(third.map((s) => s.id), contains('phenix_noir'));
      expect(sprites.stats.perfectDictationSets, 3);
    });

    test('paragraph counting cannot be farmed by rechecking one text', () async {
      final sprites = await _service(_freshProfile());
      const text = 'Je vais au parc. Je joue avec mon ami. Nous rions.';
      final first = sprites.recordParagraph(
        promptId: 'p1',
        qualified: true,
        text: text,
      );
      expect(first.map((s) => s.id), contains('champignon_venin'));
      sprites.recordParagraph(promptId: 'p1', qualified: true, text: text);
      expect(sprites.stats.paragraphsWritten, 1);
      sprites.recordParagraph(
        promptId: 'p1',
        qualified: true,
        text: 'Je vais au parc. Je joue au soccer. Nous gagnons.',
      );
      expect(sprites.stats.paragraphsWritten, 2);
      sprites.recordParagraph(promptId: 'p2', qualified: false, text: 'Court.');
      expect(sprites.stats.paragraphsWritten, 2);
    });

    test('reading grants first, perfect, run, and all passages', () async {
      final sprites = await _service(_freshProfile());
      final passages = readingPassages
          .where((p) => p.grade == GradeLevel.seven && p.stream == FrenchStream.core)
          .toList();
      expect(passages.length, 2);
      final first = sprites.recordReading(
        passageId: passages[0].id,
        questionResults: const [true, true, true, true, true],
      );
      expect(
        first.map((s) => s.id),
        containsAll(
          ['loup_ombre', 'chauve_souris_lame', 'corbeau_tempete', 'chouette_vide', 'corbeau_guerre'],
        ),
      );
      final second = sprites.recordReading(
        passageId: passages[1].id,
        questionResults: const [true, false, true, true, true],
      );
      expect(second.map((s) => s.id), contains('chouette_spectre'));
    });

    test('distinct practice days count once per day and never reset', () async {
      var day = DateTime(2026, 12, 1);
      final sprites = await _service(_freshProfile(), now: () => day);
      sprites.recordAnswer(true);
      sprites.recordAnswer(true);
      expect(sprites.stats.practiceDays.length, 1);
      day = DateTime(2026, 12, 2);
      sprites.recordAnswer(false);
      expect(sprites.stats.practiceDays.length, 2);
      day = DateTime(2026, 12, 5);
      final unlocks = sprites.recordAnswer(true);
      expect(sprites.stats.practiceDays.length, 3);
      expect(unlocks.map((s) => s.id), contains('ours_cavernes'));
    });

    test('complete level unlocks the shadow king', () async {
      final sprites = await _service(_freshProfile());
      sprites.recordSetFinished('phrases', perfect: false);
      sprites.recordSetFinished('verbes', perfect: false);
      sprites.recordSetFinished('dictee', perfect: false);
      final prompts = writingPrompts
          .where((p) => p.grade == GradeLevel.seven && p.stream == FrenchStream.core)
          .toList();
      for (final prompt in prompts) {
        sprites.recordParagraph(
          promptId: prompt.id,
          qualified: true,
          text: 'Texte pour ${prompt.id}. Deuxième phrase. Troisième phrase.',
        );
      }
      expect(sprites.isUnlocked('roi_ombres'), isFalse);
      final passages = readingPassages
          .where((p) => p.grade == GradeLevel.seven && p.stream == FrenchStream.core)
          .toList();
      for (final passage in passages) {
        sprites.recordReading(
          passageId: passage.id,
          questionResults: const [true, true, true, true, true],
        );
      }
      expect(sprites.isUnlocked('roi_ombres'), isTrue);
    });
  });

  group('retroactive grants', () {
    test('seeded progress grants everything already earned', () async {
      final sprites = await _service(
        {
          ..._freshProfile(),
          'correct_phrases': 12,
          'total_phrases': 12,
          'correct_lecture': 5,
          'total_lecture': 5,
          'streakDays': 3,
          'lastPracticeDate': '2026-12-02',
        },
        now: () => DateTime(2026, 12, 2),
      );
      expect(sprites.stats.correctAnswers, 17);
      expect(sprites.stats.practiceDays.length, 3);
      expect(
        sprites.unlocked.keys,
        containsAll([
          'loup_ombre', // first correct
          'renard_braise', // 10 correct
          'serpent_epines', // first sentence set
          'dragon_epines', // perfect sentence set
          'ours_cavernes', // 3 practice days
          'chouette_vide', // first reading
          'corbeau_guerre', // perfect reading
        ]),
      );
      expect(sprites.retroPendingSprites.length, sprites.unlockedCount);
      expect(sprites.earnedDateKey('loup_ombre'), '2026-12-02');
    });

    test('retro grants happen once and the summary shows once', () async {
      final values = {
        ..._freshProfile(),
        'correct_phrases': 3,
        'total_phrases': 3,
      };
      final first = await _service(values, now: () => DateTime(2026, 12, 2));
      expect(first.retroPendingSprites, isNotEmpty);
      await first.markRetroShown();
      expect(first.retroPendingSprites, isEmpty);

      final prefs = await SharedPreferences.getInstance();
      final second = SpriteService(
        prefs,
        ProgressService(prefs),
        now: () => DateTime(2026, 12, 3),
      );
      expect(second.retroPendingSprites, isEmpty);
      expect(second.unlockedCount, first.unlockedCount);
      expect(second.earnedDateKey('loup_ombre'), '2026-12-02');
    });

    test('fresh install grants nothing retroactively', () async {
      final sprites = await _service(_freshProfile());
      expect(sprites.unlockedCount, 0);
      expect(sprites.retroPendingSprites, isEmpty);
    });

    test('known words seed the vocabulary counters', () async {
      final sprites = await _service({
        ..._freshProfile(),
        'knownWords': ['v_amitie', 'v_fidele', 'v_partager'],
      });
      expect(sprites.isUnlocked('crapaud_marais'), isTrue);
      expect(sprites.stats.everKnownWords.length, 3);
    });
  });

  group('dates', () {
    test('formatDateFr renders French dates', () {
      expect(formatDateFr('2026-12-02'), '2 décembre 2026');
      expect(formatDateFr('2027-01-15'), '15 janvier 2027');
      expect(formatDateFr('bad'), 'bad');
    });

    test('formatDateEn renders English dates', () {
      expect(formatDateEn('2026-12-02'), 'December 2, 2026');
      expect(formatDateEn('2027-01-15'), 'January 15, 2027');
      expect(formatDateEn('bad'), 'bad');
    });
  });

  group('stats language preference', () {
    test('defaults to French and persists the choice', () async {
      final sprites = await _service(_freshProfile());
      expect(sprites.statsEnglish, isFalse);
      await sprites.setStatsEnglish(true);
      expect(sprites.statsEnglish, isTrue);

      final prefs = await SharedPreferences.getInstance();
      final rebuilt = SpriteService(prefs, ProgressService(prefs));
      expect(rebuilt.statsEnglish, isTrue);
    });
  });
}
