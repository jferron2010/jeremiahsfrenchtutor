// Rule based feedback for paragraph writing, short answers and dictation.
// All checks are simple and explainable, no network, no model.

import 'models.dart';

class FeedbackItem {
  final bool passed;
  final String message;

  const FeedbackItem({required this.passed, required this.message});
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
      FeedbackItem(passed: false, message: 'Ton texte est vide. Écris quelques phrases, puis vérifie.'),
    ];
  }
  final sentences = splitSentences(trimmed);
  final normalized = normalizeFrench(trimmed);

  final first = trimmed[0];
  items.add(
    FeedbackItem(
      passed: first == first.toUpperCase() && first != first.toLowerCase(),
      message: 'Ton texte commence par une majuscule.',
    ),
  );

  final last = trimmed[trimmed.length - 1];
  items.add(
    FeedbackItem(
      passed: last == '.' || last == '!' || last == '?',
      message: 'Ton texte se termine par un point, un point d\u2019exclamation ou un point d\u2019interrogation.',
    ),
  );

  items.add(
    FeedbackItem(
      passed: sentences.length >= prompt.minSentences,
      message:
          'Tu as écrit ${sentences.length} phrase${sentences.length > 1 ? 's' : ''}. Le but est d\u2019en écrire au moins ${prompt.minSentences}.',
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
    ),
  );

  items.add(
    FeedbackItem(
      passed: !trimmed.contains('  '),
      message: 'Il n\u2019y a pas de double espace dans ton texte.',
    ),
  );

  for (final target in prompt.targets) {
    final result = checkTarget(target, normalized, trimmed);
    if (result == null) continue;
    items.add(
      FeedbackItem(
        passed: result,
        message: result ? 'Bien, tu as réussi, $target.' : 'Essaie encore, $target.',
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
        ),
      );
    }
  }

  return items;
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
