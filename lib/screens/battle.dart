// Combat de boss : choisis un sprite gagné, puis réponds aux
// questions pour combattre. Une bonne réponse lance ton attaque,
// avec l'attaque spéciale à chaque troisième bonne réponse de
// suite. Une mauvaise réponse laisse le boss te frapper. Si tu
// gagnes, le boss tombe et tu reçois 5 points de progression vers
// tes prochains sprites. Si tu perds, tu ne perds rien ; un nouvel
// essai s'ouvre après 5 autres bonnes réponses. Les questions
// tournent entre les six habiletés et se répondent exactement
// comme en pratique normale, avec la rétroaction habituelle,
// parce que les combats enseignent aussi.
// Aucun texte visible ne contient de tiret, selon la règle de la
// famille.

import 'dart:math';

import 'package:flutter/material.dart';

import '../battle/battle_engine.dart';
import '../content/dictation.dart';
import '../content/reading.dart';
import '../content/sentences.dart';
import '../content/verbs.dart';
import '../content/vocabulary.dart';
import '../content/writing.dart';
import '../feedback.dart';
import '../models.dart';
import '../services.dart';
import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';

const String battleTitle = 'Combat de boss';
const String battleReadyTitle = 'Un combat de boss t\u2019attend !';
const String battleFightNow = 'Combattre';
const String battleLater = 'Plus tard';
const String battlePickTitle = 'Choisis ton combattant';
const String battlePickHint =
    'Ton sprite le plus fort est choisi pour toi. Touche un autre sprite pour combattre avec lui.';
const String battleStart = 'Commencer le combat';
const String battleHowItWorks =
    'Réponds correctement pour lancer ton attaque. Trois bonnes réponses de suite déclenchent ton attaque spéciale. Une mauvaise réponse laisse le boss te frapper.';
const String battleNextRound = 'Manche suivante';
const String battleSeeResult = 'Voir le résultat';
const String battleVictoryTitle = 'Boss vaincu !';
const String battleDefeatTitle = 'Le boss gagne cette fois';
const String battleVictoryCredit =
    'Tu gagnes 5 points de progression vers tes prochains sprites.';
const String battleDefeatNote =
    'Tu ne perds rien. Tes sprites, tes séries et tes progrès sont en sécurité. Réponds encore à 5 questions correctement et tu pourras réessayer.';
const String battleDone = 'Terminé';
const String battleRoundLabel = 'Manche';
const String battleCardTitle = 'Combats de boss';
const String battleCardButton = 'Combattre';
const String battleCardNoSprites =
    'Gagne ton premier sprite pour débloquer les combats de boss.';
const String battleHomeReady =
    'Un combat de boss t\u2019attend ! Touche pour combattre.';
const String battleVerify = 'Vérifier';
const String battleListen = 'Écouter la phrase';
const String battleBravo = 'Bravo, c\u2019est correct!';
const String battleWriteOneSentence =
    'Écris une phrase qui réussit ce but. Commence par une majuscule et termine par un point.';
const String battleChooseDefinition = 'Que veut dire ce mot ?';

String battleInviteBody(BossDef boss) =>
    '${boss.name} t\u2019attend. Le boss ${boss.tier} a ${boss.maxHp} PV et frappe jusqu\u2019à ${boss.attack} dégâts. Combats maintenant, ou continue ta pratique et combats plus tard depuis ta collection de sprites.';

String battleBossLine(BossDef boss) => 'Boss ${boss.tier} : ${boss.name}';

String battleBossStats(BossDef boss) =>
    '${boss.maxHp} PV • Attaque ${boss.attack}';

String battleSpriteStats(SpriteDef sprite, {required bool english}) =>
    english
        ? 'Strength ${sprite.force} • Defense ${sprite.defense} • HP ${sprite.pv}'
        : 'Force ${sprite.force} • Défense ${sprite.defense} • PV ${sprite.pv}';

String battleSpriteDamage(SpriteDef sprite) =>
    'Frappe à ${playerDamage(sprite.force)} • Attaque spéciale ${playerDamage(sprite.force) + signatureBonus(sprite.force)} • PV de combat ${playerMaxHp(sprite.pv)}';

String battleWinsLine(int wins) => wins == 1
    ? '1 boss vaincu jusqu\u2019ici.'
    : '$wins bosses vaincus jusqu\u2019ici.';

String battlePlayerHitLine(SpriteDef sprite, BattleEvent event) =>
    event.signatureFired
        ? 'Attaque spéciale ! ${sprite.moveName} fait ${event.damage} dégâts !'
        : '${sprite.name} attaque et fait ${event.damage} dégâts !';

String battleBossHitLine(BossDef boss, SpriteDef sprite, BattleEvent event) =>
    '${boss.name} frappe ${sprite.name} et fait ${event.damage} dégâts.';

String battleCardReady(BossDef boss) =>
    'Le boss ${boss.tier} est prêt : ${boss.name}. Touche Combattre pour y aller.';

String battleCardProgress(int needed, BossDef boss) => needed == 1
    ? 'Réponds encore à 1 question correctement pour affronter ${boss.name}.'
    : 'Réponds encore à $needed questions correctement pour affronter ${boss.name}.';

String battleSkillLabel(BattleSkill skill) => switch (skill) {
      BattleSkill.phrases => 'Phrases',
      BattleSkill.verbes => 'Verbes',
      BattleSkill.dictee => 'Dictée',
      BattleSkill.lecture => 'Lecture',
      BattleSkill.vocabulaire => 'Vocabulaire',
      BattleSkill.ecriture => 'Écriture',
    };

/// Tous les textes visibles du combat, pour le test sans tiret.
List<String> allBattleStrings() {
  final sample = spriteCatalog.first;
  final boss = bossForWins(0);
  return [
    battleTitle,
    battleReadyTitle,
    battleFightNow,
    battleLater,
    battlePickTitle,
    battlePickHint,
    battleStart,
    battleHowItWorks,
    battleNextRound,
    battleSeeResult,
    battleVictoryTitle,
    battleDefeatTitle,
    battleVictoryCredit,
    battleDefeatNote,
    battleDone,
    battleRoundLabel,
    battleCardTitle,
    battleCardButton,
    battleCardNoSprites,
    battleHomeReady,
    battleVerify,
    battleListen,
    battleBravo,
    battleWriteOneSentence,
    battleChooseDefinition,
    battleInviteBody(boss),
    battleBossLine(boss),
    battleBossStats(boss),
    battleSpriteStats(sample, english: false),
    battleSpriteStats(sample, english: true),
    battleSpriteDamage(sample),
    battleWinsLine(1),
    battleWinsLine(3),
    battleCardReady(boss),
    battleCardProgress(1, boss),
    battleCardProgress(7, boss),
    for (final skill in BattleSkill.values) battleSkillLabel(skill),
    battlePlayerHitLine(
      sample,
      const BattleEvent(
        playerAttacked: true,
        damage: 12,
        signatureFired: false,
        battleOver: false,
        playerWon: false,
      ),
    ),
    battlePlayerHitLine(
      sample,
      const BattleEvent(
        playerAttacked: true,
        damage: 28,
        signatureFired: true,
        battleOver: false,
        playerWon: false,
      ),
    ),
    battleBossHitLine(
      boss,
      sample,
      const BattleEvent(
        playerAttacked: false,
        damage: 9,
        signatureFired: false,
        battleOver: false,
        playerWon: false,
      ),
    ),
  ];
}

/// Les six habiletés, dans l'ordre de rotation des manches.
enum BattleSkill { phrases, verbes, dictee, lecture, vocabulaire, ecriture }

/// Offre le combat à une frontière de question. Retourne vrai
/// quand Jeremiah touche Combattre.
Future<bool> showBattleInviteDialog(
  BuildContext context,
  SpriteService sprites,
) async {
  final boss = sprites.nextBoss;
  final fight = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(battleReadyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSpriteView(sprite: boss.sprite, size: 110),
          const SizedBox(height: 12),
          Text(battleInviteBody(boss)),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text(battleLater),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text(battleFightNow),
        ),
      ],
    ),
  );
  return fight ?? false;
}

/// Si un combat est prêt, montre l'invitation et ouvre l'écran de
/// combat quand Jeremiah accepte. Retourne vrai quand
/// l'invitation a été montrée, pour que chaque écran ne l'offre
/// qu'une fois par session de pratique.
Future<bool> offerBattleIfReady(
  BuildContext context, {
  required ProgressService progress,
  required SpriteService sprites,
  required TtsService tts,
}) async {
  if (!sprites.battleAvailable) return false;
  final fight = await showBattleInviteDialog(context, sprites);
  if (fight && context.mounted) {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BattleScreen(
          progress: progress,
          sprites: sprites,
          tts: tts,
        ),
      ),
    );
  }
  return true;
}

/// Les trois vérifications d'une manche d'écriture : le but, la
/// majuscule, le point final. Même esprit que analyzeParagraph,
/// réduit à une phrase pour une manche de combat.
List<FeedbackItem> writingRoundFeedback(String target, String rawText) {
  final text = rawText.trim();
  final normalized = normalizeFrench(text);
  final targetPassed = checkTarget(target, normalized, text) ?? false;
  final first = text.isEmpty ? '' : text[0];
  final startsCapital =
      first.isNotEmpty && first == first.toUpperCase() && first != first.toLowerCase();
  final last = text.isEmpty ? '' : text[text.length - 1];
  final endsWithMark = last == '.' || last == '!' || last == '?';
  return [
    FeedbackItem(
      passed: targetPassed,
      message: 'Ton but : $target',
      english: targetPassed
          ? 'Right. Your sentence reaches the goal.'
          : 'Your sentence does not reach the goal yet. Read the goal again and add what is missing.',
    ),
    FeedbackItem(
      passed: startsCapital,
      message: 'Ta phrase commence par une majuscule.',
      english: startsCapital
          ? 'Right. Your sentence starts with a capital letter.'
          : 'Start your sentence with a capital letter.',
    ),
    FeedbackItem(
      passed: endsWithMark,
      message: 'Ta phrase se termine par un point.',
      english: endsWithMark
          ? 'Right. Your sentence ends with an end mark.'
          : 'End your sentence with a period, an exclamation mark, or a question mark.',
    ),
  ];
}

/// Une manche d'écriture est réussie quand les trois
/// vérifications passent.
bool writingRoundCorrect(String target, String text) =>
    writingRoundFeedback(target, text).every((i) => i.passed);

enum _Phase { pick, fight, result }

class BattleScreen extends StatefulWidget {
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;

  /// Ordre des habiletés imposé, pour les tests. Quand il est
  /// fourni, les listes de questions gardent leur ordre de
  /// contenu pour que les tests soient déterministes.
  final List<BattleSkill>? skillOrder;

  const BattleScreen({
    super.key,
    required this.progress,
    required this.sprites,
    required this.tts,
    this.skillOrder,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with SingleTickerProviderStateMixin {
  _Phase _phase = _Phase.pick;
  late final BossDef _boss;
  late final List<SpriteDef> _fighters;
  SpriteDef? _chosen;
  BattleState? _battle;
  int _roundNumber = 1;
  BattleEvent? _lastEvent;
  bool _resultRecorded = false;
  final List<SpriteDef> _pendingUnlocks = [];

  late final AnimationController _attackController;
  late final Animation<double> _lunge;
  late final Animation<double> _flash;
  late final Animation<double> _damageFade;

  // Question pools for the current profile, cycled per skill.
  late final List<SentenceItem> _sentences;
  late final List<VerbItem> _verbs;
  late final List<DictationItem> _dictations;
  late final List<ReadingPassage> _passages;
  late final List<VocabWord> _words;
  late final List<WritingPrompt> _prompts;
  final Map<BattleSkill, int> _skillCursor = {};

  // Per round state.
  BattleSkill _skill = BattleSkill.phrases;
  bool _checked = false;
  bool _wasCorrect = false;

  // Phrases round.
  SentenceItem? _sentenceItem;
  List<String> _remainingWords = [];
  final List<String> _builtWords = [];

  // Verbes round.
  VerbItem? _verbItem;
  String? _verbSelected;

  // Dictee round.
  DictationItem? _dictationItem;
  final TextEditingController _dictationController = TextEditingController();
  List<DictationWord>? _dictationResults;

  // Lecture round.
  ReadingPassage? _passage;
  McQuestion? _mcQuestion;
  ShortQuestion? _shortQuestion;
  int? _mcSelected;
  final TextEditingController _shortController = TextEditingController();

  // Vocabulaire round.
  VocabWord? _vocabWord;
  List<String> _vocabOptions = [];
  String? _vocabSelected;

  // Ecriture round.
  WritingPrompt? _writingPrompt;
  String? _writingTarget;
  final TextEditingController _writingController = TextEditingController();
  List<FeedbackItem> _writingFeedback = [];

  bool get _deterministic => widget.skillOrder != null;

  @override
  void initState() {
    super.initState();
    _boss = widget.sprites.nextBoss;
    _fighters = [
      for (final id in widget.sprites.unlocked.keys) spriteById(id),
    ]..sort((a, b) => b.puissance.compareTo(a.puissance));
    _chosen = widget.sprites.defaultBattleSprite;

    final profile = widget.progress.profile;
    List<T> forProfile<T>(
      List<T> items,
      GradeLevel Function(T) gradeOf,
      FrenchStream Function(T) streamOf,
    ) {
      final list = items
          .where((i) => gradeOf(i) == profile.grade && streamOf(i) == profile.stream)
          .toList();
      if (!_deterministic) list.shuffle(Random());
      return list;
    }

    _sentences = forProfile(sentenceItems, (i) => i.grade, (i) => i.stream);
    _verbs = forProfile(verbItems, (i) => i.grade, (i) => i.stream);
    _dictations = forProfile(dictationItems, (i) => i.grade, (i) => i.stream);
    _passages = forProfile(readingPassages, (p) => p.grade, (p) => p.stream);
    _words = forProfile(vocabWords, (w) => w.grade, (w) => w.stream);
    _prompts = forProfile(writingPrompts, (p) => p.grade, (p) => p.stream)
        .where((p) => p.targets.any((t) => checkTarget(t, '', '') != null))
        .toList();

    _attackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _lunge = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 35),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 65),
    ]).animate(CurvedAnimation(parent: _attackController, curve: Curves.easeOut));
    _flash = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 0.55), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.55, end: 0), weight: 70),
    ]).animate(_attackController);
    _damageFade = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1, end: 1), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 30),
    ]).animate(_attackController);
  }

  @override
  void dispose() {
    _attackController.dispose();
    _dictationController.dispose();
    _shortController.dispose();
    _writingController.dispose();
    super.dispose();
  }

  BattleSkill _skillForRound(int round) {
    final order = widget.skillOrder ?? BattleSkill.values;
    return order[(round - 1) % order.length];
  }

  T _nextFrom<T>(BattleSkill skill, List<T> pool) {
    final cursor = _skillCursor[skill] ?? 0;
    _skillCursor[skill] = cursor + 1;
    return pool[cursor % pool.length];
  }

  void _setupRound() {
    _skill = _skillForRound(_roundNumber);
    _checked = false;
    _wasCorrect = false;
    switch (_skill) {
      case BattleSkill.phrases:
        _sentenceItem = _nextFrom(_skill, _sentences);
        final words = List<String>.from(_sentenceItem!.words);
        words.shuffle(Random(_roundNumber * 97 + 13));
        _remainingWords = words;
        _builtWords.clear();
      case BattleSkill.verbes:
        _verbItem = _nextFrom(_skill, _verbs);
        _verbSelected = null;
      case BattleSkill.dictee:
        _dictationItem = _nextFrom(_skill, _dictations);
        _dictationController.clear();
        _dictationResults = null;
      case BattleSkill.lecture:
        _passage = _nextFrom(_skill, _passages);
        final lectureRound = _skillCursor[_skill] ?? 1;
        final useMc = lectureRound % 2 == 1 || _passage!.shortQuestions.isEmpty;
        if (useMc) {
          _mcQuestion = _passage!
              .mcQuestions[(lectureRound - 1) % _passage!.mcQuestions.length];
          _shortQuestion = null;
        } else {
          _shortQuestion = _passage!
              .shortQuestions[(lectureRound - 1) % _passage!.shortQuestions.length];
          _mcQuestion = null;
        }
        _mcSelected = null;
        _shortController.clear();
      case BattleSkill.vocabulaire:
        _vocabWord = _nextFrom(_skill, _words);
        _vocabSelected = null;
        final others = [
          for (final w in _words)
            if (w.id != _vocabWord!.id && w.definition != _vocabWord!.definition)
              w.definition,
        ];
        if (!_deterministic) others.shuffle(Random(_roundNumber * 31 + 7));
        _vocabOptions = [_vocabWord!.definition, ...others.take(3)];
        if (!_deterministic) _vocabOptions.shuffle(Random(_roundNumber * 17 + 3));
      case BattleSkill.ecriture:
        _writingPrompt = _nextFrom(_skill, _prompts);
        final checkable = _writingPrompt!.targets
            .where((t) => checkTarget(t, '', '') != null)
            .toList();
        _writingTarget = checkable[(_roundNumber - 1) % checkable.length];
        _writingController.clear();
        _writingFeedback = [];
    }
  }

  Future<void> _startBattle() async {
    final sprite = _chosen;
    if (sprite == null) return;
    await widget.sprites.setBattleChosenSprite(sprite.id);
    setState(() {
      _battle = BattleState(sprite: sprite, boss: _boss);
      _roundNumber = 1;
      _lastEvent = null;
      _resultRecorded = false;
      _skillCursor.clear();
      _setupRound();
      _phase = _Phase.fight;
    });
  }

  void _applyCombat(bool correct) {
    final battle = _battle;
    if (battle == null) return;
    setState(() {
      _checked = true;
      _wasCorrect = correct;
      _lastEvent = battle.answer(correct);
    });
    _attackController.forward(from: 0);
  }

  Future<void> _onNext() async {
    final battle = _battle;
    if (battle == null) return;
    if (battle.over) {
      if (!_resultRecorded) {
        _resultRecorded = true;
        if (battle.won) {
          _pendingUnlocks.addAll(widget.sprites.recordBattleWin());
        } else {
          widget.sprites.recordBattleLoss();
        }
      }
      if (mounted) setState(() => _phase = _Phase.result);
      return;
    }
    setState(() {
      _roundNumber++;
      _setupRound();
    });
  }

  Future<void> _finish() async {
    if (_pendingUnlocks.isNotEmpty) {
      await showUnlockDialogs(context, List.of(_pendingUnlocks));
      _pendingUnlocks.clear();
    }
    if (mounted) Navigator.of(context).pop();
  }

  // ---- Round checks, mirroring the normal practice screens ----

  Future<void> _checkPhrases() async {
    final item = _sentenceItem!;
    final expected = item.correct.replaceAll(RegExp(r'[.!?]$'), '');
    final correct =
        normalizeFrench(_builtWords.join(' ')) == normalizeFrench(expected);
    await widget.progress.recordAttempt('phrases', correct);
    _pendingUnlocks.addAll(widget.sprites.recordBattleAnswer(correct));
    _applyCombat(correct);
  }

  Future<void> _selectVerb(String option) async {
    if (_checked) return;
    final correct = option == _verbItem!.answer;
    setState(() => _verbSelected = option);
    await widget.progress.recordAttempt('verbes', correct);
    _pendingUnlocks.addAll(widget.sprites.recordBattleAnswer(correct));
    _applyCombat(correct);
  }

  Future<void> _playDictation() async {
    await widget.tts.speak(
      _dictationItem!.text,
      speed: widget.progress.speechSpeed,
    );
  }

  Future<void> _checkDictation() async {
    final results = scoreDictation(_dictationItem!.text, _dictationController.text);
    final points = dictationPoints(results);
    final max = results.length * 2;
    final clean = results.every((w) => w.status != WordStatus.wrong);
    setState(() => _dictationResults = results);
    await widget.progress.recordPoints('dictee', points, max);
    _pendingUnlocks.addAll(widget.sprites.recordBattleDictation(clean: clean));
    _applyCombat(clean);
  }

  Future<void> _checkLecture() async {
    final bool correct;
    if (_mcQuestion != null) {
      correct = _mcSelected == _mcQuestion!.answerIndex;
    } else {
      correct = checkShortAnswer(_shortController.text, _shortQuestion!.keywords);
    }
    await widget.progress.recordAttempt('lecture', correct);
    _pendingUnlocks.addAll(widget.sprites.recordBattleAnswer(correct));
    _applyCombat(correct);
  }

  Future<void> _selectVocab(String definition) async {
    if (_checked) return;
    final word = _vocabWord!;
    final correct = definition == word.definition;
    setState(() => _vocabSelected = definition);
    if (correct) {
      await widget.progress.markKnown(word.id);
      _pendingUnlocks.addAll(widget.sprites.recordWordKnown(word.id));
    }
    _pendingUnlocks.addAll(widget.sprites.recordBattleAnswer(correct));
    _applyCombat(correct);
  }

  Future<void> _checkWriting() async {
    final feedback = writingRoundFeedback(_writingTarget!, _writingController.text);
    final correct = feedback.every((i) => i.passed);
    setState(() => _writingFeedback = feedback);
    await widget.progress.recordPoints(
      'ecriture',
      feedback.where((i) => i.passed).length,
      feedback.length,
    );
    _pendingUnlocks.addAll(widget.sprites.recordBattleAnswer(correct));
    _applyCombat(correct);
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(battleTitle)),
      body: switch (_phase) {
        _Phase.pick => _buildPick(context),
        _Phase.fight => _buildFight(context),
        _Phase.result => _buildResult(context),
      },
    );
  }

  Widget _buildPick(BuildContext context) {
    final english = widget.sprites.statsEnglish;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFF141824),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Transform.scale(
                  scaleX: -1,
                  child: AnimatedSpriteView(sprite: _boss.sprite, size: 120),
                ),
                const SizedBox(height: 8),
                Text(
                  battleBossLine(_boss),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                      ),
                ),
                Text(
                  battleBossStats(_boss),
                  style: const TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 4),
                Text(
                  battleWinsLine(widget.sprites.battleWins),
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          battlePickTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        const Text(battlePickHint),
        const SizedBox(height: 8),
        for (final sprite in _fighters)
          Card(
            color: sprite.id == _chosen?.id
                ? Theme.of(context).colorScheme.primaryContainer
                : null,
            child: ListTile(
              leading: SpriteView(sprite: sprite, size: 52),
              title: Text(
                '${english ? sprite.nameEn : sprite.name} • ${english ? sprite.rarity.labelEn : sprite.rarity.label}',
              ),
              subtitle: Text(
                '${battleSpriteStats(sprite, english: english)}\n${battleSpriteDamage(sprite)}',
              ),
              trailing: sprite.id == _chosen?.id
                  ? const Icon(Icons.check_circle)
                  : null,
              onTap: () => setState(() => _chosen = sprite),
            ),
          ),
        const SizedBox(height: 16),
        const Text(battleHowItWorks),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _chosen == null ? null : _startBattle,
          child: const Text(battleStart),
        ),
      ],
    );
  }

  Widget _buildFight(BuildContext context) {
    final battle = _battle!;
    final sprite = battle.sprite;
    final event = _lastEvent;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFF141824),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _fighterColumn(
                        sprite: sprite,
                        name: sprite.name,
                        hp: battle.playerHp,
                        maxHp: battle.playerHpMax,
                        isPlayer: true,
                        event: event,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 40),
                      child: Text(
                        'VS',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _fighterColumn(
                        sprite: _boss.sprite,
                        name: _boss.name,
                        hp: battle.enemyHp,
                        maxHp: _boss.maxHp,
                        isPlayer: false,
                        event: event,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(
                      event == null
                          ? battleHowItWorks
                          : event.playerAttacked
                              ? battlePlayerHitLine(sprite, event)
                              : battleBossHitLine(_boss, sprite, event),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '$battleRoundLabel $_roundNumber • ${battleSkillLabel(_skill)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        ..._buildRound(context),
        if (_checked) ...[
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _onNext,
            child: Text(battle.over ? battleSeeResult : battleNextRound),
          ),
        ],
      ],
    );
  }

  Widget _fighterColumn({
    required SpriteDef sprite,
    required String name,
    required int hp,
    required int maxHp,
    required bool isPlayer,
    required BattleEvent? event,
  }) {
    final attacking = event != null && event.playerAttacked == isPlayer;
    final defending = event != null && event.playerAttacked != isPlayer;
    final damage = event?.damage ?? 0;
    final signature = event?.signatureFired ?? false;
    final direction = isPlayer ? 1.0 : -1.0;
    return Column(
      children: [
        AnimatedBuilder(
          animation: _attackController,
          builder: (context, child) {
            final shift = attacking ? _lunge.value * 26 * direction : 0.0;
            final flash = defending ? _flash.value : 0.0;
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(shift, 0),
                  child: isPlayer
                      ? child
                      : Transform.scale(scaleX: -1, child: child),
                ),
                if (flash > 0)
                  Container(
                    width: 104,
                    height: 104,
                    color: Colors.white.withValues(alpha: flash),
                  ),
                if (defending && damage > 0)
                  Positioned(
                    top: 0,
                    child: Opacity(
                      opacity: _damageFade.value,
                      child: Transform.translate(
                        offset: Offset(0, -14 * _damageFade.value),
                        child: Text(
                          '$damage',
                          style: TextStyle(
                            color: signature
                                ? const Color(0xFFFFD23D)
                                : const Color(0xFFFF5252),
                            fontSize: signature ? 30 : 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
          child: AnimatedSpriteView(sprite: sprite, size: 104),
        ),
        const SizedBox(height: 6),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: maxHp == 0 ? 0 : hp / maxHp,
            minHeight: 12,
            backgroundColor: Colors.white24,
            valueColor: AlwaysStoppedAnimation(
              hp / maxHp > 0.35
                  ? const Color(0xFF69F0AE)
                  : const Color(0xFFFF5252),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'PV $hp / $maxHp',
          style: const TextStyle(color: Colors.white70),
        ),
      ],
    );
  }

  Widget _feedbackBox(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _wasCorrect ? Colors.green.shade100 : Colors.red.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  List<Widget> _buildRound(BuildContext context) {
    return switch (_skill) {
      BattleSkill.phrases => _buildPhrases(context),
      BattleSkill.verbes => _buildVerbes(context),
      BattleSkill.dictee => _buildDictee(context),
      BattleSkill.lecture => _buildLecture(context),
      BattleSkill.vocabulaire => _buildVocabulaire(context),
      BattleSkill.ecriture => _buildEcriture(context),
    };
  }

  List<Widget> _buildPhrases(BuildContext context) {
    final item = _sentenceItem!;
    return [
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
            for (var i = 0; i < _builtWords.length; i++)
              ActionChip(
                label: Text(_builtWords[i]),
                onPressed: _checked
                    ? null
                    : () {
                        setState(() {
                          _remainingWords.add(_builtWords.removeAt(i));
                        });
                      },
              ),
            if (_builtWords.isEmpty) const Text('Ta phrase va apparaître ici.'),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final word in _remainingWords)
            ActionChip(
              label: Text(word),
              onPressed: _checked
                  ? null
                  : () {
                      setState(() {
                        _remainingWords.remove(word);
                        _builtWords.add(word);
                      });
                    },
            ),
        ],
      ),
      const SizedBox(height: 24),
      if (!_checked)
        FilledButton(
          onPressed: _builtWords.isEmpty ? null : _checkPhrases,
          child: const Text(battleVerify),
        ),
      if (_checked)
        _feedbackBox([
          Text(
            _wasCorrect ? battleBravo : 'Pas tout à fait. Voici la bonne phrase.',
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
        ]),
    ];
  }

  List<Widget> _buildVerbes(BuildContext context) {
    final item = _verbItem!;
    return [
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
            onPressed: _checked ? null : () => _selectVerb(option),
            style: FilledButton.styleFrom(
              backgroundColor: _checked
                  ? (option == item.answer
                      ? Colors.green.shade200
                      : (option == _verbSelected ? Colors.red.shade200 : null))
                  : null,
            ),
            child: Text(option, style: const TextStyle(fontSize: 18)),
          ),
        ),
      if (_checked) ...[
        const SizedBox(height: 8),
        _feedbackBox([
          Text(
            _wasCorrect ? battleBravo : 'La bonne réponse est ${item.answer}.',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(item.hint),
          const SizedBox(height: 8),
          Text(
            'In English: ${item.hintEnglish}',
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        ]),
      ],
    ];
  }

  List<Widget> _buildDictee(BuildContext context) {
    final item = _dictationItem!;
    return [
      const Text(
        'Écoute la phrase, puis écris exactement ce que tu entends.',
        style: TextStyle(fontSize: 16),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _checked ? null : _playDictation,
        icon: const Icon(Icons.volume_up),
        label: const Text(battleListen),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _dictationController,
        enabled: !_checked,
        maxLines: 3,
        decoration: const InputDecoration(
          labelText: 'Écris la phrase ici',
          border: OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      if (!_checked)
        FilledButton(
          onPressed:
              _dictationController.text.trim().isEmpty ? null : _checkDictation,
          child: const Text(battleVerify),
        ),
      if (_checked && _dictationResults != null) ...[
        const Text(
          'Ta phrase, mot par mot.',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final w in _dictationResults!)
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
        Text(dictationEnglishSummary(_dictationResults!)),
        const SizedBox(height: 8),
        Text(item.hint),
        const SizedBox(height: 4),
        Text(
          'In English: ${item.hintEnglish}',
          style: const TextStyle(fontStyle: FontStyle.italic),
        ),
      ],
    ];
  }

  List<Widget> _buildLecture(BuildContext context) {
    final passage = _passage!;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                passage.title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(passage.text, style: const TextStyle(fontSize: 17, height: 1.5)),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      if (_mcQuestion != null) ...[
        Text(
          _mcQuestion!.question,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        RadioGroup<int>(
          groupValue: _mcSelected,
          onChanged: (value) {
            if (!_checked) setState(() => _mcSelected = value);
          },
          child: Column(
            children: [
              for (var j = 0; j < _mcQuestion!.options.length; j++)
                RadioListTile<int>(
                  title: Text(_mcQuestion!.options[j]),
                  value: j,
                ),
            ],
          ),
        ),
      ],
      if (_shortQuestion != null) ...[
        Text(
          _shortQuestion!.question,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Écris ta réponse en français.'),
        const SizedBox(height: 8),
        TextField(
          controller: _shortController,
          enabled: !_checked,
          maxLines: 2,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
      ],
      const SizedBox(height: 16),
      if (!_checked)
        FilledButton(
          onPressed: (_mcQuestion != null && _mcSelected == null) ||
                  (_shortQuestion != null && _shortController.text.trim().isEmpty)
              ? null
              : _checkLecture,
          child: const Text(battleVerify),
        ),
      if (_checked)
        _feedbackBox([
          Text(
            _wasCorrect
                ? 'Bonne réponse!'
                : _mcQuestion != null
                    ? 'La bonne réponse est ${_mcQuestion!.options[_mcQuestion!.answerIndex]}.'
                    : 'Essaie encore. Cherche la réponse dans le texte.',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'In English: ${_mcQuestion?.explanationEnglish ?? _shortQuestion!.explanationEnglish}',
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        ]),
    ];
  }

  List<Widget> _buildVocabulaire(BuildContext context) {
    final word = _vocabWord!;
    return [
      const Text(battleChooseDefinition, style: TextStyle(fontSize: 16)),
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
      for (final definition in _vocabOptions)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton.tonal(
            onPressed: _checked ? null : () => _selectVocab(definition),
            style: FilledButton.styleFrom(
              backgroundColor: _checked
                  ? (definition == word.definition
                      ? Colors.green.shade200
                      : (definition == _vocabSelected
                          ? Colors.red.shade200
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
        _feedbackBox([
          Text(
            _wasCorrect ? battleBravo : 'La bonne définition est : ${word.definition}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text('Exemple, ${word.example}'),
        ]),
      ],
    ];
  }

  List<Widget> _buildEcriture(BuildContext context) {
    final prompt = _writingPrompt!;
    return [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(prompt.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(prompt.situation),
              const SizedBox(height: 8),
              Text(
                battleWriteOneSentence,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text('Ton but : $_writingTarget'),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _writingController,
        enabled: !_checked,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Écris ta phrase ici',
          border: OutlineInputBorder(),
          alignLabelWithHint: true,
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 16),
      if (!_checked)
        FilledButton(
          onPressed:
              _writingController.text.trim().isEmpty ? null : _checkWriting,
          child: const Text(battleVerify),
        ),
      if (_checked) ...[
        for (final item in _writingFeedback)
          ListTile(
            leading: Icon(
              item.passed ? Icons.check_circle : Icons.error,
              color: item.passed ? Colors.green : Colors.red,
            ),
            title: Text(item.message),
            subtitle: Text('In English: ${item.english}'),
          ),
      ],
    ];
  }

  Widget _buildResult(BuildContext context) {
    final battle = _battle!;
    final sprite = battle.sprite;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFF141824),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (battle.won)
                      AnimatedSpriteView(sprite: sprite, size: 120)
                    else
                      SpriteView(sprite: sprite, size: 120, silhouette: true),
                    const SizedBox(width: 16),
                    Transform.scale(
                      scaleX: -1,
                      child: battle.won
                          ? SpriteView(
                              sprite: _boss.sprite,
                              size: 120,
                              silhouette: true,
                            )
                          : AnimatedSpriteView(sprite: _boss.sprite, size: 120),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  battle.won ? battleVictoryTitle : battleDefeatTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  battle.won
                      ? '${sprite.name} a vaincu ${_boss.name} en ${battle.rounds} manches. ${battleWinsLine(widget.sprites.battleWins)}'
                      : '${_boss.name} tient encore debout après ${battle.rounds} manches.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          battle.won ? battleVictoryCredit : battleDefeatNote,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _finish,
          child: const Text(battleDone),
        ),
      ],
    );
  }
}
