// Home, first run setup, and settings screens.
// The home screen puts the companion sprite front and centre,
// shows the point bank and clean streak meters, the boss battle
// status, resume cards for saved sessions and battles, and the
// six skills as game world cards with progress rings.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../battle/bosses.dart';
import '../models.dart';
import '../services.dart';
import '../session_snapshot.dart';
import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';
import '../theme.dart';
import 'battle.dart';
import 'collection.dart';
import 'companion_bar.dart';
import 'practice.dart';
import 'writing_reading.dart';

class HomeScreen extends StatefulWidget {
  final ProgressService progress;
  final TtsService tts;
  final SpriteService sprites;

  const HomeScreen({
    super.key,
    required this.progress,
    required this.tts,
    required this.sprites,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final pending = widget.sprites.retroPendingSprites;
      if (pending.isEmpty || !mounted) return;
      final navigator = Navigator.of(context);
      await showRetroSummaryDialog(
        context,
        pending,
        onSeeCollection: () => navigator.push(
          MaterialPageRoute(
            builder: (_) => CollectionScreen(
              sprites: widget.sprites,
              progress: widget.progress,
              tts: widget.tts,
            ),
          ),
        ),
      );
      await widget.sprites.markRetroShown();
    });
  }

  SnapshotStore get _snapshots => SnapshotStore(widget.progress.prefs);

  Future<void> _openSkill(
    String skillKey,
    Widget Function(SessionSnapshot? snapshot) builder,
  ) async {
    final snapshot = _snapshots.loadSession();
    SessionSnapshot? resume;
    if (snapshot != null && snapshot.skill == skillKey) {
      resume = snapshot;
    } else if (snapshot != null) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Une partie est en cours'),
          content: Text(
            'Ta session de ${skillNameFr(snapshot.skill)} attend à la question ${snapshot.index + 1} sur 10. Commencer une autre session va la remplacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remplacer'),
            ),
          ],
        ),
      );
      if (replace != true) return;
      await _snapshots.clearSession();
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => builder(resume)),
    );
    if (mounted) setState(() {});
  }

  Future<void> _resumeSession(SessionSnapshot snapshot) async {
    final profile = widget.progress.profile;
    Widget screen;
    switch (snapshot.skill) {
      case 'phrases':
        screen = SentenceScreen(
          profile: profile,
          progress: widget.progress,
          sprites: widget.sprites,
          tts: widget.tts,
          resumeSnapshot: snapshot,
        );
      case 'verbes':
        screen = VerbScreen(
          profile: profile,
          progress: widget.progress,
          sprites: widget.sprites,
          tts: widget.tts,
          resumeSnapshot: snapshot,
        );
      case 'dictee':
        screen = DictationScreen(
          profile: profile,
          progress: widget.progress,
          tts: widget.tts,
          sprites: widget.sprites,
          resumeSnapshot: snapshot,
        );
      case 'lecture':
        screen = ReadingSessionScreen(
          profile: profile,
          progress: widget.progress,
          sprites: widget.sprites,
          tts: widget.tts,
          resumeSnapshot: snapshot,
        );
      case 'ecriture':
        screen = WritingScreen(
          profile: profile,
          progress: widget.progress,
          sprites: widget.sprites,
          tts: widget.tts,
          resumeSnapshot: snapshot,
        );
      case 'vocabulaire':
        screen = VocabScreen(
          profile: profile,
          progress: widget.progress,
          sprites: widget.sprites,
          tts: widget.tts,
          resumeSnapshot: snapshot,
        );
      default:
        await _snapshots.clearSession();
        return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress;
    final sprites = widget.sprites;
    final tts = widget.tts;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tuteur de français'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Réglages',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      SettingsScreen(progress: progress, sprites: sprites),
                ),
              );
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([progress, sprites]),
        builder: (context, _) {
          final profileNow = progress.profile;
          final sessionSnapshot = _snapshots.loadSession();
          final battleSnapshot = _snapshots.loadBattle();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Bonjour, ${profileNow.name}!',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                '${profileNow.grade.label} • ${profileNow.stream.label}',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              _CompanionHero(
                sprites: sprites,
                onTap: () async {
                  final chosen = await showSpritePicker(
                    context,
                    sprites: sprites,
                    currentId: sprites.companionId,
                  );
                  if (chosen != null) await sprites.setCompanion(chosen);
                },
              ),
              const SizedBox(height: 16),
              if (battleSnapshot != null) ...[
                _BattleResumeCard(
                  snapshot: battleSnapshot,
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BattleScreen(
                          progress: progress,
                          sprites: sprites,
                          tts: tts,
                          resumeSnapshot: battleSnapshot,
                        ),
                      ),
                    );
                    if (mounted) setState(() {});
                  },
                ),
                const SizedBox(height: 16),
              ],
              if (sessionSnapshot != null) ...[
                _SessionResumeCard(
                  snapshot: sessionSnapshot,
                  onTap: () => _resumeSession(sessionSnapshot),
                ),
                const SizedBox(height: 16),
              ],
              _BossStatusCard(
                sprites: sprites,
                onFight: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BattleScreen(
                        progress: progress,
                        sprites: sprites,
                        tts: tts,
                      ),
                    ),
                  );
                  if (mounted) setState(() {});
                },
              ),
              const SizedBox(height: 16),
              _ProgressCard(progress: progress),
              const SizedBox(height: 16),
              _SpritesTile(
                sprites: sprites,
                onTap: () => _open(
                  context,
                  CollectionScreen(
                    sprites: sprites,
                    progress: progress,
                    tts: tts,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _SkillTile(
                icon: Icons.format_list_numbered,
                title: 'Construire des phrases',
                subtitle: 'Remets les mots dans le bon ordre.',
                progressValue: _skillProgress(progress, 'phrases'),
                accent: GamePalette.neonCyan,
                onTap: () => _openSkill(
                  'phrases',
                  (snapshot) => SentenceScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                    resumeSnapshot: snapshot,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.spellcheck,
                title: 'Conjuguer les verbes',
                subtitle: 'Choisis la bonne forme du verbe.',
                progressValue: _skillProgress(progress, 'verbes'),
                accent: GamePalette.neonBlue,
                onTap: () => _openSkill(
                  'verbes',
                  (snapshot) => VerbScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                    resumeSnapshot: snapshot,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.hearing,
                title: 'Dictée',
                subtitle: 'Écoute et écris ce que tu entends.',
                progressValue: _skillProgress(progress, 'dictee'),
                accent: GamePalette.gold,
                onTap: () => _openSkill(
                  'dictee',
                  (snapshot) => DictationScreen(
                    profile: profileNow,
                    progress: progress,
                    tts: tts,
                    sprites: sprites,
                    resumeSnapshot: snapshot,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.edit_note,
                title: 'Écrire un paragraphe',
                subtitle: 'Écris un texte et vérifie ton travail.',
                progressValue: _skillProgress(progress, 'ecriture'),
                accent: GamePalette.neonViolet,
                onTap: () => _openSkill(
                  'ecriture',
                  (snapshot) => WritingScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                    resumeSnapshot: snapshot,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.menu_book,
                title: 'Lecture et compréhension',
                subtitle: 'Lis un texte et réponds aux questions.',
                progressValue: _skillProgress(progress, 'lecture'),
                accent: GamePalette.green,
                onTap: () => _openSkill(
                  'lecture',
                  (snapshot) => snapshot != null
                      ? ReadingSessionScreen(
                          profile: profileNow,
                          progress: progress,
                          sprites: sprites,
                          tts: tts,
                          resumeSnapshot: snapshot,
                        )
                      : ReadingListScreen(
                          profile: profileNow,
                          progress: progress,
                          sprites: sprites,
                          tts: tts,
                        ),
                ),
              ),
              _SkillTile(
                icon: Icons.style,
                title: 'Mes mots',
                subtitle: 'Ton vocabulaire, tes mots à revoir.',
                progressValue: progress.introducedWordIds.isEmpty
                    ? 0
                    : progress.knownWordIds.length /
                        progress.introducedWordIds.length,
                accent: GamePalette.orange,
                onTap: () => _openSkill(
                  'vocabulaire',
                  (snapshot) => VocabScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                    resumeSnapshot: snapshot,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                kIsWeb
                    ? 'Tout fonctionne sans internet après la première visite. Tes points restent dans ce navigateur.'
                    : 'Tout fonctionne sans internet. Tes points restent sur cet appareil.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: GamePalette.muted),
              ),
            ],
          );
        },
      ),
    );
  }

  double _skillProgress(ProgressService progress, String skill) {
    final total = progress.totalFor(skill);
    if (total == 0) return 0;
    return progress.correctFor(skill) / total;
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}

class _CompanionHero extends StatelessWidget {
  final SpriteService sprites;
  final VoidCallback onTap;

  const _CompanionHero({required this.sprites, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final companion = sprites.companionSprite;
    return GameCard(
      accent: companion == null
          ? GamePalette.neonCyan
          : rarityAccent(companion.rarity),
      glowStrength: companion == null
          ? 0.2
          : rarityGlowStrength(companion.rarity),
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: companion == null ? null : onTap,
        child: Column(
          children: [
            if (companion == null) ...[
              const Icon(Icons.egg, size: 72, color: GamePalette.muted),
              const SizedBox(height: 8),
              const Text(
                'Gagne ton premier sprite pour avoir un compagnon.',
                textAlign: TextAlign.center,
              ),
            ] else ...[
              AnimatedSpriteView(sprite: companion, size: 190),
              const SizedBox(height: 8),
              Text(
                companion.name,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              RarityChip(rarity: companion.rarity),
              const SizedBox(height: 8),
              Text(
                'Compétence : ${companion.skillNameFr} • ${SpriteService.skillCost(companion.skillKind)} ${SpriteService.skillCost(companion.skillKind) > 1 ? 'points' : 'point'}',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              const Text(
                'Touche ton compagnon pour en choisir un autre.',
                style: TextStyle(color: GamePalette.muted),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                PointsMeter(points: sprites.skillPoints),
                StreakMeter(streak: sprites.cleanStreak),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionResumeCard extends StatelessWidget {
  final SessionSnapshot snapshot;
  final VoidCallback onTap;

  const _SessionResumeCard({required this.snapshot, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GameCard(
      accent: GamePalette.neonBlue,
      glowStrength: 0.35,
      child: ListTile(
        leading: const Icon(Icons.play_circle, size: 36, color: GamePalette.neonBlue),
        title: const Text('Continuer'),
        subtitle: Text(
          '${skillNameFr(snapshot.skill)} • ${snapshot.progressLabel}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _BattleResumeCard extends StatelessWidget {
  final BattleSnapshot snapshot;
  final VoidCallback onTap;

  const _BattleResumeCard({required this.snapshot, required this.onTap});

  @override
  Widget build(BuildContext context) {
    SpriteDef? bossSprite;
    for (final boss in bossSprites) {
      if (boss.id == snapshot.bossSpriteId) bossSprite = boss;
    }
    return GameCard(
      accent: GamePalette.red,
      glowStrength: 0.4,
      child: ListTile(
        leading: bossSprite == null
            ? const Icon(Icons.sports_martial_arts, size: 36)
            : SpriteView(sprite: bossSprite, size: 52),
        title: const Text(battleContinueTitle),
        subtitle: Text(
          'Boss ${snapshot.bossTier} : ${bossSprite?.name ?? ''} • PV du boss ${snapshot.bossHp} • Équipe debout ${snapshot.standingCount} sur ${snapshot.partyIds.length}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _BossStatusCard extends StatelessWidget {
  final SpriteService sprites;
  final VoidCallback onFight;

  const _BossStatusCard({required this.sprites, required this.onFight});

  @override
  Widget build(BuildContext context) {
    final boss = sprites.nextBoss;
    final available = sprites.battleAvailable;
    final earning = battleSkillForKey(sprites.battleEarningSkillKey);
    return GameCard(
      accent: available ? GamePalette.gold : GamePalette.border,
      glowStrength: available ? 0.5 : 0.12,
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
                      battleCardTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(battleBossLine(boss)),
                    Text(
                      battleWinsLine(sprites.battleWins),
                      style: const TextStyle(color: GamePalette.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (sprites.unlockedCount == 0)
            const Text(battleCardNoSprites)
          else if (available) ...[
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
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onFight,
              child: const Text(battleCardButton),
            ),
          ] else ...[
            MeterBar(
              value: sprites.battleThreshold == 0
                  ? 0
                  : sprites.battleCorrectSince / sprites.battleThreshold,
              color: GamePalette.gold,
            ),
            const SizedBox(height: 8),
            Text(battleCardProgress(sprites.battleCorrectNeeded, boss)),
          ],
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final ProgressService progress;

  const _ProgressCard({required this.progress});

  @override
  Widget build(BuildContext context) {
    final skills = ['phrases', 'verbes', 'dictee', 'ecriture', 'lecture'];
    final labels = {
      'phrases': 'Phrases',
      'verbes': 'Verbes',
      'dictee': 'Dictée',
      'ecriture': 'Écriture',
      'lecture': 'Lecture',
    };
    var totalCorrect = 0;
    var totalAttempts = 0;
    for (final s in skills) {
      totalCorrect += progress.correctFor(s);
      totalAttempts += progress.totalFor(s);
    }
    final known = progress.knownWordIds.length;
    final introduced = progress.introducedWordIds.length;
    return GameCard(
      accent: GamePalette.neonCyan,
      glowStrength: 0.15,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_fire_department, color: GamePalette.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Série de ${progress.streakDays} jour${progress.streakDays > 1 ? 's' : ''}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$totalCorrect bonnes réponses sur $totalAttempts',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final skill in skills)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(width: 90, child: Text(labels[skill]!)),
                  Expanded(
                    child: MeterBar(
                      value: progress.totalFor(skill) == 0
                          ? 0
                          : progress.correctFor(skill) / progress.totalFor(skill),
                      height: 10,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${progress.correctFor(skill)}/${progress.totalFor(skill)}',
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Text('Mots connus, $known sur $introduced découverts.'),
        ],
      ),
    );
  }
}

class _SpritesTile extends StatelessWidget {
  final SpriteService sprites;
  final VoidCallback onTap;

  const _SpritesTile({required this.sprites, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final recent = sprites.mostRecentUnlock;
    final preview = recent ?? spriteCatalog.first;
    return GameCard(
      accent: GamePalette.neonViolet,
      glowStrength: 0.25,
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: SpriteView(
          sprite: preview,
          size: 52,
          silhouette: recent == null,
        ),
        title: Text(
          'Mes sprites : ${sprites.unlockedCount} sur ${spriteCatalog.length}',
        ),
        subtitle: Text(
          sprites.battleAvailable
              ? battleHomeReady
              : recent == null
                  ? 'Gagne des sprites en pratiquant ton français !'
                  : 'Dernier sprite : ${recent.name}',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _SkillTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final double progressValue;
  final Color accent;
  final VoidCallback onTap;

  const _SkillTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.progressValue,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GameCard(
        accent: accent,
        glowStrength: 0.18,
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent.withValues(alpha: 0.16),
              border: Border.all(color: accent, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Icon(icon, size: 28, color: accent),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(subtitle),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ProgressRing(value: progressValue, color: accent, size: 46),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right),
            ],
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}

class SetupScreen extends StatefulWidget {
  final ProgressService progress;
  final VoidCallback onDone;

  const SetupScreen({super.key, required this.progress, required this.onDone});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _nameController = TextEditingController(text: 'Jeremiah');
  GradeLevel _grade = GradeLevel.seven;
  FrenchStream _stream = FrenchStream.core;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bienvenue!')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Dis-moi qui tu es pour commencer. Tout reste sur cet appareil.',
            style: TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Ton prénom',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          const Text('Ton année', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<GradeLevel>(
            segments: const [
              ButtonSegment(value: GradeLevel.seven, label: Text('7e année')),
              ButtonSegment(value: GradeLevel.eight, label: Text('8e année')),
            ],
            selected: {_grade},
            onSelectionChanged: (selected) {
              setState(() => _grade = selected.first);
            },
          ),
          const SizedBox(height: 24),
          const Text('Ton programme', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<FrenchStream>(
            segments: const [
              ButtonSegment(value: FrenchStream.core, label: Text('Français de base')),
              ButtonSegment(value: FrenchStream.immersion, label: Text('Immersion')),
            ],
            selected: {_stream},
            onSelectionChanged: (selected) {
              setState(() => _stream = selected.first);
            },
          ),
          const SizedBox(height: 8),
          const Text(
            'Les exercices et les textes changent selon ton année et ton programme.',
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () async {
              final name = _nameController.text.trim();
              await widget.progress.saveProfile(
                Profile(
                  name: name.isEmpty ? 'Jeremiah' : name,
                  grade: _grade,
                  stream: _stream,
                ),
              );
              widget.onDone();
            },
            child: const Text('Commencer'),
          ),
        ],
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final ProgressService progress;
  final SpriteService sprites;

  const SettingsScreen({
    super.key,
    required this.progress,
    required this.sprites,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _nameController;
  late GradeLevel _grade;
  late FrenchStream _stream;
  late SpeechSpeed _speed;

  @override
  void initState() {
    super.initState();
    final profile = widget.progress.profile;
    _nameController = TextEditingController(text: profile.name);
    _grade = profile.grade;
    _stream = profile.stream;
    _speed = widget.progress.speechSpeed;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String get _lastSavedLine {
    final saved = lastSavedAt(widget.progress.prefs);
    if (saved == null) return 'Progression enregistrée sur cet appareil.';
    final date = formatDateFr(
      '${saved.year}-${saved.month.toString().padLeft(2, '0')}-${saved.day.toString().padLeft(2, '0')}',
    );
    final hour = saved.hour.toString().padLeft(2, '0');
    final minute = saved.minute.toString().padLeft(2, '0');
    return 'Progression enregistrée le $date à $hour h $minute.';
  }

  Future<void> _restartProgress() async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final typed = controller.text.trim() == 'RECOMMENCER';
            return AlertDialog(
              title: const Text('Recommencer la progression ?'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Tu vas perdre tes sprites gagnés, tes points de compétence, ta série propre, tes boss vaincus, tes scores, tes mots connus, ton compagnon et tes parties sauvegardées. Ton année, ton programme, la vitesse de la voix et tes préférences restent. Cette action ne peut pas être annulée.',
                  ),
                  const SizedBox(height: 12),
                  const Text('Écris RECOMMENCER pour confirmer.'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: controller,
                    decoration: const InputDecoration(
                      labelText: 'RECOMMENCER',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Annuler'),
                ),
                FilledButton(
                  onPressed: typed
                      ? () => Navigator.of(context).pop(true)
                      : null,
                  child: const Text('Recommencer la progression'),
                ),
              ],
            );
          },
        );
      },
    );
    Future<void>.delayed(
      const Duration(milliseconds: 400),
      controller.dispose,
    );
    if (confirmed != true) return;
    await widget.sprites.restartProgress();
    if (mounted) {
      setState(() {});
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GameCard(
            accent: GamePalette.green,
            glowStrength: 0.2,
            child: Row(
              children: [
                const Icon(Icons.cloud_done, color: GamePalette.green),
                const SizedBox(width: 10),
                Expanded(child: Text(_lastSavedLine)),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Ton prénom',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          const Text('Ton année', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<GradeLevel>(
            segments: const [
              ButtonSegment(value: GradeLevel.seven, label: Text('7e année')),
              ButtonSegment(value: GradeLevel.eight, label: Text('8e année')),
            ],
            selected: {_grade},
            onSelectionChanged: (selected) {
              setState(() => _grade = selected.first);
            },
          ),
          const SizedBox(height: 24),
          const Text('Ton programme', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<FrenchStream>(
            segments: const [
              ButtonSegment(value: FrenchStream.core, label: Text('Français de base')),
              ButtonSegment(value: FrenchStream.immersion, label: Text('Immersion')),
            ],
            selected: {_stream},
            onSelectionChanged: (selected) {
              setState(() => _stream = selected.first);
            },
          ),
          const SizedBox(height: 24),
          const Text('Vitesse de la voix', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<SpeechSpeed>(
            segments: const [
              ButtonSegment(value: SpeechSpeed.slow, label: Text('Lente')),
              ButtonSegment(value: SpeechSpeed.normal, label: Text('Normale')),
            ],
            selected: {_speed},
            onSelectionChanged: (selected) {
              setState(() => _speed = selected.first);
            },
          ),
          const SizedBox(height: 32),
          FilledButton(
            onPressed: () async {
              final name = _nameController.text.trim();
              await widget.progress.saveProfile(
                Profile(
                  name: name.isEmpty ? 'Jeremiah' : name,
                  grade: _grade,
                  stream: _stream,
                ),
              );
              await widget.progress.saveSpeechSpeed(_speed);
              if (context.mounted) Navigator.of(context).pop();
            },
            child: const Text('Enregistrer'),
          ),
          const SizedBox(height: 32),
          GameCard(
            accent: GamePalette.red,
            glowStrength: 0.2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recommencer la progression',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Efface les sprites, les points, les combats, les scores et les mots connus. Ton année, ton programme et la vitesse de la voix restent.',
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _restartProgress,
                  child: const Text('Recommencer la progression'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
