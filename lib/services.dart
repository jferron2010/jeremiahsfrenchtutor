// Local progress storage and text to speech.
// Everything works offline. No account, no network, no ads.

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Scores and word bank, stored on the device only.
class ProgressService extends ChangeNotifier {
  final SharedPreferences prefs;

  ProgressService(this.prefs);

  static Future<ProgressService> load() async {
    final prefs = await SharedPreferences.getInstance();
    return ProgressService(prefs);
  }

  // Profile
  bool get hasProfile => prefs.getBool('hasProfile') ?? false;

  Profile get profile {
    final grade = prefs.getInt('grade') ?? 7;
    final stream = prefs.getString('stream') ?? 'core';
    return Profile(
      name: prefs.getString('name') ?? 'Jeremiah',
      grade: grade == 8 ? GradeLevel.eight : GradeLevel.seven,
      stream: stream == 'immersion' ? FrenchStream.immersion : FrenchStream.core,
    );
  }

  Future<void> saveProfile(Profile profile) async {
    await prefs.setBool('hasProfile', true);
    await prefs.setString('name', profile.name);
    await prefs.setInt('grade', profile.grade.number);
    await prefs.setString(
      'stream',
      profile.stream == FrenchStream.immersion ? 'immersion' : 'core',
    );
    notifyListeners();
  }

  // Scores per skill: correct and total attempts.
  int correctFor(String skill) => prefs.getInt('correct_$skill') ?? 0;
  int totalFor(String skill) => prefs.getInt('total_$skill') ?? 0;

  Future<void> recordAttempt(String skill, bool correct) async {
    await prefs.setInt('total_$skill', totalFor(skill) + 1);
    if (correct) {
      await prefs.setInt('correct_$skill', correctFor(skill) + 1);
    }
    await _touchStreak();
    notifyListeners();
  }

  Future<void> recordPoints(String skill, int points, int maxPoints) async {
    await prefs.setInt('total_$skill', totalFor(skill) + maxPoints);
    await prefs.setInt('correct_$skill', correctFor(skill) + points);
    await _touchStreak();
    notifyListeners();
  }

  // Streak in days.
  int get streakDays => prefs.getInt('streakDays') ?? 0;
  String? get lastPracticeDate => prefs.getString('lastPracticeDate');

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _touchStreak() async {
    final today = _todayKey();
    final last = lastPracticeDate;
    if (last == today) return;
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final yesterdayKey =
        '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
    final streak = last == yesterdayKey ? streakDays + 1 : 1;
    await prefs.setString('lastPracticeDate', today);
    await prefs.setInt('streakDays', streak);
  }

  // Word bank.
  Set<String> get knownWordIds =>
      prefs.getStringList('knownWords')?.toSet() ?? <String>{};
  Set<String> get introducedWordIds =>
      prefs.getStringList('introducedWords')?.toSet() ?? <String>{};

  bool isKnown(String id) => knownWordIds.contains(id);
  bool isIntroduced(String id) => introducedWordIds.contains(id);

  Future<void> markIntroduced(List<String> ids) async {
    final current = introducedWordIds..addAll(ids);
    await prefs.setStringList('introducedWords', current.toList());
    notifyListeners();
  }

  Future<void> markKnown(String id) async {
    final current = knownWordIds..add(id);
    await prefs.setStringList('knownWords', current.toList());
    notifyListeners();
  }

  Future<void> toggleKnown(String id) async {
    final current = knownWordIds;
    if (current.contains(id)) {
      current.remove(id);
    } else {
      current.add(id);
    }
    await prefs.setStringList('knownWords', current.toList());
    notifyListeners();
  }

  Future<void> resetAll() async {
    await prefs.clear();
    notifyListeners();
  }
}

/// Pick the clearest French voice from the list the device or browser
/// offers. Natural and enhanced voices come first, then Google and
/// Microsoft voices, then any other French voice. Returns null when no
/// French voice is available. Each voice is a map with name and locale
/// keys, as returned by flutter_tts getVoices.
Map<String, String>? selectFrenchVoice(List<dynamic> voices) {
  Map<String, String>? best;
  var bestScore = -1;
  for (final voice in voices) {
    if (voice is! Map) continue;
    final name = voice['name']?.toString() ?? '';
    final locale = voice['locale']?.toString() ?? '';
    if (!locale.toLowerCase().startsWith('fr')) continue;
    final lowerName = name.toLowerCase();
    var score = 0;
    if (lowerName.contains('natural')) score += 100;
    if (lowerName.contains('enhanced')) score += 80;
    if (lowerName.contains('neural')) score += 80;
    if (lowerName.contains('google')) score += 30;
    if (lowerName.contains('microsoft')) score += 30;
    if (lowerName.contains('online')) score += 10;
    final lowerLocale = locale.toLowerCase();
    if (lowerLocale == 'fr-fr') score += 10;
    if (lowerLocale == 'fr-ca') score += 5;
    if (score > bestScore) {
      bestScore = score;
      best = {'name': name, 'locale': locale};
    }
  }
  return best;
}

/// Text to speech using the device voice. Works offline when French
/// voice data is installed on the device. On the web it uses the
/// browser speech synthesis, so it needs a French voice in the
/// browser, which the browser usually provides from the system.
class TtsService {
  final FlutterTts _tts = FlutterTts();

  /// Speech rate for dictation. Slightly slower than normal so the
  /// words are easier to hear. The old rate was 0.8, so 0.7 is a
  /// modest step down from what the app already used.
  static const double speechRate = 0.7;

  Future<bool> get frenchAvailable async {
    // On the web the browser loads its voices a moment after the page
    // opens, so an empty first answer may only mean not loaded yet.
    // Poll briefly before concluding French is missing.
    for (var attempt = 0; attempt < 8; attempt++) {
      if (await _hasFrenchVoice()) return true;
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    return false;
  }

  Future<bool> _hasFrenchVoice() async {
    try {
      final voices = await _tts.getVoices as dynamic;
      if (voices is List) return selectFrenchVoice(voices) != null;
    } catch (_) {
      // Fall through to the direct check below.
    }
    try {
      final available = await _tts.isLanguageAvailable('fr-FR');
      return available;
    } catch (_) {
      return false;
    }
  }

  Future<bool> speak(String text) async {
    try {
      // Set the language, rate, and voice on every call, not just the
      // first one. On the web the browser voices load after the page
      // opens, so an early call may find no French voice yet. Setting
      // them again later picks the voice up once it is there.
      await _tts.setLanguage('fr-FR');
      await _tts.setSpeechRate(speechRate);
      await _tts.setPitch(1.0);
      try {
        final voices = await _tts.getVoices as dynamic;
        if (voices is List) {
          final voice = selectFrenchVoice(voices);
          if (voice != null) await _tts.setVoice(voice);
        }
      } catch (_) {
        // Speaking still works with the default French voice.
      }
      await _tts.speak(text);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore, speech is best effort.
    }
  }
}
