// Les mathématiques du combat de boss. Logique pure, sans widgets,
// pour que l'équilibre puisse être testé contre les vraies plages
// de statistiques des sprites dans sprite_data.dart.
//
// Modèle de groupe v1.3.0 : le garçon choisit une équipe de
// jusqu'à 3 sprites. Chaque membre garde ses propres PV de
// combat, un sprite tombé ne peut pas revenir, et la défaite
// arrive seulement quand toute l'équipe est tombée. Le sprite
// actif donne les dégâts de ses bonnes réponses, avec l'attaque
// spéciale à chaque troisième bonne réponse de suite pour
// l'équipe. Une mauvaise réponse laisse le boss frapper le
// sprite actif, réduit par sa Défense.
//
// Équilibrage par ancrage sur la collection : le sprite ancre est
// le troisième plus fort gagné, ou le plus faible gagné quand il
// y en a moins de trois. Les PV et l'attaque du boss viennent des
// statistiques de l'ancre, calibrés pour qu'à environ 70 pour
// cent de précision, avec des changements sensibles quand le
// sprite actif tombe sous 25 pour cent de PV :
//   une équipe des trois plus forts gagne,
//   l'ancre avec deux sprites plus faibles est près de l'égalité
//   ou perd de peu,
//   l'ancre seule perd.
// Le niveau du boss grandit de 5 pour cent par victoire sur les
// PV et sur l'attaque, donc la même équipe trouve les niveaux
// suivants plus durs jusqu'à ce que la collection grandisse.
//
// Constantes du modèle : les dégâts moyens par manche de l'ancre
// à 70 pour cent viennent du motif de simulation de 14 bonnes
// réponses sur 20. Les PV du boss valent ces dégâts multipliés
// par 55 manches de référence. L'attaque du boss vise des dégâts
// subis de l'ancre tels qu'une équipe ancre plus deux faibles,
// qui frappe à environ 85 pour cent des dégâts de l'ancre et
// encaisse environ 3,00 fois les PV de l'ancre avant de tomber,
// termine près de l'égalité.

import 'dart:math';

import '../sprites/sprite_data.dart';
import 'bosses.dart';

/// Dégâts d'une bonne réponse, à partir de la Force du sprite.
int playerDamage(int force) => max(4, (force * 0.26).round());

/// Dégâts bonus quand l'attaque spéciale se déclenche.
int signatureBonus(int force) => (force * 0.34).round();

/// Les PV de combat du sprite, à partir de sa statistique PV.
int playerMaxHp(int pv) => pv * 3;

/// Dégâts subis sur une mauvaise réponse. La Défense réduit
/// l'attaque du boss : à Défense 0 tout passe, à Défense 100 il ne
/// reste qu'un sixième.
int enemyDamage(int bossAttack, int defense) =>
    max(2, (bossAttack * (120 - defense) / 120).round());

/// Un niveau de boss : nom, points de vie, attaque, et son sprite.
class BossDef {
  final int tier;
  final String name;
  final int maxHp;
  final int attack;
  final SpriteDef sprite;

  const BossDef({
    required this.tier,
    required this.name,
    required this.maxHp,
    required this.attack,
    required this.sprite,
  });
}

/// Manches de référence pour les PV du boss, en multiples des
/// dégâts moyens par manche du sprite ancre.
const double pegReferenceRounds = 55;

/// Rapport entre les dégâts moyens d'une équipe ancre plus deux
/// faibles et les dégâts moyens de l'ancre seule.
const double pegPartyDamageRatio = 0.85;

/// Dégâts totaux visés pour l'équipe ancre plus deux faibles, en
/// multiples des PV de combat de l'ancre. Un peu au dessus des PV
/// combinés typiques de cette équipe, donc près de l'égalité ou
/// une courte défaite.
const double pegPartyTakenFactor = 3.0;

/// Croissance des PV et de l'attaque du boss par niveau.
const double bossEscalationPerTier = 1.05;

/// Dégâts moyens par manche à une précision donnée, avec les
/// vraies règles de série et d'attaque spéciale, mesurés sur un
/// long motif répété de 20 manches.
double expectedDamagePerRound(int force, {int correctPer20 = 14}) {
  var streak = 0;
  var total = 0;
  const rounds = 400;
  for (var round = 1; round <= rounds; round++) {
    final correct =
        (round * correctPer20) ~/ 20 > ((round - 1) * correctPer20) ~/ 20;
    if (!correct) {
      streak = 0;
      continue;
    }
    streak++;
    total += playerDamage(force);
    if (streak >= 3) {
      total += signatureBonus(force);
      streak = 0;
    }
  }
  return total / rounds;
}

/// Le sprite ancre d'une collection : le troisième plus fort par
/// Puissance, ou le plus faible gagné quand il y en a moins de
/// trois. Sans sprite gagné, le Commun le plus faible du catalogue
/// sert de repli pour que rien ne casse.
SpriteDef pegSpriteFor(List<SpriteDef> earned) {
  if (earned.isEmpty) {
    final commons =
        spriteCatalog.where((s) => s.rarity == Rarity.commun).toList()
          ..sort((a, b) => a.puissance.compareTo(b.puissance));
    return commons.first;
  }
  final ranked = List<SpriteDef>.of(earned)
    ..sort((a, b) => b.puissance.compareTo(a.puissance));
  if (ranked.length < 3) return ranked.last;
  return ranked[2];
}

/// Le boss affronté après [wins] victoires, ancré sur [peg]. Le
/// nom et le sprite suivent l'échelle des dix boss, le niveau 10
/// revenant ensuite. Les PV et l'attaque grandissent de 5 pour
/// cent par niveau.
BossDef bossForWins(SpriteDef peg, int wins) {
  final tier = wins + 1;
  final escalation = pow(bossEscalationPerTier, tier - 1).toDouble();
  final damagePerRound = expectedDamagePerRound(peg.force);
  final maxHp = max(20, (damagePerRound * pegReferenceRounds * escalation).round());
  final pegHp = playerMaxHp(peg.pv);
  final partyRounds = pegReferenceRounds / pegPartyDamageRatio;
  final targetEnemyDamage =
      pegHp * pegPartyTakenFactor / (0.3 * partyRounds);
  final attack = max(
    4,
    (targetEnemyDamage * 120 / (120 - peg.defense) * escalation).round(),
  );
  final bossSprite = bossSprites[min(tier - 1, bossSprites.length - 1)];
  return BossDef(
    tier: tier,
    name: bossSprite.name,
    maxHp: maxHp,
    attack: attack,
    sprite: bossSprite,
  );
}

/// Ce qui s'est passé dans une manche, pour l'écran de combat.
class BattleEvent {
  final bool playerAttacked;
  final int damage;
  final bool signatureFired;
  final bool battleOver;
  final bool playerWon;

  /// Vrai quand le sprite actif vient de tomber et que l'équipe
  /// peut encore continuer avec un autre membre.
  final bool activeFainted;

  const BattleEvent({
    required this.playerAttacked,
    required this.damage,
    required this.signatureFired,
    required this.battleOver,
    required this.playerWon,
    this.activeFainted = false,
  });
}

/// Un membre de l'équipe de combat, avec ses propres PV.
class PartyFighter {
  final SpriteDef sprite;
  int hp;

  PartyFighter(this.sprite) : hp = playerMaxHp(sprite.pv);

  PartyFighter.withHp(this.sprite, this.hp);

  int get maxHp => playerMaxHp(sprite.pv);
  bool get fainted => hp <= 0;
  double get hpRatio => maxHp == 0 ? 0 : hp / maxHp;
}

/// L'état vivant d'un combat de boss en équipe.
class BattleState {
  final List<PartyFighter> party;
  final BossDef boss;

  int activeIndex;
  int enemyHp;
  int correctStreak = 0;
  int rounds = 0;
  bool over = false;
  bool won = false;

  BattleState({required SpriteDef sprite, required this.boss})
      : party = [PartyFighter(sprite)],
        activeIndex = 0,
        enemyHp = boss.maxHp;

  BattleState.party({
    required List<SpriteDef> partySprites,
    required this.boss,
    int leadIndex = 0,
  })  : party = [for (final s in partySprites) PartyFighter(s)],
        activeIndex = leadIndex.clamp(0, partySprites.length - 1),
        enemyHp = boss.maxHp;

  BattleState.restored({
    required this.party,
    required this.boss,
    required this.activeIndex,
    required this.enemyHp,
    required this.rounds,
    required this.correctStreak,
  });

  PartyFighter get active => party[activeIndex];
  SpriteDef get sprite => active.sprite;
  int get playerHp => active.hp;
  int get playerHpMax => active.maxHp;
  bool get partyAlive => party.any((f) => !f.fainted);
  int get standingCount => party.where((f) => !f.fainted).length;

  /// Change le sprite actif entre les manches. Un sprite tombé ne
  /// peut pas revenir. Retourne faux quand le changement est refusé.
  bool swapTo(int index) {
    if (over) return false;
    if (index < 0 || index >= party.length) return false;
    if (party[index].fainted) return false;
    activeIndex = index;
    return true;
  }

  /// Applique une question répondue par le sprite actif. Les
  /// bonnes réponses attaquent, avec l'attaque spéciale à chaque
  /// troisième bonne réponse de suite pour l'équipe. Les mauvaises
  /// réponses laissent le boss frapper le sprite actif. Le combat
  /// se termine seulement quand le boss tombe ou quand toute
  /// l'équipe est tombée.
  BattleEvent answer(bool correct, {bool shielded = false}) {
    if (over) {
      return BattleEvent(
        playerAttacked: correct,
        damage: 0,
        signatureFired: false,
        battleOver: true,
        playerWon: won,
      );
    }
    rounds++;
    if (correct) {
      correctStreak++;
      final signature = correctStreak >= 3;
      var damage = playerDamage(sprite.force);
      if (signature) {
        damage += signatureBonus(sprite.force);
        correctStreak = 0;
      }
      enemyHp = max(0, enemyHp - damage);
      if (enemyHp == 0) {
        over = true;
        won = true;
      }
      return BattleEvent(
        playerAttacked: true,
        damage: damage,
        signatureFired: signature,
        battleOver: over,
        playerWon: won,
      );
    }
    correctStreak = 0;
    if (shielded) {
      return const BattleEvent(
        playerAttacked: false,
        damage: 0,
        signatureFired: false,
        battleOver: false,
        playerWon: false,
      );
    }
    final damage = enemyDamage(boss.attack, sprite.defense);
    active.hp = max(0, active.hp - damage);
    final fainted = active.fainted;
    if (!partyAlive) {
      over = true;
      won = false;
    }
    return BattleEvent(
      playerAttacked: false,
      damage: damage,
      signatureFired: false,
      battleOver: over,
      playerWon: won,
      activeFainted: fainted,
    );
  }
}

/// Le résultat détaillé d'une simulation, pour les marges.
class BattleSimulation {
  final bool won;
  final int rounds;
  final int bossHpRemaining;
  final int bossHpMax;
  final int partyHpRemaining;
  final int partyHpMax;

  const BattleSimulation({
    required this.won,
    required this.rounds,
    required this.bossHpRemaining,
    required this.bossHpMax,
    required this.partyHpRemaining,
    required this.partyHpMax,
  });

  double get bossDamageRatio =>
      bossHpMax == 0 ? 1 : 1 - bossHpRemaining / bossHpMax;
}

/// Joue un combat en équipe à une précision fixe. Avant chaque
/// manche, quand le sprite actif est sous le seuil de PV et qu'un
/// autre membre debout est plus fort, l'équipe change pour le
/// membre debout le plus fort. Un sprite tombé force aussi un
/// changement vers le membre debout le plus fort.
BattleSimulation simulatePartyBattle(
  List<SpriteDef> partySprites,
  BossDef boss, {
  int correctPer20 = 14,
  double swapThreshold = 0.25,
  int maxRounds = 600,
}) {
  final state = BattleState.party(partySprites: partySprites, boss: boss);
  int strongestStandingIndex() {
    var best = -1;
    for (var i = 0; i < state.party.length; i++) {
      final fighter = state.party[i];
      if (fighter.fainted) continue;
      if (best < 0 ||
          fighter.sprite.puissance > state.party[best].sprite.puissance) {
        best = i;
      }
    }
    return best;
  }

  for (var round = 1; round <= maxRounds; round++) {
    if (state.active.fainted) {
      final next = strongestStandingIndex();
      if (next < 0) break;
      state.swapTo(next);
    } else if (state.active.hpRatio < swapThreshold) {
      final next = strongestStandingIndex();
      if (next >= 0 && next != state.activeIndex) state.swapTo(next);
    }
    final correct =
        (round * correctPer20) ~/ 20 > ((round - 1) * correctPer20) ~/ 20;
    state.answer(correct);
    if (state.over) break;
  }
  return BattleSimulation(
    won: state.won,
    rounds: state.rounds,
    bossHpRemaining: state.enemyHp,
    bossHpMax: boss.maxHp,
    partyHpRemaining: state.party.fold(0, (sum, f) => sum + f.hp),
    partyHpMax: state.party.fold(0, (sum, f) => sum + f.maxHp),
  );
}

/// Joue un combat solo à une précision fixe et dit si le sprite
/// gagne. [correctPer20] 14 veut dire 70 pour cent.
bool simulateBattle(
  SpriteDef sprite,
  BossDef boss, {
  int correctPer20 = 14,
  int maxRounds = 600,
}) {
  return simulatePartyBattle(
    [sprite],
    boss,
    correctPer20: correctPer20,
    maxRounds: maxRounds,
  ).won;
}

/// Simulation solo détaillée, pour les verdicts du choix de sprite.
BattleSimulation simulateSoloBattle(
  SpriteDef sprite,
  BossDef boss, {
  int correctPer20 = 14,
}) {
  return simulatePartyBattle([sprite], boss, correctPer20: correctPer20);
}

/// Verdict solo contre le boss à venir, par marge de simulation :
/// une victoire solo donne Favori, au moins 35 pour cent des PV
/// du boss enlevés avant de tomber donne Combat égal, sinon
/// Désavantagé.
enum BattleVerdict { favori, egal, desavantage }

BattleVerdict battleVerdictFor(SpriteDef sprite, BossDef boss) {
  final simulation = simulateSoloBattle(sprite, boss);
  if (simulation.won) return BattleVerdict.favori;
  if (simulation.bossDamageRatio >= 0.35) return BattleVerdict.egal;
  return BattleVerdict.desavantage;
}
