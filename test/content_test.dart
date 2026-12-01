// Content validation tests.
// These guard the French itself: every exercise must be solvable,
// every answer must exist, every passage question must point at real
// vocabulary, and no user facing string may contain a dash.

import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/content/dictation.dart';
import 'package:french_writing_tutor/content/reading.dart';
import 'package:french_writing_tutor/content/sentences.dart';
import 'package:french_writing_tutor/content/verbs.dart';
import 'package:french_writing_tutor/content/vocabulary.dart';
import 'package:french_writing_tutor/content/writing.dart';
import 'package:french_writing_tutor/feedback.dart';
import 'package:french_writing_tutor/models.dart';

List<String> _allStrings() {
  final out = <String>[];
  for (final s in sentenceItems) {
    out.addAll(s.words);
    out.add(s.correct);
    out.add(s.focus);
    out.add(s.focusEnglish);
  }
  for (final v in verbItems) {
    out.add(v.sentenceBefore);
    out.add(v.sentenceAfter);
    out.add(v.infinitive);
    out.add(v.tenseLabel);
    out.addAll(v.options);
    out.add(v.answer);
    out.add(v.hint);
    out.add(v.hintEnglish);
  }
  for (final d in dictationItems) {
    out.add(d.text);
    out.add(d.hint);
    out.add(d.hintEnglish);
  }
  for (final w in writingPrompts) {
    out.add(w.title);
    out.add(w.genre);
    out.add(w.situation);
    out.addAll(w.targets);
    out.addAll(w.helpWords);
  }
  for (final r in readingPassages) {
    out.add(r.title);
    out.add(r.kind);
    out.add(r.text);
    for (final q in r.mcQuestions) {
      out.add(q.question);
      out.addAll(q.options);
      out.add(q.explanationEnglish);
    }
    for (final q in r.shortQuestions) {
      out.add(q.question);
      out.addAll(q.keywords);
      out.add(q.explanationEnglish);
    }
  }
  for (final v in vocabWords) {
    out.add(v.word);
    out.add(v.definition);
    out.add(v.example);
    out.add(v.theme);
  }
  return out;
}

String _strip(String word) {
  return word.replaceAll(RegExp(r'[.,!?;:]$'), '');
}

void main() {
  group('no dashes anywhere in user facing content', () {
    test('no em dash, en dash, or spaced hyphen', () {
      for (final s in _allStrings()) {
        expect(s.contains('\u2014'), isFalse, reason: 'em dash in: $s');
        expect(s.contains('\u2013'), isFalse, reason: 'en dash in: $s');
        expect(s.contains(' - '), isFalse, reason: 'spaced hyphen in: $s');
      }
    });
  });

  group('sentence building', () {
    test('unique ids', () {
      final ids = sentenceItems.map((s) => s.id).toList();
      expect(ids.toSet().length, ids.length);
    });

    test('the word list matches the correct sentence', () {
      for (final item in sentenceItems) {
        final correctWords = item.correct
            .split(RegExp(r'\s+'))
            .map(_strip)
            .where((w) => w.isNotEmpty)
            .toList();
        final given = List<String>.from(item.words)..sort();
        final expected = List<String>.from(correctWords)..sort();
        expect(
          normalizeFrench(given.join(' ')),
          normalizeFrench(expected.join(' ')),
          reason: 'words do not match the answer for ${item.id}: ${item.correct}',
        );
      }
    });

    test('coverage for every grade and stream', () {
      for (final grade in GradeLevel.values) {
        for (final stream in FrenchStream.values) {
          final count = sentenceItems
              .where((s) => s.grade == grade && s.stream == stream)
              .length;
          expect(count, greaterThanOrEqualTo(6), reason: '$grade $stream');
        }
      }
    });
  });

  group('verb conjugation', () {
    test('unique ids, four distinct options, answer is one of them', () {
      final ids = verbItems.map((v) => v.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final item in verbItems) {
        expect(item.options, hasLength(4), reason: item.id);
        expect(item.options.toSet().length, 4, reason: item.id);
        expect(item.options, contains(item.answer), reason: item.id);
        expect(item.sentenceWithBlank, contains('______'), reason: item.id);
        expect(item.hint, isNotEmpty, reason: item.id);
      }
    });

    test('coverage for every grade and stream', () {
      for (final grade in GradeLevel.values) {
        for (final stream in FrenchStream.values) {
          final count = verbItems
              .where((v) => v.grade == grade && v.stream == stream)
              .length;
          expect(count, greaterThanOrEqualTo(6), reason: '$grade $stream');
        }
      }
    });
  });

  group('dictation', () {
    test('sentences end with a period and have a hint', () {
      for (final item in dictationItems) {
        expect(item.text.trim().endsWith('.'), isTrue, reason: item.id);
        expect(item.hint, isNotEmpty, reason: item.id);
      }
    });

    test('coverage for every grade and stream', () {
      for (final grade in GradeLevel.values) {
        for (final stream in FrenchStream.values) {
          final count = dictationItems
              .where((d) => d.grade == grade && d.stream == stream)
              .length;
          expect(count, greaterThanOrEqualTo(4), reason: '$grade $stream');
        }
      }
    });
  });

  group('writing prompts', () {
    test('prompts are complete', () {
      for (final prompt in writingPrompts) {
        expect(prompt.minSentences, greaterThanOrEqualTo(3), reason: prompt.id);
        expect(prompt.targets, isNotEmpty, reason: prompt.id);
        expect(prompt.helpWords, isNotEmpty, reason: prompt.id);
        expect(prompt.situation, isNotEmpty, reason: prompt.id);
      }
    });

    test('coverage for every grade and stream', () {
      for (final grade in GradeLevel.values) {
        for (final stream in FrenchStream.values) {
          final count = writingPrompts
              .where((w) => w.grade == grade && w.stream == stream)
              .length;
          expect(count, greaterThanOrEqualTo(3), reason: '$grade $stream');
        }
      }
    });
  });

  group('reading passages', () {
    test('questions are complete and vocab ids exist', () {
      for (final passage in readingPassages) {
        expect(passage.mcQuestions, hasLength(3), reason: passage.id);
        expect(passage.shortQuestions, hasLength(2), reason: passage.id);
        for (final q in passage.mcQuestions) {
          expect(q.options, hasLength(4), reason: passage.id);
          expect(q.answerIndex, inInclusiveRange(0, 3), reason: passage.id);
          expect(q.options.toSet().length, 4, reason: passage.id);
        }
        for (final q in passage.shortQuestions) {
          expect(q.keywords, isNotEmpty, reason: passage.id);
        }
        for (final id in passage.vocabIds) {
          expect(findVocab(id), isNotNull, reason: '$id in ${passage.id}');
        }
      }
    });

    test('at least one passage per grade and stream', () {
      for (final grade in GradeLevel.values) {
        for (final stream in FrenchStream.values) {
          final count = readingPassages
              .where((r) => r.grade == grade && r.stream == stream)
              .length;
          expect(count, greaterThanOrEqualTo(1), reason: '$grade $stream');
        }
      }
    });
  });

  group('vocabulary', () {
    test('unique ids and complete entries', () {
      final ids = vocabWords.map((v) => v.id).toList();
      expect(ids.toSet().length, ids.length);
      for (final word in vocabWords) {
        expect(word.word, isNotEmpty, reason: word.id);
        expect(word.definition, isNotEmpty, reason: word.id);
        expect(word.example, isNotEmpty, reason: word.id);
      }
    });

    test('at least eight words per grade and stream', () {
      for (final grade in GradeLevel.values) {
        for (final stream in FrenchStream.values) {
          final count = vocabWords
              .where((w) => w.grade == grade && w.stream == stream)
              .length;
          expect(count, greaterThanOrEqualTo(8), reason: '$grade $stream');
        }
      }
    });
  });

  group('English explanations', () {
    test('every sentence, verb, and dictation item has one', () {
      for (final s in sentenceItems) {
        expect(s.focusEnglish, isNotEmpty, reason: s.id);
      }
      for (final v in verbItems) {
        expect(v.hintEnglish, isNotEmpty, reason: v.id);
      }
      for (final d in dictationItems) {
        expect(d.hintEnglish, isNotEmpty, reason: d.id);
      }
    });

    test('every reading question has one', () {
      for (final r in readingPassages) {
        for (final q in r.mcQuestions) {
          expect(q.explanationEnglish, isNotEmpty, reason: r.id);
        }
        for (final q in r.shortQuestions) {
          expect(q.explanationEnglish, isNotEmpty, reason: r.id);
        }
      }
    });
  });
}
