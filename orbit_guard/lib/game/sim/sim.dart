/// The whole game simulation in plain Dart: no rendering, no Flutter widgets.
///
/// World units: the planet sits at the origin and the screen's shorter side
/// spans [Sim.worldShortSide] units. The renderer reads the public state; the
/// game layer drains [events] each frame for sound, haptics and effects.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../../core/upgrades.dart';
import 'enemy.dart';
import 'wave_table.dart';

enum SimEventType {
  shoot,
  hit,
  deflect,
  kill,
  split,
  planetHit,
  cometWarn,
  cometLaunch,
  waveStart,
  waveClear,
  bossSpawn,
  bossKill,
  bossDrop,
  shockwave,
  overrun,
  reverse,
  revive,
}

class SimEvent {
  const SimEvent(this.type, {this.pos = Offset.zero, this.value = 0, this.enemy, this.flag = false});
  final SimEventType type;
  final Offset pos;
  final double value;
  final EnemyType? enemy;
  final bool flag;
}

class Bullet {
  Bullet(this.pos, this.vel, this.pierceLeft);
  Offset pos;
  final Offset vel;
  int pierceLeft;
  final Set<Enemy> hit = {};
  bool dead = false;
}

class Shockwave {
  Shockwave(this.id, this.radius, this.maxRadius);
  final int id;
  double radius;
  final double maxRadius;
  bool get done => radius >= maxRadius;
}

enum RunPhase { breather, wave, overrun }

class Sim {
  Sim({required this.config, int? seed})
      : rng = math.Random(seed),
        hp = config.planetMaxHp {
    phaseTimer = 1.6;
  }

  static const worldShortSide = 1000.0;
  static const planetRadius = 108.0;
  static const orbitRadius = 205.0;
  static const satelliteRadius = 18.0;
  static const bulletSpeed = 1150.0;
  static const bulletRadius = 7.0;
  static const breatherTime = 3.0;
  static const maxPerfectBonus = 5;
  static const _step = 1 / 120;

  final RunConfig config;
  final math.Random rng;

  // Viewport, in world units from the centre.
  double halfW = 500;
  double halfH = 900;

  // Orbit state.
  double theta = -math.pi / 2;
  int dir = 1;
  bool holding = false;
  double holdTime = 0;
  double energy = 1;
  bool boosting = false;

  // Planet.
  double hp;
  double get hpFraction => (hp / config.planetMaxHp).clamp(0.0, 1.0);

  // Waves.
  int wave = 0;
  RunPhase phase = RunPhase.breather;
  double phaseTimer = 0;
  WavePlan? plan;
  int queueIndex = 0;
  double spawnTimer = 0;
  bool damagedThisWave = false;
  int perfectBonus = 0;
  int perfectWaves = 0;

  double get multiplier => config.coinMult + perfectBonus;

  // Results.
  int runCoins = 0;

  /// Top 10 points: like [runCoins], but without the Coin multiplier upgrade.
  int score = 0;
  int kills = 0;
  bool reviveUsed = false;
  double time = 0;

  // Weapons.
  double fireTimer = 0.2;
  double shockTimer = 0;
  int _shockIds = 0;

  final List<Enemy> enemies = [];
  final List<Bullet> bullets = [];
  final List<Shockwave> shocks = [];
  final List<SimEvent> events = [];
  final List<Enemy> _pending = [];

  double _acc = 0;

  bool get isOver => phase == RunPhase.overrun;

  Enemy? get boss {
    for (final e in enemies) {
      if (e.type == EnemyType.boss && !e.dead) return e;
    }
    return null;
  }

  /// Angles of every satellite.
  Iterable<double> get satelliteAngles sync* {
    final n = config.satellites;
    for (var i = 0; i < n; i++) {
      yield theta + i * 2 * math.pi / n;
    }
  }

  static Offset polar(double r, double a) => Offset(math.cos(a) * r, math.sin(a) * r);

  void setViewport(double halfWidth, double halfHeight) {
    halfW = halfWidth;
    halfH = halfHeight;
  }

  // ---------------------------------------------------------------- input

  void pressDown() {
    if (isOver) return;
    dir = -dir;
    holding = true;
    holdTime = 0;
    events.add(SimEvent(SimEventType.reverse, pos: polar(orbitRadius, theta)));
  }

  void pressUp() {
    holding = false;
    holdTime = 0;
  }

  // ---------------------------------------------------------------- update

  void update(double dt) {
    _acc += math.min(dt, 0.1);
    var steps = 0;
    while (_acc >= _step && steps < 12) {
      _tick(_step);
      _acc -= _step;
      steps++;
    }
    if (steps == 12) _acc = 0;
  }

  void _tick(double dt) {
    if (isOver) return;
    time += dt;
    _updateOrbit(dt);
    _updatePhase(dt);
    _updateWeapons(dt);
    _updateBullets(dt);
    _updateEnemies(dt);
    _updateShocks(dt);
    if (_pending.isNotEmpty) {
      enemies.addAll(_pending);
      _pending.clear();
    }
    if (config.regen > 0 && hp < config.planetMaxHp) {
      hp = math.min(config.planetMaxHp, hp + config.regen * dt);
    }
    enemies.removeWhere((e) => e.dead);
    bullets.removeWhere((b) => b.dead);
    shocks.removeWhere((s) => s.done);
  }

  void _updateOrbit(double dt) {
    if (holding) holdTime += dt;
    boosting = config.boostUnlocked && holding && holdTime > 0.18 && energy > 0;
    if (boosting) {
      energy = math.max(0, energy - 0.5 * dt);
    } else if (config.boostUnlocked) {
      energy = math.min(1, energy + config.boostRecharge * dt);
    }
    final speed = config.orbitSpeed * (boosting ? 2.2 : 1);
    theta = (theta + dir * speed * dt) % (2 * math.pi);
  }

  void _updatePhase(double dt) {
    switch (phase) {
      case RunPhase.breather:
        phaseTimer -= dt;
        if (phaseTimer <= 0) _startWave();
      case RunPhase.wave:
        final p = plan!;
        if (queueIndex < p.queue.length) {
          spawnTimer -= dt;
          if (spawnTimer <= 0) {
            _spawn(p.queue[queueIndex++], p);
            spawnTimer = p.spawnInterval * (0.65 + rng.nextDouble() * 0.7);
          }
        } else if (enemies.every((e) => e.dead)) {
          _clearWave();
        }
      case RunPhase.overrun:
        break;
    }
  }

  void _startWave() {
    wave++;
    plan = planWave(wave, rng);
    queueIndex = 0;
    spawnTimer = 0.3;
    damagedThisWave = false;
    phase = RunPhase.wave;
    events.add(SimEvent(SimEventType.waveStart, value: wave.toDouble(), flag: plan!.isBoss));
  }

  void _clearWave() {
    final perfect = !damagedThisWave;
    if (perfect) {
      perfectWaves++;
      perfectBonus = math.min(maxPerfectBonus, perfectBonus + 1);
    } else {
      perfectBonus = 0;
    }
    phase = RunPhase.breather;
    phaseTimer = breatherTime;
    events.add(SimEvent(SimEventType.waveClear, value: wave.toDouble(), flag: perfect));
  }

  /// A point just outside the visible area at angle [a].
  Offset edgePoint(double a, [double margin = 70]) {
    final c = math.cos(a), s = math.sin(a);
    final hw = halfW + margin, hh = halfH + margin;
    final tx = c.abs() < 1e-6 ? double.infinity : hw / c.abs();
    final ty = s.abs() < 1e-6 ? double.infinity : hh / s.abs();
    final t = math.min(tx, ty);
    return Offset(c * t, s * t);
  }

  Enemy _make(EnemyType type, Offset pos, WavePlan p, {double speedJitter = 0.1}) {
    final st = enemyStats[type]!;
    final speed = st.speed * p.speedScale * (1 - speedJitter + rng.nextDouble() * 2 * speedJitter);
    final toCentre = -pos / pos.distance;
    final e = Enemy(
      type: type,
      pos: pos,
      vel: toCentre * speed,
      hp: st.hp * p.hpScale,
      radius: st.radius,
      speed: speed,
      seed: rng.nextDouble(),
    );
    e.rotation = rng.nextDouble() * math.pi * 2;
    return e;
  }

  void _spawn(EnemyType type, WavePlan p) {
    final a = rng.nextDouble() * math.pi * 2;
    final pos = edgePoint(a, type == EnemyType.boss ? 110 : 70);
    final e = _make(type, pos, p);
    switch (type) {
      case EnemyType.saucer:
        e.spin = rng.nextBool() ? 1 : -1;
      case EnemyType.comet:
        e.warn = cometWarnTime;
        events.add(SimEvent(SimEventType.cometWarn, pos: pos));
      case EnemyType.drone:
        e.shieldAngle = math.atan2(-pos.dy, -pos.dx);
      case EnemyType.boss:
        e.orbitRadius = (math.min(halfW, halfH) * 0.78).clamp(330.0, 520.0);
        e.spin = rng.nextBool() ? 1 : -1;
        e.dropTimer = 1.5;
        events.add(SimEvent(SimEventType.bossSpawn, pos: pos));
      default:
        break;
    }
    enemies.add(e);
  }

  void _updateWeapons(double dt) {
    if (phase == RunPhase.overrun) return;
    fireTimer -= dt;
    if (fireTimer <= 0) {
      fireTimer += 1 / config.fireRate;
      for (final a in satelliteAngles) {
        final d = polar(1, a);
        bullets.add(Bullet(d * (orbitRadius + satelliteRadius), d * bulletSpeed, config.pierce));
      }
      events.add(SimEvent(SimEventType.shoot, pos: polar(orbitRadius, theta)));
    }
    if (config.shockInterval > 0) {
      shockTimer += dt;
      if (shockTimer >= config.shockInterval) {
        shockTimer = 0;
        triggerShockwave();
      }
    }
  }

  void triggerShockwave() {
    final maxR = math.sqrt(halfW * halfW + halfH * halfH) + 80;
    shocks.add(Shockwave(_shockIds++, planetRadius, maxR));
    events.add(const SimEvent(SimEventType.shockwave));
  }

  double get shockProgress =>
      config.shockInterval > 0 ? (shockTimer / config.shockInterval).clamp(0.0, 1.0) : 0;

  void _updateBullets(double dt) {
    final limX = halfW + 90, limY = halfH + 90;
    for (final b in bullets) {
      b.pos += b.vel * dt;
      if (b.pos.dx.abs() > limX || b.pos.dy.abs() > limY) {
        b.dead = true;
        continue;
      }
      for (final e in enemies) {
        if (!e.active || b.hit.contains(e)) continue;
        final rr = e.radius + bulletRadius;
        if ((e.pos - b.pos).distanceSquared > rr * rr) continue;
        b.hit.add(e);
        if (e.type == EnemyType.drone) {
          final incoming = math.atan2(b.pos.dy - e.pos.dy, b.pos.dx - e.pos.dx);
          if (shieldBlocks(e.shieldAngle, incoming)) {
            b.dead = true;
            events.add(SimEvent(SimEventType.deflect, pos: b.pos));
            break;
          }
        }
        _damage(e, config.damage, b.pos);
        if (b.pierceLeft > 0) {
          b.pierceLeft--;
        } else {
          b.dead = true;
          break;
        }
      }
    }
  }

  void _damage(Enemy e, double amount, Offset at, {bool award = true}) {
    if (e.dead) return;
    e.hp -= amount;
    e.flash = 0.07;
    if (e.hp <= 0) {
      _kill(e, award: award);
    } else {
      events.add(SimEvent(SimEventType.hit, pos: at, enemy: e.type));
    }
  }

  int coinValue(EnemyType t) => _killValue(t, multiplier);

  int scoreValue(EnemyType t) => _killValue(t, 1.0 + perfectBonus);

  int _killValue(EnemyType t, double mult) {
    final base = enemyStats[t]!.coins * (1 + 0.06 * (wave - 1));
    return math.max(1, (base * mult).round());
  }

  void _kill(Enemy e, {bool award = true}) {
    e.dead = true;
    var coins = 0;
    if (award) {
      kills++;
      coins = coinValue(e.type);
      runCoins += coins;
      score += scoreValue(e.type);
    }
    events.add(SimEvent(
      e.type == EnemyType.boss ? SimEventType.bossKill : SimEventType.kill,
      pos: e.pos,
      value: coins.toDouble(),
      enemy: e.type,
    ));
    if (award && e.type == EnemyType.bigRock && plan != null) {
      // Two rocks, offset sideways, both still heading for the planet.
      final toCentre = -e.pos / e.distance;
      final side = Offset(-toCentre.dy, toCentre.dx);
      for (final s in const [-1.0, 1.0]) {
        final child = _make(EnemyType.rock, e.pos + side * (e.radius * 0.7 * s), plan!, speedJitter: 0);
        final dir = -child.pos / child.distance;
        child.vel = dir * child.speed * 1.1;
        _pending.add(child);
      }
      events.add(SimEvent(SimEventType.split, pos: e.pos));
    }
  }

  void _updateEnemies(double dt) {
    for (final e in enemies) {
      if (e.dead) continue;
      e.age += dt;
      if (e.flash > 0) e.flash -= dt;
      switch (e.type) {
        case EnemyType.rock:
        case EnemyType.bigRock:
          e.pos += e.vel * dt;
          e.rotation += (e.seed - 0.5) * 2.4 * dt;
        case EnemyType.saucer:
          final r = math.max(0.0, e.distance - e.speed * 0.72 * dt);
          final a = e.angle + e.spin * (e.speed * 0.95 / math.max(r, 90)) * dt;
          final next = polar(r, a);
          e.vel = (next - e.pos) / dt;
          e.pos = next;
        case EnemyType.comet:
          if (e.warn > 0) {
            e.warn -= dt;
            if (e.warn <= 0) events.add(SimEvent(SimEventType.cometLaunch, pos: e.pos));
          } else {
            e.pos += e.vel * dt;
          }
        case EnemyType.drone:
          e.pos += e.vel * dt;
          _aimShield(e, dt);
        case EnemyType.boss:
          _updateBoss(e, dt);
      }
      if (e.active && (e.pos.dx.abs() > halfW + 400 || e.pos.dy.abs() > halfH + 400)) {
        e.dead = true; // drifted out of play: never block the wave
        continue;
      }
      if (e.type != EnemyType.boss && e.active) {
        final hitR = planetRadius + e.radius * 0.6;
        if (e.pos.distanceSquared < hitR * hitR) _hitPlanet(e);
      }
    }
  }

  void _aimShield(Enemy e, double dt) {
    // The shield turns toward the nearest satellite, but slowly: orbiting
    // past the drone gets you a shot at its unprotected back.
    Offset? nearest;
    var best = double.infinity;
    for (final a in satelliteAngles) {
      final p = polar(orbitRadius, a);
      final d = (p - e.pos).distanceSquared;
      if (d < best) {
        best = d;
        nearest = p;
      }
    }
    final target = math.atan2(nearest!.dy - e.pos.dy, nearest.dx - e.pos.dx);
    final diff = angleDiff(target, e.shieldAngle);
    const turn = 1.25;
    e.shieldAngle += diff.clamp(-turn * dt, turn * dt);
  }

  void _updateBoss(Enemy e, double dt) {
    if (!e.bossArrived) {
      e.pos += e.vel * dt;
      if (e.distance <= e.orbitRadius) {
        e.bossArrived = true;
        e.orbitAngle = e.angle;
      }
    } else {
      e.orbitAngle += e.spin * 0.3 * dt;
      e.pos = polar(e.orbitRadius, e.orbitAngle);
      e.dropTimer -= dt;
      if (e.dropTimer <= 0 && plan != null) {
        e.dropTimer = math.max(1.4, 2.8 - 0.05 * wave);
        final s = _make(EnemyType.saucer, e.pos, plan!);
        s.spin = -e.spin;
        _pending.add(s);
        events.add(SimEvent(SimEventType.bossDrop, pos: e.pos));
      }
    }
    e.rotation += dt * 0.8;
  }

  void _hitPlanet(Enemy e) {
    e.dead = true;
    final dmg = enemyStats[e.type]!.planetDamage;
    hp -= dmg;
    damagedThisWave = true;
    events.add(SimEvent(SimEventType.planetHit, pos: e.pos, value: dmg, enemy: e.type));
    if (hp <= 0) {
      hp = 0;
      phase = RunPhase.overrun;
      holding = false;
      boosting = false;
      events.add(const SimEvent(SimEventType.overrun));
    }
  }

  void _updateShocks(double dt) {
    for (final s in shocks) {
      s.radius += 1100 * dt;
      for (final e in enemies) {
        if (!e.active || e.lastShock == s.id) continue;
        if ((e.distance - s.radius).abs() < e.radius + 24) {
          e.lastShock = s.id;
          final dmg = e.type == EnemyType.boss ? e.maxHp * 0.08 : math.max(3.0, e.maxHp * 0.6);
          if (e.type != EnemyType.boss && e.type != EnemyType.comet) {
            e.pos += e.pos / e.distance * 60;
          }
          _damage(e, dmg, e.pos);
        }
      }
    }
  }

  // ---------------------------------------------------------------- revive

  /// The "Emergency shield": full HP, clears nearby enemies, keeps playing.
  void revive() {
    if (!isOver || reviveUsed) return;
    reviveUsed = true;
    hp = config.planetMaxHp;
    for (final e in enemies) {
      if (e.type != EnemyType.boss && e.distance < 560) _kill(e, award: false);
    }
    enemies.removeWhere((e) => e.dead);
    damagedThisWave = true;
    final p = plan;
    phase = p != null && (queueIndex < p.queue.length || enemies.isNotEmpty)
        ? RunPhase.wave
        : RunPhase.breather;
    if (phase == RunPhase.breather) phaseTimer = breatherTime;
    triggerShockwave();
    events.add(const SimEvent(SimEventType.revive));
  }
}
