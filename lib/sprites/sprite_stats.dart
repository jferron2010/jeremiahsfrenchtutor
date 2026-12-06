// Accomplishment statistics and evaluation for the sprite layer.
// Pure Dart so the rules can be unit tested without widgets.
//
// Counters only ever grow. Missing a day never takes anything away,
// and a sprite, once earned, is never revoked.

/// Everything the accomplishment rules need to know about progress.
class SpriteStats {
  /// Correct answers across skills. Counts one per correct phrase,
  /// verb, reading question, clean dictation sentence, and paragraph
  /// that meets its sentence goal.
  int correctAnswers = 0;

  /// Consecutive correct answers right now, and the best run ever.
  int currentRun = 0;
  int bestRun = 0;

  /// Dictation sentences with no wrong word (accents may be off).
  int dictationCleanSentences = 0;

  /// Dictation sets finished with every sentence perfect.
  int perfectDictationSets = 0;

  /// Paragraphs that met their sentence goal.
  int paragraphsWritten = 0;

  /// Writing prompt ids with at least one qualifying paragraph.
  Set<String> paragraphPromptIds = {};

  /// Reading passage ids finished at least once.
  Set<String> readingFinishedIds = {};

  /// Legacy seed: 1 when stored progress proves a passage was
  /// finished before v1.1.0 but not which one. Counts toward the
  /// first reading sprite only, never toward finishing every text.
  int legacyReadingFinished = 0;

  /// Reading passages finished with every question right.
  int readingPerfectCount = 0;

  /// Vocabulary word ids ever marked known.
  Set<String> everKnownWords = {};

  /// Distinct practice day keys, yyyy-mm-dd.
  Set<String> practiceDays = {};

  /// Skill keys with at least one finished set: phrases, verbes,
  /// dictee.
  Set<String> setsFinished = {};

  /// Skill keys with at least one perfect set.
  Set<String> perfectSets = {};

  /// Boss battles won so far, fed from the battle counters.
  int battleWins = 0;
}

/// Content available to the current profile, used by the rules that
/// ask for every text, every word, or every writing prompt.
class ProfileContent {
  final List<String> readingIds;
  final List<String> vocabIds;
  final List<String> writingPromptIds;

  const ProfileContent({
    required this.readingIds,
    required this.vocabIds,
    required this.writingPromptIds,
  });
}

/// Returns the ids of every accomplishment the stats satisfy.
Set<String> evaluateAccomplishments(SpriteStats stats, ProfileContent content) {
  final earned = <String>{};

  void check(String id, bool ok) {
    if (ok) earned.add(id);
  }

  check('first_correct', stats.correctAnswers >= 1);
  check('correct_10', stats.correctAnswers >= 10);
  check('correct_50', stats.correctAnswers >= 50);
  check('correct_150', stats.correctAnswers >= 150);
  check('correct_300', stats.correctAnswers >= 300);
  check('correct_400', stats.correctAnswers >= 400);
  check('correct_500', stats.correctAnswers >= 500);
  check('correct_750', stats.correctAnswers >= 750);
  check('correct_1000', stats.correctAnswers >= 1000);

  check('boss_win_1', stats.battleWins >= 1);
  check('boss_tier_3', stats.battleWins >= 3);
  check('boss_tier_5', stats.battleWins >= 5);
  check('boss_tier_8', stats.battleWins >= 8);

  check('perfect_3_skills', stats.perfectSets.length >= 3);
  check(
    'perfect_6_skills',
    stats.perfectSets.containsAll(
      {'phrases', 'verbes', 'dictee', 'lecture', 'ecriture', 'vocabulaire'},
    ),
  );

  check('run_3', stats.bestRun >= 3);
  check('run_5', stats.bestRun >= 5);
  check('run_10', stats.bestRun >= 10);

  check('first_dictation', stats.dictationCleanSentences >= 1);
  check('perfect_dictation_set', stats.perfectDictationSets >= 1);
  check('perfect_dictation_3', stats.perfectDictationSets >= 3);

  check('first_sentence_set', stats.setsFinished.contains('phrases'));
  check('perfect_sentence_set', stats.perfectSets.contains('phrases'));
  check('perfect_verb_set', stats.perfectSets.contains('verbes'));

  check('first_paragraph', stats.paragraphsWritten >= 1);
  check('paragraphs_3', stats.paragraphsWritten >= 3);
  check('paragraphs_5', stats.paragraphsWritten >= 5);

  final readingCount =
      stats.readingFinishedIds.length + stats.legacyReadingFinished;
  check('first_reading', readingCount >= 1);
  check(
    'reading_all',
    content.readingIds.isNotEmpty &&
        content.readingIds.every(stats.readingFinishedIds.contains),
  );
  check('reading_perfect', stats.readingPerfectCount >= 1);

  check('vocab_3', stats.everKnownWords.length >= 3);
  check('vocab_8', stats.everKnownWords.length >= 8);
  check(
    'vocab_all',
    content.vocabIds.isNotEmpty &&
        content.vocabIds.every(stats.everKnownWords.contains),
  );

  check('days_3', stats.practiceDays.length >= 3);
  check('days_10', stats.practiceDays.length >= 10);
  check('days_14', stats.practiceDays.length >= 14);
  check('days_30', stats.practiceDays.length >= 30);

  check(
    'complete_level',
    stats.setsFinished.containsAll({'phrases', 'verbes', 'dictee'}) &&
        content.writingPromptIds.isNotEmpty &&
        content.writingPromptIds.every(stats.paragraphPromptIds.contains) &&
        content.readingIds.isNotEmpty &&
        content.readingIds.every(stats.readingFinishedIds.contains),
  );

  return earned;
}
