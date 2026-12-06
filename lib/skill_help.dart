// Hint and walkthrough content for sprite skills.
// Pure text builders so tests can prove a walkthrough guides the
// boy without ever stating the final answer. French guidance comes
// first, English explanation follows, as everywhere in the app.

import 'feedback.dart';
import 'models.dart';

/// Guided steps for one exercise, in French and in English.
class WalkthroughContent {
  final List<String> frenchSteps;
  final List<String> englishSteps;

  const WalkthroughContent({
    required this.frenchSteps,
    required this.englishSteps,
  });

  String get allText => [...frenchSteps, ...englishSteps].join('\n');
}

String _redact(String text, String answer, {String replacement = 'la bonne forme'}) {
  if (answer.trim().isEmpty) return text;
  final pattern = RegExp(RegExp.escape(answer.trim()), caseSensitive: false);
  return text.replaceAll(pattern, replacement);
}

List<String> _sentencesOf(String text) {
  final parts = text
      .split(RegExp(r'(?<=[.!?])\s+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  return parts.isEmpty ? [text.trim()] : parts;
}

/// The first word of a sentence, punctuation trimmed, for hints.
String firstWordOf(String sentence) {
  final words = sentence.trim().split(RegExp(r'\s+'));
  if (words.isEmpty) return '';
  return words.first.replaceAll(RegExp(r'^[^\p{L}0-9]+|[^\p{L}0-9]+$', unicode: true), '');
}

/// Walkthrough for a sentence building exercise. Uses the focus
/// explanation as the rule, without listing the words in order.
WalkthroughContent phrasesWalkthrough(SentenceItem item) {
  final focus = _redact(item.focus, item.correct);
  return WalkthroughContent(
    frenchSteps: [
      'Cherche le sujet de la phrase. Le sujet dit de qui ou de quoi on parle.',
      'Cherche ensuite le verbe. Le verbe dit ce que le sujet fait ou ce qu\u2019il est.',
      'Place le sujet et le verbe en premier, puis ajoute le reste des mots pour compléter l\u2019idée.',
      'Règle à retenir : $focus',
      'Relis ta phrase à voix haute. Elle doit sonner juste du début à la fin.',
    ],
    englishSteps: [
      'Find the subject first. The subject tells who or what the sentence is about.',
      'Then find the verb. The verb tells what the subject does or is.',
      'Put the subject and the verb first, then add the remaining words to complete the idea.',
      'Rule to remember: ${_redact(item.focusEnglish, item.correct, replacement: 'the right sentence')}',
      'Read your sentence out loud. It should sound right from start to finish.',
    ],
  );
}

/// Walkthrough for a verb exercise. Walks the conjugation rule
/// stepwise from the hint content, with the answer redacted.
WalkthroughContent verbesWalkthrough(VerbItem item) {
  final hintSteps = [
    for (final sentence in _sentencesOf(item.hint))
      'Indice : ${_redact(sentence, item.answer)}',
  ];
  return WalkthroughContent(
    frenchSteps: [
      'Lis la phrase entière et trouve le sujet.',
      'Regarde le verbe demandé : ${item.infinitive}, au temps suivant : ${item.tenseLabel}.',
      ...hintSteps,
      'Élimine les formes qui ne s\u2019accordent pas avec le sujet, puis choisis celle qui reste.',
    ],
    englishSteps: [
      'Read the whole sentence and find the subject.',
      'Look at the verb asked for: ${item.infinitive}, in this tense: ${item.tenseLabel}.',
      'Hint: ${_redact(item.hintEnglish, item.answer, replacement: 'the right form')}',
      'Cross out the forms that do not agree with the subject, then pick the one that remains.',
    ],
  );
}

/// Word counts per listening chunk for a dictation sentence.
List<int> dictationChunkCounts(String text) {
  final words = text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  if (words <= 3) return [words];
  final first = (words / 3).ceil();
  final second = ((words - first) / 2).ceil();
  final third = words - first - second;
  return [first, second, third];
}

/// Walkthrough for a dictation sentence. Breaks the sentence into
/// listening chunks by word count, without showing any word.
WalkthroughContent dicteeWalkthrough(DictationItem item) {
  final chunks = dictationChunkCounts(item.text);
  final french = <String>[
    'Écoute la phrase entière une première fois sans écrire.',
  ];
  final english = <String>[
    'Listen to the whole sentence once without writing.',
  ];
  const ordinalsFr = ['premier', 'deuxième', 'troisième'];
  const ordinalsEn = ['first', 'second', 'third'];
  for (var i = 0; i < chunks.length; i++) {
    french.add(
      'Écoute le ${ordinalsFr[i]} groupe de ${chunks[i]} mots, puis écris seulement ce groupe.',
    );
    english.add(
      'Listen to the ${ordinalsEn[i]} group of ${chunks[i]} words, then write only that group.',
    );
  }
  french.add('Écoute encore une fois et vérifie chaque mot, surtout les accents.');
  english.add('Listen once more and check every word, especially the accents.');
  return WalkthroughContent(frenchSteps: french, englishSteps: english);
}

/// The one based number of the passage sentence that holds the
/// answer region, found by searching for the given keywords.
int lectureRelevantSentenceNumber(ReadingPassage passage, List<String> keywords) {
  final sentences = splitSentences(passage.text);
  final normalizedKeywords = [
    for (final k in keywords) normalizeFrench(k),
  ].where((k) => k.isNotEmpty).toList();
  for (var i = 0; i < sentences.length; i++) {
    final normalized = normalizeFrench(sentences[i]);
    for (final keyword in normalizedKeywords) {
      if (normalized.contains(keyword)) return i + 1;
    }
  }
  return 1;
}

/// Walkthrough for a reading question. Points to the sentence
/// region of the passage without quoting it or stating the answer.
WalkthroughContent lectureWalkthrough(
  ReadingPassage passage, {
  McQuestion? mcQuestion,
  ShortQuestion? shortQuestion,
}) {
  final keywords = shortQuestion != null
      ? shortQuestion.keywords
      : <String>[
          ...mcQuestion!.options[mcQuestion.answerIndex]
              .split(RegExp(r'\s+'))
              .where((w) => w.length > 3),
        ];
  final number = lectureRelevantSentenceNumber(passage, keywords);
  return WalkthroughContent(
    frenchSteps: [
      'Relis la question lentement et repère les mots importants.',
      'La réponse se cache dans la phrase numéro $number du texte. Relis seulement cette phrase.',
      'Cherche dans cette phrase les mots qui répondent à la question.',
      'Réponds avec l\u2019idée de cette phrase, sans copier tout le texte.',
    ],
    englishSteps: [
      'Read the question slowly and spot the important words.',
      'The answer hides in sentence number $number of the text. Read only that sentence again.',
      'Look in that sentence for the words that answer the question.',
      'Answer with the idea from that sentence, without copying the whole text.',
    ],
  );
}

/// Short answer hint: letter count and first letter guidance for
/// the first expected keyword, without giving the keyword itself.
String lectureShortHint(ShortQuestion question) {
  if (question.keywords.isEmpty) {
    return 'Indice : cherche la réponse dans le texte.';
  }
  final keyword = question.keywords.first.trim();
  final letters = keyword.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
  final firstLetter = letters.isEmpty ? '' : letters[0].toUpperCase();
  return 'Indice : cherche un mot de ${letters.length} lettres qui commence par $firstLetter.';
}

/// Splits a vocabulary word into readable parts for a walkthrough.
List<String> vocabWordParts(String word) {
  var core = word.trim();
  for (final article in ['l\u2019', "l'", 'le ', 'la ', 'les ', 'se ']) {
    if (core.toLowerCase().startsWith(article)) {
      core = core.substring(article.length);
      break;
    }
  }
  core = core.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
  if (core.length <= 3) return [core];
  final parts = <String>[];
  var index = 0;
  while (index < core.length) {
    final end = index + 3 <= core.length ? index + 3 : core.length;
    parts.add(core.substring(index, end));
    index = end;
  }
  if (parts.length > 1 && parts.last.length == 1) {
    parts[parts.length - 2] = parts[parts.length - 2] + parts.last;
    parts.removeLast();
  }
  return parts;
}

/// The example sentence with the target word blanked out, so the
/// context helps without giving the definition.
String vocabExampleBlanked(VocabWord word) {
  final parts = vocabWordParts(word.word);
  final core = parts.join();
  var example = word.example;
  if (core.isNotEmpty) {
    example = example.replaceAll(
      RegExp(RegExp.escape(core), caseSensitive: false),
      '___',
    );
  }
  return example;
}

/// Walkthrough for a vocabulary word. Breaks the word into parts
/// and gives the example context, without the definition.
WalkthroughContent vocabWalkthrough(VocabWord word) {
  final parts = vocabWordParts(word.word).join(' • ');
  final example = vocabExampleBlanked(word);
  return WalkthroughContent(
    frenchSteps: [
      'Découpe le mot en petites parties : $parts.',
      'Lis la phrase exemple avec le mot caché : $example',
      'Demande toi quel mot rend cette phrase logique.',
      'Pense au thème du mot : ${word.theme}.',
    ],
    englishSteps: [
      'Break the word into small parts: $parts.',
      'Read the example sentence with the word hidden: $example',
      'Ask yourself which word makes this sentence make sense.',
      'Think about the theme of the word: ${word.theme}.',
    ],
  );
}

/// A model sentence structure for a writing target. Shows the
/// shape to follow with blanks, never a finished sentence.
String ecritureHintModel(String target) {
  final t = target.toLowerCase();
  if (t.contains('passé composé')) {
    return 'Modèle : Hier, je ... avec ... . Ensuite, je ... aussi.';
  }
  if (t.contains('imparfait')) {
    return 'Modèle : Quand j\u2019étais ..., je ... souvent.';
  }
  if (t.contains('conditionnel') || t.contains('tu devrais')) {
    return 'Modèle : Tu devrais ... parce que ... .';
  }
  if (t.contains('futur')) {
    return 'Modèle : Demain, je ... avec ... .';
  }
  if (t.contains('superlatif')) {
    return 'Modèle : C\u2019est le plus ... de ... .';
  }
  if (t.contains("d'abord") || t.contains('ensuite') || t.contains('enfin')) {
    return 'Modèle : D\u2019abord, je ... . Ensuite, je ... . Enfin, je ... .';
  }
  if (t.contains('il faut')) {
    return 'Modèle : Il faut ... pour ... .';
  }
  if (t.contains('je pense que')) {
    return 'Modèle : Je pense que ... parce que ... .';
  }
  if (t.contains('selon moi')) {
    return 'Modèle : Selon moi, ... parce que ... .';
  }
  if (t.contains('parce que')) {
    return 'Modèle : Je ... parce que je ... .';
  }
  if (t.contains('plus-que-parfait')) {
    return 'Modèle : J\u2019avais ... avant ... .';
  }
  if (t.contains('discours rapporté')) {
    return 'Modèle : Il dit que ... .';
  }
  return 'Modèle : Je ... avec ... . Je ... aussi.';
}

/// Walkthrough for a writing round. Builds the text step by step
/// toward the target, without writing the boy sentence for him.
WalkthroughContent ecritureWalkthrough(String target, WritingPrompt prompt) {
  final model = ecritureHintModel(target);
  return WalkthroughContent(
    frenchSteps: [
      'Choisis un sujet clair pour ta première phrase.',
      'Ajoute un verbe qui dit ce que le sujet fait.',
      'Ajoute l\u2019élément demandé par ton but : $target',
      'Suis cette forme : $model',
      'Écris une deuxième phrase qui continue ton idée.',
      'Vérifie la majuscule au début et le point à la fin de chaque phrase.',
    ],
    englishSteps: [
      'Choose a clear subject for your first sentence.',
      'Add a verb that says what the subject does.',
      'Add the element your goal asks for.',
      'Follow this shape: $model',
      'Write a second sentence that continues your idea.',
      'Check the capital letter at the start and the end mark of every sentence.',
    ],
  );
}
