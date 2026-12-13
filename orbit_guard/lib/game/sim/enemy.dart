import 'dart:math' as math;
import 'dart:ui';

enum EnemyType { rock, bigRock, saucer, comet, drone, boss }

/// Static stats per enemy type, before wave scaling.
class EnemyStats {
  const EnemyStats({
    required this.radius,
    required this.hp,
    required this.speed,
    required this.planetDamage,
    required this.coins,
  });
  final double radius;
  final double hp;
  final double speed;
  final double planetDamage;
  final int coins;
}

const enemyStats = <EnemyType, EnemyStats>{
  EnemyType.rock: EnemyStats(radius: 31, hp: 1, speed: 85, planetDamage: 1, coins: 2),
  EnemyType.bigRock: EnemyStats(radius: 52, hp: 4, speed: 58, planetDamage: 2, coins: 5),
  EnemyType.saucer: EnemyStats(radius: 31, hp: 2, speed: 60, planetDamage: 1, coins: 4),
  EnemyType.comet: EnemyStats(radius: 20, hp: 1.5, speed: 560, planetDamage: 3, coins: 7),
  EnemyType.drone: EnemyStats(radius: 33, hp: 3, speed: 66, planetDamage: 2, coins: 7),
  EnemyType.boss: EnemyStats(radius: 70, hp: 45, speed: 70, planetDamage: 5, coins: 120),
};

/// Seconds a comet's warning line shows before it launches.
const cometWarnTime = 1.0;

/// Half-width of a shield drone's protected arc, radians.
const droneShieldHalfArc = 70 * math.pi / 180;

class Enemy {
  Enemy({
    required this.type,
    required this.pos,
    required this.vel,
    required this.hp,
    required this.radius,
    required this.speed,
    required this.seed,
  }) : maxHp = hp;

  final EnemyType type;
  Offset pos;
  Offset vel;
  double hp;
  final double maxHp;
  final double radius;
  final double speed;

  /// Random per-enemy value for visual variety (shape, spin).
  final double seed;

  bool dead = false;

  /// Time alive, seconds.
  double age = 0;

  /// Seconds left of the white hit flash.
  double flash = 0;

  // Saucer spiral: angular direction (+1/-1).
  double spin = 1;

  // Comet: remaining warning time; it can't move or be hit until it is 0.
  double warn = 0;

  // Drone: world angle its shield faces.
  double shieldAngle = 0;

  // Boss: polar position and drop timer.
  double orbitAngle = 0;
  double orbitRadius = 0;
  double dropTimer = 0;
  bool bossArrived = false;

  // Visual rotation, radians.
  double rotation = 0;

  /// The shockwave id that last hit this enemy, so one wave hits once.
  int lastShock = -1;

  bool get active => !dead && warn <= 0;

  double get distance => pos.distance;
  double get angle => math.atan2(pos.dy, pos.dx);
}

/// Smallest signed difference between two angles, in (-pi, pi].
double angleDiff(double a, double b) {
  var d = (a - b) % (2 * math.pi);
  if (d > math.pi) d -= 2 * math.pi;
  if (d <= -math.pi) d += 2 * math.pi;
  return d;
}

/// True when a bullet arriving from direction [incomingAngle] (the angle from
/// the drone to the bullet) is blocked by a shield facing [shieldAngle].
bool shieldBlocks(double shieldAngle, double incomingAngle) =>
    angleDiff(incomingAngle, shieldAngle).abs() < droneShieldHalfArc;
