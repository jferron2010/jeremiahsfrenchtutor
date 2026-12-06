// Combat de boss en équipe : choisis une équipe de jusqu'à 3
// sprites, puis réponds aux questions pour combattre. Les
// questions viennent de l'habileté qui a gagné le combat. Une
// bonne réponse lance l'attaque du sprite actif, avec l'attaque
// spéciale à chaque troisième bonne réponse de suite pour
// l'équipe. Une mauvaise réponse laisse le boss frapper. Les
// compétences des sprites coûtent des points gagnés par les
// réponses propres. Si tu gagnes, tu reçois 5 points de
// progression vers tes prochains sprites. Si tu perds, tu ne
// perds rien. Le combat se sauvegarde après chaque manche.
// Aucun texte visible ne contient de tiret, selon la règle de la
// famille.

import 'dart:math';

import 'package:flutter/material.dart';

import '../battle/battle_engine.dart';
import '../battle/bosses.dart';
import '../content/dictation.dart';
import '../content/reading.dart';
import '../content/sentences.dart';
import '../content/verbs.dart';
import '../content/vocabulary.dart';
import '../content/writing.dart';
import '../feedback.dart';
import '../models.dart';
import '../session_snapshot.dart';
import '../services.dart';
import '../skill_help.dart';
import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';
import '../theme.dart';
import 'companion_bar.dart';

const String battleTitle = 'Combat de boss';
const String battleReadyTitle = 'Un combat de boss t\u2019attend !';
const String battleFightNow = 'Combattre';
const String battleLater = 'Plus tard';
const String battlePickTitle = 'Choisis ton équipe';
const String battlePickHint =
    'Ton compagnon mène l\u2019équipe. Touche un sprite pour l\u2019ajouter ou le retirer, jusqu\u2019à 3 sprites. Touche l\u2019étoile pour changer le chef.';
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
const String battleSkip = 'Passer';
const String battleSwapLabel = 'Changer de sprite';
const String battleChooseNextLabel = 'Choisir le prochain sprite';
const String battleQuitLabel = 'Quitter le combat';
const String battleQuitTitle = 'Quitter ce combat ?';
const String battleQuitBody =
    'Tu peux quitter sans perdre. Le combat reste prêt avec les mêmes questions, et tu pourras revenir plus tard.';
const String battleQuitConfirm = 'Quitter';
const String battleCancel = 'Annuler';
const String battleVerdictFavorite = 'Favori';
const String battleVerdictEven = 'Combat égal';
const String battleVerdictUnderdog = 'Désavantagé';
const String battleLeadLabel = 'Chef';
const String battleFaintedLabel = 'Tombé';
const String battleShieldLine = 'Le bouclier bloque le coup du boss !';
const String battleExtraLine = 'Deuxième chance ! Essaie encore.';
const String battleExtraArmedLine = 'Deuxième chance prête pour cette manche.';
const String battlePartyLabel = 'Ton équipe';
const String battleSwapTitle = 'Choisis le sprite actif';
const String battleContinueTitle = 'Continuer le combat';

String battleInviteBody(BossDef boss, {String? earningSkillLabel}) {
  final questions = earningSkillLabel == null
      ? ''
      : ' Questions : $earningSkillLabel.';
  return '${boss.name} t\u2019attend. Le boss ${boss.tier} a ${boss.maxHp} PV et frappe jusqu\u2019à ${boss.attack} dégâts.$questions Combats maintenant, ou continue ta pratique et combats plus tard depuis ta collection de sprites.';
}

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

String battleMendLine(SpriteDef sprite, int healed) =>
    '${sprite.skillNameFr} rend $healed PV à ${sprite.name}.';

String battleCardReady(BossDef boss, {String? earningSkillLabel}) {
  final questions = earningSkillLabel == null
      ? ''
      : ' Questions : $earningSkillLabel.';
  return 'Le boss ${boss.tier} est prêt : ${boss.name}.$questions Touche Combattre pour y aller.';
}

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

String battleQuestionsLine(BattleSkill skill) =>
    'Questions : ${battleSkillLabel(skill)}';

String battleVerdictLabel(BattleVerdict verdict) => switch (verdict) {
      BattleVerdict.favori => battleVerdictFavorite,
      BattleVerdict.egal => battleVerdictEven,
      BattleVerdict.desavantage => battleVerdictUnderdog,
    };

BattleSkill? battleSkillForKey(String? key) => switch (key) {
      'phrases' => BattleSkill.phrases,
      'verbes' => BattleSkill.verbes,
      'dictee' => BattleSkill.dictee,
      'lecture' => BattleSkill.lecture,
      'vocabulaire' => BattleSkill.vocabulaire,
      'ecriture' => BattleSkill.ecriture,
      _ => null,
    };

String battleSkillKey(BattleSkill skill) => switch (skill) {
      BattleSkill.phrases => 'phrases',
      BattleSkill.verbes => 'verbes',
      BattleSkill.dictee => 'dictee',
      BattleSkill.lecture => 'lecture',
      BattleSkill.vocabulaire => 'vocabulaire',
      BattleSkill.ecriture => 'ecriture',
    };

/// Tous les textes visibles du combat, pour le test sans tiret.
List<String> allBattleStrings() {
  final sample = spriteCatalog.first;
  final boss = bossForWins(pegSpriteFor([sample]), 0);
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
    battleSkip,
    battleSwapLabel,
    battleChooseNextLabel,
    battleQuitLabel,
    battleQuitTitle,
    battleQuitBody,
    battleQuitConfirm,
    battleCancel,
    battleVerdictFavorite,
    battleVerdictEven,
    battleVerdictUnderdog,
    battleLeadLabel,
    battleFaintedLabel,
    battleShieldLine,
    battleExtraLine,
    battleExtraArmedLine,
    battlePartyLabel,
    battleSwapTitle,
    battleContinueTitle,
    companionSwapLabel,
    companionBattleOnlyNote,
    companionPickTitle,
    companionCurrentLabel,
    companionChooseLabel,
    skillReadyLabel,
    walkthroughTitle,
    walkthroughCloseLabel,
    companionCheerCorrect,
    companionCheerWrong,
    battleInviteBody(boss),
    battleInviteBody(boss, earningSkillLabel: 'Verbes'),
    battleBossLine(boss),
    battleBossStats(boss),
    battleSpriteStats(sample, english: false),
    battleSpriteStats(sample, english: true),
    battleSpriteDamage(sample),
    battleWinsLine(1),
    battleWinsLine(3),
    battleCardReady(boss),
    battleCardReady(boss, earningSkillLabel: 'Phrases'),
    battleCardProgress(1, boss),
    battleCardProgress(7, boss),
    battleMendLine(sample, 20),
    for (final skill in BattleSkill.values) battleSkillLabel(skill),
    for (final skill in BattleSkill.values) battleQuestionsLine(skill),
    for (final verdict in BattleVerdict.values) battleVerdictLabel(verdict),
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

/// Les six habiletés de combat.
enum BattleSkill { phrases, verbes, dictee, lecture, vocabulaire, ecriture }

/// La carte de combat prêt, montrée à la fin des sessions et
/// dans la collection. Nomme l'habileté qui a gagné le combat.
class BattleReadyCard extends StatelessWidget {
  final SpriteService sprites;
  final ProgressService progress;
  final TtsService tts;

  const BattleReadyCard({
    super.key,
    required this.sprites,
    required this.progress,
    required this.tts,
  });

  @override
  Widget build(BuildContext context) {
    final boss = sprites.nextBoss;
    final earning = battleSkillForKey(sprites.battleEarningSkillKey);
    return GameCard(
      accent: GamePalette.gold,
      glowStrength: 0.4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedSpriteView(sprite: boss.sprite, size: 76, flipX: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      battleReadyTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      battleCardReady(
                        boss,
                        earningSkillLabel:
                            earning == null ? null : battleSkillLabel(earning),
                      ),
                    ),
                    if (earning != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        battleQuestionsLine(earning),
                        style: const TextStyle(
                          color: GamePalette.gold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BattleScreen(
                  progress: progress,
                  sprites: sprites,
                  tts: tts,
                ),
              ),
            ),
            child: const Text(battleFightNow),
          ),
        ],
      ),
    );
  }
}

/// Offre le combat prêt dans un dialogue. Retourne vrai quand
/// Jeremiah touche Combattre.
Future<bool> showBattleInviteDialog(
  BuildContext context,
  SpriteService sprites,
) async {
  final boss = sprites.nextBoss;
  final earning = battleSkillForKey(sprites.battleEarningSkillKey);
  final fight = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(battleReadyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedSpriteView(sprite: boss.sprite, size: 110, flipX: true),
          const SizedBox(height: 12),
          Text(
            battleInviteBody(
              boss,
              earningSkillLabel:
                  earning == null ? null : battleSkillLabel(earning),
            ),
          ),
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
/// combat quand Jeremiah accepte.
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

/// Les trois vérifications d'une manche d'écriture de combat : le
/// but, la majuscule, le point final.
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

/// Une manche d'écriture de combat est réussie quand les trois
/// vérifications passent.
bool writingRoundCorrect(String target, String text) =>
    writingRoundFeedback(target, text).every((i) => i.passed);

/// Les quatre vérifications d'une manche d'écriture de session :
/// le but, la majuscule au début, le point final, et au moins
/// deux phrases.
List<FeedbackItem> writingSessionFeedback(String target, String rawText) {
  final items = writingRoundFeedback(target, rawText);
  final count = splitSentences(rawText).length;
  final enough = count >= 2;
  return [
    ...items,
    FeedbackItem(
      passed: enough,
      message: enough
          ? 'Tu as écrit au moins deux phrases.'
          : 'Écris au moins deux phrases pour réussir cette manche.',
      english: enough
          ? 'Right. You wrote at least two sentences.'
          : 'Write at least two sentences to pass this round.',
    ),
  ];
}

/// Une manche d'écriture de session est réussie quand les quatre
/// vérifications passent.
bool writingSessionCorrect(String target, String text) =>
    writingSessionFeedback(target, text).every((i) => i.passed);

enum _Phase { pick, versus, fight, result }

class BattleScreen extends StatefulWidget {
  final ProgressService progress;
  final SpriteService sprites;
  final TtsService tts;

  /// Ordre des habiletés imposé, pour les tests. Quand il est
  /// fourni, les listes de questions gardent leur ordre de
  /// contenu pour que les tests soient déterministes.
  final List<BattleSkill>? skillOrder;

  /// Combat sauvegardé à reprendre, quand il existe.
  final BattleSnapshot? resumeSnapshot;

  const BattleScreen({
    super.key,
    required this.progress,
    required this.sprites,
    required this.tts,
    this.skillOrder,
    this.resumeSnapshot,
  });

  @override
  State<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends State<BattleScreen>
    with TickerProviderStateMixin {
  _Phase _phase = _Phase.pick;
  late BossDef _boss;
  late final List<SpriteDef> _fighters;
  final List<String> _partyIds = [];
  String? _leadId;
  BattleState? _battle;
  int _roundNumber = 1;
  BattleEvent? _lastEvent;
  bool _resultRecorded = false;
  final List<SpriteDef> _pendingUnlocks = [];
  String? _earningSkillKeyOverride;

  late final AnimationController _versusController;
  late final AnimationController _attackController;
  late final AnimationController _faintController;
  late final AnimationController _swapController;

  bool _animating = false;
  bool _fainting = false;
  bool _swapping = false;
  bool _forcedSwap = false;
  String? _swapIncomingId;
  int _playerHpBefore = 0;
  int _enemyHpBefore = 0;
  SpriteAnimState _playerAnim = SpriteAnimState.idle;
  SpriteAnimState _bossAnim = SpriteAnimState.idle;
  int _animKey = 0;
  String? _narrationOverride;

  // Skill state for the current round.
  bool _assisted = false;
  bool _retried = false;
  int _extraCharges = 0;
  final Map<int, int> _shieldCharges = {};
  final Set<String> _hiddenOptions = {};
  final Set<int> _hiddenMcOptions = {};
  String? _hintText;
  bool _hintUsedThisRound = false;
  bool _givenFirstWord = false;

  late List<SentenceItem> _sentences;
  late List<VerbItem> _verbs;
  late List<DictationItem> _dictations;
  late List<ReadingPassage> _passages;
  late List<VocabWord> _words;
  late List<WritingPrompt> _prompts;
  final Map<BattleSkill, int> _skillCursor = {};

  BattleSkill _skill = BattleSkill.phrases;
  bool _checked = false;
  bool _wasCorrect = false;

  SentenceItem? _sentenceItem;
  List<String> _remainingWords = [];
  final List<String> _builtWords = [];

  VerbItem? _verbItem;
  String? _verbSelected;

  DictationItem? _dictationItem;
  final TextEditingController _dictationController = TextEditingController();
  List<DictationWord>? _dictationResults;

  ReadingPassage? _passage;
  McQuestion? _mcQuestion;
  ShortQuestion? _shortQuestion;
  int? _mcSelected;
  final TextEditingController _shortController = TextEditingController();

  VocabWord? _vocabWord;
  List<String> _vocabOptions = [];
  String? _vocabSelected;

  WritingPrompt? _writingPrompt;
  String? _writingTarget;
  final TextEditingController _writingController = TextEditingController();
  List<FeedbackItem> _writingFeedback = [];

  bool get _deterministic => widget.skillOrder != null;
  SpriteDef? get _activeSprite => _battle?.sprite;
  bool get _isLegendaireSkill =>
      _activeSprite?.rarity == Rarity.legendaire;

  BattleSkill? get _earningSkill {
    if (widget.skillOrder != null) return null;
    return battleSkillForKey(
      _earningSkillKeyOverride ?? widget.sprites.battleEarningSkillKey,
    );
  }

  SnapshotStore get _snapshots => SnapshotStore(widget.progress.prefs);

  @override
  void initState() {
    super.initState();
    _fighters = widget.sprites.earnedRanked;
    final snapshot = widget.resumeSnapshot;
    if (snapshot != null && _restoreFromSnapshot(snapshot)) {
      _phase = _Phase.fight;
    } else {
      _boss = widget.sprites.nextBoss;
      final companion = widget.sprites.companionSprite;
      if (companion != null) {
        _partyIds.add(companion.id);
        _leadId = companion.id;
      } else if (_fighters.isNotEmpty) {
        _partyIds.add(_fighters.first.id);
        _leadId = _fighters.first.id;
      }
      _buildPools();
    }

    _versusController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _versusController.addStatusListener((status) {
      if (status == AnimationStatus.completed &&
          _phase == _Phase.versus &&
          mounted) {
        setState(() => _phase = _Phase.fight);
      }
    });
    _attackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _attackController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _settleAttack();
      }
    });
    _faintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _faintController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _settleFaint();
      }
    });
    _swapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _swapController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        _settleSwap();
      }
    });
  }

  @override
  void dispose() {
    _versusController.dispose();
    _attackController.dispose();
    _faintController.dispose();
    _swapController.dispose();
    _dictationController.dispose();
    _shortController.dispose();
    _writingController.dispose();
    super.dispose();
  }

  void _buildPools() {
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
  }

  bool _restoreFromSnapshot(BattleSnapshot snapshot) {
    try {
      final party = <PartyFighter>[];
      for (var i = 0; i < snapshot.partyIds.length; i++) {
        if (!widget.sprites.isUnlocked(snapshot.partyIds[i])) return false;
        party.add(
          PartyFighter.withHp(
            spriteById(snapshot.partyIds[i]),
            snapshot.partyHp[i],
          ),
        );
      }
      SpriteDef? bossSprite;
      for (final boss in bossSpritesForRestore) {
        if (boss.id == snapshot.bossSpriteId) bossSprite = boss;
      }
      if (bossSprite == null) return false;
      _boss = BossDef(
        tier: snapshot.bossTier,
        name: bossSprite.name,
        maxHp: snapshot.bossMaxHp,
        attack: snapshot.bossAttack,
        sprite: bossSprite,
      );
      _earningSkillKeyOverride = snapshot.earningSkillKey;
      _partyIds.addAll(snapshot.partyIds);
      _leadId = snapshot.partyIds[snapshot.activeIndex];
      _shieldCharges.addAll({
        for (final e in snapshot.shieldCharges.entries)
          int.parse(e.key): e.value,
      });
      _buildPools();
      _restorePools(snapshot);
      _battle = BattleState.restored(
        party: party,
        boss: _boss,
        activeIndex: snapshot.activeIndex,
        enemyHp: snapshot.bossHp,
        rounds: snapshot.rounds,
        correctStreak: snapshot.correctStreak,
      );
      _roundNumber = snapshot.rounds + 1;
      _playerHpBefore = _battle!.playerHp;
      _enemyHpBefore = _battle!.enemyHp;
      _setupRound();
      return true;
    } catch (_) {
      _partyIds.clear();
      _shieldCharges.clear();
      _skillCursor.clear();
      _battle = null;
      _leadId = null;
      _earningSkillKeyOverride = null;
      _snapshots.clearBattle();
      return false;
    }
  }

  void _restorePools(BattleSnapshot snapshot) {
    List<T> reorder<T>(List<T> pool, List<String>? ids, String Function(T) idOf) {
      if (ids == null || ids.isEmpty) return pool;
      final byId = {for (final item in pool) idOf(item): item};
      final ordered = [
        for (final id in ids)
          if (byId.containsKey(id)) byId[id]!,
      ];
      return ordered.length == pool.length ? ordered : pool;
    }

    _sentences = reorder(_sentences, snapshot.pools['phrases'], (i) => i.id);
    _verbs = reorder(_verbs, snapshot.pools['verbes'], (i) => i.id);
    _dictations = reorder(_dictations, snapshot.pools['dictee'], (i) => i.id);
    _passages = reorder(_passages, snapshot.pools['lecture'], (p) => p.id);
    _words = reorder(_words, snapshot.pools['vocabulaire'], (w) => w.id);
    _prompts = reorder(_prompts, snapshot.pools['ecriture'], (p) => p.id);
    for (final entry in snapshot.cursors.entries) {
      final skill = battleSkillForKey(entry.key);
      if (skill != null) _skillCursor[skill] = entry.value;
    }
  }

  Future<void> _saveSnapshot() async {
    final battle = _battle;
    if (battle == null || battle.over) return;
    final savedCursors = <String, int>{
      for (final e in _skillCursor.entries) battleSkillKey(e.key): e.value,
    };
    if (!_checked) {
      final currentKey = battleSkillKey(_skill);
      final current = savedCursors[currentKey] ?? 0;
      savedCursors[currentKey] = current > 0 ? current - 1 : 0;
    }
    await _snapshots.saveBattle(
      BattleSnapshot(
        wins: widget.sprites.battleWins,
        bossTier: _boss.tier,
        bossMaxHp: _boss.maxHp,
        bossAttack: _boss.attack,
        bossSpriteId: _boss.sprite.id,
        earningSkillKey:
            _earningSkillKeyOverride ?? widget.sprites.battleEarningSkillKey,
        partyIds: [for (final f in battle.party) f.sprite.id],
        partyHp: [for (final f in battle.party) f.hp],
        activeIndex: battle.activeIndex,
        bossHp: battle.enemyHp,
        rounds: battle.rounds,
        correctStreak: battle.correctStreak,
        shieldCharges: {
          for (final e in _shieldCharges.entries) '${e.key}': e.value,
        },
        pools: {
          'phrases': [for (final i in _sentences) i.id],
          'verbes': [for (final i in _verbs) i.id],
          'dictee': [for (final i in _dictations) i.id],
          'lecture': [for (final p in _passages) p.id],
          'vocabulaire': [for (final w in _words) w.id],
          'ecriture': [for (final p in _prompts) p.id],
        },
        cursors: savedCursors,
      ),
    );
  }

  BattleSkill _skillForRound(int round) {
    final order = widget.skillOrder;
    if (order != null) return order[(round - 1) % order.length];
    final earning = _earningSkill;
    if (earning != null) return earning;
    return BattleSkill.values[(round - 1) % BattleSkill.values.length];
  }

  T _nextFrom<T>(BattleSkill skill, List<T> pool) {
    final cursor = _skillCursor[skill] ?? 0;
    _skillCursor[skill] = cursor + 1;
    return pool[cursor % pool.length];
  }

  void _resetRoundInputs() {
    switch (_skill) {
      case BattleSkill.phrases:
        final words = List<String>.from(_sentenceItem!.words);
        words.shuffle(Random(_roundNumber * 97 + 13));
        _remainingWords = words;
        _builtWords.clear();
        if (_givenFirstWord) {
          final first = firstWordOf(_sentenceItem!.correct);
          final index = _remainingWords.indexOf(first);
          if (index >= 0) {
            _builtWords.add(_remainingWords.removeAt(index));
          }
        }
      case BattleSkill.verbes:
        _verbSelected = null;
      case BattleSkill.dictee:
        _dictationController.clear();
        _dictationResults = null;
      case BattleSkill.lecture:
        _mcSelected = null;
        _shortController.clear();
      case BattleSkill.vocabulaire:
        _vocabSelected = null;
      case BattleSkill.ecriture:
        _writingController.clear();
        _writingFeedback = [];
    }
  }

  void _setupRound() {
    _skill = _skillForRound(_roundNumber);
    _checked = false;
    _wasCorrect = false;
    _assisted = false;
    _retried = false;
    _extraCharges = 0;
    _hiddenOptions.clear();
    _hiddenMcOptions.clear();
    _hintText = null;
    _hintUsedThisRound = false;
    _givenFirstWord = false;
    _narrationOverride = null;
    _playerAnim = SpriteAnimState.idle;
    _bossAnim = SpriteAnimState.idle;
    switch (_skill) {
      case BattleSkill.phrases:
        _sentenceItem = _nextFrom(_skill, _sentences);
      case BattleSkill.verbes:
        _verbItem = _nextFrom(_skill, _verbs);
      case BattleSkill.dictee:
        _dictationItem = _nextFrom(_skill, _dictations);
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
      case BattleSkill.vocabulaire:
        _vocabWord = _nextFrom(_skill, _words);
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
    }
    _resetRoundInputs();
  }

  Future<void> _startBattle() async {
    if (_partyIds.isEmpty || _leadId == null) return;
    final partySprites = [
      for (final id in _partyIds) spriteById(id),
    ];
    final leadIndex = _partyIds.indexOf(_leadId!);
    await widget.sprites.setBattleChosenSprite(_leadId!);
    await widget.sprites.setCompanion(_leadId!);
    setState(() {
      _battle = BattleState.party(
        partySprites: partySprites,
        boss: _boss,
        leadIndex: leadIndex < 0 ? 0 : leadIndex,
      );
      _roundNumber = 1;
      _lastEvent = null;
      _resultRecorded = false;
      _forcedSwap = false;
      _skillCursor.clear();
      _shieldCharges.clear();
      _playerHpBefore = _battle!.playerHp;
      _enemyHpBefore = _battle!.enemyHp;
      _setupRound();
      _phase = _Phase.versus;
    });
    _versusController.forward(from: 0);
    await _saveSnapshot();
  }

  void _skipVersus() {
    _versusController.stop();
    if (_phase == _Phase.versus) setState(() => _phase = _Phase.fight);
  }

  int get _displayPlayerHp {
    final battle = _battle!;
    if (!_animating) return battle.playerHp;
    final t = _attackController.value;
    final drain = Curves.easeOut.transform(((t - 0.3) / 0.6).clamp(0.0, 1.0));
    return (_playerHpBefore + (battle.playerHp - _playerHpBefore) * drain)
        .round();
  }

  int get _displayEnemyHp {
    final battle = _battle!;
    if (!_animating) return battle.enemyHp;
    final t = _attackController.value;
    final drain = Curves.easeOut.transform(((t - 0.3) / 0.6).clamp(0.0, 1.0));
    return (_enemyHpBefore + (battle.enemyHp - _enemyHpBefore) * drain).round();
  }

  void _applyCombat(bool correct) {
    final battle = _battle;
    if (battle == null) return;
    if (!correct && _extraCharges > 0) {
      setState(() {
        _extraCharges--;
        _retried = true;
        _checked = false;
        _narrationOverride = battleExtraLine;
        _resetRoundInputs();
      });
      return;
    }
    final shielded = !correct &&
        (_shieldCharges[battle.activeIndex] ?? 0) > 0;
    if (shielded) {
      _shieldCharges[battle.activeIndex] =
          _shieldCharges[battle.activeIndex]! - 1;
    }
    _playerHpBefore = battle.playerHp;
    _enemyHpBefore = battle.enemyHp;
    final event = battle.answer(correct, shielded: shielded);
    setState(() {
      _checked = true;
      _wasCorrect = correct;
      _lastEvent = event;
      _animating = true;
      _animKey++;
      _narrationOverride = shielded ? battleShieldLine : null;
      _playerAnim =
          event.playerAttacked ? SpriteAnimState.attack : SpriteAnimState.hurt;
      _bossAnim =
          event.playerAttacked ? SpriteAnimState.hurt : SpriteAnimState.attack;
      _extraCharges = 0;
    });
    _attackController.duration = Duration(
      milliseconds: event.signatureFired ? 1500 : 1200,
    );
    _attackController.forward(from: 0);
    if (battle.over) {
      if (!_resultRecorded) {
        _resultRecorded = true;
        if (battle.won) {
          _pendingUnlocks.addAll(widget.sprites.recordBattleWin());
        } else {
          widget.sprites.recordBattleLoss();
        }
      }
      _snapshots.clearBattle();
    } else {
      _saveSnapshot();
    }
  }

  void _settleAttack() {
    if (!_animating) return;
    setState(() {
      _animating = false;
      _playerAnim = SpriteAnimState.idle;
      _bossAnim = SpriteAnimState.idle;
    });
    _saveSnapshot();
    final battle = _battle;
    if (battle != null && _lastEvent?.activeFainted == true && !battle.over) {
      _startFaint(activeOnly: true);
    }
  }

  void _skipAttack() {
    _attackController.stop();
    _attackController.value = 1;
    _settleAttack();
  }

  void _startFaint({required bool activeOnly}) {
    setState(() {
      _fainting = true;
      _animKey++;
      if (activeOnly) {
        _playerAnim = SpriteAnimState.faint;
      } else if (_battle!.won) {
        _bossAnim = SpriteAnimState.faint;
      } else {
        _playerAnim = SpriteAnimState.faint;
      }
    });
    _faintController.forward(from: 0);
  }

  void _settleFaint() {
    if (!_fainting) return;
    final battle = _battle!;
    setState(() => _fainting = false);
    if (battle.over) {
      setState(() => _phase = _Phase.result);
    } else {
      setState(() => _forcedSwap = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _forcedSwap) _openSwapPicker(forced: true);
      });
    }
  }

  void _skipFaint() {
    _faintController.stop();
    _faintController.value = 1;
    _settleFaint();
  }

  Future<void> _onNext() async {
    final battle = _battle;
    if (battle == null || _animating || _fainting || _swapping) return;
    if (battle.over) {
      if (!_resultRecorded) {
        _resultRecorded = true;
        if (battle.won) {
          _pendingUnlocks.addAll(widget.sprites.recordBattleWin());
        } else {
          widget.sprites.recordBattleLoss();
        }
        await _snapshots.clearBattle();
      }
      if (mounted) _startFaint(activeOnly: false);
      return;
    }
    setState(() {
      _roundNumber++;
      _lastEvent = null;
      _setupRound();
    });
    await _saveSnapshot();
  }

  Future<void> _openSwapPicker({bool forced = false}) async {
    final battle = _battle;
    if (battle == null) return;
    final chosen = await showDialog<int>(
      context: context,
      barrierDismissible: !forced,
      builder: (context) => AlertDialog(
        title: const Text(battleSwapTitle),
        content: SizedBox(
          width: 420,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (var i = 0; i < battle.party.length; i++)
                Card(
                  child: ListTile(
                    leading: SpriteView(
                      sprite: battle.party[i].sprite,
                      size: 52,
                      silhouette: battle.party[i].fainted,
                    ),
                    title: Text(
                      '${battle.party[i].sprite.name} • ${battle.party[i].sprite.rarity.label}',
                    ),
                    subtitle: Text(
                      battle.party[i].fainted
                          ? battleFaintedLabel
                          : 'PV ${battle.party[i].hp} / ${battle.party[i].maxHp}\nCompétence : ${battle.party[i].sprite.skillNameFr}',
                    ),
                    trailing: i == battle.activeIndex
                        ? const Icon(Icons.check_circle, color: GamePalette.gold)
                        : null,
                    enabled: !battle.party[i].fainted && i != battle.activeIndex,
                    onTap: battle.party[i].fainted || i == battle.activeIndex
                        ? null
                        : () => Navigator.of(context).pop(i),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          if (!forced)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(battleCancel),
            ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    if (!battle.swapTo(chosen)) return;
    setState(() {
      _forcedSwap = false;
      _swapping = true;
      _swapIncomingId = battle.sprite.id;
      _animKey++;
    });
    _swapController.forward(from: 0);
  }

  void _settleSwap() {
    if (!_swapping) return;
    setState(() {
      _swapping = false;
      _swapIncomingId = null;
      _roundNumber++;
      _lastEvent = null;
      _playerHpBefore = _battle!.playerHp;
      _enemyHpBefore = _battle!.enemyHp;
      _setupRound();
    });
    _saveSnapshot();
  }

  void _skipSwap() {
    _swapController.stop();
    _swapController.value = 1;
    _settleSwap();
  }

  Future<void> _quitBattle() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(battleQuitTitle),
        content: const Text(battleQuitBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(battleCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(battleQuitConfirm),
          ),
        ],
      ),
    );
    if (quit != true || !mounted) return;
    await _snapshots.clearBattle();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _finish() async {
    if (_pendingUnlocks.isNotEmpty) {
      await showUnlockDialogs(context, List.of(_pendingUnlocks));
      _pendingUnlocks.clear();
    }
    if (mounted) Navigator.of(context).pop();
  }

  // ---- Skill controls ----

  bool get _skillButtonEnabled {
    final sprite = _activeSprite;
    if (sprite == null || _animating || _fainting || _swapping) return false;
    if (_battle?.over ?? true) return false;
    if (!widget.sprites.canAffordSkill(sprite.skillKind)) return false;
    switch (sprite.skillKind) {
      case SpriteSkillKind.hint:
      case SpriteSkillKind.walkthrough:
        return !_checked && !_hintUsedThisRound;
      case SpriteSkillKind.extraAttempt:
        return !_checked && _extraCharges == 0;
      case SpriteSkillKind.shield:
        return true;
      case SpriteSkillKind.mend:
        return _battle!.playerHp < _battle!.playerHpMax;
    }
  }

  Future<void> _useSkill() async {
    final sprite = _activeSprite;
    final battle = _battle;
    if (sprite == null || battle == null || !_skillButtonEnabled) return;
    if (!widget.sprites.spendSkillPoints(sprite.skillKind)) return;
    switch (sprite.skillKind) {
      case SpriteSkillKind.extraAttempt:
        setState(() {
          _assisted = true;
          _extraCharges = _isLegendaireSkill ? 2 : 1;
          _narrationOverride = battleExtraArmedLine;
        });
      case SpriteSkillKind.shield:
        setState(() {
          _shieldCharges[battle.activeIndex] =
              (_shieldCharges[battle.activeIndex] ?? 0) +
                  (_isLegendaireSkill ? 2 : 1);
        });
        await _saveSnapshot();
      case SpriteSkillKind.mend:
        final fraction = _isLegendaireSkill ? 0.5 : 0.3;
        final heal = (battle.playerHpMax * fraction).round();
        final before = battle.playerHp;
        battle.active.hp = min(battle.playerHpMax, battle.playerHp + heal);
        setState(() {
          _narrationOverride =
              battleMendLine(sprite, battle.playerHp - before);
          _playerHpBefore = battle.playerHp;
        });
        await _saveSnapshot();
      case SpriteSkillKind.hint:
        setState(() {
          _assisted = true;
          _hintUsedThisRound = true;
          _applyHint();
        });
      case SpriteSkillKind.walkthrough:
        setState(() {
          _assisted = true;
          _hintUsedThisRound = true;
          if (sprite.skillComboExtra) _extraCharges = 1;
        });
        await showWalkthroughDialog(
          context,
          _walkthroughForRound(),
          onReplay: _skill == BattleSkill.dictee ? _playDictation : null,
        );
    }
  }

  void _applyHint() {
    final count = _isLegendaireSkill ? 2 : 1;
    switch (_skill) {
      case BattleSkill.phrases:
        _givenFirstWord = true;
        final first = firstWordOf(_sentenceItem!.correct);
        final index = _remainingWords.indexOf(first);
        if (index >= 0) {
          _builtWords.insert(0, _remainingWords.removeAt(index));
        }
        if (count == 2) {
          final words = _sentenceItem!.correct
              .replaceAll(RegExp(r'[.!?]$'), '')
              .split(' ');
          if (words.length > 1) {
            _hintText = 'Deuxième mot : ${words[1]}';
          }
        }
      case BattleSkill.verbes:
        final wrong = [
          for (final o in _verbItem!.options)
            if (o != _verbItem!.answer) o,
        ];
        _hiddenOptions.addAll(wrong.take(count));
      case BattleSkill.dictee:
        final words = _dictationItem!.text.split(' ');
        _hintText = count == 2 && words.length > 1
            ? 'Premiers mots : ${words[0]} ${words[1]}'
            : 'Premier mot : ${words.first}';
      case BattleSkill.lecture:
        if (_mcQuestion != null) {
          final wrong = [
            for (var j = 0; j < _mcQuestion!.options.length; j++)
              if (j != _mcQuestion!.answerIndex) j,
          ];
          _hiddenMcOptions.addAll(wrong.take(count));
        } else {
          _hintText = lectureShortHint(_shortQuestion!);
          if (count == 2 && _shortQuestion!.keywords.isNotEmpty) {
            final keyword = _shortQuestion!.keywords.first;
            final letters = keyword.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
            if (letters.length > 1) {
              _hintText =
                  '$_hintText Il se termine par ${letters[letters.length - 1].toUpperCase()}.';
            }
          }
        }
      case BattleSkill.vocabulaire:
        final wrong = [
          for (final o in _vocabOptions)
            if (o != _vocabWord!.definition) o,
        ];
        _hiddenOptions.addAll(wrong.take(count));
      case BattleSkill.ecriture:
        _hintText = ecritureHintModel(_writingTarget!);
        if (count == 2 && _writingPrompt!.helpWords.isNotEmpty) {
          _hintText =
              '$_hintText Mot pour t\u2019aider : ${_writingPrompt!.helpWords.first}';
        }
    }
  }

  WalkthroughContent _walkthroughForRound() {
    return switch (_skill) {
      BattleSkill.phrases => phrasesWalkthrough(_sentenceItem!),
      BattleSkill.verbes => verbesWalkthrough(_verbItem!),
      BattleSkill.dictee => dicteeWalkthrough(_dictationItem!),
      BattleSkill.lecture => lectureWalkthrough(
          _passage!,
          mcQuestion: _mcQuestion,
          shortQuestion: _shortQuestion,
        ),
      BattleSkill.vocabulaire => vocabWalkthrough(_vocabWord!),
      BattleSkill.ecriture =>
        ecritureWalkthrough(_writingTarget!, _writingPrompt!),
    };
  }

  // ---- Round checks ----

  Future<void> _checkPhrases() async {
    final item = _sentenceItem!;
    final expected = item.correct.replaceAll(RegExp(r'[.!?]$'), '');
    final correct =
        normalizeFrench(_builtWords.join(' ')) == normalizeFrench(expected);
    if (!correct && _extraCharges > 0) {
      _applyCombat(correct);
      return;
    }
    await widget.progress.recordAttempt('phrases', correct);
    _pendingUnlocks.addAll(
      widget.sprites.recordBattleAnswer(
        correct,
        assisted: _assisted,
        retried: _retried,
      ),
    );
    _applyCombat(correct);
  }

  Future<void> _selectVerb(String option) async {
    if (_checked) return;
    final correct = option == _verbItem!.answer;
    if (!correct && _extraCharges > 0) {
      _applyCombat(correct);
      return;
    }
    setState(() => _verbSelected = option);
    await widget.progress.recordAttempt('verbes', correct);
    _pendingUnlocks.addAll(
      widget.sprites.recordBattleAnswer(
        correct,
        assisted: _assisted,
        retried: _retried,
      ),
    );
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
    final exact = results.every((w) => w.status == WordStatus.correct);
    if (!clean && _extraCharges > 0) {
      _applyCombat(clean);
      return;
    }
    setState(() => _dictationResults = results);
    await widget.progress.recordPoints('dictee', points, max);
    _pendingUnlocks.addAll(
      widget.sprites.recordBattleDictation(
        clean: clean,
        exact: exact,
        assisted: _assisted,
        retried: _retried,
      ),
    );
    _applyCombat(clean);
  }

  Future<void> _checkLecture() async {
    final bool correct;
    if (_mcQuestion != null) {
      correct = _mcSelected == _mcQuestion!.answerIndex;
    } else {
      correct = checkShortAnswer(_shortController.text, _shortQuestion!.keywords);
    }
    if (!correct && _extraCharges > 0) {
      _applyCombat(correct);
      return;
    }
    await widget.progress.recordAttempt('lecture', correct);
    _pendingUnlocks.addAll(
      widget.sprites.recordBattleAnswer(
        correct,
        assisted: _assisted,
        retried: _retried,
      ),
    );
    _applyCombat(correct);
  }

  Future<void> _selectVocab(String definition) async {
    if (_checked) return;
    final word = _vocabWord!;
    final correct = definition == word.definition;
    if (!correct && _extraCharges > 0) {
      _applyCombat(correct);
      return;
    }
    setState(() => _vocabSelected = definition);
    if (correct) {
      await widget.progress.markKnown(word.id);
      _pendingUnlocks.addAll(widget.sprites.recordWordKnown(word.id));
    }
    _pendingUnlocks.addAll(
      widget.sprites.recordBattleAnswer(
        correct,
        assisted: _assisted,
        retried: _retried,
      ),
    );
    _applyCombat(correct);
  }

  Future<void> _checkWriting() async {
    final feedback = writingRoundFeedback(_writingTarget!, _writingController.text);
    final correct = feedback.every((i) => i.passed);
    if (!correct && _extraCharges > 0) {
      _applyCombat(correct);
      return;
    }
    setState(() => _writingFeedback = feedback);
    await widget.progress.recordPoints(
      'ecriture',
      feedback.where((i) => i.passed).length,
      feedback.length,
    );
    _pendingUnlocks.addAll(
      widget.sprites.recordBattleAnswer(
        correct,
        assisted: _assisted,
        retried: _retried,
      ),
    );
    _applyCombat(correct);
  }

  // ---- Build ----

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(battleTitle),
        actions: [
          if (_phase == _Phase.fight)
            TextButton(
              onPressed: _quitBattle,
              child: const Text(battleQuitLabel),
            ),
        ],
      ),
      body: switch (_phase) {
        _Phase.pick => _buildPick(context),
        _Phase.versus => _buildVersus(context),
        _Phase.fight => _buildFight(context),
        _Phase.result => _buildResult(context),
      },
    );
  }

  Widget _buildPick(BuildContext context) {
    final english = widget.sprites.statsEnglish;
    final earning = _earningSkill;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GameCard(
          accent: rarityAccent(_boss.sprite.rarity),
          glowStrength: rarityGlowStrength(_boss.sprite.rarity),
          child: Column(
            children: [
              AnimatedSpriteView(sprite: _boss.sprite, size: 120, flipX: true),
              const SizedBox(height: 8),
              Text(
                battleBossLine(_boss),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              Text(
                battleBossStats(_boss),
                style: const TextStyle(color: GamePalette.muted),
              ),
              const SizedBox(height: 4),
              Text(
                battleWinsLine(widget.sprites.battleWins),
                style: const TextStyle(color: GamePalette.muted),
              ),
              if (earning != null) ...[
                const SizedBox(height: 6),
                Text(
                  battleQuestionsLine(earning),
                  style: const TextStyle(
                    color: GamePalette.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ],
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
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            PointsMeter(points: widget.sprites.skillPoints),
            StreakMeter(streak: widget.sprites.cleanStreak),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '$battlePartyLabel : ${_partyIds.length} sur 3',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final sprite in _fighters)
          _fighterPickCard(context, sprite, english: english),
        const SizedBox(height: 16),
        const Text(battleHowItWorks),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _partyIds.isEmpty ? null : _startBattle,
          child: const Text(battleStart),
        ),
      ],
    );
  }

  Widget _fighterPickCard(
    BuildContext context,
    SpriteDef sprite, {
    required bool english,
  }) {
    final inParty = _partyIds.contains(sprite.id);
    final isLead = sprite.id == _leadId;
    final verdict = battleVerdictFor(sprite, _boss);
    final verdictColor = switch (verdict) {
      BattleVerdict.favori => GamePalette.green,
      BattleVerdict.egal => GamePalette.gold,
      BattleVerdict.desavantage => GamePalette.red,
    };
    return Card(
      color: inParty ? GamePalette.panelAlt : GamePalette.panel,
      child: ListTile(
        leading: SpriteView(sprite: sprite, size: 52),
        title: Text(
          '${english ? sprite.nameEn : sprite.name} • ${english ? sprite.rarity.labelEn : sprite.rarity.label}',
        ),
        subtitle: Text(
          '${battleSpriteStats(sprite, english: english)}\n'
          '${battleSpriteDamage(sprite)}\n'
          'Compétence : ${sprite.skillNameFr} • ${SpriteService.skillCost(sprite.skillKind)} ${SpriteService.skillCost(sprite.skillKind) > 1 ? 'points' : 'point'}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(
              label: Text(
                battleVerdictLabel(verdict),
                style: TextStyle(color: verdictColor, fontWeight: FontWeight.bold),
              ),
              side: BorderSide(color: verdictColor),
            ),
            IconButton(
              icon: Icon(
                isLead ? Icons.star : Icons.star_border,
                color: isLead ? GamePalette.gold : GamePalette.muted,
              ),
              tooltip: battleLeadLabel,
              onPressed: () {
                setState(() {
                  if (!_partyIds.contains(sprite.id)) {
                    if (_partyIds.length >= 3) _partyIds.removeLast();
                    _partyIds.add(sprite.id);
                  }
                  _leadId = sprite.id;
                });
              },
            ),
            Icon(
              inParty ? Icons.check_circle : Icons.circle_outlined,
              color: inParty ? GamePalette.green : GamePalette.muted,
            ),
          ],
        ),
        onTap: () {
          setState(() {
            if (inParty) {
              if (_partyIds.length > 1) {
                _partyIds.remove(sprite.id);
                if (_leadId == sprite.id) _leadId = _partyIds.first;
              }
            } else if (_partyIds.length < 3) {
              _partyIds.add(sprite.id);
            }
          });
        },
      ),
    );
  }

  Widget _buildVersus(BuildContext context) {
    final battle = _battle!;
    final earning = _earningSkill;
    return GestureDetector(
      onTap: _skipVersus,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AnimatedBuilder(
            animation: _versusController,
            builder: (context, _) {
              final t = _versusController.value;
              final slide = Curves.easeOut.transform((t / 0.45).clamp(0.0, 1.0));
              final badge = Curves.elasticOut.transform(
                ((t - 0.3) / 0.5).clamp(0.0, 1.0),
              );
              return GameCard(
                accent: rarityAccent(_boss.sprite.rarity),
                glowStrength: 0.5,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      battleBossLine(_boss),
                      style: Theme.of(context).textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Transform.translate(
                          offset: Offset(-70 * (1 - slide), 0),
                          child: AnimatedSpriteView(
                            sprite: battle.sprite,
                            size: 120,
                          ),
                        ),
                        Transform.scale(
                          scale: badge,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: rarityAccent(_boss.sprite.rarity),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: rarityAccent(_boss.sprite.rarity)
                                      .withValues(alpha: 0.6),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                            child: const Text(
                              'VS',
                              style: TextStyle(
                                color: Color(0xFF10172A),
                                fontWeight: FontWeight.w900,
                                fontSize: 22,
                              ),
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: Offset(70 * (1 - slide), 0),
                          child: AnimatedSpriteView(
                            sprite: _boss.sprite,
                            size: 120,
                            flipX: true,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${battle.sprite.name} contre ${_boss.name}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (earning != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        battleQuestionsLine(earning),
                        style: const TextStyle(
                          color: GamePalette.gold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _skipVersus,
                      child: const Text(battleSkip),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFight(BuildContext context) {
    final battle = _battle!;
    final sprite = battle.sprite;
    final event = _lastEvent;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        AnimatedBuilder(
          animation: _attackController,
          builder: (context, child) {
            var shake = 0.0;
            if (_animating) {
              final t = _attackController.value;
              if (t > 0.32) {
                shake = sin((t - 0.32) * 60) * (1 - t) * 5;
              }
            }
            return Transform.translate(offset: Offset(shake, 0), child: child);
          },
          child: GameCard(
            accent: GamePalette.neonCyan,
            glowStrength: 0.35,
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
                        hp: _displayPlayerHp,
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
                          fontWeight: FontWeight.w900,
                          fontSize: 20,
                          color: GamePalette.gold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _fighterColumn(
                        sprite: _boss.sprite,
                        name: _boss.name,
                        hp: _displayEnemyHp,
                        maxHp: _boss.maxHp,
                        isPlayer: false,
                        event: event,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _partyStrip(context),
                const SizedBox(height: 8),
                SizedBox(
                  height: 48,
                  child: Center(
                    child: Text(
                      _narrationOverride ??
                          (event == null
                              ? battleHowItWorks
                              : event.playerAttacked
                                  ? battlePlayerHitLine(sprite, event)
                                  : battleBossHitLine(_boss, sprite, event)),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                if (_animating || _fainting || _swapping)
                  FilledButton.tonal(
                    onPressed: _animating
                        ? _skipAttack
                        : _fainting
                            ? _skipFaint
                            : _skipSwap,
                    child: const Text(battleSkip),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _battleSkillBar(context),
        const SizedBox(height: 12),
        Text(
          '$battleRoundLabel $_roundNumber • ${battleSkillLabel(_skill)}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        if (_hintText != null) ...[
          GameCard(
            accent: GamePalette.gold,
            glowStrength: 0.25,
            padding: const EdgeInsets.all(12),
            child: Text(_hintText!),
          ),
          const SizedBox(height: 12),
        ],
        if (_swapping && _swapIncomingId != null)
          GameCard(
            accent: GamePalette.neonViolet,
            child: Center(
              child: AnimatedSpriteView(
                sprite: spriteById(_swapIncomingId!),
                size: 110,
                state: SpriteAnimState.victory,
                animKey: _animKey,
              ),
            ),
          )
        else
          ..._buildRound(context),
        if (_checked && !_swapping) ...[
          const SizedBox(height: 16),
          if (_forcedSwap)
            FilledButton(
              onPressed: _fainting ? null : () => _openSwapPicker(forced: true),
              child: const Text(battleChooseNextLabel),
            )
          else
            FilledButton(
              onPressed: _animating || _fainting ? null : _onNext,
              child: Text(battle.over ? battleSeeResult : battleNextRound),
            ),
        ],
      ],
    );
  }

  Widget _partyStrip(BuildContext context) {
    final battle = _battle!;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (var i = 0; i < battle.party.length; i++)
          Chip(
            avatar: SpriteView(
              sprite: battle.party[i].sprite,
              size: 22,
              silhouette: battle.party[i].fainted,
            ),
            label: Text(
              battle.party[i].fainted
                  ? '${battle.party[i].sprite.name} • $battleFaintedLabel'
                  : '${battle.party[i].sprite.name} • PV ${battle.party[i].hp}',
            ),
            side: BorderSide(
              color: i == battle.activeIndex
                  ? GamePalette.gold
                  : GamePalette.border,
            ),
          ),
      ],
    );
  }

  Widget _battleSkillBar(BuildContext context) {
    final sprite = _activeSprite!;
    final shieldCount = _shieldCharges[_battle!.activeIndex] ?? 0;
    return GameCard(
      accent: rarityAccent(sprite.rarity),
      glowStrength: rarityGlowStrength(sprite.rarity) * 0.5,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              PointsMeter(points: widget.sprites.skillPoints),
              StreakMeter(streak: widget.sprites.cleanStreak),
              if (shieldCount > 0)
                Text(
                  'Bouclier : $shieldCount',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              if (_extraCharges > 0)
                Text(
                  'Essais en réserve : $_extraCharges',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: _skillButtonEnabled ? _useSkill : null,
                icon: const Icon(Icons.auto_awesome),
                label: Text(skillButtonLabel(sprite)),
              ),
              OutlinedButton.icon(
                onPressed: _checked &&
                        !_animating &&
                        !_fainting &&
                        !_swapping &&
                        !(_battle?.over ?? true)
                    ? () => _openSwapPicker(forced: _forcedSwap)
                    : null,
                icon: const Icon(Icons.swap_horiz),
                label: const Text(battleSwapLabel),
              ),
            ],
          ),
        ],
      ),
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
    final defending = event != null && event.playerAttacked != isPlayer;
    final damage = event?.damage ?? 0;
    final signature = event?.signatureFired ?? false;
    return Column(
      children: [
        AnimatedBuilder(
          animation: _attackController,
          builder: (context, _) {
            final t = _animating ? _attackController.value : 1.0;
            final damageOpacity = _animating
                ? ((t - 0.3) / 0.15).clamp(0.0, 1.0) *
                    (1 - ((t - 0.75) / 0.25).clamp(0.0, 1.0))
                : 0.0;
            final punch = _animating && !defending && t > 0.3 && t < 0.5
                ? 1.12
                : 1.0;
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: punch,
                  child: AnimatedSpriteView(
                    sprite: sprite,
                    size: 104,
                    flipX: !isPlayer,
                    state: isPlayer ? _playerAnim : _bossAnim,
                    animKey: _animKey,
                  ),
                ),
                if (defending && damage > 0 && _animating)
                  Positioned(
                    top: 0,
                    child: Opacity(
                      opacity: damageOpacity,
                      child: Transform.translate(
                        offset: Offset(0, -18 * damageOpacity),
                        child: Text(
                          '$damage',
                          style: TextStyle(
                            color: signature
                                ? GamePalette.gold
                                : GamePalette.red,
                            fontSize: signature ? 32 : 25,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 6),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        MeterBar(
          value: maxHp == 0 ? 0 : hp / maxHp,
          color: GamePalette.green,
          height: 13,
        ),
        const SizedBox(height: 2),
        Text(
          'PV $hp / $maxHp',
          style: const TextStyle(color: GamePalette.muted),
        ),
      ],
    );
  }

  Widget _feedbackBox(List<Widget> children) {
    return GameCard(
      accent: _wasCorrect ? GamePalette.green : GamePalette.red,
      glowStrength: 0.3,
      padding: const EdgeInsets.all(12),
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
          color: GamePalette.panelDeep,
          border: Border.all(color: GamePalette.border),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _builtWords.length; i++)
              ActionChip(
                label: Text(_builtWords[i]),
                onPressed: _checked || (_givenFirstWord && i == 0)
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
        if (!_hiddenOptions.contains(option))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.tonal(
              onPressed: _checked ? null : () => _selectVerb(option),
              style: FilledButton.styleFrom(
                backgroundColor: _checked
                    ? (option == item.answer
                        ? GamePalette.green.withValues(alpha: 0.35)
                        : (option == _verbSelected
                            ? GamePalette.red.withValues(alpha: 0.35)
                            : null))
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
                if (!_hiddenMcOptions.contains(j))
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
        if (!_hiddenOptions.contains(definition))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: FilledButton.tonal(
              onPressed: _checked ? null : () => _selectVocab(definition),
              style: FilledButton.styleFrom(
                backgroundColor: _checked
                    ? (definition == word.definition
                        ? GamePalette.green.withValues(alpha: 0.35)
                        : (definition == _vocabSelected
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
              color: item.passed ? GamePalette.green : GamePalette.red,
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
        GameCard(
          accent: battle.won ? GamePalette.gold : GamePalette.red,
          glowStrength: 0.45,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (battle.won)
                    AnimatedSpriteView(
                      sprite: sprite,
                      size: 120,
                      state: SpriteAnimState.victory,
                    )
                  else
                    AnimatedSpriteView(
                      sprite: sprite,
                      size: 120,
                      state: SpriteAnimState.faint,
                    ),
                  const SizedBox(width: 16),
                  if (battle.won)
                    AnimatedSpriteView(
                      sprite: _boss.sprite,
                      size: 120,
                      flipX: true,
                      state: SpriteAnimState.faint,
                    )
                  else
                    AnimatedSpriteView(
                      sprite: _boss.sprite,
                      size: 120,
                      flipX: true,
                      state: SpriteAnimState.victory,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                battle.won ? battleVictoryTitle : battleDefeatTitle,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                battle.won
                    ? '${sprite.name} a vaincu ${_boss.name} en ${battle.rounds} manches. ${battleWinsLine(widget.sprites.battleWins)}'
                    : '${_boss.name} tient encore debout après ${battle.rounds} manches.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: GamePalette.muted),
              ),
            ],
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

/// Boss sprites exposed for snapshot restore lookups.
const List<SpriteDef> bossSpritesForRestore = bossSprites;
