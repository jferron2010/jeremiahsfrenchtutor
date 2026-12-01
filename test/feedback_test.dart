// Unit tests for the rule based feedback engine.

import 'package:flutter_test/flutter_test.dart';
import 'package:french_writing_tutor/feedback.dart';
import 'package:french_writing_tutor/models.dart';

void main() {
  group('normalizeFrench', () {
    test('removes accents and lower cases', () {
      expect(normalizeFrench('Élève Très Après'), 'eleve tres apres');
    });

    test('removes punctuation and collapses spaces', () {
      expect(normalizeFrench('Bonjour,  mon ami!'), 'bonjour mon ami');
    });
  });

  group('splitSentences', () {
    test('splits on sentence ends', () {
      expect(splitSentences('Bonjour. Comment vas-tu? Bien!'), hasLength(3));
    });

    test('empty text gives no sentences', () {
      expect(splitSentences('   '), isEmpty);
    });
  });

  group('analyzeParagraph', () {
    const prompt = WritingPrompt(
      id: 'test',
      grade: GradeLevel.seven,
      stream: FrenchStream.core,
      title: 'Test',
      genre: 'Test',
      situation: 'Test.',
      minSentences: 4,
      targets: ['Utilise le passé composé deux fois'],
      helpWords: [],
    );

    test('a good paragraph passes every check', () {
      const text =
          "Bonjour mon ami! Je suis en vacances à la plage. Hier, j'ai nagé dans les vagues et j'ai construit un château de sable. Le soleil est beau et je suis content. Salut!";
      final items = analyzeParagraph(text, prompt);
      expect(items.every((i) => i.passed), isTrue, reason: items.map((i) => i.message).join(' | '));
    });

    test('empty text fails with a clear message', () {
      final items = analyzeParagraph('   ', prompt);
      expect(items, hasLength(1));
      expect(items.first.passed, isFalse);
    });

    test('missing capital at the start fails', () {
      final items = analyzeParagraph(
        "bonjour mon ami. Je suis en vacances. Hier, j'ai nagé. Le soleil est beau.",
        prompt,
      );
      expect(items.any((i) => !i.passed && i.message.contains('majuscule')), isTrue);
    });

    test('missing end punctuation fails', () {
      final items = analyzeParagraph(
        "Bonjour mon ami. Je suis en vacances. Hier, j'ai nagé. Le soleil est beau",
        prompt,
      );
      expect(items.any((i) => !i.passed && i.message.contains('point')), isTrue);
    });

    test('too few sentences fails', () {
      final items = analyzeParagraph("Bonjour. Je suis content.", prompt);
      expect(items.any((i) => !i.passed && i.message.contains('au moins 4')), isTrue);
    });

    test('je suis douze ans is flagged', () {
      final items = analyzeParagraph(
        "Bonjour. Je suis douze ans. J'aime le soccer. Le soleil est beau.",
        prompt,
      );
      expect(items.any((i) => !i.passed && i.message.contains("j'ai douze ans")), isTrue);
    });

    test('missing accents are flagged', () {
      final items = analyzeParagraph(
        "Bonjour. Je vais a l'ecole. J'aime le francais. Le soleil est beau.",
        prompt,
      );
      expect(items.any((i) => !i.passed && i.message.contains('école')), isTrue);
      expect(items.any((i) => !i.passed && i.message.contains('français')), isTrue);
    });

    test('il a la grippe is not flagged as an error', () {
      final items = analyzeParagraph(
        "Bonjour. Il a la grippe. J'ai nagé hier. Le soleil est beau.",
        prompt,
      );
      expect(items.any((i) => !i.passed && i.message.contains('Attention aux accents')), isFalse);
    });

    test('passe compose target fails when absent', () {
      final items = analyzeParagraph(
        "Bonjour. Je suis content. Le soleil est beau. J'aime le soccer.",
        prompt,
      );
      final target = items.firstWhere((i) => i.message.contains('passé composé'));
      expect(target.passed, isFalse);
    });

    test('double spaces fail', () {
      final items = analyzeParagraph(
        "Bonjour.  Je suis content. J'ai nagé. Le soleil est beau.",
        prompt,
      );
      expect(items.any((i) => !i.passed && i.message.contains('double espace')), isTrue);
    });
  });

  group('checkTarget', () {
    test('imparfait is detected', () {
      expect(checkTarget('Utilise l\u2019imparfait', normalizeFrench('Il pleuvait.'), ''), isTrue);
      expect(checkTarget('Utilise l\u2019imparfait', normalizeFrench('Il pleut.'), ''), isFalse);
    });

    test('conditionnel is detected', () {
      expect(checkTarget('Utilise le conditionnel', normalizeFrench('Je voudrais partir.'), ''), isTrue);
    });

    test('superlatif is detected', () {
      expect(checkTarget('Utilise le superlatif', normalizeFrench('Elle est la plus rapide.'), ''), isTrue);
      expect(checkTarget('Utilise le superlatif', normalizeFrench('Elle est rapide.'), ''), isFalse);
    });

    test('unknown targets return null', () {
      expect(checkTarget('Dis où tu es', normalizeFrench('Je suis ici.'), ''), isNull);
    });
  });

  group('checkShortAnswer', () {
    test('accepts a keyword, ignoring accents and case', () {
      expect(checkShortAnswer("Il m'écoute", ['écoute', 'rire']), isTrue);
      expect(checkShortAnswer('Il ECOUTE bien', ['écoute']), isTrue);
    });

    test('rejects an answer without any keyword', () {
      expect(checkShortAnswer('Je ne sais pas', ['écoute', 'rire']), isFalse);
    });
  });

  group('scoreDictation', () {
    test('exact match is all correct', () {
      final words = scoreDictation('Je mange une pomme.', 'Je mange une pomme');
      expect(words.every((w) => w.status == WordStatus.correct), isTrue);
      expect(dictationPoints(words), 8);
    });

    test('accent mistakes count as accent status', () {
      final words = scoreDictation('Les élèves sont contents.', 'Les eleves sont contents.');
      expect(words[1].status, WordStatus.accent);
      expect(dictationPoints(words), 7);
    });

    test('wrong and missing words are wrong', () {
      final words = scoreDictation('Le chat dort sous la table.', 'Le chien dort');
      expect(words[1].status, WordStatus.wrong);
      expect(words[4].status, WordStatus.wrong);
      expect(words[5].status, WordStatus.wrong);
    });

    test('case does not matter', () {
      final words = scoreDictation('Je mange une pomme.', 'je MANGE une pomme.');
      expect(words.every((w) => w.status == WordStatus.correct), isTrue);
    });
  });

  group('English explanations in writing feedback', () {
    const prompt = WritingPrompt(
      id: 'test',
      grade: GradeLevel.seven,
      stream: FrenchStream.core,
      title: 'Test',
      genre: 'Test',
      situation: 'Test.',
      minSentences: 4,
      targets: ['Utilise le passé composé deux fois'],
      helpWords: [],
    );

    test('every feedback item carries an English explanation', () {
      const text =
          "Bonjour mon ami! Je suis en vacances à la plage. Hier, j'ai nagé dans les vagues et j'ai construit un château de sable. Le soleil est beau et je suis content. Salut!";
      final items = analyzeParagraph(text, prompt);
      expect(items, isNotEmpty);
      for (final item in items) {
        expect(item.english, isNotEmpty, reason: item.message);
        expect(item.english.contains('\u2014'), isFalse, reason: item.english);
        expect(item.english.contains('\u2013'), isFalse, reason: item.english);
        expect(item.english.contains(' - '), isFalse, reason: item.english);
      }
    });

    test('a fully correct paragraph still shows English notes on why', () {
      const text =
          "Bonjour mon ami! Je suis en vacances à la plage. Hier, j'ai nagé dans les vagues et j'ai construit un château de sable. Le soleil est beau et je suis content. Salut!";
      final items = analyzeParagraph(text, prompt);
      expect(items.every((i) => i.passed), isTrue);
      expect(items.every((i) => i.english.isNotEmpty), isTrue);
      final target = items.firstWhere((i) => i.message.contains('passé composé'));
      expect(target.english, contains('passé composé'));
    });

    test('a failed check explains the rule in English', () {
      final items = analyzeParagraph(
        "Bonjour. Je suis content. Le soleil est beau. J'aime le soccer.",
        prompt,
      );
      final target = items.firstWhere((i) => i.message.contains('passé composé'));
      expect(target.passed, isFalse);
      expect(target.english, contains('passé composé'));
      expect(target.english, contains('avoir'));
    });

    test('targetEnglish covers the grammar targets', () {
      expect(targetEnglish('Utilise le passé composé deux fois', true), contains('passé composé'));
      expect(targetEnglish('Utilise l\u2019imparfait pour le décor', false), contains('imparfait'));
      expect(targetEnglish('Utilise le conditionnel une fois', true), contains('would'));
      expect(targetEnglish('Utilise le superlatif une fois', true), contains('most'));
      expect(targetEnglish('Utilise tu devrais deux fois', true), contains('you should'));
      expect(targetEnglish('Donne une raison avec parce que', false), contains('because'));
    });

    test('dictation summary explains each outcome in English', () {
      final perfect = scoreDictation('Je mange une pomme.', 'Je mange une pomme');
      expect(dictationEnglishSummary(perfect), contains('Perfect'));
      final accent = scoreDictation('Les élèves sont contents.', 'Les eleves sont contents.');
      expect(dictationEnglishSummary(accent), contains('accent'));
      final wrong = scoreDictation('Le chat dort.', 'Le chien dort.');
      expect(dictationEnglishSummary(wrong), contains('different'));
    });
  });
}
