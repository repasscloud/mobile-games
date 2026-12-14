/// The Flame game: runs the [Sim], turns its events into effects, sound and
/// haptics, and renders everything with [WorldPainter].
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';

import '../core/audio.dart';
import '../core/services.dart';
import '../core/showcase.dart';
import '../core/skins.dart';
import '../core/upgrades.dart';
import 'render/fx.dart';
import 'render/painter.dart';
import 'sim/autopilot.dart';
import 'sim/enemy.dart';
import 'sim/sim.dart';

/// What the Flutter HUD shows. Updated by the game, only when values change.
class HudModel extends ChangeNotifier {
  int coins = 0;
  double multiplier = 1;
  int wave = 0;
  double hp = 1;
  double energy = 1;
  bool boostUnlocked = false;
  bool bossActive = false;
  double bossHp = 0;
  String banner = '';
  String subBanner = '';
  int bannerId = 0;
  int taps = 0;

  void set({
    required int coins,
    required double multiplier,
    required int wave,
    required double hp,
    required double energy,
    required bool bossActive,
    required double bossHp,
  }) {
    // Round continuous values so the HUD rebuilds rarely.
    final h = (hp * 100).roundToDouble() / 100;
    final en = (energy * 50).roundToDouble() / 50;
    final bh = (bossHp * 100).roundToDouble() / 100;
    if (coins == this.coins &&
        multiplier == this.multiplier &&
        wave == this.wave &&
        h == this.hp &&
        en == this.energy &&
        bossActive == this.bossActive &&
        bh == this.bossHp) {
      return;
    }
    this.coins = coins;
    this.multiplier = multiplier;
    this.wave = wave;
    this.hp = h;
    this.energy = en;
    this.bossActive = bossActive;
    this.bossHp = bh;
    notifyListeners();
  }

  void showBanner(String text, [String sub = '']) {
    banner = text;
    subBanner = sub;
    bannerId++;
    notifyListeners();
  }

  void tapped() {
    taps++;
    if (taps <= 3) notifyListeners();
  }
}

class OrbitGame with Game {
  OrbitGame({required this.config, required this.skins, this.onOverrun, this.demo = false, int? seed})
      : sim = Sim(config: config, seed: seed) {
    hud.boostUnlocked = config.boostUnlocked;
    if (!demo) sim.wave = Showcase.startWave - 1;
  }

  final RunConfig config;

  /// Demo mode: silent autopilot that plays behind the main menu.
  final bool demo;
  Sim sim;
  final Autopilot _bot = Autopilot();
  double _demoResetTimer = 0;
  final Skins skins;
  final Fx fx = Fx();
  final WorldPainter painter = WorldPainter();
  final HudModel hud = HudModel();
  final VoidCallback? onOverrun;

  bool gamePaused = false;
  double time = 0;
  double _muzzle = 0;
  double _scale = 1;
  Size _size = Size.zero;
  /// Physical pixels per game pixel. Measured against the window rather than
  /// read from devicePixelRatio, because UiZoom lays the game out smaller
  /// than the window and scales it up.
  double get _dpr {
    final views = PlatformDispatcher.instance.views;
    if (views.isEmpty) return 1;
    final v = views.first;
    if (_size.width <= 0) return v.devicePixelRatio;
    return math.max(v.devicePixelRatio, v.physicalSize.width / _size.width);
  }

  void _play(Sfx s, {double pitchJitter = 0, double pitch = 1}) {
    if (!demo) services.audio.play(s, pitchJitter: pitchJitter, pitch: pitch);
  }

  void _haptic(HapticKind k) {
    if (!demo) services.haptic(k);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _size = Size(size.x, size.y);
    if (size.x <= 0 || size.y <= 0) return;
    _scale = math.min(size.x, size.y) / Sim.worldShortSide;
    // Behind the menu on a near-square screen (an open foldable), the title
    // and buttons take the top and bottom, so keep the orbit between them.
    if (demo && size.x <= size.y * 1.15) _scale = math.min(_scale, size.y / 1600);
    sim.setViewport(size.x / 2 / _scale, size.y / 2 / _scale);
  }

  // ---------------------------------------------------------------- input

  void pressDown() {
    if (gamePaused || sim.isOver) return;
    sim.pressDown();
    hud.tapped();
  }

  void pressUp() => sim.pressUp();

  void revive() {
    sim.revive();
  }

  // ---------------------------------------------------------------- loop

  /// Build with --dart-define=OG_PERF=true to log frame timing to the console.
  static const _perf = bool.fromEnvironment('OG_PERF');
  int _perfFrames = 0;
  double _perfTime = 0, _perfWorst = 0;

  void _perfTick(double dt) {
    _perfFrames++;
    _perfTime += dt;
    if (dt > _perfWorst) _perfWorst = dt;
    if (_perfTime >= 5) {
      debugPrint('OG_PERF fps=${(_perfFrames / _perfTime).toStringAsFixed(1)} worst=${(_perfWorst * 1000).toStringAsFixed(1)}ms '
          'enemies=${sim.enemies.length} bullets=${sim.bullets.length} particles=${fx.particles.length}');
      _perfFrames = 0;
      _perfTime = 0;
      _perfWorst = 0;
    }
  }

  @override
  void update(double frameDt) {
    if (_perf && !demo) _perfTick(frameDt);
    if (gamePaused) return;
    final dt = math.min(frameDt, 0.05);
    time += dt;
    if (demo) {
      _autopilot(dt);
    } else if (Showcase.autoplay) {
      _bot.update(sim, dt);
    }
    sim.update(dt);
    fx.update(dt);
    _muzzle = math.max(0, _muzzle - dt * 14);
    _drainEvents();
    _ambientFx();
    final boss = sim.boss;
    hud.set(
      coins: sim.runCoins,
      multiplier: sim.multiplier,
      wave: sim.wave,
      hp: sim.hpFraction,
      energy: sim.energy,
      bossActive: boss != null,
      bossHp: boss == null ? 0 : (boss.hp / boss.maxHp).clamp(0.0, 1.0),
    );
  }

  void _autopilot(double dt) {
    if (sim.isOver) {
      _demoResetTimer -= dt;
      if (_demoResetTimer <= 0) {
        final w = sim.halfW, h = sim.halfH;
        sim = Sim(config: config)..setViewport(w, h);
        fx.clear();
      }
      return;
    }
    _bot.update(sim, dt);
  }

  void _ambientFx() {
    for (final e in sim.enemies) {
      if (e.type == EnemyType.comet && e.active && fx.rng.nextDouble() < 0.8) {
        fx.trail(e.pos, -e.vel * 0.05, const Color(0xFFFFB86B), size: 7, life: 0.35);
      }
    }
    if (sim.boosting) {
      for (final a in sim.satelliteAngles) {
        fx.trail(Sim.polar(Sim.orbitRadius, a), Offset.zero, skins.satellite.color.withValues(alpha: 0.7), size: 7, life: 0.4);
      }
    }
  }

  static const _gold = Color(0xFFFFD23F);

  void _drainEvents() {
    if (sim.events.isEmpty) return;
    for (final ev in sim.events) {
      switch (ev.type) {
        case SimEventType.shoot:
          _muzzle = 1;
          _play(Sfx.shoot, pitchJitter: 0.07);
        case SimEventType.hit:
          fx.burst(ev.pos, const Color(0xFFFFFFFF), count: 5, speed: 220, size: 5, life: 0.25, sparks: true);
          _play(Sfx.hit, pitchJitter: 0.1);
        case SimEventType.deflect:
          fx.burst(ev.pos, const Color(0xFF6FF3FF), count: 7, speed: 300, size: 5, life: 0.3, sparks: true);
          fx.ring(ev.pos, const Color(0xFF6FF3FF), from: 6, to: 34, life: 0.25, width: 3);
          _play(Sfx.deflect, pitchJitter: 0.08);
        case SimEventType.kill:
          _onKill(ev);
        case SimEventType.split:
          break;
        case SimEventType.planetHit:
          fx.burst(ev.pos, const Color(0xFFFF9C5B), count: 16, speed: 260, size: 7, life: 0.5);
          fx.ring(Offset.zero, const Color(0xFFFF4D5E), from: Sim.planetRadius, to: Sim.planetRadius + 60, life: 0.4, width: 8);
          fx.planetFlash = 1;
          fx.addShake(0.45 + ev.value * 0.1);
          _play(Sfx.planetHit, pitchJitter: 0.05);
          _haptic(HapticKind.heavy);
        case SimEventType.cometWarn:
          _play(Sfx.cometWarn);
          _haptic(HapticKind.light);
        case SimEventType.cometLaunch:
          _play(Sfx.cometLaunch, pitchJitter: 0.05);
        case SimEventType.waveStart:
          final w = ev.value.toInt();
          if (ev.flag) {
            hud.showBanner('BOSS WAVE', 'Wave $w · the mothership approaches');
            _play(Sfx.bossAlarm);
            _haptic(HapticKind.medium);
          } else {
            hud.showBanner('WAVE $w');
            _play(Sfx.waveStart);
          }
        case SimEventType.waveClear:
          if (ev.flag) {
            hud.showBanner('PERFECT!', 'Multiplier x${_fmt(sim.multiplier)} next wave');
            _play(Sfx.perfect);
          } else {
            hud.showBanner('WAVE CLEAR');
            _play(Sfx.waveClear);
          }
        case SimEventType.bossSpawn:
          break;
        case SimEventType.bossKill:
          fx.burst(ev.pos, const Color(0xFFFF7AB6), count: 60, speed: 520, size: 10, life: 1.1);
          fx.burst(ev.pos, const Color(0xFFFFF27A), count: 40, speed: 380, size: 6, life: 0.8, sparks: true);
          fx.smoke(ev.pos, count: 14, size: 40);
          fx.ring(ev.pos, const Color(0xFFFFFFFF), from: 30, to: 260, life: 0.6, width: 10);
          fx.text('+${ev.value.toInt()}', ev.pos, _gold, size: 54);
          fx.addShake(1);
          fx.screenFlash = 0.7;
          fx.screenFlashColor = const Color(0xFFFFE6F2);
          _play(Sfx.bigExplode);
          _play(Sfx.coin, pitch: 0.8);
          _haptic(HapticKind.heavy);
        case SimEventType.bossDrop:
          fx.ring(ev.pos, const Color(0xFFFF7AB6), from: 20, to: 70, life: 0.3, width: 4);
        case SimEventType.shockwave:
          fx.screenFlash = 0.35;
          fx.screenFlashColor = const Color(0xFFB8FFFF);
          fx.addShake(0.3);
          _play(Sfx.shockwave);
          _haptic(HapticKind.medium);
        case SimEventType.overrun:
          fx.burst(Offset.zero, const Color(0xFFFF9C5B), count: 90, speed: 620, size: 12, life: 1.4);
          fx.burst(Offset.zero, skins.planet.ocean, count: 50, speed: 420, size: 9, life: 1.2);
          fx.smoke(Offset.zero, count: 20, size: 60);
          fx.addShake(1);
          fx.screenFlash = 0.9;
          fx.screenFlashColor = const Color(0xFFFF8A7A);
          _play(Sfx.overrun);
          _haptic(HapticKind.heavy);
          if (demo) _demoResetTimer = 2.5;
          onOverrun?.call();
        case SimEventType.reverse:
          fx.ring(ev.pos, const Color(0xFFFFD23F), from: 14, to: 60, life: 0.28, width: 4);
          _play(Sfx.reverse, pitchJitter: 0.04, pitch: sim.dir > 0 ? 1.0 : 0.92);
          _haptic(HapticKind.tick);
        case SimEventType.revive:
          fx.ring(Offset.zero, const Color(0xFF6FF3FF), from: Sim.planetRadius, to: 700, life: 0.8, width: 14);
          fx.screenFlash = 0.6;
          fx.screenFlashColor = const Color(0xFFB8FFFF);
          _play(Sfx.revive);
          _haptic(HapticKind.heavy);
      }
    }
    sim.events.clear();
  }

  void _onKill(SimEvent ev) {
    final t = ev.enemy!;
    switch (t) {
      case EnemyType.rock:
        fx.burst(ev.pos, const Color(0xFFA8937F), count: 10, speed: 240, size: 7, life: 0.55);
        fx.smoke(ev.pos, count: 3, size: 16);
        _play(Sfx.rockBreak, pitchJitter: 0.12);
      case EnemyType.bigRock:
        fx.burst(ev.pos, const Color(0xFF8B7766), count: 18, speed: 300, size: 9, life: 0.7);
        fx.smoke(ev.pos, count: 6, size: 26);
        fx.addShake(0.15);
        _play(Sfx.explode, pitchJitter: 0.08, pitch: 0.85);
      case EnemyType.saucer:
        fx.burst(ev.pos, const Color(0xFFF25F5C), count: 14, speed: 300, size: 7, life: 0.6);
        fx.burst(ev.pos, const Color(0xFFA8E6FF), count: 8, speed: 220, size: 5, life: 0.5, sparks: true);
        fx.ring(ev.pos, const Color(0xFFFFFFFF), from: 10, to: 60, life: 0.3);
        _play(Sfx.explode, pitchJitter: 0.1);
      case EnemyType.comet:
        fx.burst(ev.pos, const Color(0xFFFFB86B), count: 20, speed: 380, size: 7, life: 0.6, sparks: true);
        fx.ring(ev.pos, const Color(0xFFFFE6A8), from: 10, to: 80, life: 0.3);
        fx.addShake(0.12);
        _play(Sfx.explode, pitchJitter: 0.1, pitch: 1.2);
      case EnemyType.drone:
        fx.burst(ev.pos, const Color(0xFFB57CFF), count: 16, speed: 320, size: 7, life: 0.6);
        fx.burst(ev.pos, const Color(0xFF6FF3FF), count: 10, speed: 260, size: 5, life: 0.4, sparks: true);
        fx.ring(ev.pos, const Color(0xFFB57CFF), from: 10, to: 70, life: 0.3);
        _play(Sfx.explode, pitchJitter: 0.1, pitch: 0.95);
      case EnemyType.boss:
        break;
    }
    if (ev.value > 0) {
      fx.text('+${ev.value.toInt()}', ev.pos, _gold);
      _play(Sfx.coin, pitchJitter: 0.05);
    }
  }

  static String _fmt(double v) => v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');

  // ---------------------------------------------------------------- render

  @override
  void render(Canvas canvas) {
    if (_size.isEmpty) return;
    painter.paintBackground(canvas, _size, time, _dpr);
    canvas.save();
    canvas.translate(_size.width / 2 + fx.shakeOffset.dx * _scale, _size.height / 2 + fx.shakeOffset.dy * _scale);
    canvas.scale(_scale);
    painter.paintWorld(canvas, sim, fx, skins, time, _muzzle);
    canvas.restore();
    if (fx.screenFlash > 0) {
      canvas.drawRect(
        Offset.zero & _size,
        Paint()..color = fx.screenFlashColor.withValues(alpha: fx.screenFlash * 0.35),
      );
    }
  }
}

/// Skins for a run, from the player's current choices.
Skins currentSkins() {
  final d = services.save.data;
  return Skins(planet: planetSkin(d.planet), satellite: satelliteSkin(d.satellite), bullet: bulletSkin(d.bullet));
}
