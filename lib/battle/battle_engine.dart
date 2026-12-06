// Les mathématiques du combat de boss. Logique pure, sans widgets,
// pour que l'équilibre puisse être testé contre les vraies plages
// de statistiques des sprites dans sprite_data.dart.
//
// Dérivation de l'équilibre (plages réelles du catalogue) :
//   Commun Force 30 à 48, Défense 26 à 44, PV 34 à 50
//   Rare Force 56 à 66, Défense 42 à 66, PV 48 à 68
//   Épique Force 80 à 86, Défense 62 à 88, PV 70 à 78
//   Légendaire Force 92 à 98, Défense 84 à 96, PV 92 à 98
//
// Une manche de combat est une question. Bonne réponse : le sprite
// attaque avec playerDamage, et chaque troisième bonne réponse de
// suite ajoute le bonus d'attaque spéciale. Mauvaise réponse : le
// boss attaque avec enemyDamage, réduit par la Défense. Comme les
// dégâts ne tombent que sur les mauvaises réponses, la question
// « ce sprite peut il battre ce boss » se juge à une précision
// réaliste : simulateBattle joue un motif répété de 70 pour cent
// de bonnes réponses (14 manches sur 20, réparties également) avec
// les vraies règles de série et d'attaque spéciale. La table des
// boss est réglée pour qu'à 70 pour cent :
//   Le Boss 1 tombe devant n'importe quel sprite Commun.
//   Le Boss 5 survit au meilleur Commun mais tombe devant un Rare moyen.
//   Le Boss 7 survit à un Rare moyen mais tombe devant un Épique.
//   Le Boss 10 demande un Épique solide ou un Légendaire.
// Après le Boss 10, le boss final revient avec une progression
// douce : ses PV grandissent de 7 pour cent par victoire et son
// attaque de 4 par victoire.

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

/// Table de base des boss, niveaux 1 à 10 : (PV, attaque).
const List<(int, int)> bossTable = [
  (60, 12),
  (95, 16),
  (135, 22),
  (175, 28),
  (230, 38),
  (290, 46),
  (360, 54),
  (440, 62),
  (530, 70),
  (600, 74),
];

/// Le boss affronté après [wins] victoires. Le niveau 10 revient
/// avec une progression douce pour que les combats ne finissent
/// jamais.
BossDef bossForWins(int wins) {
  final tier = wins + 1;
  if (tier <= bossTable.length) {
    final (hp, atk) = bossTable[tier - 1];
    return BossDef(
      tier: tier,
      name: bossSprites[tier - 1].name,
      maxHp: hp,
      attack: atk,
      sprite: bossSprites[tier - 1],
    );
  }
  final extra = tier - bossTable.length;
  final (baseHp, baseAtk) = bossTable.last;
  return BossDef(
    tier: tier,
    name: bossSprites.last.name,
    maxHp: (baseHp * pow(1.07, extra)).round(),
    attack: baseAtk + 4 * extra,
    sprite: bossSprites.last,
  );
}

/// Ce qui s'est passé dans une manche, pour l'écran de combat.
class BattleEvent {
  final bool playerAttacked;
  final int damage;
  final bool signatureFired;
  final bool battleOver;
  final bool playerWon;

  const BattleEvent({
    required this.playerAttacked,
    required this.damage,
    required this.signatureFired,
    required this.battleOver,
    required this.playerWon,
  });
}

/// L'état vivant d'un combat de boss.
class BattleState {
  final SpriteDef sprite;
  final BossDef boss;

  int playerHp;
  int enemyHp;
  int correctStreak = 0;
  int rounds = 0;
  bool over = false;
  bool won = false;

  BattleState({required this.sprite, required this.boss})
      : playerHp = playerMaxHp(sprite.pv),
        enemyHp = boss.maxHp;

  int get playerHpMax => playerMaxHp(sprite.pv);

  /// Applique une question répondue. Les bonnes réponses attaquent,
  /// avec l'attaque spéciale à chaque troisième bonne réponse de
  /// suite. Les mauvaises réponses laissent le boss attaquer.
  BattleEvent answer(bool correct) {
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
    final damage = enemyDamage(boss.attack, sprite.defense);
    playerHp = max(0, playerHp - damage);
    if (playerHp == 0) {
      over = true;
      won = false;
    }
    return BattleEvent(
      playerAttacked: false,
      damage: damage,
      signatureFired: false,
      battleOver: over,
      playerWon: won,
    );
  }
}

/// Joue un combat complet à une précision fixe et dit si le sprite
/// gagne. Les bonnes réponses sont réparties également, donc les
/// séries et les attaques spéciales se comportent comme en vrai jeu
/// à cette précision. [correctPer20] 14 veut dire 70 pour cent.
bool simulateBattle(
  SpriteDef sprite,
  BossDef boss, {
  int correctPer20 = 14,
  int maxRounds = 400,
}) {
  final state = BattleState(sprite: sprite, boss: boss);
  for (var round = 1; round <= maxRounds; round++) {
    final correct =
        (round * correctPer20) ~/ 20 > ((round - 1) * correctPer20) ~/ 20;
    state.answer(correct);
    if (state.over) return state.won;
  }
  return false;
}
