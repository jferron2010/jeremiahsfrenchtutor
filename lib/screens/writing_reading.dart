// Writing, reading comprehension, and vocabulary screens.
// Every session is 10 exercises ending with a summary. The
// companion sprite helps with points based skills, and sessions
// auto save at exercise boundaries for resume.

import 'dart:math';

import 'package:flutter/material.dart';

import '../content/reading.dart';
import '../content/vocabulary.dart';
import '../content/writing.dart';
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
import 'battle.dart';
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

class _WritingRound {
  final WritingPrompt prompt;
  final String target;

  const _WritingRound({required this.prompt, required this.target});
}

class WritingScreen extends StatefulWidget {
  final Profile profile;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;
  final Random? runRandom;
  final SessionSnapshot? resumeSnapshot;

  const WritingScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
    this.runRandom,
    this.resumeSnapshot,
  });

  @override
  State<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<WritingScreen> {
  late List<_WritingRound> _rounds;
  int _index = 0;
  int _score = 0;
  final _controller = TextEditingController();
  List<FeedbackItem>? _feedback;
  bool _assisted = false;
  bool _retried = false;
  bool _touched = false;
  bool _retryPending = false;
  bool _recorded = false;
  int _extraCharges = 0;
  bool _hintUsed = false;
  String? _hintText;
  List<FeedbackItem>? _pendingFeedback;
  String? _reactionLine;
  SpriteAnimState _reactionState = SpriteAnimState.idle;

  SnapshotStore get _snapshots => SnapshotStore(widget.progress.prefs);
  SpriteDef? get _companion => widget.sprites.companionSprite;
  bool get _legendaire => _companion?.rarity == Rarity.legendaire;
  bool get _checked => _feedback != null || _retryPending;

  List<WritingPrompt> get _checkablePrompts => _forProfile(
        writingPrompts,
        widget.profile.grade,
        widget.profile.stream,
        (p) => p.grade,
        (p) => p.stream,
      ).where((p) => p.targets.any((t) => checkTarget(t, '', '') != null)).toList();

  List<_WritingRound> _buildRounds() {
    final prompts = buildRun(_checkablePrompts, random: widget.runRandom);
    final occurrence = <String, int>{};
    return [
      for (final prompt in prompts)
        () {
          final checkable = prompt.targets
              .where((t) => checkTarget(t, '', '') != null)
              .toList();
          final count = occurrence[prompt.id] ?? 0;
          occurrence[prompt.id] = count + 1;
          return _WritingRound(
            prompt: prompt,
            target: checkable[count % checkable.length],
          );
        }(),
    ];
  }

  @override
  void initState() {
    super.initState();
    final snapshot = widget.resumeSnapshot;
    var restored = false;
    if (snapshot != null && snapshot.skill == 'ecriture') {
      final byId = {for (final p in _checkablePrompts) p.id: p};
      final rounds = <_WritingRound>[];
      var ok = snapshot.itemIds.length == 10 && snapshot.targets.length == 10;
      if (ok) {
        for (var i = 0; i < 10; i++) {
          final prompt = byId[snapshot.itemIds[i]];
          if (prompt == null) {
            ok = false;
            break;
          }
          rounds.add(
            _WritingRound(prompt: prompt, target: snapshot.targets[i]),
          );
        }
      }
      if (ok) {
        _rounds = rounds;
        _index = snapshot.index;
        _score = snapshot.score;
        restored = true;
      } else {
        _snapshots.clearSession();
      }
    }
    if (!restored) _rounds = _buildRounds();
    _controller.addListener(() => setState(() {}));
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
        skill: 'ecriture',
        itemIds: [for (final r in _rounds) r.prompt.id],
        targets: [for (final r in _rounds) r.target],
        index: _index,
        score: _score,
      ),
    );
  }

  void _resetRound() {
    _controller.clear();
    _feedback = null;
    _pendingFeedback = null;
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
    final round = _rounds[_index];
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
          _hintText = ecritureHintModel(round.target);
          if (_legendaire && round.prompt.helpWords.isNotEmpty) {
            _hintText =
                '$_hintText Mot pour t\u2019aider : ${round.prompt.helpWords.first}';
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
          ecritureWalkthrough(round.target, round.prompt),
        );
      case SpriteSkillKind.shield:
      case SpriteSkillKind.mend:
        break;
    }
  }

  void _insertWord(String word) {
    final text = _controller.text;
    final withWord = text.isEmpty ? word : '$text $word';
    _controller.text = withWord;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: withWord.length),
    );
    _touched = true;
  }

  Future<void> _recordCurrent(List<FeedbackItem> feedback) async {
    if (_recorded) return;
    _recorded = true;
    final round = _rounds[_index];
    final fullyPassed = feedback.every((i) => i.passed);
    if (fullyPassed) _score++;
    final passed = feedback.where((i) => i.passed).length;
    await widget.progress.recordPoints('ecriture', passed, feedback.length);
    if (!mounted) return;
    celebrateUnlocks(
      context,
      widget.sprites.recordWritingRound(
        promptId: round.prompt.id,
        fullyPassed: fullyPassed,
        targetPassed: feedback.first.passed,
        sentenceCount: splitSentences(_controller.text).length,
        text: _controller.text,
        assisted: _assisted,
        retried: _retried,
      ),
    );
  }

  Future<void> _check() async {
    final round = _rounds[_index];
    final feedback = writingSessionFeedback(round.target, _controller.text);
    final fullyPassed = feedback.every((i) => i.passed);
    final retryOffered = !fullyPassed && _extraCharges > 0;
    setState(() {
      _reactionLine = fullyPassed ? companionCheerCorrect : companionCheerWrong;
      _reactionState =
          fullyPassed ? SpriteAnimState.victory : SpriteAnimState.idle;
      if (retryOffered) {
        _extraCharges--;
        _retryPending = true;
        _pendingFeedback = feedback;
      } else {
        _feedback = feedback;
      }
    });
    if (!retryOffered) await _recordCurrent(feedback);
  }

  void _retry() {
    setState(() {
      _retried = true;
      _retryPending = false;
      _pendingFeedback = null;
      _feedback = null;
      _reactionLine = null;
      _reactionState = SpriteAnimState.idle;
    });
  }

  Future<void> _next() async {
    if (_retryPending) {
      final pending = _pendingFeedback!;
      setState(() {
        _retryPending = false;
        _feedback = pending;
        _pendingFeedback = null;
      });
      await _recordCurrent(pending);
    }
    if (!mounted) return;
    if (_index + 1 < 10) {
      setState(() {
        _index++;
        _resetRound();
      });
      await _saveSnapshot();
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'ecriture',
        perfect: _score == 10,
      );
      await _snapshots.clearSession();
      setState(() => _index = 10);
      if (mounted) celebrateUnlocks(context, unlocks);
    }
  }

  void _restart() {
    setState(() {
      _rounds = _buildRounds();
      _index = 0;
      _score = 0;
      _resetRound();
    });
    _saveSnapshot();
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= 10) {
      return SessionFinishScreen(
        title: 'Écrire un paragraphe',
        scoreText: '$_score textes réussis sur 10.',
        sprites: widget.sprites,
        progress: widget.progress,
        tts: widget.tts,
        onRestart: _restart,
      );
    }
    final round = _rounds[_index];
    final prompt = round.prompt;
    final shownFeedback = _feedback ?? _pendingFeedback;
    return Scaffold(
      appBar: AppBar(title: Text('Écriture, ${_index + 1} sur 10')),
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
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(prompt.title, style: Theme.of(context).textTheme.titleMedium),
                  Text(prompt.genre),
                  const SizedBox(height: 8),
                  Text(prompt.situation),
                  const SizedBox(height: 8),
                  const Text(
                    'Écris un court texte de 2 ou 3 phrases qui réussit ce but.',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text('Ton but : ${round.target}'),
                ],
              ),
            ),
          ),
          if (_hintText != null) ...[
            const SizedBox(height: 12),
            GameCard(
              accent: GamePalette.gold,
              padding: const EdgeInsets.all(12),
              child: Text(_hintText!),
            ),
          ],
          const SizedBox(height: 12),
          const Text('Mots pour t\u2019aider. Touche un mot pour l\u2019ajouter à ton texte.'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final word in prompt.helpWords)
                ActionChip(
                  label: Text(word),
                  onPressed: _checked ? null : () => _insertWord(word),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            enabled: !_checked,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Écris ton texte ici',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
            onChanged: (_) => setState(() => _touched = true),
          ),
          const SizedBox(height: 16),
          if (shownFeedback == null)
            FilledButton(
              onPressed: _controller.text.trim().isEmpty ? null : _check,
              child: const Text('Vérifier mon texte'),
            ),
          if (shownFeedback != null) ...[
            Text(
              'Ton résultat, ${shownFeedback.where((i) => i.passed).length} réussites sur ${shownFeedback.length}.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final item in shownFeedback)
              ListTile(
                leading: Icon(
                  item.passed ? Icons.check_circle : Icons.error,
                  color: item.passed ? GamePalette.green : GamePalette.red,
                ),
                title: Text(item.message),
                subtitle: Text('In English: ${item.english}'),
              ),
            const SizedBox(height: 8),
            if (_retryPending) ...[
              const Text(
                'Deuxième chance ! Corrige ton texte et essaie encore.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _retry,
                child: const Text('Corriger et vérifier encore'),
              ),
              const SizedBox(height: 8),
            ],
            FilledButton(
              onPressed: _next,
              child: Text(_index + 1 < 10 ? 'Texte suivant' : 'Voir mon score'),
            ),
          ],
        ],
      ),
    );
  }
}

class ReadingListScreen extends StatelessWidget {
  final Profile profile;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;

  const ReadingListScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
  });

  @override
  Widget build(BuildContext context) {
    final passages = _forProfile(
      readingPassages,
      profile.grade,
      profile.stream,
      (p) => p.grade,
      (p) => p.stream,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Lecture et compréhension')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Lis un texte, puis réponds aux questions. Chaque session pose 10 questions. Les mots nouveaux vont dans ton vocabulaire.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          for (final passage in passages)
            Card(
              child: ListTile(
                leading: const Icon(Icons.menu_book, size: 32),
                title: Text(passage.title),
                subtitle: Text(passage.kind),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await progress.markIntroduced(passage.vocabIds);
                  if (context.mounted) {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReadingSessionScreen(
                          profile: profile,
                          startPassage: passage,
                          progress: progress,
                          sprites: sprites,
                          tts: tts,
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
        ],
      ),
    );
  }
}

class ReadingSessionScreen extends StatefulWidget {
  final Profile profile;
  final ReadingPassage? startPassage;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;
  final Random? runRandom;
  final SessionSnapshot? resumeSnapshot;

  const ReadingSessionScreen({
    super.key,
    required this.profile,
    this.startPassage,
    required this.progress,
    required this.sprites,
    required this.tts,
    this.runRandom,
    this.resumeSnapshot,
  });

  @override
  State<ReadingSessionScreen> createState() => _ReadingSessionScreenState();
}

typedef ReadingDetailScreen = ReadingSessionScreen;

class _ReadingSessionScreenState extends State<ReadingSessionScreen> {
  late List<ReadingQuestionRef> _questions;
  int _index = 0;
  int _score = 0;
  int? _mcSelected;
  final _shortController = TextEditingController();
  bool _checked = false;
  bool _wasCorrect = false;
  final Map<String, List<bool>> _results = {};
  bool _assisted = false;
  bool _retried = false;
  bool _touched = false;
  bool _retryPending = false;
  bool _recorded = false;
  int _extraCharges = 0;
  bool _hintUsed = false;
  final Set<int> _hiddenMcOptions = {};
  String? _hintText;
  String? _reactionLine;
  SpriteAnimState _reactionState = SpriteAnimState.idle;

  SnapshotStore get _snapshots => SnapshotStore(widget.progress.prefs);
  SpriteDef? get _companion => widget.sprites.companionSprite;
  bool get _legendaire => _companion?.rarity == Rarity.legendaire;
  ReadingQuestionRef get _current => _questions[_index];

  List<ReadingPassage> get _passages => _forProfile(
        readingPassages,
        widget.profile.grade,
        widget.profile.stream,
        (p) => p.grade,
        (p) => p.stream,
      );

  @override
  void initState() {
    super.initState();
    final snapshot = widget.resumeSnapshot;
    var restored = false;
    if (snapshot != null && snapshot.skill == 'lecture') {
      final byId = {for (final p in _passages) p.id: p};
      final questions = <ReadingQuestionRef>[];
      var ok = snapshot.lectureQuestions.length == 10;
      if (ok) {
        for (final entry in snapshot.lectureQuestions) {
          final passage = byId[entry['passageId']?.toString()];
          if (passage == null) {
            ok = false;
            break;
          }
          final mc = entry['mcIndex'];
          final short = entry['shortIndex'];
          if (mc is int && mc >= 0 && mc < passage.mcQuestions.length) {
            questions.add(ReadingQuestionRef(passage: passage, mcIndex: mc));
          } else if (short is int &&
              short >= 0 &&
              short < passage.shortQuestions.length) {
            questions
                .add(ReadingQuestionRef(passage: passage, shortIndex: short));
          } else {
            ok = false;
            break;
          }
        }
      }
      if (ok) {
        _questions = questions;
        _index = snapshot.index;
        _score = snapshot.score;
        _results.addAll(snapshot.lectureResults);
        restored = true;
      } else {
        _snapshots.clearSession();
      }
    }
    if (!restored) {
      _questions = buildReadingSession(
        _passages,
        startWith: widget.startPassage,
        random: widget.runRandom,
      );
    }
    _markIntroduced();
    _saveSnapshot();
  }

  @override
  void dispose() {
    _shortController.dispose();
    super.dispose();
  }

  Future<void> _markIntroduced() async {
    final ids = <String>{
      for (final q in _questions) ...q.passage.vocabIds,
    };
    await widget.progress.markIntroduced(ids.toList());
  }

  Future<void> _saveSnapshot() async {
    if (_index >= 10) return;
    await _snapshots.saveSession(
      SessionSnapshot(
        skill: 'lecture',
        itemIds: [for (final q in _questions) q.passage.id],
        lectureQuestions: [
          for (final q in _questions)
            {
              'passageId': q.passage.id,
              'mcIndex': q.mcIndex,
              'shortIndex': q.shortIndex,
            },
        ],
        index: _index,
        score: _score,
        lectureResults: _results,
      ),
    );
  }

  void _resetQuestion() {
    _mcSelected = null;
    _shortController.clear();
    _checked = false;
    _wasCorrect = false;
    _assisted = false;
    _retried = false;
    _touched = false;
    _retryPending = false;
    _recorded = false;
    _extraCharges = 0;
    _hintUsed = false;
    _hiddenMcOptions.clear();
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
          if (_current.isMc) {
            final wrong = [
              for (var j = 0; j < _current.mcQuestion.options.length; j++)
                if (j != _current.mcQuestion.answerIndex) j,
            ];
            _hiddenMcOptions.addAll(wrong.take(_legendaire ? 2 : 1));
          } else {
            _hintText = lectureShortHint(_current.shortQuestion);
            if (_legendaire && _current.shortQuestion.keywords.isNotEmpty) {
              final keyword = _current.shortQuestion.keywords.first;
              final letters = keyword.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
              if (letters.length > 1) {
                _hintText =
                    '$_hintText Il se termine par ${letters[letters.length - 1].toUpperCase()}.';
              }
            }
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
          lectureWalkthrough(
            _current.passage,
            mcQuestion: _current.isMc ? _current.mcQuestion : null,
            shortQuestion: _current.isMc ? null : _current.shortQuestion,
          ),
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
    _results.putIfAbsent(_current.passage.id, () => []).add(correct);
    await widget.progress.recordAttempt('lecture', correct);
    if (!mounted) return;
    celebrateUnlocks(
      context,
      widget.sprites.recordReadingAnswer(
        correct,
        assisted: _assisted,
        retried: _retried,
      ),
    );
  }

  Future<void> _check() async {
    final correct = _current.isMc
        ? _mcSelected == _current.mcQuestion.answerIndex
        : checkShortAnswer(_shortController.text, _current.shortQuestion.keywords);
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
      _mcSelected = null;
      _shortController.clear();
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
        _resetQuestion();
      });
      await _saveSnapshot();
    } else {
      final unlocks = <SpriteDef>[];
      final passageIds = <String>{
        for (final q in _questions) q.passage.id,
      };
      for (final passageId in passageIds) {
        final passage = _questions
            .firstWhere((q) => q.passage.id == passageId)
            .passage;
        final results = _results[passageId] ?? const <bool>[];
        unlocks.addAll(
          widget.sprites.recordReadingPassageOutcome(
            passageId: passageId,
            fullSetIncluded: readingFullSetIncluded(_questions, passage),
            allCorrect: results.isNotEmpty && results.every((r) => r),
          ),
        );
      }
      unlocks.addAll(
        widget.sprites.recordSetFinished('lecture', perfect: _score == 10),
      );
      await _snapshots.clearSession();
      setState(() => _index = 10);
      if (mounted) celebrateUnlocks(context, unlocks);
    }
  }

  void _restart() {
    setState(() {
      _questions = buildReadingSession(
        _passages,
        startWith: widget.startPassage,
        random: widget.runRandom,
      );
      _index = 0;
      _score = 0;
      _results.clear();
      _resetQuestion();
    });
    _markIntroduced();
    _saveSnapshot();
  }

  @override
  Widget build(BuildContext context) {
    if (_index >= 10) {
      return SessionFinishScreen(
        title: 'Lecture et compréhension',
        scoreText: '$_score bonnes réponses sur 10.',
        sprites: widget.sprites,
        progress: widget.progress,
        tts: widget.tts,
        onRestart: _restart,
        returnLabel: 'Retour aux textes',
      );
    }
    final passage = _current.passage;
    return Scaffold(
      appBar: AppBar(title: Text('Question ${_index + 1} sur 10')),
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
          Text(passage.kind, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(passage.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(passage.text, style: const TextStyle(fontSize: 17, height: 1.5)),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Mots nouveaux dans ce texte.', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in passage.vocabIds)
                Builder(
                  builder: (context) {
                    final word = findVocab(id);
                    if (word == null) return const SizedBox.shrink();
                    return ActionChip(
                      label: Text(word.word),
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(word.word),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(word.definition),
                                const SizedBox(height: 8),
                                Text('Exemple, ${word.example}'),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Fermer'),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (_hintText != null) ...[
            GameCard(
              accent: GamePalette.gold,
              padding: const EdgeInsets.all(12),
              child: Text(_hintText!),
            ),
            const SizedBox(height: 12),
          ],
          if (_current.isMc) ...[
            Text(
              _current.mcQuestion.question,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            RadioGroup<int>(
              groupValue: _mcSelected,
              onChanged: (value) {
                if (!_checked) {
                  setState(() {
                    _mcSelected = value;
                    _touched = true;
                  });
                }
              },
              child: Column(
                children: [
                  for (var j = 0; j < _current.mcQuestion.options.length; j++)
                    if (!_hiddenMcOptions.contains(j))
                      RadioListTile<int>(
                        title: Text(_current.mcQuestion.options[j]),
                        value: j,
                      ),
                ],
              ),
            ),
          ] else ...[
            Text(
              _current.shortQuestion.question,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text('Écris ta réponse en français.'),
            const SizedBox(height: 8),
            TextField(
              controller: _shortController,
              enabled: !_checked,
              maxLines: 2,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              onChanged: (_) => setState(() => _touched = true),
            ),
          ],
          const SizedBox(height: 16),
          if (!_checked)
            FilledButton(
              onPressed: (_current.isMc && _mcSelected == null) ||
                      (!_current.isMc && _shortController.text.trim().isEmpty)
                  ? null
                  : _check,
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
                    _wasCorrect
                        ? 'Bonne réponse!'
                        : _current.isMc
                            ? 'La bonne réponse est ${_current.mcQuestion.options[_current.mcQuestion.answerIndex]}.'
                            : 'Essaie encore. Cherche la réponse dans le texte.',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'In English: ${_current.isMc ? _current.mcQuestion.explanationEnglish : _current.shortQuestion.explanationEnglish}',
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
              child: Text(_index + 1 < 10 ? 'Question suivante' : 'Voir mon score'),
            ),
          ],
        ],
      ),
    );
  }
}

class VocabScreen extends StatefulWidget {
  final Profile profile;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;
  final Random? runRandom;
  final SessionSnapshot? resumeSnapshot;

  const VocabScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
    this.runRandom,
    this.resumeSnapshot,
  });

  @override
  State<VocabScreen> createState() => _VocabScreenState();
}

class _VocabScreenState extends State<VocabScreen> {
  String _filter = 'Tous';
  bool _quizMode = false;
  late List<VocabWord> _run;
  int _index = 0;
  int _score = 0;
  int _choiceSeed = 0;
  List<String> _options = [];
  String? _selected;
  bool _checked = false;
  bool _wasCorrect = false;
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

  List<VocabWord> _wordsForProfile() {
    return vocabWords
        .where((w) => w.grade == widget.profile.grade && w.stream == widget.profile.stream)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    final snapshot = widget.resumeSnapshot;
    var restored = false;
    if (snapshot != null && snapshot.skill == 'vocabulaire') {
      final byId = {for (final w in _wordsForProfile()) w.id: w};
      final run = <VocabWord>[];
      var ok = snapshot.itemIds.length == 10;
      if (ok) {
        for (final id in snapshot.itemIds) {
          final word = byId[id];
          if (word == null) {
            ok = false;
            break;
          }
          run.add(word);
        }
      }
      if (ok) {
        _run = run;
        _index = snapshot.index;
        _score = snapshot.score;
        _choiceSeed = snapshot.choiceSeed;
        _quizMode = true;
        restored = true;
      } else {
        _snapshots.clearSession();
      }
    }
    if (!restored) {
      _choiceSeed = widget.runRandom?.nextInt(100000) ?? Random().nextInt(100000);
      _run = _buildQuizRun();
    }
    _setupRound();
    if (_quizMode) _saveSnapshot();
  }

  List<VocabWord> _buildQuizRun() {
    final pool = vocabQuizPool(
      _wordsForProfile(),
      introducedIds: widget.progress.introducedWordIds,
      knownIds: widget.progress.knownWordIds,
    );
    return buildRun(pool, random: widget.runRandom ?? Random(_choiceSeed));
  }

  Future<void> _saveSnapshot() async {
    if (!_quizMode || _index >= 10) return;
    await _snapshots.saveSession(
      SessionSnapshot(
        skill: 'vocabulaire',
        itemIds: [for (final w in _run) w.id],
        index: _index,
        score: _score,
        choiceSeed: _choiceSeed,
      ),
    );
  }

  void _setupRound() {
    if (_index >= 10) return;
    _options = vocabDefinitionChoices(
      _run[_index],
      _wordsForProfile(),
      random: Random(_choiceSeed + _index * 31),
    );
    _selected = null;
    _checked = false;
    _wasCorrect = false;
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

  List<VocabWord> _filtered() {
    final all = _wordsForProfile();
    switch (_filter) {
      case 'À revoir':
        return all
            .where((w) => widget.progress.isIntroduced(w.id) && !widget.progress.isKnown(w.id))
            .toList();
      case 'Connus':
        return all.where((w) => widget.progress.isKnown(w.id)).toList();
      case 'Découverts':
        return all.where((w) => widget.progress.isIntroduced(w.id)).toList();
      default:
        return all;
    }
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
            for (final o in _options)
              if (o != _run[_index].definition) o,
          ];
          _hiddenOptions.addAll(wrong.take(_legendaire ? 2 : 1));
        });
      case SpriteSkillKind.walkthrough:
        setState(() {
          _assisted = true;
          _hintUsed = true;
          if (companion.skillComboExtra) _extraCharges = 1;
        });
        await showWalkthroughDialog(context, vocabWalkthrough(_run[_index]));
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
    await widget.progress.recordAttempt('vocabulaire', correct);
    if (correct) await widget.progress.markKnown(_run[_index].id);
    if (!mounted) return;
    celebrateUnlocks(
      context,
      widget.sprites.recordVocabQuizAnswer(
        _run[_index].id,
        correct,
        assisted: _assisted,
        retried: _retried,
      ),
    );
  }

  Future<void> _select(String definition) async {
    if (_checked) return;
    final correct = definition == _run[_index].definition;
    final retryOffered = !correct && _extraCharges > 0;
    setState(() {
      _selected = definition;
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
        _setupRound();
      });
      await _saveSnapshot();
    } else {
      final unlocks = widget.sprites.recordSetFinished(
        'vocabulaire',
        perfect: _score == 10,
      );
      await _snapshots.clearSession();
      setState(() => _index = 10);
      if (mounted) celebrateUnlocks(context, unlocks);
    }
  }

  void _startQuiz() {
    setState(() {
      _choiceSeed = widget.runRandom?.nextInt(100000) ?? Random().nextInt(100000);
      _run = _buildQuizRun();
      _index = 0;
      _score = 0;
      _quizMode = true;
      _setupRound();
    });
    _saveSnapshot();
  }

  @override
  Widget build(BuildContext context) {
    if (_quizMode) return _buildQuiz();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes mots'),
        actions: [
          TextButton(
            onPressed: _wordsForProfile().isEmpty ? null : _startQuiz,
            child: const Text('Réviser'),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.progress,
        builder: (context, _) {
          final shown = _filtered();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final f in ['Tous', 'Découverts', 'À revoir', 'Connus'])
                      ChoiceChip(
                        label: Text(f),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: shown.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Aucun mot ici pour le moment. Lis un texte pour découvrir des mots nouveaux, ils vont apparaître ici.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: shown.length,
                        itemBuilder: (context, i) {
                          final word = shown[i];
                          final known = widget.progress.isKnown(word.id);
                          final introduced = widget.progress.isIntroduced(word.id);
                          return Card(
                            child: ExpansionTile(
                              leading: Icon(
                                known ? Icons.check_circle : Icons.circle_outlined,
                                color: known ? GamePalette.green : null,
                              ),
                              title: Text(word.word),
                              subtitle: Text(
                                introduced ? word.theme : 'Pas encore découvert dans un texte',
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(word.definition),
                                      const SizedBox(height: 8),
                                      Text('Exemple, ${word.example}'),
                                      const SizedBox(height: 12),
                                      FilledButton.tonal(
                                        onPressed: () async {
                                          await widget.progress.toggleKnown(word.id);
                                          if (!context.mounted) return;
                                          if (widget.progress.isKnown(word.id)) {
                                            celebrateUnlocks(
                                              context,
                                              widget.sprites
                                                  .recordWordKnown(word.id),
                                            );
                                          }
                                        },
                                        child: Text(
                                          known ? 'À revoir encore' : 'Je connais ce mot',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildQuiz() {
    if (_index >= 10) {
      return SessionFinishScreen(
        title: 'Mes mots',
        scoreText: '$_score bonnes réponses sur 10.',
        sprites: widget.sprites,
        progress: widget.progress,
        tts: widget.tts,
        onRestart: _startQuiz,
        onReturn: () => setState(() => _quizMode = false),
        returnLabel: 'Retour à mes mots',
      );
    }
    final word = _run[_index];
    return Scaffold(
      appBar: AppBar(title: Text('Vocabulaire, ${_index + 1} sur 10')),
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
          const Text('Que veut dire ce mot ?', style: TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                word.word,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final definition in _options)
            if (!_hiddenOptions.contains(definition))
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FilledButton.tonal(
                  onPressed: _checked ? null : () => _select(definition),
                  style: FilledButton.styleFrom(
                    backgroundColor: _checked
                        ? (definition == word.definition
                            ? GamePalette.green.withValues(alpha: 0.35)
                            : (definition == _selected
                                ? GamePalette.red.withValues(alpha: 0.35)
                                : null))
                        : null,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.all(16),
                  ),
                  child: Text(definition, style: const TextStyle(fontSize: 16)),
                ),
              ),
          if (_checked) ...[
            const SizedBox(height: 8),
            GameCard(
              accent: _wasCorrect ? GamePalette.green : GamePalette.red,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _wasCorrect
                        ? 'Bravo, c\u2019est correct!'
                        : 'La bonne définition est : ${word.definition}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text('Exemple, ${word.example}'),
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
              child: Text(_index + 1 < 10 ? 'Mot suivant' : 'Voir mon score'),
            ),
          ],
          const SizedBox(height: 16),
          TextButton(
            onPressed: () async {
              await _snapshots.clearSession();
              if (mounted) setState(() => _quizMode = false);
            },
            child: const Text('Arrêter le quiz'),
          ),
        ],
      ),
    );
  }
}
