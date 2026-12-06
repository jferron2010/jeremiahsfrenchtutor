// Practice screens: sentence building, verb conjugation, dictation.
// Every session is a run of 10 exercises ending with a summary.
// The companion sprite helps with points based skills, and the
// session auto saves at each exercise boundary for resume.

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../content/dictation.dart';
import '../content/sentences.dart';
import '../content/verbs.dart';
import '../feedback.dart';
import '../models.dart';
import '../practice_run.dart';
import '../services.dart';
import '../session_snapshot.dart';
import '../skill_help.dart';
import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';
import '../theme.dart';
import 'companion_bar.dart';
import 'session_finish.dart';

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

List<T>? _rebuildRun<T>(
  List<T> pool,
  List<String> ids,
  String Function(T) idOf,
) {
  if (ids.length != 10) return null;
  final byId = {for (final item in pool) idOf(item): item};
  final run = <T>[];
  for (final id in ids) {
    final item = byId[id];
    if (item == null) return null;
    run.add(item);
  }
  return run;
}

class SentenceScreen extends StatefulWidget {
  final Profile profile;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;
  final Random? runRandom;
  final SessionSnapshot? resumeSnapshot;

  const SentenceScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
    this.runRandom,
    this.resumeSnapshot,
  });

  @override
  State<SentenceScreen> createState() => _SentenceScreenState();
}

class _SentenceScreenState extends State<SentenceScreen> {
  late List<SentenceItem> _items;
  int _index = 0;
  late List<String> _remaining;
  final List<String> _answer = [];
  bool _checked = false;
  bool _wasCorrect = false;
  int _score = 0;
  bool _assisted = false;
  bool _retried = false;
  bool _touched = false;
  bool _retryPending = false;
  bool _recorded = false;
  int _extraCharges = 0;
  bool _hintUsed = false;
  bool _givenFirstWord = false;
  String? _hintText;
  String? _reactionLine;
  SpriteAnimState _reactionState = SpriteAnimState.idle;

  SnapshotStore get _snapshots => SnapshotStore(widget.progress.prefs);
  SpriteDef? get _companion => widget.sprites.companionSprite;
  bool get _legendaire => _companion?.rarity == Rarity.legendaire;

  @override
  void initState() {
    super.initState();
    final pool = _forProfile(
      sentenceItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    final snapshot = widget.resumeSnapshot;
    final restored = snapshot == null
        ? null
        : _rebuildRun(pool, snapshot.itemIds, (i) => i.id);
    if (snapshot != null && restored != null && snapshot.skill == 'phrases') {
      _items = restored;
      _index = snapshot.index;
      _score = snapshot.score;
    } else {
      if (snapshot != null) _snapshots.clearSession();
      _items = buildRun(pool, random: widget.runRandom);
    }
    _shuffleCurrent();
    _saveSnapshot();
  }

  Future<void> _saveSnapshot() async {
    if (_index >= 10) return;
    await _snapshots.saveSession(
      SessionSnapshot(
        skill: 'phrases',
        itemIds: [for (final i in _items) i.id],
        index: _index,
        score: _score,
      ),
    );
  }

  void _shuffleCurrent() {
    final words = List<String>.from(_items[_index].words);
    words.shuffle(Random(_index * 97 + 13));
    _remaining = words;
    _answer.clear();
    _checked = false;
    _wasCorrect = false;
    _assisted = false;
    _retried = false;
    _touched = false;
    _retryPending = false;
    _recorded = false;
    _extraCharges = 0;
    _hintUsed = false;
    _givenFirstWord = false;
    _hintText = null;
    _reactionLine = null;
    _reactionState = SpriteAnimState.idle;
    if (_givenFirstWord) _placeFirstWord();
  }

  void _placeFirstWord() {
    final first = firstWordOf(_items[_index].correct);
    final index = _remaining.indexOf(first);
    if (index >= 0) _answer.insert(0, _remaining.removeAt(index));
  }

  String get _joinedAnswer => _answer.join(' ');

  bool get _isCorrect {
    final expected = _items[_index].correct.replaceAll(RegExp(r'[.!?]$'), '');
    return normalizeFrench(_joinedAnswer) == normalizeFrench(expected);
  }

  bool get _canSwap =>
      (_checked && !_retryPending) ||
      (_index == 0 && !_checked && !_touched && !_assisted && _extraCharges == 0);

  bool get _skillEnabled {
    final companion = _companion;
    if (companion == null || !companion.skillPracticeUsable) return false;
    if (!widget.sprites.canAffordSkill(companion.skillKind)) return false;
    if (_checked) return false;
    if (companion.skillKind == SpriteSkillKind.extraAttempt) {
      return _extraCharges == 0;
    }
    return !_hintUsed;
  }

  Future<void> _swapCompanion() async {
    final chosen = await showSpritePicker(
      context,
      sprites: widget.sprites,
      currentId: _companion?.id,
    );
    if (chosen != null) {
      await widget.sprites.setCompanion(chosen);
      if (mounted) setState(() {});
    }
  }

  Future<void> _useSkill() async {
    final companion = _companion;
    if (companion == null || !_skillEnabled) return;
    if (!widget.sprites.spendSkillPoints(companion.skillKind)) return;
    switch (companion.skillKind) {
      case SpriteSkillKind.extraAttempt:
        setState(() {
          _assisted = true;
          _extraCharges = _legendaire ? 2 : 1;
        });
      case SpriteSkillKind.hint:
        setState(() {
          _assisted = true;
          _hintUsed = true;
          _givenFirstWord = true;
          _placeFirstWord();
          if (_legendaire) {
            final words = _items[_index].correct
                .replaceAll(RegExp(r'[.!?]$'), '')
                .split(' ');
            if (words.length > 1) _hintText = 'Deuxième mot : ${words[1]}';
          }
        });
      case SpriteSkillKind.walkthrough:
        setState(() {
          _assisted = true;
          _hintUsed = true;
          if (companion.skillComboExtra) _extraCharges = 1;
        });
        await showWalkthroughDialog(
          context,
          phrasesWalkthrough(_items[_index]),
        );
      case SpriteSkillKind.shield:
      case SpriteSkillKind.mend:
        break;
    }
  }

  Future<void> _recordCurrent() async {
    if (_recorded) return;
    _recorded = true;
    final correct = _wasCorrect;
    if (correct) _score++;
    await widget.progress.recordAttempt('phrases', correct);
    if (!mounted) return;
    celebrateUnlocks(
      context,
      widget.sprites.recordAnswer(
        correct,
        skill: 'phrases',
        assisted: _assisted,
        retried: _retried,
      ),
    );
  }

  Future<void> _check() async {
    final correct = _isCorrect;
    final retryOffered = !correct && _extraCharges > 0;
    setState(() {
      _checked = true;
      _wasCorrect = correct;
      _reactionLine = correct ? companionCheerCorrect : companionCheerWrong;
      _reactionState =
          correct ? SpriteAnimState.victory : SpriteAnimState.idle;
      if (retryOffered) {
        _extraCharges--;
        _retryPending = true;
      }
    });
    if (!retryOffered) await _recordCurrent();
  }

  void _retry() {
    setState(() {
      _retried = true;
      _retryPending = false;
      _checked = false;
      _wasCorrect = false;
      _reactionLine = null;
      _reactionState = SpriteAnimState.idle;
      final given = _givenFirstWord;
      final words = List<String>.from(_items[_index].words);
      words.shuffle(Random(_index * 97 + 13));
      _remaining = words;
      _answer.clear();
      _givenFirstWord = given;
      if (given) _placeFirstWord();
    });
  }

  Future<void> _next() async {
    if (_retryPending) {
      setState(() => _retryPending = false);
      await _recordCurrent();
    }
    if (!mounted) return;
    if (_index + 1 < 10) {
      setState(() {
        _index++;
        _shuffleCurrent();
      });
      await _saveSnapshot();
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'phrases',
        perfect: _score == 10,
      );
      await _snapshots.clearSession();
      setState(() => _index = 10);
      if (mounted) celebrateUnlocks(context, unlocks);
    }
  }

  void _restart() {
    final pool = _forProfile(
      sentenceItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    setState(() {
      _items = buildRun(pool, random: widget.runRandom);
      _index = 0;
      _score = 0;
      _shuffleCurrent();
    });
    _saveSnapshot();
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= 10) {
      return SessionFinishScreen(
        title: 'Construire des phrases',
        scoreText: '$_score bonnes réponses sur 10.',
        sprites: widget.sprites,
        progress: widget.progress,
        tts: widget.tts,
        onRestart: _restart,
      );
    }
    final item = _items[_index];
    return Scaffold(
      appBar: AppBar(title: Text('Phrases, ${_index + 1} sur 10')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CompanionBar(
            sprites: widget.sprites,
            canSwap: _canSwap,
            skillEnabled: _skillEnabled,
            skillArmed: _extraCharges > 0,
            onSkillTap: _useSkill,
            onSwapTap: _swapCompanion,
            reactionLine: _reactionLine,
            reactionState: _reactionState,
          ),
          const SizedBox(height: 12),
          SessionProgress(index: _index, checked: _checked),
          const SizedBox(height: 16),
          const Text(
            'Touche les mots dans le bon ordre pour faire une phrase correcte.',
            style: TextStyle(fontSize: 16),
          ),
          if (_hintText != null) ...[
            const SizedBox(height: 12),
            GameCard(
              accent: GamePalette.gold,
              padding: const EdgeInsets.all(12),
              child: Text(_hintText!),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: GamePalette.panelDeep,
              border: Border.all(color: GamePalette.border),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < _answer.length; i++)
                  ActionChip(
                    label: Text(_answer[i]),
                    onPressed: _checked || (_givenFirstWord && i == 0)
                        ? null
                        : () {
                            setState(() {
                              _touched = true;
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
                            _touched = true;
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
            GameCard(
              accent: _wasCorrect ? GamePalette.green : GamePalette.red,
              padding: const EdgeInsets.all(12),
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
            if (_retryPending) ...[
              const Text(
                'Deuxième chance ! Essaie encore.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _retry,
                child: const Text('Essayer encore'),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _next,
              child: Text(_index + 1 < 10 ? 'Phrase suivante' : 'Voir mon score'),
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
  final Random? runRandom;
  final SessionSnapshot? resumeSnapshot;

  const VerbScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
    this.runRandom,
    this.resumeSnapshot,
  });

  @override
  State<VerbScreen> createState() => _VerbScreenState();
}

class _VerbScreenState extends State<VerbScreen> {
  late List<VerbItem> _items;
  int _index = 0;
  String? _selected;
  bool _checked = false;
  int _score = 0;
  bool _assisted = false;
  bool _retried = false;
  bool _retryPending = false;
  bool _recorded = false;
  int _extraCharges = 0;
  bool _hintUsed = false;
  final Set<String> _hiddenOptions = {};
  String? _reactionLine;
  SpriteAnimState _reactionState = SpriteAnimState.idle;

  SnapshotStore get _snapshots => SnapshotStore(widget.progress.prefs);
  SpriteDef? get _companion => widget.sprites.companionSprite;
  bool get _legendaire => _companion?.rarity == Rarity.legendaire;

  @override
  void initState() {
    super.initState();
    final pool = _forProfile(
      verbItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    final snapshot = widget.resumeSnapshot;
    final restored = snapshot == null
        ? null
        : _rebuildRun(pool, snapshot.itemIds, (i) => i.id);
    if (snapshot != null && restored != null && snapshot.skill == 'verbes') {
      _items = restored;
      _index = snapshot.index;
      _score = snapshot.score;
    } else {
      if (snapshot != null) _snapshots.clearSession();
      _items = buildRun(pool, random: widget.runRandom);
    }
    _saveSnapshot();
  }

  Future<void> _saveSnapshot() async {
    if (_index >= 10) return;
    await _snapshots.saveSession(
      SessionSnapshot(
        skill: 'verbes',
        itemIds: [for (final i in _items) i.id],
        index: _index,
        score: _score,
      ),
    );
  }

  void _resetExercise() {
    _selected = null;
    _checked = false;
    _assisted = false;
    _retried = false;
    _retryPending = false;
    _recorded = false;
    _extraCharges = 0;
    _hintUsed = false;
    _hiddenOptions.clear();
    _reactionLine = null;
    _reactionState = SpriteAnimState.idle;
  }

  bool get _canSwap =>
      (_checked && !_retryPending) ||
      (_index == 0 && !_checked && !_assisted && _extraCharges == 0);

  bool get _skillEnabled {
    final companion = _companion;
    if (companion == null || !companion.skillPracticeUsable) return false;
    if (!widget.sprites.canAffordSkill(companion.skillKind)) return false;
    if (_checked) return false;
    if (companion.skillKind == SpriteSkillKind.extraAttempt) {
      return _extraCharges == 0;
    }
    return !_hintUsed;
  }

  Future<void> _swapCompanion() async {
    final chosen = await showSpritePicker(
      context,
      sprites: widget.sprites,
      currentId: _companion?.id,
    );
    if (chosen != null) {
      await widget.sprites.setCompanion(chosen);
      if (mounted) setState(() {});
    }
  }

  Future<void> _useSkill() async {
    final companion = _companion;
    if (companion == null || !_skillEnabled) return;
    if (!widget.sprites.spendSkillPoints(companion.skillKind)) return;
    switch (companion.skillKind) {
      case SpriteSkillKind.extraAttempt:
        setState(() {
          _assisted = true;
          _extraCharges = _legendaire ? 2 : 1;
        });
      case SpriteSkillKind.hint:
        setState(() {
          _assisted = true;
          _hintUsed = true;
          final wrong = [
            for (final o in _items[_index].options)
              if (o != _items[_index].answer) o,
          ];
          _hiddenOptions.addAll(wrong.take(_legendaire ? 2 : 1));
        });
      case SpriteSkillKind.walkthrough:
        setState(() {
          _assisted = true;
          _hintUsed = true;
          if (companion.skillComboExtra) _extraCharges = 1;
        });
        await showWalkthroughDialog(
          context,
          verbesWalkthrough(_items[_index]),
        );
      case SpriteSkillKind.shield:
      case SpriteSkillKind.mend:
        break;
    }
  }

  Future<void> _recordCurrent() async {
    if (_recorded) return;
    _recorded = true;
    final correct = _selected == _items[_index].answer;
    if (correct) _score++;
    await widget.progress.recordAttempt('verbes', correct);
    if (!mounted) return;
    celebrateUnlocks(
      context,
      widget.sprites.recordAnswer(
        correct,
        skill: 'verbes',
        assisted: _assisted,
        retried: _retried,
      ),
    );
  }

  Future<void> _select(String option) async {
    if (_checked) return;
    final correct = option == _items[_index].answer;
    final retryOffered = !correct && _extraCharges > 0;
    setState(() {
      _selected = option;
      _checked = true;
      _reactionLine = correct ? companionCheerCorrect : companionCheerWrong;
      _reactionState =
          correct ? SpriteAnimState.victory : SpriteAnimState.idle;
      if (retryOffered) {
        _extraCharges--;
        _retryPending = true;
      }
    });
    if (!retryOffered) await _recordCurrent();
  }

  void _retry() {
    setState(() {
      _retried = true;
      _retryPending = false;
      _checked = false;
      _selected = null;
      _reactionLine = null;
      _reactionState = SpriteAnimState.idle;
    });
  }

  Future<void> _next() async {
    if (_retryPending) {
      setState(() => _retryPending = false);
      await _recordCurrent();
    }
    if (!mounted) return;
    if (_index + 1 < 10) {
      setState(() {
        _index++;
        _resetExercise();
      });
      await _saveSnapshot();
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'verbes',
        perfect: _score == 10,
      );
      await _snapshots.clearSession();
      setState(() => _index = 10);
      if (mounted) celebrateUnlocks(context, unlocks);
    }
  }

  void _restart() {
    final pool = _forProfile(
      verbItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    setState(() {
      _items = buildRun(pool, random: widget.runRandom);
      _index = 0;
      _score = 0;
      _resetExercise();
    });
    _saveSnapshot();
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= 10) {
      return SessionFinishScreen(
        title: 'Conjuguer les verbes',
        scoreText: '$_score bonnes réponses sur 10.',
        sprites: widget.sprites,
        progress: widget.progress,
        tts: widget.tts,
        onRestart: _restart,
      );
    }
    final item = _items[_index];
    return Scaffold(
      appBar: AppBar(title: Text('Verbes, ${_index + 1} sur 10')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CompanionBar(
            sprites: widget.sprites,
            canSwap: _canSwap,
            skillEnabled: _skillEnabled,
            skillArmed: _extraCharges > 0,
            onSkillTap: _useSkill,
            onSwapTap: _swapCompanion,
            reactionLine: _reactionLine,
            reactionState: _reactionState,
          ),
          const SizedBox(height: 12),
          SessionProgress(index: _index, checked: _checked),
          const SizedBox(height: 16),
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
            if (!_hiddenOptions.contains(option))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton.tonal(
                  onPressed: _checked ? null : () => _select(option),
                  style: FilledButton.styleFrom(
                    backgroundColor: _checked
                        ? (option == item.answer
                            ? GamePalette.green.withValues(alpha: 0.35)
                            : (option == _selected
                                ? GamePalette.red.withValues(alpha: 0.35)
                                : null))
                        : null,
                  ),
                  child: Text(option, style: const TextStyle(fontSize: 18)),
                ),
              ),
          if (_checked) ...[
            const SizedBox(height: 8),
            GameCard(
              accent:
                  _selected == item.answer ? GamePalette.green : GamePalette.red,
              padding: const EdgeInsets.all(12),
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
            if (_retryPending) ...[
              const Text(
                'Deuxième chance ! Essaie encore.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _retry,
                child: const Text('Essayer encore'),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _next,
              child: Text(_index + 1 < 10 ? 'Verbe suivant' : 'Voir mon score'),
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
  final Random? runRandom;
  final SessionSnapshot? resumeSnapshot;

  const DictationScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.tts,
    required this.sprites,
    this.runRandom,
    this.resumeSnapshot,
  });

  @override
  State<DictationScreen> createState() => _DictationScreenState();
}

class _DictationScreenState extends State<DictationScreen> {
  late List<DictationItem> _items;
  int _index = 0;
  final _controller = TextEditingController();
  bool? _frenchAvailable;
  List<DictationWord>? _results;
  int _score = 0;
  int _maxScore = 0;
  bool _played = false;
  int _cleanCount = 0;
  bool _assisted = false;
  bool _retried = false;
  bool _touched = false;
  bool _retryPending = false;
  bool _recorded = false;
  int _extraCharges = 0;
  bool _hintUsed = false;
  String? _hintText;
  List<DictationWord>? _pendingResults;
  String? _reactionLine;
  SpriteAnimState _reactionState = SpriteAnimState.idle;

  SnapshotStore get _snapshots => SnapshotStore(widget.progress.prefs);
  SpriteDef? get _companion => widget.sprites.companionSprite;
  bool get _legendaire => _companion?.rarity == Rarity.legendaire;
  bool get _checked => _results != null || _retryPending;

  @override
  void initState() {
    super.initState();
    final pool = _forProfile(
      dictationItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    final snapshot = widget.resumeSnapshot;
    final restored = snapshot == null
        ? null
        : _rebuildRun(pool, snapshot.itemIds, (i) => i.id);
    if (snapshot != null && restored != null && snapshot.skill == 'dictee') {
      _items = restored;
      _index = snapshot.index;
      _score = snapshot.score;
      _maxScore = snapshot.maxScore;
      _cleanCount = snapshot.cleanCount;
    } else {
      if (snapshot != null) _snapshots.clearSession();
      _items = buildRun(pool, random: widget.runRandom);
    }
    _controller.addListener(() => setState(() {}));
    widget.tts.frenchAvailable.then((value) {
      if (mounted) setState(() => _frenchAvailable = value);
    });
    _saveSnapshot();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveSnapshot() async {
    if (_index >= 10) return;
    await _snapshots.saveSession(
      SessionSnapshot(
        skill: 'dictee',
        itemIds: [for (final i in _items) i.id],
        index: _index,
        score: _score,
        maxScore: _maxScore,
        cleanCount: _cleanCount,
      ),
    );
  }

  void _resetExercise() {
    _controller.clear();
    _results = null;
    _pendingResults = null;
    _played = false;
    _assisted = false;
    _retried = false;
    _touched = false;
    _retryPending = false;
    _recorded = false;
    _extraCharges = 0;
    _hintUsed = false;
    _hintText = null;
    _reactionLine = null;
    _reactionState = SpriteAnimState.idle;
  }

  bool get _canSwap =>
      (_checked && !_retryPending) ||
      (_index == 0 && !_checked && !_touched && !_assisted && _extraCharges == 0);

  bool get _skillEnabled {
    final companion = _companion;
    if (companion == null || !companion.skillPracticeUsable) return false;
    if (!widget.sprites.canAffordSkill(companion.skillKind)) return false;
    if (_checked) return false;
    if (companion.skillKind == SpriteSkillKind.extraAttempt) {
      return _extraCharges == 0;
    }
    return !_hintUsed;
  }

  Future<void> _swapCompanion() async {
    final chosen = await showSpritePicker(
      context,
      sprites: widget.sprites,
      currentId: _companion?.id,
    );
    if (chosen != null) {
      await widget.sprites.setCompanion(chosen);
      if (mounted) setState(() {});
    }
  }

  Future<void> _useSkill() async {
    final companion = _companion;
    if (companion == null || !_skillEnabled) return;
    if (!widget.sprites.spendSkillPoints(companion.skillKind)) return;
    switch (companion.skillKind) {
      case SpriteSkillKind.extraAttempt:
        setState(() {
          _assisted = true;
          _extraCharges = _legendaire ? 2 : 1;
        });
      case SpriteSkillKind.hint:
        setState(() {
          _assisted = true;
          _hintUsed = true;
          final words = _items[_index].text.split(' ');
          _hintText = _legendaire && words.length > 1
              ? 'Premiers mots : ${words[0]} ${words[1]}'
              : 'Premier mot : ${words.first}';
        });
      case SpriteSkillKind.walkthrough:
        setState(() {
          _assisted = true;
          _hintUsed = true;
          if (companion.skillComboExtra) _extraCharges = 1;
        });
        await showWalkthroughDialog(
          context,
          dicteeWalkthrough(_items[_index]),
          onReplay: _play,
        );
      case SpriteSkillKind.shield:
      case SpriteSkillKind.mend:
        break;
    }
  }

  Future<void> _play() async {
    final ok = await widget.tts.speak(
      _items[_index].text,
      speed: widget.progress.speechSpeed,
    );
    if (mounted) setState(() => _played = ok);
  }

  Future<void> _recordCurrent(List<DictationWord> results) async {
    if (_recorded) return;
    _recorded = true;
    final points = dictationPoints(results);
    final max = results.length * 2;
    final clean = results.every((w) => w.status != WordStatus.wrong);
    final exact = results.every((w) => w.status == WordStatus.correct);
    if (clean) _cleanCount++;
    _score += points;
    _maxScore += max;
    await widget.progress.recordPoints('dictee', points, max);
    if (!mounted) return;
    celebrateUnlocks(
      context,
      widget.sprites.recordDictationSentence(
        clean: clean,
        exact: exact,
        assisted: _assisted,
        retried: _retried,
      ),
    );
  }

  Future<void> _check() async {
    final results = scoreDictation(_items[_index].text, _controller.text);
    final clean = results.every((w) => w.status != WordStatus.wrong);
    final retryOffered = !clean && _extraCharges > 0;
    setState(() {
      _reactionLine = clean ? companionCheerCorrect : companionCheerWrong;
      _reactionState = clean ? SpriteAnimState.victory : SpriteAnimState.idle;
      if (retryOffered) {
        _extraCharges--;
        _retryPending = true;
        _pendingResults = results;
      } else {
        _results = results;
      }
    });
    if (!retryOffered) await _recordCurrent(results);
  }

  void _retry() {
    setState(() {
      _retried = true;
      _retryPending = false;
      _pendingResults = null;
      _controller.clear();
      _reactionLine = null;
      _reactionState = SpriteAnimState.idle;
    });
  }

  Future<void> _next() async {
    if (_retryPending) {
      final pending = _pendingResults!;
      setState(() {
        _retryPending = false;
        _results = pending;
        _pendingResults = null;
      });
      await _recordCurrent(pending);
    }
    if (!mounted) return;
    if (_index + 1 < 10) {
      setState(() {
        _index++;
        _resetExercise();
      });
      await _saveSnapshot();
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'dictee',
        perfect: _cleanCount == 10,
      );
      await _snapshots.clearSession();
      setState(() => _index = 10);
      if (mounted) celebrateUnlocks(context, unlocks);
    }
  }

  void _restart() {
    final pool = _forProfile(
      dictationItems,
      widget.profile.grade,
      widget.profile.stream,
      (i) => i.grade,
      (i) => i.stream,
    );
    setState(() {
      _items = buildRun(pool, random: widget.runRandom);
      _index = 0;
      _score = 0;
      _maxScore = 0;
      _cleanCount = 0;
      _resetExercise();
    });
    _saveSnapshot();
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= 10) {
      return SessionFinishScreen(
        title: 'Dictée',
        scoreText: '$_score points sur $_maxScore.',
        sprites: widget.sprites,
        progress: widget.progress,
        tts: widget.tts,
        onRestart: _restart,
      );
    }
    final item = _items[_index];
    final shownResults = _results ?? _pendingResults;
    return Scaffold(
      appBar: AppBar(title: Text('Dictée, ${_index + 1} sur 10')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          CompanionBar(
            sprites: widget.sprites,
            canSwap: _canSwap,
            skillEnabled: _skillEnabled,
            skillArmed: _extraCharges > 0,
            onSkillTap: _useSkill,
            onSwapTap: _swapCompanion,
            reactionLine: _reactionLine,
            reactionState: _reactionState,
          ),
          const SizedBox(height: 12),
          SessionProgress(index: _index, checked: _checked),
          const SizedBox(height: 16),
          const Text(
            'Écoute la phrase, puis écris exactement ce que tu entends.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          if (_frenchAvailable == false)
            Card(
              color: const Color(0xFF3A2E14),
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
          if (_played == false && shownResults == null)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Touche Écouter pour entendre la phrase. Tu peux l\u2019écouter plusieurs fois.'),
            ),
          if (_hintText != null) ...[
            const SizedBox(height: 12),
            GameCard(
              accent: GamePalette.gold,
              padding: const EdgeInsets.all(12),
              child: Text(_hintText!),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            enabled: !_checked || _retryPending == false && _results == null,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Écris la phrase ici',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => _touched = true,
          ),
          const SizedBox(height: 16),
          if (shownResults == null)
            FilledButton(
              onPressed: _controller.text.trim().isEmpty ? null : _check,
              child: const Text('Vérifier'),
            ),
          if (shownResults != null) ...[
            const Text('Ta phrase, mot par mot.', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final w in shownResults)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: w.status == WordStatus.correct
                          ? GamePalette.green.withValues(alpha: 0.3)
                          : (w.status == WordStatus.accent
                              ? GamePalette.orange.withValues(alpha: 0.3)
                              : GamePalette.red.withValues(alpha: 0.3)),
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
            Text(dictationEnglishSummary(shownResults)),
            const SizedBox(height: 8),
            Text(item.hint),
            const SizedBox(height: 4),
            Text(
              'In English: ${item.hintEnglish}',
              style: const TextStyle(fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 16),
            if (_retryPending) ...[
              const Text(
                'Deuxième chance ! Essaie encore.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _retry,
                child: const Text('Essayer encore'),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _next,
              child: Text(_index + 1 < 10 ? 'Dictée suivante' : 'Voir mon score'),
            ),
          ],
        ],
      ),
    );
  }
}
