// Sprite progress: counters, accomplishment grants, retroactive
// credit for progress made before v1.1.0. Stored in
// SharedPreferences under sprite_ keys, next to the existing
// progress keys, which are never touched.

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../battle/battle_engine.dart';
import '../content/dictation.dart';
import '../content/reading.dart';
import '../content/sentences.dart';
import '../content/verbs.dart';
import '../content/vocabulary.dart';
import '../content/writing.dart';
import '../feedback.dart';
import '../models.dart';
import '../services.dart';
import 'sprite_data.dart';
import 'sprite_stats.dart';

class SpriteService extends ChangeNotifier {
  final SharedPreferences prefs;
  final ProgressService progress;
  final DateTime Function() _now;

  SpriteService(this.prefs, this.progress, {DateTime Function()? now})
      : _now = now ?? DateTime.now {
    _ensureInitialized();
  }

  static String dateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String get _todayKey => dateKey(_now());

  // ---- Content for the current profile ----

  ProfileContent get profileContent {
    final profile = progress.profile;
    bool match(GradeLevel g, FrenchStream s) =>
        g == profile.grade && s == profile.stream;
    return ProfileContent(
      readingIds: [
        for (final p in readingPassages)
          if (match(p.grade, p.stream)) p.id,
      ],
      vocabIds: [
        for (final w in vocabWords)
          if (match(w.grade, w.stream)) w.id,
      ],
      writingPromptIds: [
        for (final p in writingPrompts)
          if (match(p.grade, p.stream)) p.id,
      ],
    );
  }

  // ---- Stored state ----

  SpriteStats get stats {
    final s = SpriteStats();
    s.correctAnswers = prefs.getInt('sprite_correctAnswers') ?? 0;
    s.currentRun = prefs.getInt('sprite_currentRun') ?? 0;
    s.bestRun = prefs.getInt('sprite_bestRun') ?? 0;
    s.dictationCleanSentences = prefs.getInt('sprite_dictationClean') ?? 0;
    s.perfectDictationSets = prefs.getInt('sprite_perfectDictationSets') ?? 0;
    s.paragraphsWritten = prefs.getInt('sprite_paragraphs') ?? 0;
    s.paragraphPromptIds =
        prefs.getStringList('sprite_paragraphPrompts')?.toSet() ?? {};
    s.readingFinishedIds =
        prefs.getStringList('sprite_readingFinished')?.toSet() ?? {};
    s.legacyReadingFinished = prefs.getInt('sprite_readingLegacy') ?? 0;
    s.readingPerfectCount = prefs.getInt('sprite_readingPerfect') ?? 0;
    s.everKnownWords = prefs.getStringList('sprite_everKnown')?.toSet() ?? {};
    s.practiceDays = prefs.getStringList('sprite_practiceDays')?.toSet() ?? {};
    s.setsFinished = prefs.getStringList('sprite_setsFinished')?.toSet() ?? {};
    s.perfectSets = prefs.getStringList('sprite_perfectSets')?.toSet() ?? {};
    return s;
  }

  Map<String, String> get _paragraphHashes {
    final result = <String, String>{};
    for (final entry in prefs.getStringList('sprite_paragraphHashes') ?? []) {
      final split = entry.indexOf('=');
      if (split > 0) {
        result[entry.substring(0, split)] = entry.substring(split + 1);
      }
    }
    return result;
  }

  /// Unlocked sprite ids to the date key they were earned, in grant
  /// order (the stored list keeps that order).
  Map<String, String> get unlocked {
    final result = <String, String>{};
    for (final entry in prefs.getStringList('sprite_unlocked') ?? []) {
      final split = entry.indexOf('|');
      if (split > 0) {
        result[entry.substring(0, split)] = entry.substring(split + 1);
      }
    }
    return result;
  }

  int get unlockedCount => unlocked.length;

  bool isUnlocked(String spriteId) => unlocked.containsKey(spriteId);

  String? earnedDateKey(String spriteId) => unlocked[spriteId];

  SpriteDef? get mostRecentUnlock {
    final map = unlocked;
    if (map.isEmpty) return null;
    return spriteById(map.keys.last);
  }

  /// Sprites granted by the retroactive pass, waiting for their one
  /// time summary on the home screen.
  List<SpriteDef> get retroPendingSprites {
    if (prefs.getBool('sprite_retroShown') ?? false) return const [];
    return [
      for (final id in prefs.getStringList('sprite_retroPending') ?? [])
        spriteById(id),
    ];
  }

  Future<void> markRetroShown() async {
    await prefs.setBool('sprite_retroShown', true);
    await prefs.setStringList('sprite_retroPending', const []);
    notifyListeners();
  }

  /// Whether the sprite stats page shows in English. French by
  /// default; the choice persists across sprites and sessions.
  bool get statsEnglish => prefs.getBool('sprite_statsEnglish') ?? false;

  Future<void> setStatsEnglish(bool value) async {
    await prefs.setBool('sprite_statsEnglish', value);
    notifyListeners();
  }

  // ---- Initialization and retroactive seeding ----

  void _ensureInitialized() {
    if (prefs.getBool('sprite_initialized') ?? false) return;
    final seeded = _seedFromProgress();
    _saveStats(seeded);
    final granted = _grantEarned(seeded);
    prefs.setStringList(
      'sprite_retroPending',
      [for (final s in granted) s.id],
    );
    prefs.setBool('sprite_retroShown', granted.isEmpty);
    prefs.setBool('sprite_initialized', true);
  }

  /// Best honest reading of the progress stored before v1.1.0.
  /// Counters that cannot be derived, like runs of correct answers,
  /// start at zero and count from v1.1.0.
  SpriteStats _seedFromProgress() {
    final profile = progress.profile;
    bool match(GradeLevel g, FrenchStream s) =>
        g == profile.grade && s == profile.stream;

    final s = SpriteStats();
    s.correctAnswers = progress.correctFor('phrases') +
        progress.correctFor('verbes') +
        progress.correctFor('lecture');

    final dicteeCorrect = progress.correctFor('dictee');
    final dicteeTotal = progress.totalFor('dictee');
    final dicteeAllPerfect = dicteeTotal > 0 && dicteeCorrect == dicteeTotal;
    if (dicteeAllPerfect) s.dictationCleanSentences = 1;

    var fullSetPoints = 0;
    for (final item in dictationItems) {
      if (match(item.grade, item.stream)) {
        fullSetPoints += scoreDictation(item.text, item.text).length * 2;
      }
    }
    final dicteeSetDone = dicteeTotal > 0 && dicteeTotal >= fullSetPoints;
    if (dicteeSetDone) {
      s.setsFinished.add('dictee');
      if (dicteeAllPerfect) s.perfectDictationSets = 1;
    }

    final sentenceSetSize =
        sentenceItems.where((i) => match(i.grade, i.stream)).length;
    if (sentenceSetSize > 0 && progress.totalFor('phrases') >= sentenceSetSize) {
      s.setsFinished.add('phrases');
      if (progress.correctFor('phrases') == progress.totalFor('phrases')) {
        s.perfectSets.add('phrases');
      }
    }
    final verbSetSize =
        verbItems.where((i) => match(i.grade, i.stream)).length;
    if (verbSetSize > 0 && progress.totalFor('verbes') >= verbSetSize) {
      s.setsFinished.add('verbes');
      if (progress.correctFor('verbes') == progress.totalFor('verbes')) {
        s.perfectSets.add('verbes');
      }
    }

    if (progress.totalFor('ecriture') > 0) s.paragraphsWritten = 1;

    if (progress.totalFor('lecture') > 0) {
      s.legacyReadingFinished = 1;
      var minQuestions = 1 << 30;
      for (final p in readingPassages) {
        if (match(p.grade, p.stream)) {
          final count = p.mcQuestions.length + p.shortQuestions.length;
          if (count < minQuestions) minQuestions = count;
        }
      }
      if (progress.correctFor('lecture') == progress.totalFor('lecture') &&
          progress.totalFor('lecture') >= minQuestions) {
        s.readingPerfectCount = 1;
      }
    }

    s.everKnownWords = progress.knownWordIds;

    final last = progress.lastPracticeDate;
    if (last != null) {
      final parsed = DateTime.tryParse(last);
      if (parsed != null) {
        final days = progress.streakDays < 1 ? 1 : progress.streakDays;
        for (var i = 0; i < days; i++) {
          s.practiceDays.add(dateKey(parsed.subtract(Duration(days: i))));
        }
      }
    }
    return s;
  }

  // ---- Persistence ----

  void _saveStats(SpriteStats s) {
    prefs.setInt('sprite_correctAnswers', s.correctAnswers);
    prefs.setInt('sprite_currentRun', s.currentRun);
    prefs.setInt('sprite_bestRun', s.bestRun);
    prefs.setInt('sprite_dictationClean', s.dictationCleanSentences);
    prefs.setInt('sprite_perfectDictationSets', s.perfectDictationSets);
    prefs.setInt('sprite_paragraphs', s.paragraphsWritten);
    prefs.setStringList('sprite_paragraphPrompts', s.paragraphPromptIds.toList());
    prefs.setStringList('sprite_readingFinished', s.readingFinishedIds.toList());
    prefs.setInt('sprite_readingLegacy', s.legacyReadingFinished);
    prefs.setInt('sprite_readingPerfect', s.readingPerfectCount);
    prefs.setStringList('sprite_everKnown', s.everKnownWords.toList());
    prefs.setStringList('sprite_practiceDays', s.practiceDays.toList());
    prefs.setStringList('sprite_setsFinished', s.setsFinished.toList());
    prefs.setStringList('sprite_perfectSets', s.perfectSets.toList());
  }

  /// Grants every earned sprite not yet owned. Returns the new ones,
  /// rarest last so celebrations build up.
  List<SpriteDef> _grantEarned(SpriteStats s) {
    final earned = evaluateAccomplishments(s, profileContent);
    final owned = unlocked;
    final fresh = <SpriteDef>[];
    for (final accomplishmentId in earned) {
      final sprite = spriteForAccomplishment(accomplishmentId);
      if (!owned.containsKey(sprite.id)) fresh.add(sprite);
    }
    if (fresh.isEmpty) return fresh;
    fresh.sort((a, b) {
      final byRarity = a.rarity.rank.compareTo(b.rarity.rank);
      if (byRarity != 0) return byRarity;
      return spriteCatalog.indexOf(a).compareTo(spriteCatalog.indexOf(b));
    });
    final entries = prefs.getStringList('sprite_unlocked') ?? <String>[];
    for (final sprite in fresh) {
      entries.add('${sprite.id}|$_todayKey');
    }
    prefs.setStringList('sprite_unlocked', entries);
    return fresh;
  }

  List<SpriteDef> _finish(SpriteStats s) {
    s.practiceDays.add(_todayKey);
    _saveStats(s);
    final fresh = _grantEarned(s);
    notifyListeners();
    return fresh;
  }

  void _applyAnswer(
    SpriteStats s,
    bool correct, {
    bool countTowardBattle = true,
  }) {
    if (correct) {
      s.correctAnswers++;
      s.currentRun++;
      if (s.currentRun > s.bestRun) s.bestRun = s.currentRun;
      if (countTowardBattle) {
        prefs.setInt('sprite_battleSince', battleCorrectSince + 1);
      }
    } else {
      s.currentRun = 0;
    }
  }

  // ---- Events from the practice screens ----

  /// One answered question in phrases or verbes.
  List<SpriteDef> recordAnswer(bool correct) {
    final s = stats;
    _applyAnswer(s, correct);
    return _finish(s);
  }

  /// One checked dictation sentence. Clean means no wrong word,
  /// accents may be off. Perfect means every word exact.
  List<SpriteDef> recordDictationSentence({required bool clean}) {
    final s = stats;
    if (clean) s.dictationCleanSentences++;
    _applyAnswer(s, clean);
    return _finish(s);
  }

  /// A full set finished. Skill is phrases, verbes, or dictee.
  List<SpriteDef> recordSetFinished(String skill, {required bool perfect}) {
    final s = stats;
    s.setsFinished.add(skill);
    if (perfect) {
      s.perfectSets.add(skill);
      if (skill == 'dictee') s.perfectDictationSets++;
    }
    return _finish(s);
  }

  /// One checked paragraph. Counts when it meets the sentence goal
  /// and the text changed since the last counted check on this
  /// prompt, so rechecking the same text cannot farm sprites.
  List<SpriteDef> recordParagraph({
    required String promptId,
    required bool qualified,
    required String text,
  }) {
    final s = stats;
    if (qualified) {
      final hash = _textHash(normalizeFrench(text));
      final hashes = _paragraphHashes;
      if (hashes[promptId] != hash) {
        hashes[promptId] = hash;
        prefs.setStringList(
          'sprite_paragraphHashes',
          [for (final e in hashes.entries) '${e.key}=${e.value}'],
        );
        s.paragraphsWritten++;
        s.paragraphPromptIds.add(promptId);
        s.correctAnswers++;
        prefs.setInt('sprite_battleSince', battleCorrectSince + 1);
      }
    }
    return _finish(s);
  }

  /// One checked reading passage, with each question result in order.
  List<SpriteDef> recordReading({
    required String passageId,
    required List<bool> questionResults,
  }) {
    final s = stats;
    for (final result in questionResults) {
      _applyAnswer(s, result);
    }
    s.readingFinishedIds.add(passageId);
    if (questionResults.isNotEmpty && questionResults.every((r) => r)) {
      s.readingPerfectCount++;
    }
    return _finish(s);
  }

  /// One vocabulary word marked known.
  List<SpriteDef> recordWordKnown(String wordId) {
    final s = stats;
    s.everKnownWords.add(wordId);
    return _finish(s);
  }

  // ---- Boss battles ----
  //
  // Every getter defaults, so saves from before battles existed
  // load unchanged: the first battle simply needs 10 fresh
  // correct answers. Battle answers count as real practice but
  // never feed the next battle trigger.

  /// Correct answers since the last battle ended.
  int get battleCorrectSince => prefs.getInt('sprite_battleSince') ?? 0;

  /// Correct answers needed before the next battle: 10 normally,
  /// 5 for a retry after a defeat.
  int get battleThreshold => prefs.getInt('sprite_battleThreshold') ?? 10;

  /// Bosses beaten so far. The next boss tier is wins plus one.
  int get battleWins => prefs.getInt('sprite_battleWins') ?? 0;

  /// The sprite last chosen for a battle, if any.
  String? get battleChosenSpriteId => prefs.getString('sprite_battleChosen');

  /// A battle can start once enough correct answers are banked
  /// and at least one sprite is earned to fight with.
  bool get battleAvailable =>
      unlockedCount > 0 && battleCorrectSince >= battleThreshold;

  /// Correct answers still needed before the next battle.
  int get battleCorrectNeeded {
    final needed = battleThreshold - battleCorrectSince;
    return needed > 0 ? needed : 0;
  }

  /// The boss waiting next.
  BossDef get nextBoss => bossForWins(battleWins);

  /// The sprite a battle defaults to: the last chosen one when
  /// still earned, otherwise the strongest earned sprite.
  SpriteDef? get defaultBattleSprite {
    final owned = unlocked;
    if (owned.isEmpty) return null;
    final chosenId = battleChosenSpriteId;
    if (chosenId != null && owned.containsKey(chosenId)) {
      return spriteById(chosenId);
    }
    SpriteDef? best;
    for (final id in owned.keys) {
      final sprite = spriteById(id);
      if (best == null || sprite.puissance > best.puissance) best = sprite;
    }
    return best;
  }

  Future<void> setBattleChosenSprite(String spriteId) async {
    await prefs.setString('sprite_battleChosen', spriteId);
    notifyListeners();
  }

  /// One answered battle question. Counts toward runs and the
  /// total correct milestones like normal practice, but not
  /// toward the next battle trigger.
  List<SpriteDef> recordBattleAnswer(bool correct) {
    final s = stats;
    _applyAnswer(s, correct, countTowardBattle: false);
    return _finish(s);
  }

  /// One checked battle dictation sentence. Clean means no wrong
  /// word, accents may be off.
  List<SpriteDef> recordBattleDictation({required bool clean}) {
    final s = stats;
    if (clean) s.dictationCleanSentences++;
    _applyAnswer(s, clean, countTowardBattle: false);
    return _finish(s);
  }

  /// Record a boss victory: one more win, 5 progress credit
  /// toward the total correct milestones through the existing
  /// unlock logic, and the battle counter resets to the normal
  /// 10. Returns sprites the credit earned.
  List<SpriteDef> recordBattleWin() {
    final s = stats;
    s.correctAnswers += 5;
    prefs.setInt('sprite_battleWins', battleWins + 1);
    prefs.setInt('sprite_battleSince', 0);
    prefs.setInt('sprite_battleThreshold', 10);
    return _finish(s);
  }

  /// Record a boss defeat. Nothing is taken away: sprites,
  /// streaks, and progress all stay. A retry unlocks after 5
  /// more correct answers.
  void recordBattleLoss() {
    prefs.setInt('sprite_battleSince', 0);
    prefs.setInt('sprite_battleThreshold', 5);
    notifyListeners();
  }

  /// FNV-1a hash, stable across runs, for paragraph change checks.
  String _textHash(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16);
  }
}
