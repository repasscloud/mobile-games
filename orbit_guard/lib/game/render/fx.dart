/// Purely visual effects: particles, floating coin text, screen shake.
/// They live outside the simulation so gameplay stays deterministic.
library;

import 'dart:math' as math;
import 'dart:ui';

class Particle {
  Particle({
    required this.pos,
    required this.vel,
    required this.life,
    required this.size,
    required this.color,
    this.drag = 1.6,
    this.spark = false,
    this.grow = 0,
  }) : maxLife = life;
  Offset pos;
  Offset vel;
  double life;
  final double maxLife;
  double size;
  final Color color;
  final double drag;

  /// Drawn as a streak along its velocity instead of a dot.
  final bool spark;
  final double grow;
  double get t => (life / maxLife).clamp(0.0, 1.0);
}

class FloatText {
  FloatText(this.text, this.pos, this.color, {this.life = 0.9, this.size = 30}) : maxLife = life;
  final String text;
  Offset pos;
  final Color color;
  double life;
  final double maxLife;
  final double size;
  double get t => (life / maxLife).clamp(0.0, 1.0);
}

/// An expanding ring, e.g. a hit ripple or the reverse pulse.
class Ring {
  Ring(this.pos, this.color, {this.from = 10, this.to = 80, this.life = 0.35, this.width = 4})
      : maxLife = life;
  final Offset pos;
  final Color color;
  final double from;
  final double to;
  double life;
  final double maxLife;
  final double width;
  double get t => 1 - (life / maxLife).clamp(0.0, 1.0);
}

class Fx {
  final rng = math.Random();
  final particles = <Particle>[];
  final texts = <FloatText>[];
  final rings = <Ring>[];
  double shake = 0;
  double planetFlash = 0;
  double screenFlash = 0;
  Color screenFlashColor = const Color(0xFFFFFFFF);
  Offset shakeOffset = Offset.zero;

  static const maxParticles = 600;

  void update(double dt) {
    for (final p in particles) {
      p.life -= dt;
      p.pos += p.vel * dt;
      p.vel *= math.max(0, 1 - p.drag * dt);
      p.size = math.max(0, p.size + p.grow * dt);
    }
    particles.removeWhere((p) => p.life <= 0);
    for (final t in texts) {
      t.life -= dt;
      t.pos += Offset(0, -55 * dt);
    }
    texts.removeWhere((t) => t.life <= 0);
    for (final r in rings) {
      r.life -= dt;
    }
    rings.removeWhere((r) => r.life <= 0);
    if (shake > 0) {
      shake = math.max(0, shake - dt * 2.8);
      final m = shake * shake * 22;
      shakeOffset = Offset((rng.nextDouble() * 2 - 1) * m, (rng.nextDouble() * 2 - 1) * m);
    } else {
      shakeOffset = Offset.zero;
    }
    planetFlash = math.max(0, planetFlash - dt * 3);
    screenFlash = math.max(0, screenFlash - dt * 2.5);
  }

  void addShake(double amount) => shake = math.min(1.0, shake + amount);

  void burst(
    Offset at,
    Color color, {
    int count = 12,
    double speed = 260,
    double size = 6,
    double life = 0.6,
    bool sparks = false,
  }) {
    for (var i = 0; i < count && particles.length < maxParticles; i++) {
      final a = rng.nextDouble() * math.pi * 2;
      final s = speed * (0.35 + rng.nextDouble() * 0.85);
      particles.add(Particle(
        pos: at,
        vel: Offset(math.cos(a) * s, math.sin(a) * s),
        life: life * (0.6 + rng.nextDouble() * 0.6),
        size: size * (0.5 + rng.nextDouble() * 0.8),
        color: color,
        spark: sparks,
      ));
    }
  }

  void smoke(Offset at, {int count = 6, double size = 22}) {
    for (var i = 0; i < count && particles.length < maxParticles; i++) {
      final a = rng.nextDouble() * math.pi * 2;
      final s = 40 + rng.nextDouble() * 60;
      particles.add(Particle(
        pos: at,
        vel: Offset(math.cos(a) * s, math.sin(a) * s),
        life: 0.7 + rng.nextDouble() * 0.4,
        size: size * (0.6 + rng.nextDouble() * 0.6),
        color: const Color(0x55B9B2C9),
        drag: 2.5,
        grow: 18,
      ));
    }
  }

  void trail(Offset at, Offset vel, Color color, {double size = 5, double life = 0.3}) {
    if (particles.length >= maxParticles) return;
    particles.add(Particle(
      pos: at + Offset((rng.nextDouble() - 0.5) * 6, (rng.nextDouble() - 0.5) * 6),
      vel: vel,
      life: life,
      size: size,
      color: color,
      drag: 3,
    ));
  }

  void text(String s, Offset at, Color color, {double size = 30}) {
    if (texts.length > 40) texts.removeAt(0);
    texts.add(FloatText(s, at, color, size: size));
  }

  void ring(Offset at, Color color, {double from = 10, double to = 80, double life = 0.35, double width = 4}) {
    rings.add(Ring(at, color, from: from, to: to, life: life, width: width));
  }

  void clear() {
    particles.clear();
    texts.clear();
    rings.clear();
    shake = 0;
  }
}
