// Home, first run setup, and settings screens.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../services.dart';
import '../sprites/sprite_data.dart';
import '../sprites/sprite_service.dart';
import '../sprites/sprite_widgets.dart';
import 'battle.dart';
import 'collection.dart';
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
    // One time summary for sprites granted retroactively from
    // progress made before v1.1.0.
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
                  builder: (_) => SettingsScreen(progress: progress),
                ),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([progress, sprites]),
        builder: (context, _) {
          final profileNow = progress.profile;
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
                onTap: () => _open(
                  context,
                  SentenceScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.spellcheck,
                title: 'Conjuguer les verbes',
                subtitle: 'Choisis la bonne forme du verbe.',
                onTap: () => _open(
                  context,
                  VerbScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.hearing,
                title: 'Dictée',
                subtitle: 'Écoute et écris ce que tu entends.',
                onTap: () => _open(
                  context,
                  DictationScreen(
                    profile: profileNow,
                    progress: progress,
                    tts: tts,
                    sprites: sprites,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.edit_note,
                title: 'Écrire un paragraphe',
                subtitle: 'Écris un texte et vérifie ton travail.',
                onTap: () => _open(
                  context,
                  WritingScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                  ),
                ),
              ),
              _SkillTile(
                icon: Icons.menu_book,
                title: 'Lecture et compréhension',
                subtitle: 'Lis un texte et réponds aux questions.',
                onTap: () => _open(
                  context,
                  ReadingListScreen(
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
                onTap: () => _open(
                  context,
                  VocabScreen(
                    profile: profileNow,
                    progress: progress,
                    sprites: sprites,
                    tts: tts,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                kIsWeb
                    ? 'Tout fonctionne sans internet après la première visite. Tes points restent dans ce navigateur.'
                    : 'Tout fonctionne sans internet. Tes points restent sur cet appareil.',
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_fire_department, color: Colors.orange),
                const SizedBox(width: 8),
                Text(
                  'Série de ${progress.streakDays} jour${progress.streakDays > 1 ? 's' : ''}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                Text(
                  '$totalCorrect bonnes réponses sur $totalAttempts',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final skill in skills)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    SizedBox(width: 90, child: Text(labels[skill]!)),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: progress.totalFor(skill) == 0
                            ? 0
                            : progress.correctFor(skill) / progress.totalFor(skill),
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
    return Card(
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
  final VoidCallback onTap;

  const _SkillTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 32),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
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

  const SettingsScreen({super.key, required this.progress});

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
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
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Tout effacer?'),
                  content: const Text(
                    'Tes points, ta série et tes mots seront effacés. Cette action ne peut pas être annulée.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: const Text('Annuler'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: const Text('Effacer'),
                    ),
                  ],
                ),
              );
              if (confirmed == true) {
                await widget.progress.resetAll();
                if (context.mounted) Navigator.of(context).pop();
              }
            },
            child: const Text('Effacer mes progrès'),
          ),
        ],
      ),
    );
  }
}
