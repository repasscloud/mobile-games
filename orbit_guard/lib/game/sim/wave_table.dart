import 'dart:math' as math;

import 'enemy.dart';

/// Difficulty curves and wave composition. Pure functions of the wave number.
class WavePlan {
  WavePlan({
    required this.wave,
    required this.queue,
    required this.spawnInterval,
    required this.hpScale,
    required this.speedScale,
    required this.isBoss,
  });

  final int wave;

  /// Enemies to spawn, in order.
  final List<EnemyType> queue;
  final double spawnInterval;
  final double hpScale;
  final double speedScale;
  final bool isBoss;
}

bool isBossWave(int wave) => wave % 5 == 0;

double hpScaleFor(int wave) {
  final w = (wave - 1).toDouble();
  return 1 + 0.16 * w + 0.035 * w * w;
}

/// Waves 1-4 ease in from 78% speed; then speed creeps up to a cap.
double speedScaleFor(int wave) =>
    wave <= 4 ? 0.78 + 0.0733 * (wave - 1) : math.min(1.7, 1 + 0.035 * (wave - 4));

double spawnIntervalFor(int wave) => math.max(0.32, 1.55 - 0.07 * (wave - 1));

int enemyCountFor(int wave) => 5 + 3 * wave;

/// Relative spawn weights for [wave]. Types appear as the waves go on.
Map<EnemyType, double> weightsFor(int wave) => {
      EnemyType.rock: 10,
      if (wave >= 2) EnemyType.bigRock: 2.5 + 0.3 * wave,
      if (wave >= 3) EnemyType.saucer: 2.5 + 0.35 * wave,
      if (wave >= 4) EnemyType.comet: 1.2 + 0.15 * wave,
      if (wave >= 6) EnemyType.drone: 1.8 + 0.25 * wave,
    };

WavePlan planWave(int wave, math.Random rng) {
  final boss = isBossWave(wave);
  final count = boss ? (enemyCountFor(wave) * 0.45).round() : enemyCountFor(wave);
  final weights = weightsFor(wave);
  final total = weights.values.fold<double>(0, (a, b) => a + b);
  final queue = <EnemyType>[];
  if (boss) queue.add(EnemyType.boss);
  for (var i = 0; i < count; i++) {
    var r = rng.nextDouble() * total;
    var pick = EnemyType.rock;
    for (final e in weights.entries) {
      r -= e.value;
      if (r <= 0) {
        pick = e.key;
        break;
      }
    }
    queue.add(pick);
  }
  // Ease in: the first enemies of a wave are always plain rocks.
  final easeIn = boss ? 1 : math.min(2, queue.length);
  for (var i = boss ? 1 : 0; i < easeIn + (boss ? 1 : 0) && i < queue.length; i++) {
    queue[i] = EnemyType.rock;
  }
  return WavePlan(
    wave: wave,
    queue: queue,
    spawnInterval: spawnIntervalFor(wave) * (boss ? 1.6 : 1),
    hpScale: hpScaleFor(wave),
    speedScale: speedScaleFor(wave),
    isBoss: boss,
  );
}
