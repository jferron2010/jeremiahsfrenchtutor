// Data models for the French writing tutor.
// All user facing text in this app avoids dashes, per the family rule.

enum GradeLevel { seven, eight }

enum FrenchStream { core, immersion }

/// Dictation speech speed. Slow is the default.
enum SpeechSpeed { slow, normal }

extension SpeechSpeedLabel on SpeechSpeed {
  String get label => this == SpeechSpeed.slow ? 'Lente' : 'Normale';
}

extension GradeLevelLabel on GradeLevel {
  String get label => this == GradeLevel.seven ? '7e année' : '8e année';
  int get number => this == GradeLevel.seven ? 7 : 8;
}

extension FrenchStreamLabel on FrenchStream {
  String get label =>
      this == FrenchStream.core ? 'Français de base' : 'Immersion française';
}

class Profile {
  final String name;
  final GradeLevel grade;
  final FrenchStream stream;

  const Profile({
    required this.name,
    required this.grade,
    required this.stream,
  });

  Profile copyWith({String? name, GradeLevel? grade, FrenchStream? stream}) {
    return Profile(
      name: name ?? this.name,
      grade: grade ?? this.grade,
      stream: stream ?? this.stream,
    );
  }
}

/// One sentence building exercise: put the words in the right order.
class SentenceItem {
  final String id;
  final GradeLevel grade;
  final FrenchStream stream;
  final List<String> words;
  final String correct;
  final String focus;

  /// Short English explanation of the same rule, shown under the French focus.
  final String focusEnglish;

  const SentenceItem({
    required this.id,
    required this.grade,
    required this.stream,
    required this.words,
    required this.correct,
    required this.focus,
    required this.focusEnglish,
  });
}

/// One verb exercise: pick the right form to complete the sentence.
class VerbItem {
  final String id;
  final GradeLevel grade;
  final FrenchStream stream;
  final String sentenceBefore;
  final String sentenceAfter;
  final String infinitive;
  final String tenseLabel;
  final List<String> options;
  final String answer;
  final String hint;

  /// Short English explanation of the same rule, shown under the French hint.
  final String hintEnglish;

  const VerbItem({
    required this.id,
    required this.grade,
    required this.stream,
    required this.sentenceBefore,
    required this.sentenceAfter,
    required this.infinitive,
    required this.tenseLabel,
    required this.options,
    required this.answer,
    required this.hint,
    required this.hintEnglish,
  });

  String get sentenceWithBlank => '$sentenceBefore ______ $sentenceAfter'.trim();
}

/// One dictation sentence, read aloud by the device.
class DictationItem {
  final String id;
  final GradeLevel grade;
  final FrenchStream stream;
  final String text;
  final String hint;

  /// Short English explanation of the same point, shown under the French hint.
  final String hintEnglish;

  const DictationItem({
    required this.id,
    required this.grade,
    required this.stream,
    required this.text,
    required this.hint,
    required this.hintEnglish,
  });
}

/// One paragraph writing prompt.
class WritingPrompt {
  final String id;
  final GradeLevel grade;
  final FrenchStream stream;
  final String title;
  final String genre;
  final String situation;
  final int minSentences;
  final List<String> targets;
  final List<String> helpWords;

  const WritingPrompt({
    required this.id,
    required this.grade,
    required this.stream,
    required this.title,
    required this.genre,
    required this.situation,
    required this.minSentences,
    required this.targets,
    required this.helpWords,
  });
}

class McQuestion {
  final String question;
  final List<String> options;
  final int answerIndex;

  /// Short English explanation of where the answer is in the text.
  final String explanationEnglish;

  const McQuestion({
    required this.question,
    required this.options,
    required this.answerIndex,
    required this.explanationEnglish,
  });
}

class ShortQuestion {
  final String question;
  final List<String> keywords;

  /// Short English explanation of where the answer is in the text.
  final String explanationEnglish;

  const ShortQuestion({
    required this.question,
    required this.keywords,
    required this.explanationEnglish,
  });
}

/// One reading passage with questions. Vocab ids link to the word bank.
class ReadingPassage {
  final String id;
  final GradeLevel grade;
  final FrenchStream stream;
  final String title;
  final String kind;
  final String text;
  final List<McQuestion> mcQuestions;
  final List<ShortQuestion> shortQuestions;
  final List<String> vocabIds;

  const ReadingPassage({
    required this.id,
    required this.grade,
    required this.stream,
    required this.title,
    required this.kind,
    required this.text,
    required this.mcQuestions,
    required this.shortQuestions,
    required this.vocabIds,
  });
}

/// One word bank entry.
class VocabWord {
  final String id;
  final String word;
  final String definition;
  final String example;
  final String theme;
  final GradeLevel grade;
  final FrenchStream stream;

  const VocabWord({
    required this.id,
    required this.word,
    required this.definition,
    required this.example,
    required this.theme,
    required this.grade,
    required this.stream,
  });
}
