// Practice screens: sentence building, verb conjugation, dictation.

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../content/dictation.dart';
import '../content/sentences.dart';
import '../content/verbs.dart';
import '../feedback.dart';
import '../models.dart';
import '../services.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';
import 'battle.dart';

List<T> _forProfile<T>(
  List<T> items,
  GradeLevel grade,
  FrenchStream stream,
  GradeLevel Function(T) getGrade,
  FrenchStream Function(T) getStream,
) {
  return items
      .where((i) => getGrade(i) == grade && getStream(i) == stream)
      .toList();
}

class SentenceScreen extends StatefulWidget {
  final Profile profile;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;

  const SentenceScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
  });

  @override
  State<SentenceScreen> createState() => _SentenceScreenState();
}

class _SentenceScreenState extends State<SentenceScreen> {
  late final List<SentenceItem> _items;
  int _index = 0;
  late List<String> _remaining;
  final List<String> _answer = [];
  bool _checked = false;
  bool _wasCorrect = false;
  int _score = 0;
  bool _battleOffered = false;

  @override
  void initState() {
    super.initState();
    _items = _forProfile(
      sentenceItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    _shuffleCurrent();
  }

  void _shuffleCurrent() {
    final words = List<String>.from(_items[_index].words);
    words.shuffle(Random(_index * 97 + 13));
    _remaining = words;
    _answer.clear();
    _checked = false;
    _wasCorrect = false;
  }

  String get _joinedAnswer => _answer.join(' ');

  bool get _isCorrect {
    final expected = _items[_index].correct.replaceAll(RegExp(r'[.!?]$'), '');
    return normalizeFrench(_joinedAnswer) == normalizeFrench(expected);
  }

  Future<void> _check() async {
    final correct = _isCorrect;
    setState(() {
      _checked = true;
      _wasCorrect = correct;
      if (correct) _score++;
    });
    await widget.progress.recordAttempt('phrases', correct);
    if (!mounted) return;
    celebrateUnlocks(context, widget.sprites.recordAnswer(correct));
  }

  Future<void> _next() async {
    await _maybeOfferBattle();
    if (!mounted) return;
    if (_index + 1 < _items.length) {
      setState(() {
        _index++;
        _shuffleCurrent();
      });
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'phrases',
        perfect: _score == _items.length,
      );
      setState(() => _index = _items.length);
      celebrateUnlocks(context, unlocks);
    }
  }

  /// À une frontière de question, offre un combat de boss prêt,
  /// une fois par session de pratique. Refuser laisse le combat
  /// en attente dans la collection.
  Future<void> _maybeOfferBattle() async {
    if (_battleOffered) return;
    final offered = await offerBattleIfReady(
      context,
      progress: widget.progress,
      sprites: widget.sprites,
      tts: widget.tts,
    );
    if (offered) _battleOffered = true;
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _items.length) {
      return _FinishScreen(
        title: 'Construire des phrases',
        score: _score,
        total: _items.length,
        onRestart: () => setState(() {
          _index = 0;
          _score = 0;
          _shuffleCurrent();
        }),
      );
    }
    final item = _items[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('Phrases, ${_index + 1} sur ${_items.length}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Touche les mots dans le bon ordre pour faire une phrase correcte.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _answer.length; i++)
                  ActionChip(
                    label: Text(_answer[i]),
                    onPressed: _checked
                        ? null
                        : () {
                            setState(() {
                              _remaining.add(_answer.removeAt(i));
                            });
                          },
                  ),
                if (_answer.isEmpty)
                  const Text('Ta phrase va apparaître ici.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final word in _remaining)
                ActionChip(
                  label: Text(word),
                  onPressed: _checked
                      ? null
                      : () {
                          setState(() {
                            _remaining.remove(word);
                            _answer.add(word);
                          });
                        },
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (!_checked)
            FilledButton(
              onPressed: _answer.isEmpty ? null : _check,
              child: const Text('Vérifier'),
            ),
          if (_checked) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _wasCorrect ? Colors.green.shade100 : Colors.red.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _wasCorrect ? 'Bravo, c\u2019est correct!' : 'Pas tout à fait. Voici la bonne phrase.',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(item.correct),
                  const SizedBox(height: 8),
                  Text(item.focus),
                  const SizedBox(height: 8),
                  Text(
                    'In English: ${item.focusEnglish}',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _next,
              child: Text(_index + 1 < _items.length ? 'Phrase suivante' : 'Voir mon score'),
            ),
          ],
        ],
      ),
    );
  }
}

class VerbScreen extends StatefulWidget {
  final Profile profile;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;

  const VerbScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
  });

  @override
  State<VerbScreen> createState() => _VerbScreenState();
}

class _VerbScreenState extends State<VerbScreen> {
  late final List<VerbItem> _items;
  int _index = 0;
  String? _selected;
  bool _checked = false;
  int _score = 0;
  bool _battleOffered = false;

  @override
  void initState() {
    super.initState();
    _items = _forProfile(
      verbItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
  }

  Future<void> _select(String option) async {
    if (_checked) return;
    final correct = option == _items[_index].answer;
    setState(() {
      _selected = option;
      _checked = true;
      if (correct) _score++;
    });
    await widget.progress.recordAttempt('verbes', correct);
    if (!mounted) return;
    celebrateUnlocks(context, widget.sprites.recordAnswer(correct));
  }

  Future<void> _next() async {
    await _maybeOfferBattle();
    if (!mounted) return;
    if (_index + 1 < _items.length) {
      setState(() {
        _index++;
        _selected = null;
        _checked = false;
      });
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'verbes',
        perfect: _score == _items.length,
      );
      setState(() => _index = _items.length);
      celebrateUnlocks(context, unlocks);
    }
  }

  /// À une frontière de question, offre un combat de boss prêt,
  /// une fois par session de pratique.
  Future<void> _maybeOfferBattle() async {
    if (_battleOffered) return;
    final offered = await offerBattleIfReady(
      context,
      progress: widget.progress,
      sprites: widget.sprites,
      tts: widget.tts,
    );
    if (offered) _battleOffered = true;
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _items.length) {
      return _FinishScreen(
        title: 'Conjuguer les verbes',
        score: _score,
        total: _items.length,
        onRestart: () => setState(() {
          _index = 0;
          _score = 0;
          _selected = null;
          _checked = false;
        }),
      );
    }
    final item = _items[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('Verbes, ${_index + 1} sur ${_items.length}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Complète la phrase avec la bonne forme du verbe ${item.infinitive} (${item.tenseLabel}).',
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                item.sentenceWithBlank,
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final option in item.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.tonal(
                onPressed: _checked ? null : () => _select(option),
                style: FilledButton.styleFrom(
                  backgroundColor: _checked
                      ? (option == item.answer
                          ? Colors.green.shade200
                          : (option == _selected ? Colors.red.shade200 : null))
                      : null,
                ),
                child: Text(option, style: const TextStyle(fontSize: 18)),
              ),
            ),
          if (_checked) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _selected == item.answer ? Colors.green.shade100 : Colors.red.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _selected == item.answer
                        ? 'Bravo, c\u2019est correct!'
                        : 'La bonne réponse est ${item.answer}.',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(item.hint),
                  const SizedBox(height: 8),
                  Text(
                    'In English: ${item.hintEnglish}',
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _next,
              child: Text(_index + 1 < _items.length ? 'Verbe suivant' : 'Voir mon score'),
            ),
          ],
        ],
      ),
    );
  }
}

class DictationScreen extends StatefulWidget {
  final Profile profile;
  final ProgressService progress;
  final TtsService tts;
  final SpriteService sprites;

  const DictationScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.tts,
    required this.sprites,
  });

  @override
  State<DictationScreen> createState() => _DictationScreenState();
}

class _DictationScreenState extends State<DictationScreen> {
  late final List<DictationItem> _items;
  int _index = 0;
  final _controller = TextEditingController();
  bool? _frenchAvailable;
  List<DictationWord>? _results;
  int _score = 0;
  int _maxScore = 0;
  bool _played = false;
  bool _allPerfect = true;
  bool _battleOffered = false;

  @override
  void initState() {
    super.initState();
    _items = _forProfile(
      dictationItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    _controller.addListener(() => setState(() {}));
    widget.tts.frenchAvailable.then((value) {
      if (mounted) setState(() => _frenchAvailable = value);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    final ok = await widget.tts.speak(
      _items[_index].text,
      speed: widget.progress.speechSpeed,
    );
    setState(() => _played = ok);
  }

  Future<void> _check() async {
    final results = scoreDictation(_items[_index].text, _controller.text);
    final points = dictationPoints(results);
    final max = results.length * 2;
    final clean = results.every((w) => w.status != WordStatus.wrong);
    if (points < max) _allPerfect = false;
    setState(() {
      _results = results;
      _score += points;
      _maxScore += max;
    });
    await widget.progress.recordPoints('dictee', points, max);
    if (!mounted) return;
    celebrateUnlocks(
      context,
      widget.sprites.recordDictationSentence(clean: clean),
    );
  }

  Future<void> _next() async {
    await _maybeOfferBattle();
    if (!mounted) return;
    if (_index + 1 < _items.length) {
      setState(() {
        _index++;
        _controller.clear();
        _results = null;
        _played = false;
      });
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'dictee',
        perfect: _allPerfect,
      );
      setState(() => _index = _items.length);
      celebrateUnlocks(context, unlocks);
    }
  }

  /// À une frontière de question, offre un combat de boss prêt,
  /// une fois par session de pratique.
  Future<void> _maybeOfferBattle() async {
    if (_battleOffered) return;
    final offered = await offerBattleIfReady(
      context,
      progress: widget.progress,
      sprites: widget.sprites,
      tts: widget.tts,
    );
    if (offered) _battleOffered = true;
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= _items.length) {
      return _FinishScreen(
        title: 'Dictée',
        score: _score,
        total: _maxScore,
        scoreLabel: 'points',
        onRestart: () => setState(() {
          _index = 0;
          _score = 0;
          _maxScore = 0;
          _allPerfect = true;
          _controller.clear();
          _results = null;
        }),
      );
    }
    final item = _items[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('Dictée, ${_index + 1} sur ${_items.length}'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Écoute la phrase, puis écris exactement ce que tu entends.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          if (_frenchAvailable == false)
            Card(
              color: const Color(0xFFFFF3E0),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  kIsWeb
                      ? 'La voix française ne semble pas disponible dans ce navigateur. Vérifie que la voix française est installée dans les réglages de ton ordinateur, puis recharge la page pour réessayer.'
                      : 'La voix française ne semble pas installée sur cet appareil. Pour l\u2019installer, va dans les réglages Android, puis Langue et saisie, puis Synthèse vocale, et télécharge la voix française.',
                ),
              ),
            ),
          FilledButton.icon(
            onPressed: _play,
            icon: const Icon(Icons.volume_up),
            label: const Text('Écouter la phrase'),
          ),
          if (_played == false && _results == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Touche Écouter pour entendre la phrase. Tu peux l\u2019écouter plusieurs fois.'),
            ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Écris la phrase ici',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          if (_results == null)
            FilledButton(
              onPressed: _controller.text.trim().isEmpty ? null : _check,
              child: const Text('Vérifier'),
            ),
          if (_results != null) ...[
            const Text('Ta phrase, mot par mot.', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final w in _results!)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: w.status == WordStatus.correct
                          ? Colors.green.shade100
                          : (w.status == WordStatus.accent
                              ? Colors.orange.shade100
                              : Colors.red.shade100),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      w.status == WordStatus.wrong
                          ? '${w.typed.isEmpty ? '___' : w.typed} (${w.expected})'
                          : w.typed,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Green is right. Orange is right but missing an accent. Red is wrong, the right word is in brackets.',
              style: TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 8),
            Text(dictationEnglishSummary(_results!)),
            const SizedBox(height: 8),
            Text(item.hint),
            const SizedBox(height: 4),
            Text(
              'In English: ${item.hintEnglish}',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _next,
              child: Text(_index + 1 < _items.length ? 'Dictée suivante' : 'Voir mon score'),
            ),
          ],
        ],
      ),
    );
  }
}

class _FinishScreen extends StatelessWidget {
  final String title;
  final int score;
  final int total;
  final String scoreLabel;
  final VoidCallback onRestart;

  const _FinishScreen({
    required this.title,
    required this.score,
    required this.total,
    this.scoreLabel = 'bonnes réponses',
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star, size: 64, color: Colors.amber),
              const SizedBox(height: 16),
              Text(
                'Bravo, tu as terminé!',
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '$score $scoreLabel sur $total.',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onRestart,
                child: const Text('Recommencer'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Retour à l\u2019accueil'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
