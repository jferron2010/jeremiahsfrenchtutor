// Rule based feedback for paragraph writing, short answers and dictation.
// All checks are simple and explainable, no network, no model.

import 'models.dart';

class FeedbackItem {
  final bool passed;
  final String message;

  /// Short English explanation of the rule or the mistake. French stays
  /// first in the app, English is the explanation layer.
  final String english;

  const FeedbackItem({
    required this.passed,
    required this.message,
    required this.english,
  });
}

/// Remove accents, lower case, remove punctuation, collapse spaces.
String normalizeFrench(String text) {
  const accents = {
    'à': 'a', 'â': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'î': 'i', 'ï': 'i',
    'ô': 'o', 'ö': 'o',
    'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c',
    'À': 'a', 'Â': 'a', 'Ä': 'a',
    'É': 'e', 'È': 'e', 'Ê': 'e', 'Ë': 'e',
    'Î': 'i', 'Ï': 'i',
    'Ô': 'o', 'Ö': 'o',
    'Ù': 'u', 'Û': 'u', 'Ü': 'u',
    'Ç': 'c',
  };
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(accents[ch] ?? ch);
  }
  final lowered = buffer.toString().toLowerCase();
  final noPunct = lowered.replaceAll(RegExp(r"[^a-z0-9\s']"), ' ');
  return noPunct.replaceAll(RegExp(r'\s+'), ' ').trim();
}

List<String> splitSentences(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return [];
  final parts = trimmed.split(RegExp(r'(?<=[.!?])\s+'));
  return parts.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
}

int countWords(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return 0;
  return trimmed.split(RegExp(r'\s+')).length;
}

/// Words that follow avoir in the passe compose. This check runs on the
/// raw text (accents kept) so that a is not confused with à.
const _avoirDeterminers = {
  'un', 'une', 'des', 'le', 'la', 'les', 'du', 'de', 'deux', 'trois',
  'mon', 'ma', 'mes', 'ton', 'ta', 'tes', 'son', 'sa', 'ses',
  'ce', 'cette', 'ces', 'notre', 'nos', 'votre', 'vos', 'leur', 'leurs',
  'chaque', 'tout', 'tous', 'toute', 'toutes', 'aucun', 'plus', 'moins',
  'beaucoup', 'peu', 'trop', 'assez', 'très',
};

const _avoirIrregulars = {
  'fait', 'dit', 'mis', 'pris', 'écrit', 'ouvert', 'compris', 'appris',
  'conduit', 'construit', 'répondu', 'attendu', 'entendu', 'perdu',
  'vendu', 'rendu', 'eu', 'été', 'vu', 'bu', 'lu', 'plu', 'su', 'pu',
};

/// Etre verbs in the passe compose, with accents kept, plus the
/// common pronominal participles (levé, couché, lavé and friends).
const _etreParticiples = {
  'allé', 'allée', 'allés', 'allées',
  'venu', 'venue', 'venus', 'venues',
  'parti', 'partie', 'partis', 'parties',
  'sorti', 'sortie', 'sortis', 'sorties',
  'resté', 'restée', 'restés', 'restées',
  'tombé', 'tombée', 'tombés', 'tombées',
  'arrivé', 'arrivée', 'arrivés', 'arrivées',
  'entré', 'entrée', 'entrés', 'entrées',
  'monté', 'montée', 'montés', 'montées',
  'descendu', 'descendue', 'descendus', 'descendues',
  'retourné', 'retournée', 'retournés', 'retournées',
  'devenu', 'devenue', 'devenus', 'devenues',
  'né', 'née', 'nés', 'nées',
  'mort', 'morte', 'morts', 'mortes',
  'passé', 'passée', 'passés', 'passées',
  'levé', 'levée', 'levés', 'levées',
  'couché', 'couchée', 'couchés', 'couchées',
  'lavé', 'lavée', 'lavés', 'lavées',
  'habillé', 'habillée', 'habillés', 'habillées',
  'préparé', 'préparée', 'préparés', 'préparées',
  'amusé', 'amusée', 'amusés', 'amusées',
  'promené', 'promenée', 'promenés', 'promenées',
  'arrêté', 'arrêtée', 'arrêtés', 'arrêtées',
  'assis', 'assise', 'assises',
  'endormi', 'endormie', 'endormis', 'endormies',
  'réveillé', 'réveillée', 'réveillés', 'réveillées',
};

bool _hasPasseCompose(String raw) {
  final cleaned = raw
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-zàâäéèêëîïôöùûüç\s']"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final words = cleaned.split(RegExp(r"[\s']+"));
  for (var i = 0; i + 1 < words.length; i++) {
    final aux = words[i];
    final next = words[i + 1];
    if (aux == 'ai' || aux == 'as' || aux == 'a' || aux == 'avons' || aux == 'avez' || aux == 'ont') {
      if (_avoirDeterminers.contains(next)) continue;
      if (_avoirIrregulars.contains(next)) return true;
      if (next.length >= 3 && next.endsWith('é')) return true;
      if (next.length >= 3 && next.endsWith('i')) return true;
      if (next.length >= 2 && next.endsWith('u') && next != 'du') return true;
    }
    if (aux == 'suis' || aux == 'es' || aux == 'est' || aux == 'sommes' || aux == 'êtes' || aux == 'sont') {
      if (_etreParticiples.contains(next)) return true;
    }
  }
  return false;
}

bool _hasImparfait(String normalized) {
  return RegExp(r"\w+(ais|ait|ions|iez|aient)\b").hasMatch(normalized);
}

bool _hasConditionnel(String normalized) {
  return RegExp(r"\w+(rais|rait|rions|riez|raient)\b").hasMatch(normalized);
}

bool _hasFutur(String normalized) {
  return RegExp(r"\w+(rai|ras|ra|rons|rez|ront)\b").hasMatch(normalized);
}

/// Check one writing target from a prompt. Returns null when the target
/// cannot be checked automatically.
bool? checkTarget(String target, String normalized, String raw) {
  final t = target.toLowerCase();
  if (t.contains('passé composé')) return _hasPasseCompose(raw);
  if (t.contains('imparfait')) return _hasImparfait(normalized);
  if (t.contains('conditionnel')) return _hasConditionnel(normalized);
  if (t.contains('futur')) return _hasFutur(normalized);
  if (t.contains('superlatif')) {
    return normalized.contains('le plus') ||
        normalized.contains('la plus') ||
        normalized.contains('les plus') ||
        normalized.contains('le moins') ||
        normalized.contains('la moins');
  }
  if (t.contains("d'abord")) return normalized.contains("d'abord") || normalized.contains('dabord');
  if (t.contains('ensuite')) return normalized.contains('ensuite');
  if (t.contains('enfin')) return normalized.contains('enfin');
  if (t.contains('tu devrais')) return normalized.contains('devrais');
  if (t.contains('il faut')) return normalized.contains('il faut');
  if (t.contains('je pense que')) return normalized.contains('je pense que');
  if (t.contains('selon moi')) return normalized.contains('selon moi');
  if (t.contains('parce que')) return normalized.contains('parce que');
  if (t.contains('plus-que-parfait')) {
    return RegExp(r"\b(avai[st]|avions|aviez|avaient)\s+\w+").hasMatch(normalized);
  }
  if (t.contains('discours rapporté')) {
    return normalized.contains('dit que') ||
        normalized.contains('demande si') ||
        normalized.contains('a dit que');
  }
  return null;
}

/// Full analysis of a paragraph against a prompt.
List<FeedbackItem> analyzeParagraph(String text, WritingPrompt prompt) {
  final items = <FeedbackItem>[];
  final trimmed = text.trim();
  if (trimmed.isEmpty) {
    return const [
      FeedbackItem(
        passed: false,
        message: 'Ton texte est vide. Écris quelques phrases, puis vérifie.',
        english: 'Your text is empty. Write a few sentences, then check it.',
      ),
    ];
  }
  final sentences = splitSentences(trimmed);
  final normalized = normalizeFrench(trimmed);

  final first = trimmed[0];
  final startsCapital =
      first == first.toUpperCase() && first != first.toLowerCase();
  items.add(
    FeedbackItem(
      passed: startsCapital,
      message: 'Ton texte commence par une majuscule.',
      english: startsCapital
          ? 'Right. Your text starts with a capital letter, as every sentence should.'
          : 'Start your text with a capital letter. Every sentence starts with one.',
    ),
  );

  final last = trimmed[trimmed.length - 1];
  final endsWithMark = last == '.' || last == '!' || last == '?';
  items.add(
    FeedbackItem(
      passed: endsWithMark,
      message: 'Ton texte se termine par un point, un point d\u2019exclamation ou un point d\u2019interrogation.',
      english: endsWithMark
          ? 'Right. Your text ends with an end mark, so the reader knows the sentence is finished.'
          : 'End your text with a period, an exclamation mark, or a question mark. Every sentence needs an end mark.',
    ),
  );

  final enoughSentences = sentences.length >= prompt.minSentences;
  items.add(
    FeedbackItem(
      passed: enoughSentences,
      message:
          'Tu as écrit ${sentences.length} phrase${sentences.length > 1 ? 's' : ''}. Le but est d\u2019en écrire au moins ${prompt.minSentences}.',
      english: enoughSentences
          ? 'You wrote enough sentences to develop your idea. The goal was at least ${prompt.minSentences}.'
          : 'You wrote ${sentences.length} sentences, the goal is at least ${prompt.minSentences}. Add more sentences to develop your idea.',
    ),
  );

  final allCapitals = sentences.every((s) {
    final c = s[0];
    return c == c.toUpperCase() && c != c.toLowerCase();
  });
  items.add(
    FeedbackItem(
      passed: allCapitals,
      message: 'Chaque phrase commence par une majuscule.',
      english: allCapitals
          ? 'Every sentence starts with a capital letter. That is the rule in French and in English.'
          : 'Every sentence must start with a capital letter. Check the start of each sentence.',
    ),
  );

  final noDoubleSpace = !trimmed.contains('  ');
  items.add(
    FeedbackItem(
      passed: noDoubleSpace,
      message: 'Il n\u2019y a pas de double espace dans ton texte.',
      english: noDoubleSpace
          ? 'No double spaces. Clean spacing makes your text easier to read.'
          : 'You have a double space somewhere. One space between words is enough.',
    ),
  );

  for (final target in prompt.targets) {
    final result = checkTarget(target, normalized, trimmed);
    if (result == null) continue;
    items.add(
      FeedbackItem(
        passed: result,
        message: result ? 'Bien, tu as réussi, $target.' : 'Essaie encore, $target.',
        english: targetEnglish(target, result),
      ),
    );
  }

  final lower = trimmed.toLowerCase();
  final ageMatch = RegExp(r"je suis \w+ ans").hasMatch(lower);
  if (ageMatch) {
    items.add(
      const FeedbackItem(
        passed: false,
        message: "Pour l'âge, on dit j'ai, pas je suis. Exemple, j'ai douze ans.",
        english: 'In French you say j\u2019ai douze ans, not je suis. In English it is I am twelve, but French uses the verb avoir for age.',
      ),
    );
  }
  const accentWords = {
    'tres': 'très',
    'apres': 'après',
    'ecole': 'école',
    'eleve': 'élève',
    'francais': 'français',
  };
  for (final entry in accentWords.entries) {
    if (RegExp('\\b${entry.key}\\b').hasMatch(lower)) {
      items.add(
        FeedbackItem(
          passed: false,
          message: 'Attention aux accents, on écrit ${entry.value}.',
          english: 'Accents are part of French spelling. The word is ${entry.value}, with its accent. English has no accents, so this is a French only rule.',
        ),
      );
    }
  }

  return items;
}

/// English explanation of a writing target, for the feedback layer.
/// French stays first in the app, English explains the rule or the mistake.
String targetEnglish(String target, bool passed) {
  final t = target.toLowerCase();
  if (t.contains('présent et le passé composé')) {
    return passed
        ? 'You mixed the present and the passé composé as the text needed.'
        : 'Use the present for what is true now and the passé composé for what happened.';
  }
  if (t.contains('passé composé')) {
    return passed
        ? 'You used the passé composé, the past tense for finished actions. It is formed with avoir or être plus the past participle.'
        : 'Use the passé composé, the past tense for finished actions, with avoir or être plus the past participle.';
  }
  if (t.contains('plus-que-parfait')) {
    return passed
        ? 'You used the plus-que-parfait, the past before the past. In English it is had plus the past participle.'
        : 'Use the plus-que-parfait for an action that happened before another past action. In English it is had plus the past participle.';
  }
  if (t.contains('imparfait')) {
    return passed
        ? 'You used the imparfait, the past tense for background and habits. It describes what was going on.'
        : 'Use the imparfait, the past tense for background and habits, to describe what was going on.';
  }
  if (t.contains('conditionnel')) {
    return passed
        ? 'You used the conditionnel, for polite requests, advice, or dreams. In English it is would.'
        : 'Use the conditionnel, for a polite request or advice. In English it is would.';
  }
  if (t.contains('futur')) {
    return passed
        ? 'You used the futur simple, for something that will happen. In English it is will.'
        : 'Use the futur simple, for something that will happen. In English it is will.';
  }
  if (t.contains('superlatif')) {
    return passed
        ? 'You used the superlatif, le plus or la plus, to compare one thing with a whole group. In English it is the most.'
        : 'Use the superlatif, le plus or la plus, to say one thing is the most in a group.';
  }
  if (t.contains("d'abord") || t.contains('ensuite') || t.contains('enfin')) {
    return passed
        ? 'You used d\u2019abord, ensuite, enfin to order your story. In English they are first, then, finally.'
        : 'Use d\u2019abord, ensuite, enfin to put your story in order. In English they are first, then, finally.';
  }
  if (t.contains('tu devrais')) {
    return passed
        ? 'You used tu devrais, the polite way to give advice. In English it is you should.'
        : 'Use tu devrais to give advice politely. In English it is you should.';
  }
  if (t.contains('il faut')) {
    return passed
        ? 'You used il faut, to say what must be done. In English it is you have to.'
        : 'Use il faut with an infinitive to say what must be done.';
  }
  if (t.contains('je pense que')) {
    return passed
        ? 'You started with je pense que, to give your opinion. In English it is I think that.'
        : 'Start with je pense que to give your opinion. In English it is I think that.';
  }
  if (t.contains('selon moi')) {
    return passed
        ? 'You used selon moi to give your opinion. In English it is in my opinion.'
        : 'Use selon moi to give your opinion. In English it is in my opinion.';
  }
  if (t.contains('parce que')) {
    return passed
        ? 'You used parce que to give a reason. In English it is because.'
        : 'Use parce que to give a reason. In English it is because.';
  }
  if (t.contains('discours rapporté')) {
    return passed
        ? 'You used reported speech, to tell what someone said. In English the tense shifts back, just like in French.'
        : 'Use reported speech, with que or si, to tell what someone said.';
  }
  if (t.contains('salutation')) {
    return passed
        ? 'You opened and closed with a greeting, as a letter should.'
        : 'Start with a greeting and end with one, as a letter should.';
  }
  if (t.contains('adjectif')) {
    return passed
        ? 'Your adjectives agree with the nouns. In French adjectives change for feminine and plural, in English they never change.'
        : 'Make each adjective agree with its noun, feminine and plural, as French requires.';
  }
  if (t.contains('raison') || t.contains('argument')) {
    return passed
        ? 'You gave reasons to support your opinion. Reasons make an opinion convincing, in French and in English.'
        : 'Give reasons to support your opinion, using parce que.';
  }
  if (t.contains('opinion')) {
    return passed
        ? 'You stated your opinion clearly at the start.'
        : 'State your opinion clearly at the start, so the reader knows what you think.';
  }
  if (t.contains('questions complètes')) {
    return passed
        ? 'Your questions are complete, with a subject and a verb.'
        : 'Write complete questions, each with a subject and a verb.';
  }
  if (t.contains('phrases complètes')) {
    return passed
        ? 'Your sentences are complete, with a subject and a verb.'
        : 'Write complete sentences, each with a subject and a verb.';
  }
  if (t.contains('conclusion')) {
    return passed
        ? 'You ended with a conclusion that sums up your text.'
        : 'End with a conclusion that sums up what you said.';
  }
  if (t.contains('suspense')) {
    return passed
        ? 'You built suspense with words like soudain. That keeps the reader curious.'
        : 'Build suspense with words like soudain or tout à coup.';
  }
  if (t.contains('décris')) {
    return passed
        ? 'You described with details, so the reader can picture it.'
        : 'Describe with details, using adjectives, so the reader can picture it.';
  }
  if (t.contains('où tu es') || t.contains('dis où')) {
    return passed
        ? 'You said where you are and what you are doing.'
        : 'Say where you are and what you are doing.';
  }
  if (t.contains('pourquoi')) {
    return passed
        ? 'You explained why, which makes your text convincing.'
        : 'Explain why, with a reason.';
  }
  if (t.contains('préféré')) {
    return passed
        ? 'You said what you liked best.'
        : 'Say what you liked best and why.';
  }
  if (t.contains('qui, quoi, où et quand')) {
    return passed
        ? 'You covered who, what, where, and when, the four facts a news article needs.'
        : 'Say who, what, where, and when, the four facts a news article needs.';
  }
  if (t.contains('phrases claires')) {
    return passed
        ? 'Your sentences are clear and short, easy to read.'
        : 'Keep your sentences clear and short, one idea per sentence.';
  }
  if (t.contains('présent')) {
    return passed
        ? 'You used the present tense to describe what is true now.'
        : 'Use the present tense to describe what is true now.';
  }
  return passed
      ? 'You did what the goal asked for.'
      : 'Read the goal again and try to use it in your text.';
}

/// A short written answer is accepted when it contains any expected keyword.
bool checkShortAnswer(String answer, List<String> keywords) {
  final normalized = normalizeFrench(answer);
  for (final keyword in keywords) {
    if (normalized.contains(normalizeFrench(keyword))) return true;
  }
  return false;
}

enum WordStatus { correct, accent, wrong }

class DictationWord {
  final String expected;
  final String typed;
  final WordStatus status;

  const DictationWord({
    required this.expected,
    required this.typed,
    required this.status,
  });
}

String _stripPunctuation(String word) {
  return word.replaceAll(RegExp(r"^[^\p{L}0-9']+|[^\p{L}0-9']+$", unicode: true), '');
}

/// Compare a typed dictation with the expected sentence, word by word.
List<DictationWord> scoreDictation(String expected, String typed) {
  final expectedWords = expected
      .split(RegExp(r'\s+'))
      .map(_stripPunctuation)
      .where((w) => w.isNotEmpty)
      .toList();
  final typedWords = typed
      .split(RegExp(r'\s+'))
      .map(_stripPunctuation)
      .where((w) => w.isNotEmpty)
      .toList();
  final results = <DictationWord>[];
  for (var i = 0; i < expectedWords.length; i++) {
    final exp = expectedWords[i];
    final got = i < typedWords.length ? typedWords[i] : '';
    if (got.isEmpty) {
      results.add(DictationWord(expected: exp, typed: got, status: WordStatus.wrong));
    } else if (got.toLowerCase() == exp.toLowerCase()) {
      results.add(DictationWord(expected: exp, typed: got, status: WordStatus.correct));
    } else if (normalizeFrench(got) == normalizeFrench(exp)) {
      results.add(DictationWord(expected: exp, typed: got, status: WordStatus.accent));
    } else {
      results.add(DictationWord(expected: exp, typed: got, status: WordStatus.wrong));
    }
  }
  return results;
}

int dictationPoints(List<DictationWord> words) {
  var points = 0;
  for (final w in words) {
    if (w.status == WordStatus.correct) points += 2;
    if (w.status == WordStatus.accent) points += 1;
  }
  return points;
}

/// Short English summary of a dictation result, explaining what the
/// colours mean and what went wrong, if anything.
String dictationEnglishSummary(List<DictationWord> words) {
  final wrong = words.where((w) => w.status == WordStatus.wrong).length;
  final accent = words.where((w) => w.status == WordStatus.accent).length;
  if (wrong == 0 && accent == 0) {
    return 'Perfect. You heard every word exactly right, including the accents.';
  }
  if (wrong == 0) {
    return 'Almost perfect. The orange words are right but need an accent. In French, accents are part of the spelling.';
  }
  return 'Some words are different from the sentence. The correct word is shown in brackets. Listen to the sentence again and try to hear it.';
}
