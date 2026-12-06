// Auto save snapshots for practice sessions and boss battles.
// Snapshots are JSON strings in SharedPreferences, written at
// exercise and round boundaries only, so a resumed session always
// presents the next exercise fresh and unchecked. A corrupt or
// stale snapshot is cleared and the app starts fresh, never a crash.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

const String sessionSnapshotKey = 'snapshot_session';
const String battleSnapshotKey = 'snapshot_battle';
const String lastSavedAtKey = 'lastSavedAt';

/// Stamps the last saved time. Every progress write calls this.
Future<void> touchLastSaved(SharedPreferences prefs) async {
  await prefs.setString(lastSavedAtKey, DateTime.now().toIso8601String());
}

void touchLastSavedSync(SharedPreferences prefs) {
  prefs.setString(lastSavedAtKey, DateTime.now().toIso8601String());
}

/// The last saved moment, or null when nothing was saved yet.
DateTime? lastSavedAt(SharedPreferences prefs) {
  final raw = prefs.getString(lastSavedAtKey);
  if (raw == null) return null;
  return DateTime.tryParse(raw);
}

/// One saved practice session at an exercise boundary.
class SessionSnapshot {
  /// Skill key: phrases, verbes, dictee, lecture, ecriture, vocabulaire.
  final String skill;

  /// Exercise identifiers in session order. For lecture this holds
  /// passage ids, with [lectureQuestions] carrying the order.
  final List<String> itemIds;

  /// Lecture question order as passage id plus question indexes.
  final List<Map<String, Object?>> lectureQuestions;

  /// Writing targets in round order, for ecriture sessions.
  final List<String> targets;

  /// Next unanswered exercise index, from 0 to 9.
  final int index;

  /// Score so far. Dictée stores points, other skills store the
  /// count of fully correct exercises.
  final int score;

  /// Dictée maximum points so far, and clean sentence count.
  final int maxScore;
  final int cleanCount;

  /// Lecture results per passage id, in question order.
  final Map<String, List<bool>> lectureResults;

  /// Seed for vocabulary choice order, rebuilt per round.
  final int choiceSeed;

  const SessionSnapshot({
    required this.skill,
    required this.itemIds,
    this.lectureQuestions = const [],
    this.targets = const [],
    required this.index,
    required this.score,
    this.maxScore = 0,
    this.cleanCount = 0,
    this.lectureResults = const {},
    this.choiceSeed = 0,
  });

  String get progressLabel => 'Question ${index + 1} sur 10';

  Map<String, Object?> toJson() => {
        'skill': skill,
        'itemIds': itemIds,
        'lectureQuestions': lectureQuestions,
        'targets': targets,
        'index': index,
        'score': score,
        'maxScore': maxScore,
        'cleanCount': cleanCount,
        'lectureResults': lectureResults,
        'choiceSeed': choiceSeed,
      };

  static SessionSnapshot? fromJson(Object? raw) {
    try {
      if (raw is! Map) return null;
      final skill = raw['skill'];
      final itemIds = raw['itemIds'];
      final index = raw['index'];
      final score = raw['score'];
      if (skill is! String || itemIds is! List || index is! int || score is! int) {
        return null;
      }
      if (index < 0 || index > 9) return null;
      final lectureQuestions = <Map<String, Object?>>[];
      final rawLecture = raw['lectureQuestions'];
      if (rawLecture is List) {
        for (final entry in rawLecture) {
          if (entry is Map) {
            lectureQuestions.add({
              for (final e in entry.entries) e.key.toString(): e.value,
            });
          }
        }
      }
      final lectureResults = <String, List<bool>>{};
      final rawResults = raw['lectureResults'];
      if (rawResults is Map) {
        for (final entry in rawResults.entries) {
          final value = entry.value;
          if (value is List) {
            lectureResults[entry.key.toString()] = [
              for (final v in value) v == true,
            ];
          }
        }
      }
      return SessionSnapshot(
        skill: skill,
        itemIds: [for (final id in itemIds) id.toString()],
        lectureQuestions: lectureQuestions,
        targets: [
          for (final t in (raw['targets'] as List? ?? const [])) t.toString(),
        ],
        index: index,
        score: score,
        maxScore: raw['maxScore'] is int ? raw['maxScore'] as int : 0,
        cleanCount: raw['cleanCount'] is int ? raw['cleanCount'] as int : 0,
        lectureResults: lectureResults,
        choiceSeed: raw['choiceSeed'] is int ? raw['choiceSeed'] as int : 0,
      );
    } catch (_) {
      return null;
    }
  }
}

/// One saved boss battle at a round boundary.
class BattleSnapshot {
  final int wins;
  final int bossTier;
  final int bossMaxHp;
  final int bossAttack;
  final String bossSpriteId;
  final String? earningSkillKey;
  final List<String> partyIds;
  final List<int> partyHp;
  final int activeIndex;
  final int bossHp;
  final int rounds;
  final int correctStreak;

  /// Shield charges per party index, as string keys for JSON.
  final Map<String, int> shieldCharges;

  /// Question pool order per skill key, as item ids.
  final Map<String, List<String>> pools;

  /// Pool cursor per skill key.
  final Map<String, int> cursors;

  const BattleSnapshot({
    required this.wins,
    required this.bossTier,
    required this.bossMaxHp,
    required this.bossAttack,
    required this.bossSpriteId,
    required this.earningSkillKey,
    required this.partyIds,
    required this.partyHp,
    required this.activeIndex,
    required this.bossHp,
    required this.rounds,
    required this.correctStreak,
    this.shieldCharges = const {},
    this.pools = const {},
    this.cursors = const {},
  });

  int get standingCount => partyHp.where((hp) => hp > 0).length;

  Map<String, Object?> toJson() => {
        'wins': wins,
        'bossTier': bossTier,
        'bossMaxHp': bossMaxHp,
        'bossAttack': bossAttack,
        'bossSpriteId': bossSpriteId,
        'earningSkillKey': earningSkillKey,
        'partyIds': partyIds,
        'partyHp': partyHp,
        'activeIndex': activeIndex,
        'bossHp': bossHp,
        'rounds': rounds,
        'correctStreak': correctStreak,
        'shieldCharges': shieldCharges,
        'pools': pools,
        'cursors': cursors,
      };

  static BattleSnapshot? fromJson(Object? raw) {
    try {
      if (raw is! Map) return null;
      int intOf(String key) => raw[key] is int ? raw[key] as int : -1;
      final partyIds = raw['partyIds'];
      final partyHp = raw['partyHp'];
      if (partyIds is! List || partyHp is! List) return null;
      if (partyIds.isEmpty || partyIds.length != partyHp.length) return null;
      final pools = <String, List<String>>{};
      final rawPools = raw['pools'];
      if (rawPools is Map) {
        for (final entry in rawPools.entries) {
          final value = entry.value;
          if (value is List) {
            pools[entry.key.toString()] = [
              for (final v in value) v.toString(),
            ];
          }
        }
      }
      final cursors = <String, int>{};
      final rawCursors = raw['cursors'];
      if (rawCursors is Map) {
        for (final entry in rawCursors.entries) {
          if (entry.value is int) {
            cursors[entry.key.toString()] = entry.value as int;
          }
        }
      }
      final shieldCharges = <String, int>{};
      final rawShields = raw['shieldCharges'];
      if (rawShields is Map) {
        for (final entry in rawShields.entries) {
          if (entry.value is int) {
            shieldCharges[entry.key.toString()] = entry.value as int;
          }
        }
      }
      final snapshot = BattleSnapshot(
        wins: intOf('wins'),
        bossTier: intOf('bossTier'),
        bossMaxHp: intOf('bossMaxHp'),
        bossAttack: intOf('bossAttack'),
        bossSpriteId: raw['bossSpriteId']?.toString() ?? '',
        earningSkillKey: raw['earningSkillKey']?.toString(),
        partyIds: [for (final id in partyIds) id.toString()],
        partyHp: [for (final hp in partyHp) hp is int ? hp : 0],
        activeIndex: intOf('activeIndex'),
        bossHp: intOf('bossHp'),
        rounds: intOf('rounds'),
        correctStreak: intOf('correctStreak'),
        shieldCharges: shieldCharges,
        pools: pools,
        cursors: cursors,
      );
      if (snapshot.bossMaxHp <= 0 || snapshot.bossHp < 0) return null;
      if (snapshot.activeIndex < 0 ||
          snapshot.activeIndex >= snapshot.partyIds.length) {
        return null;
      }
      return snapshot;
    } catch (_) {
      return null;
    }
  }
}

/// Reads and writes snapshots in SharedPreferences.
class SnapshotStore {
  final SharedPreferences prefs;

  const SnapshotStore(this.prefs);

  Future<void> saveSession(SessionSnapshot snapshot) async {
    await prefs.setString(sessionSnapshotKey, jsonEncode(snapshot.toJson()));
    await touchLastSaved(prefs);
  }

  SessionSnapshot? loadSession() {
    final raw = prefs.getString(sessionSnapshotKey);
    if (raw == null) return null;
    try {
      final snapshot = SessionSnapshot.fromJson(jsonDecode(raw));
      if (snapshot == null) {
        prefs.remove(sessionSnapshotKey);
      }
      return snapshot;
    } catch (_) {
      prefs.remove(sessionSnapshotKey);
      return null;
    }
  }

  Future<void> clearSession() async {
    await prefs.remove(sessionSnapshotKey);
    await touchLastSaved(prefs);
  }

  Future<void> saveBattle(BattleSnapshot snapshot) async {
    await prefs.setString(battleSnapshotKey, jsonEncode(snapshot.toJson()));
    await touchLastSaved(prefs);
  }

  BattleSnapshot? loadBattle() {
    final raw = prefs.getString(battleSnapshotKey);
    if (raw == null) return null;
    try {
      final snapshot = BattleSnapshot.fromJson(jsonDecode(raw));
      if (snapshot == null) {
        prefs.remove(battleSnapshotKey);
      }
      return snapshot;
    } catch (_) {
      prefs.remove(battleSnapshotKey);
      return null;
    }
  }

  Future<void> clearBattle() async {
    await prefs.remove(battleSnapshotKey);
    await touchLastSaved(prefs);
  }
}

/// French skill name for a skill key, for resume cards.
String skillNameFr(String skillKey) => switch (skillKey) {
      'phrases' => 'Phrases',
      'verbes' => 'Verbes',
      'dictee' => 'Dictée',
      'lecture' => 'Lecture',
      'vocabulaire' => 'Vocabulaire',
      'ecriture' => 'Écriture',
      _ => 'Pratique',
    };
