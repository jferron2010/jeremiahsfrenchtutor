// Pure builders for ten exercise practice sessions.
// No widgets here so the run rules can be unit tested directly.

import 'dart:math';

import 'models.dart';

/// Builds a run of exactly [count] items from [pool].
///
/// The pool is shuffled. When the pool holds fewer than [count]
/// items, reshuffled copies cycle until the run is full. The same
/// item never appears twice in a row when the pool holds at least
/// two items, including across cycle boundaries.
List<T> buildRun<T>(List<T> pool, {int count = 10, Random? random}) {
  if (pool.isEmpty || count <= 0) return <T>[];
  final rng = random ?? Random();
  final run = <T>[];
  while (run.length < count) {
    final cycle = List<T>.of(pool)..shuffle(rng);
    if (run.isNotEmpty && cycle.length > 1 && identical(cycle.first, run.last)) {
      final swapIndex = 1 + rng.nextInt(cycle.length - 1);
      final tmp = cycle[0];
      cycle[0] = cycle[swapIndex];
      cycle[swapIndex] = tmp;
    }
    for (final item in cycle) {
      if (run.length >= count) break;
      if (run.isNotEmpty && pool.length >= 2 && identical(item, run.last)) {
        continue;
      }
      run.add(item);
    }
  }
  return run;
}

/// One question inside a reading session, tied to its passage.
class ReadingQuestionRef {
  final ReadingPassage passage;

  /// Index into the passage multiple choice questions, or null for
  /// a short written question.
  final int? mcIndex;

  /// Index into the passage short questions, or null for a multiple
  /// choice question.
  final int? shortIndex;

  const ReadingQuestionRef({
    required this.passage,
    this.mcIndex,
    this.shortIndex,
  });

  bool get isMc => mcIndex != null;

  McQuestion get mcQuestion => passage.mcQuestions[mcIndex!];
  ShortQuestion get shortQuestion => passage.shortQuestions[shortIndex!];

  /// Total questions the passage owns, for full set checks.
  int get passageQuestionTotal =>
      passage.mcQuestions.length + passage.shortQuestions.length;
}

/// Builds a reading session of exactly [count] questions grouped
/// by passage.
///
/// Passages are shuffled, with [startWith] first when given. Each
/// passage contributes its multiple choice questions then its short
/// questions, in the order the reading screens present them, until
/// the session reaches [count]. The last passage is trimmed so the
/// session holds exactly [count] questions. When the passages hold
/// fewer than [count] questions in total, reshuffled passage cycles
/// fill the rest.
List<ReadingQuestionRef> buildReadingSession(
  List<ReadingPassage> passages, {
  ReadingPassage? startWith,
  int count = 10,
  Random? random,
}) {
  if (passages.isEmpty || count <= 0) return <ReadingQuestionRef>[];
  final rng = random ?? Random();
  final ordered = <ReadingPassage>[];
  if (startWith != null) ordered.add(startWith);
  final rest = [
    for (final p in passages)
      if (!identical(p, startWith)) p,
  ]..shuffle(rng);
  ordered.addAll(rest);

  List<ReadingQuestionRef> questionsOf(ReadingPassage passage) => [
        for (var i = 0; i < passage.mcQuestions.length; i++)
          ReadingQuestionRef(passage: passage, mcIndex: i),
        for (var i = 0; i < passage.shortQuestions.length; i++)
          ReadingQuestionRef(passage: passage, shortIndex: i),
      ];

  final session = <ReadingQuestionRef>[];
  var cycle = ordered;
  while (session.length < count) {
    for (final passage in cycle) {
      for (final question in questionsOf(passage)) {
        if (session.length >= count) break;
        session.add(question);
      }
      if (session.length >= count) break;
    }
    if (session.length >= count) break;
    cycle = List<ReadingPassage>.of(passages)..shuffle(rng);
    if (cycle.length > 1 &&
        session.isNotEmpty &&
        identical(cycle.first, session.last.passage)) {
      final tmp = cycle[0];
      cycle[0] = cycle[1];
      cycle[1] = tmp;
    }
  }
  return session;
}

/// Whether every question of [passage] appears in [session].
bool readingFullSetIncluded(
  List<ReadingQuestionRef> session,
  ReadingPassage passage,
) {
  final included = session.where((q) => identical(q.passage, passage)).length;
  return included >=
      passage.mcQuestions.length + passage.shortQuestions.length;
}

/// Picks the vocabulary quiz pool: introduced words not yet known
/// first, then introduced words, then every profile word.
List<VocabWord> vocabQuizPool(
  List<VocabWord> all, {
  required Set<String> introducedIds,
  required Set<String> knownIds,
}) {
  final toReview = [
    for (final w in all)
      if (introducedIds.contains(w.id) && !knownIds.contains(w.id)) w,
  ];
  if (toReview.isNotEmpty) return toReview;
  final introduced = [
    for (final w in all)
      if (introducedIds.contains(w.id)) w,
  ];
  if (introduced.isNotEmpty) return introduced;
  return List<VocabWord>.of(all);
}

/// Builds four definition choices for [word]: its own definition
/// plus three distractors drawn from [all], shuffled.
List<String> vocabDefinitionChoices(
  VocabWord word,
  List<VocabWord> all, {
  Random? random,
}) {
  final rng = random ?? Random();
  final distractors = <String>{
    for (final w in all)
      if (w.id != word.id && w.definition != word.definition) w.definition,
  }.toList()
    ..shuffle(rng);
  final choices = [word.definition, ...distractors.take(3)]..shuffle(rng);
  return choices;
}
