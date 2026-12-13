import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/game/sim/enemy.dart';
import 'package:orbit_guard/game/sim/sim.dart';
import 'package:orbit_guard/game/sim/wave_table.dart';

Sim newSim([RunConfig config = RunConfig.base]) => Sim(config: config, seed: 1)..setViewport(500, 900);

void runFor(Sim sim, double seconds) {
  for (var t = 0.0; t < seconds; t += 1 / 60) {
    sim.update(1 / 60);
  }
}

void main() {
  group('orbit', () {
    test('satellite angle advances by dir * speed * dt', () {
      final sim = newSim();
      final start = sim.theta;
      runFor(sim, 1.0);
      final moved = angleDiff(sim.theta, start);
      expect(moved, closeTo(RunConfig.base.orbitSpeed, 0.05));
    });

    test('tap reverses direction', () {
      final sim = newSim();
      expect(sim.dir, 1);
      sim.pressDown();
      sim.pressUp();
      expect(sim.dir, -1);
      final start = sim.theta;
      runFor(sim, 0.5);
      expect(angleDiff(sim.theta, start), lessThan(0));
    });

    test('satellites are evenly spaced', () {
      final sim = newSim(RunConfig.fromLevels({UpgradeId.satellites: 2}));
      final a = sim.satelliteAngles.toList();
      expect(a, hasLength(3));
      expect(angleDiff(a[1], a[0]).abs(), closeTo(2 * math.pi / 3, 1e-9));
    });

    test('boost needs the upgrade and drains energy while held', () {
      final plain = newSim();
      plain.pressDown();
      runFor(plain, 0.5);
      expect(plain.boosting, isFalse);

      final sim = newSim(RunConfig.fromLevels({UpgradeId.boost: 1}));
      sim.pressDown();
      runFor(sim, 0.6);
      expect(sim.boosting, isTrue);
      expect(sim.energy, lessThan(1));
      sim.pressUp();
      runFor(sim, 0.1);
      expect(sim.boosting, isFalse);
    });
  });

  group('geometry', () {
    test('angleDiff wraps', () {
      expect(angleDiff(0.1, 2 * math.pi - 0.1), closeTo(0.2, 1e-9));
      expect(angleDiff(-3, 3), closeTo(2 * math.pi - 6, 1e-9));
    });

    test('shield blocks only the front arc', () {
      expect(shieldBlocks(0, 0), isTrue);
      expect(shieldBlocks(0, 1.0), isTrue); // 57° inside 70°
      expect(shieldBlocks(0, math.pi), isFalse); // from behind
      expect(shieldBlocks(0, math.pi / 2), isFalse); // 90°
    });

    test('edgePoint lands just outside the viewport', () {
      final sim = newSim();
      final p = sim.edgePoint(0, 70);
      expect(p.dx, closeTo(570, 1e-6));
      expect(p.dy, closeTo(0, 1e-6));
      final q = sim.edgePoint(math.pi / 2, 70);
      expect(q.dy, closeTo(970, 1e-6));
    });
  });

  group('combat', () {
    test('a bullet destroys a rock in its path and pays coins', () {
      final sim = newSim();
      runFor(sim, 1.7); // wave 1 starts
      sim.enemies.clear();
      final rock = Enemy(
        type: EnemyType.rock,
        pos: Sim.polar(400, 0),
        vel: Offset.zero,
        hp: 1,
        radius: 26,
        speed: 0,
        seed: 0.5,
      );
      sim.enemies.add(rock);
      sim.dir = 1;
      // Fire straight at it: freeze the orbit by pointing at the rock each tick.
      for (var i = 0; i < 120 && !rock.dead; i++) {
        sim.theta = 0;
        sim.update(1 / 60);
      }
      expect(rock.dead, isTrue);
      expect(sim.kills, 1);
      expect(sim.runCoins, greaterThan(0));
    });

    test('drone shield deflects frontal shots', () {
      final sim = newSim();
      runFor(sim, 1.7);
      sim.enemies.clear();
      final drone = Enemy(
        type: EnemyType.drone,
        pos: Sim.polar(420, 0),
        vel: Offset.zero,
        hp: 100,
        radius: 30,
        speed: 0,
        seed: 0.5,
      );
      sim.enemies.add(drone);
      var deflected = false;
      for (var i = 0; i < 60; i++) {
        sim.theta = 0;
        // Shield always facing the planet side, where shots come from.
        drone.shieldAngle = math.atan2(-drone.pos.dy, -drone.pos.dx);
        sim.update(1 / 60);
        if (sim.events.any((e) => e.type == SimEventType.deflect)) deflected = true;
        sim.events.clear();
      }
      expect(deflected, isTrue);
      expect(drone.hp, 100);
    });

    test('big rock splits into two rocks', () {
      final sim = newSim(RunConfig.fromLevels({UpgradeId.damage: 12}));
      runFor(sim, 1.7);
      sim.enemies.clear();
      sim.queueIndex = sim.plan!.queue.length;
      final big = Enemy(
        type: EnemyType.bigRock,
        pos: Sim.polar(420, 0),
        vel: Offset.zero,
        hp: 1,
        radius: 44,
        speed: 0,
        seed: 0.2,
      );
      sim.enemies.add(big);
      for (var i = 0; i < 60 && !big.dead; i++) {
        sim.theta = 0;
        sim.update(1 / 60);
      }
      expect(big.dead, isTrue);
      sim.update(1 / 60);
      expect(sim.enemies.where((e) => e.type == EnemyType.rock).length, 2);
    });

    test('enemies reaching the planet damage it and end the run at 0 HP', () {
      final sim = newSim();
      runFor(sim, 1.7);
      sim.enemies.clear();
      for (var i = 0; i < 12; i++) {
        final e = Enemy(
          type: EnemyType.rock,
          pos: const Offset(0, 0.5),
          vel: Offset.zero,
          hp: 999,
          radius: 26,
          speed: 0,
          seed: 0,
        );
        sim.enemies.add(e);
      }
      sim.update(1 / 60);
      expect(sim.isOver, isTrue);
      expect(sim.hp, 0);
      expect(sim.damagedThisWave, isTrue);
    });

    test('revive restores HP once', () {
      final sim = newSim();
      runFor(sim, 1.7);
      sim.hp = 0.5;
      sim.enemies.add(Enemy(type: EnemyType.rock, pos: const Offset(0, 1), vel: Offset.zero, hp: 9, radius: 26, speed: 0, seed: 0));
      sim.update(1 / 60);
      expect(sim.isOver, isTrue);
      sim.revive();
      expect(sim.isOver, isFalse);
      expect(sim.hp, sim.config.planetMaxHp);
      expect(sim.reviveUsed, isTrue);
    });
  });

  group('waves and economy', () {
    test('perfect wave adds +1 to the multiplier; damage resets it', () {
      final sim = newSim();
      runFor(sim, 1.7);
      expect(sim.wave, 1);
      sim.queueIndex = sim.plan!.queue.length;
      sim.enemies.clear();
      sim.update(1 / 60);
      expect(sim.multiplier, RunConfig.base.coinMult + 1);
      expect(sim.phase, RunPhase.breather);

      runFor(sim, Sim.breatherTime + 0.1);
      expect(sim.wave, 2);
      sim.damagedThisWave = true;
      sim.queueIndex = sim.plan!.queue.length;
      sim.enemies.clear();
      sim.update(1 / 60);
      expect(sim.multiplier, RunConfig.base.coinMult);
    });

    test('every 5th wave is a boss wave that starts with the boss', () {
      expect(isBossWave(5), isTrue);
      expect(isBossWave(4), isFalse);
      final plan = planWave(10, math.Random(3));
      expect(plan.isBoss, isTrue);
      expect(plan.queue.first, EnemyType.boss);
    });

    test('waves grow and unlock enemy types', () {
      expect(enemyCountFor(10), greaterThan(enemyCountFor(1)));
      expect(weightsFor(1).keys, [EnemyType.rock]);
      expect(weightsFor(6).keys, containsAll(EnemyType.values.where((t) => t != EnemyType.boss)));
      expect(hpScaleFor(20), greaterThan(hpScaleFor(2)));
    });

    test('a passive run on base stats is eventually overrun', () {
      final sim = newSim();
      runFor(sim, 400);
      expect(sim.isOver, isTrue);
      expect(sim.wave, greaterThanOrEqualTo(1));
    });

    test('shockwave fires on its interval', () {
      final sim = newSim(RunConfig.fromLevels({UpgradeId.shockwave: 1}));
      var fired = 0;
      for (var t = 0.0; t < 21; t += 1 / 60) {
        sim.update(1 / 60);
        fired += sim.events.where((e) => e.type == SimEventType.shockwave).length;
        sim.events.clear();
      }
      expect(fired, 1);
    });
  });
}
