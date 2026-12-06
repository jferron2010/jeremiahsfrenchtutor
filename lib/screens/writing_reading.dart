// Writing, reading comprehension, and vocabulary screens.

import 'package:flutter/material.dart';

import '../content/reading.dart';
import '../content/vocabulary.dart';
import '../content/writing.dart';
import '../feedback.dart';
import '../models.dart';
import '../services.dart';
import '../sprites/sprite_data.dart';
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

class WritingScreen extends StatefulWidget {
  final Profile profile;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;

  const WritingScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
  });

  @override
  State<WritingScreen> createState() => _WritingScreenState();
}

class _WritingScreenState extends State<WritingScreen> {
  late final List<WritingPrompt> _prompts;
  int _selected = 0;
  final _controller = TextEditingController();
  List<FeedbackItem>? _feedback;
  final Set<String> _checkedTargets = {};
  bool _battleOffered = false;

  @override
  void initState() {
    super.initState();
    _prompts = _forProfile(
      writingPrompts,
      widget.profile.grade,
      widget.profile.stream,
      (p) => p.grade,
      (p) => p.stream,
    );
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final prompt = _prompts[_selected];
    final items = analyzeParagraph(_controller.text, prompt);
    final passed = items.where((i) => i.passed).length;
    setState(() => _feedback = items);
    await widget.progress.recordPoints('ecriture', passed, items.length);
    if (!mounted) return;
    final qualified =
        splitSentences(_controller.text).length >= prompt.minSentences;
    final unlocks = widget.sprites.recordParagraph(
      promptId: prompt.id,
      qualified: qualified,
      text: _controller.text,
    );
    celebrateUnlocks(context, unlocks);
    _maybeOfferBattle(unlocks);
  }

  /// Après la vérification, offre un combat de boss prêt, une
  /// fois par session. Quand un sprite vient d'être gagné, sa
  /// célébration passe d'abord et le combat attendra dans la
  /// collection.
  void _maybeOfferBattle(List<SpriteDef> unlocks) {
    if (_battleOffered || unlocks.isNotEmpty) return;
    if (!widget.sprites.battleAvailable) return;
    _battleOffered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      offerBattleIfReady(
        context,
        progress: widget.progress,
        sprites: widget.sprites,
        tts: widget.tts,
      );
    });
  }

  void _pickPrompt(int index) {
    setState(() {
      _selected = index;
      _controller.clear();
      _feedback = null;
      _checkedTargets.clear();
    });
  }

  void _insertWord(String word) {
    final text = _controller.text;
    final withWord = text.isEmpty ? word : '$text $word';
    _controller.text = withWord;
    _controller.selection = TextSelection.fromPosition(
      TextPosition(offset: withWord.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prompt = _prompts[_selected];
    return Scaffold(
      appBar: AppBar(title: const Text('Écrire un paragraphe')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Choisis un sujet.', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _prompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final selected = i == _selected;
                return ChoiceChip(
                  label: Text(_prompts[i].title),
                  selected: selected,
                  onSelected: (_) => _pickPrompt(i),
                );
              },
            ),
          ),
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
                  Text('Écris au moins ${prompt.minSentences} phrases.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('Ce que ton texte doit réussir.', style: TextStyle(fontWeight: FontWeight.bold)),
          for (final target in prompt.targets)
            CheckboxListTile(
              title: Text(target),
              value: _checkedTargets.contains(target),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _checkedTargets.add(target);
                  } else {
                    _checkedTargets.remove(target);
                  }
                });
              },
              controlAffinity: ListTileControlAffinity.leading,
            ),
          const SizedBox(height: 8),
          const Text('Mots pour t\u2019aider. Touche un mot pour l\u2019ajouter à ton texte.'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final word in prompt.helpWords)
                ActionChip(
                  label: Text(word),
                  onPressed: () => _insertWord(word),
                ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'Écris ton texte ici',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          if (_feedback == null)
            FilledButton(
              onPressed: _controller.text.trim().isEmpty ? null : _check,
              child: const Text('Vérifier mon texte'),
            ),
          if (_feedback != null) ...[
            Text(
              'Ton résultat, ${_feedback!.where((i) => i.passed).length} réussites sur ${_feedback!.length}.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final item in _feedback!)
              ListTile(
                leading: Icon(
                  item.passed ? Icons.check_circle : Icons.error,
                  color: item.passed ? Colors.green : Colors.red,
                ),
                title: Text(item.message),
                subtitle: Text('In English: ${item.english}'),
              ),
            const SizedBox(height: 8),
            const Text(
              'Relis ton texte, corrige ce qui est en rouge, puis vérifie encore. Tu peux recommencer autant de fois que tu veux.',
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                setState(() => _feedback = null);
              },
              child: const Text('Corriger et vérifier encore'),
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
            'Lis un texte, puis réponds aux questions. Les mots nouveaux vont dans ton vocabulaire.',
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
                        builder: (_) => ReadingDetailScreen(
                          passage: passage,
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

class ReadingDetailScreen extends StatefulWidget {
  final ReadingPassage passage;
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;

  const ReadingDetailScreen({
    super.key,
    required this.passage,
    required this.progress,
    required this.sprites,
    required this.tts,
  });

  @override
  State<ReadingDetailScreen> createState() => _ReadingDetailScreenState();
}

class _ReadingDetailScreenState extends State<ReadingDetailScreen> {
  final Map<int, int?> _mcAnswers = {};
  final Map<int, TextEditingController> _shortControllers = {};
  bool _checked = false;
  int _points = 0;
  int _maxPoints = 0;
  bool _battleOffered = false;

  @override
  void dispose() {
    for (final c in _shortControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _shortController(int index) {
    return _shortControllers.putIfAbsent(index, () => TextEditingController());
  }

  Future<void> _check() async {
    var points = 0;
    var max = 0;
    final results = <bool>[];
    for (var i = 0; i < widget.passage.mcQuestions.length; i++) {
      max++;
      final ok = _mcAnswers[i] == widget.passage.mcQuestions[i].answerIndex;
      results.add(ok);
      if (ok) points++;
    }
    for (var i = 0; i < widget.passage.shortQuestions.length; i++) {
      max++;
      final answer = _shortControllers[i]?.text ?? '';
      final ok =
          checkShortAnswer(answer, widget.passage.shortQuestions[i].keywords);
      results.add(ok);
      if (ok) points++;
    }
    setState(() {
      _checked = true;
      _points = points;
      _maxPoints = max;
    });
    await widget.progress.recordPoints('lecture', points, max);
    if (!mounted) return;
    final unlocks = widget.sprites.recordReading(
      passageId: widget.passage.id,
      questionResults: results,
    );
    celebrateUnlocks(context, unlocks);
    _maybeOfferBattle(unlocks);
  }

  /// Après la vérification, offre un combat de boss prêt, une
  /// fois par session. Quand un sprite vient d'être gagné, sa
  /// célébration passe d'abord.
  void _maybeOfferBattle(List<SpriteDef> unlocks) {
    if (_battleOffered || unlocks.isNotEmpty) return;
    if (!widget.sprites.battleAvailable) return;
    _battleOffered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      offerBattleIfReady(
        context,
        progress: widget.progress,
        sprites: widget.sprites,
        tts: widget.tts,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final passage = widget.passage;
    return Scaffold(
      appBar: AppBar(title: Text(passage.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(passage.kind, style: Theme.of(context).textTheme.titleSmall),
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
          const Text('Questions à choix multiples.', style: TextStyle(fontWeight: FontWeight.bold)),
          for (var i = 0; i < passage.mcQuestions.length; i++) ...[
            const SizedBox(height: 12),
            Text('${i + 1}. ${passage.mcQuestions[i].question}'),
            RadioGroup<int>(
              groupValue: _mcAnswers[i],
              onChanged: (value) {
                if (!_checked) setState(() => _mcAnswers[i] = value);
              },
              child: Column(
                children: [
                  for (var j = 0; j < passage.mcQuestions[i].options.length; j++)
                    RadioListTile<int>(
                      title: Text(passage.mcQuestions[i].options[j]),
                      value: j,
                    ),
                ],
              ),
            ),
            if (_checked) ...[
              Text(
                _mcAnswers[i] == passage.mcQuestions[i].answerIndex
                    ? 'Bonne réponse!'
                    : 'La bonne réponse est ${passage.mcQuestions[i].options[passage.mcQuestions[i].answerIndex]}.',
                style: TextStyle(
                  color: _mcAnswers[i] == passage.mcQuestions[i].answerIndex
                      ? Colors.green
                      : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'In English: ${passage.mcQuestions[i].explanationEnglish}',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ],
          const SizedBox(height: 16),
          const Text('Questions écrites. Écris ta réponse en français.', style: TextStyle(fontWeight: FontWeight.bold)),
          for (var i = 0; i < passage.shortQuestions.length; i++) ...[
            const SizedBox(height: 12),
            Text('${i + 1}. ${passage.shortQuestions[i].question}'),
            const SizedBox(height: 4),
            TextField(
              controller: _shortController(i),
              enabled: !_checked,
              maxLines: 2,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            if (_checked) ...[
              Text(
                checkShortAnswer(
                  _shortControllers[i]?.text ?? '',
                  passage.shortQuestions[i].keywords,
                )
                    ? 'Bonne réponse!'
                    : 'Essaie encore. Cherche la réponse dans le texte.',
                style: TextStyle(
                  color: checkShortAnswer(
                    _shortControllers[i]?.text ?? '',
                    passage.shortQuestions[i].keywords,
                  )
                      ? Colors.green
                      : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'In English: ${passage.shortQuestions[i].explanationEnglish}',
                style: const TextStyle(fontStyle: FontStyle.italic),
              ),
            ],
          ],
          const SizedBox(height: 24),
          if (!_checked)
            FilledButton(
              onPressed: _check,
              child: const Text('Vérifier mes réponses'),
            ),
          if (_checked) ...[
            Text(
              'Ton résultat, $_points bonnes réponses sur $_maxPoints.',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Retour aux textes'),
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

  const VocabScreen({
    super.key,
    required this.profile,
    required this.progress,
    required this.sprites,
    required this.tts,
  });

  @override
  State<VocabScreen> createState() => _VocabScreenState();
}

class _VocabScreenState extends State<VocabScreen> {
  String _filter = 'Tous';
  bool _reviewMode = false;
  int _reviewIndex = 0;
  bool _showDefinition = false;
  bool _battleOffered = false;

  /// Après un mot marqué connu en révision, offre un combat de
  /// boss prêt, une fois par session.
  void _maybeOfferBattle(List<SpriteDef> unlocks) {
    if (_battleOffered || unlocks.isNotEmpty) return;
    if (!widget.sprites.battleAvailable) return;
    _battleOffered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      offerBattleIfReady(
        context,
        progress: widget.progress,
        sprites: widget.sprites,
        tts: widget.tts,
      );
    });
  }

  List<VocabWord> _wordsForProfile() {
    return vocabWords
        .where((w) => w.grade == widget.profile.grade && w.stream == widget.profile.stream)
        .toList();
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

  List<VocabWord> _reviewList() {
    final all = _wordsForProfile();
    final toReview = all
        .where((w) => widget.progress.isIntroduced(w.id) && !widget.progress.isKnown(w.id))
        .toList();
    if (toReview.isNotEmpty) return toReview;
    return all.where((w) => widget.progress.isIntroduced(w.id)).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_reviewMode) return _buildReview();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes mots'),
        actions: [
          TextButton(
            onPressed: _reviewList().isEmpty
                ? null
                : () => setState(() {
                      _reviewMode = true;
                      _reviewIndex = 0;
                      _showDefinition = false;
                    }),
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
                                color: known ? Colors.green : null,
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

  Widget _buildReview() {
    final list = _reviewList();
    if (list.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Réviser')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Aucun mot à réviser pour le moment. Lis un texte pour découvrir des mots nouveaux.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }
    if (_reviewIndex >= list.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Réviser')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.star, size: 64, color: Colors.amber),
                const SizedBox(height: 16),
                Text(
                  'Révision terminée, ${list.length} mots revus.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => setState(() {
                    _reviewMode = false;
                    _reviewIndex = 0;
                  }),
                  child: const Text('Retour à mes mots'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final word = list[_reviewIndex];
    return Scaffold(
      appBar: AppBar(title: Text('Réviser, ${_reviewIndex + 1} sur ${list.length}')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Text(word.word, style: Theme.of(context).textTheme.headlineMedium, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    if (_showDefinition) ...[
                      Text(word.definition, textAlign: TextAlign.center),
                      const SizedBox(height: 8),
                      Text('Exemple, ${word.example}', textAlign: TextAlign.center),
                    ] else
                      const Text('Que veut dire ce mot? Touche Voir la réponse pour vérifier.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            if (!_showDefinition)
              FilledButton(
                onPressed: () => setState(() => _showDefinition = true),
                child: const Text('Voir la réponse'),
              ),
            if (_showDefinition) ...[
              FilledButton(
                onPressed: () async {
                  await widget.progress.markKnown(word.id);
                  if (!mounted) return;
                  final unlocks = widget.sprites.recordWordKnown(word.id);
                  setState(() {
                    _reviewIndex++;
                    _showDefinition = false;
                  });
                  celebrateUnlocks(context, unlocks);
                  _maybeOfferBattle(unlocks);
                },
                child: const Text('Je le connais'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => setState(() {
                  _reviewIndex++;
                  _showDefinition = false;
                }),
                child: const Text('Encore à revoir'),
              ),
            ],
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => setState(() => _reviewMode = false),
              child: const Text('Arrêter la révision'),
            ),
          ],
        ),
      ),
    );
  }
}
