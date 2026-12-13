/// Draws the game world with Canvas vectors: no bitmaps, sharp at any size.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../../core/skins.dart';
import '../sim/enemy.dart';
import '../sim/sim.dart';
import 'fx.dart';

const _rockColor = Color(0xFF8B7766);
const _rockDark = Color(0xFF65564A);
const _rockLight = Color(0xFFA8937F);
const _saucerRed = Color(0xFFF25F5C);
const _saucerDome = Color(0xFFA8E6FF);
const _warnRed = Color(0xFFFF4D5E);
const _droneBody = Color(0xFF5A5F7A);
const _droneCore = Color(0xFFB57CFF);
const _shieldColor = Color(0xFF6FF3FF);
const _bossBody = Color(0xFF7A2F5A);
const _bossDark = Color(0xFF4A1A3A);
const _arrowYellow = Color(0xFFFFD23F);
const _orbitDash = Color(0x7A8A90C8);
const _opaque = Color(0xFFFFFFFF);

class Skins {
  const Skins({required this.planet, required this.satellite, required this.bullet});
  final PlanetSkin planet;
  final ColorSkin satellite;
  final ColorSkin bullet;
}

class WorldPainter {
  WorldPainter() {
    _buildRockShapes();
    _buildContinents();
  }

  final _rng = math.Random(7);
  final _rockShapes = <Path>[];
  final _rockCraters = <List<Offset>>[];
  final _continents = <Path>[];
  Path? _orbitPath;

  // Background caches, rebuilt on resize.
  Size _bgSize = Size.zero;
  final _starLayers = <List<Offset>>[];
  final _textCache = <String, Paragraph>{};

  final _fill = Paint()..isAntiAlias = true;
  final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true
    ..strokeCap = StrokeCap.round;

  // -------------------------------------------------------------- caches

  void _buildRockShapes() {
    for (var i = 0; i < 16; i++) {
      final n = 6 + _rng.nextInt(3);
      final path = Path();
      for (var k = 0; k < n; k++) {
        final a = k / n * math.pi * 2 + (_rng.nextDouble() - 0.5) * 0.35;
        final r = 0.78 + _rng.nextDouble() * 0.26;
        final p = Offset(math.cos(a) * r, math.sin(a) * r);
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      _rockShapes.add(path);
      _rockCraters.add([
        for (var c = 0; c < 3; c++) Offset((_rng.nextDouble() - 0.5) * 0.9, (_rng.nextDouble() - 0.5) * 0.9),
      ]);
    }
  }

  void _buildContinents() {
    // Blobby land masses in a unit square [-1, 1], drawn twice for wrap.
    for (var i = 0; i < 5; i++) {
      final cx = -1 + i * 0.45 + _rng.nextDouble() * 0.2;
      final cy = (_rng.nextDouble() - 0.5) * 1.3;
      final rx = 0.18 + _rng.nextDouble() * 0.2;
      final ry = 0.1 + _rng.nextDouble() * 0.16;
      final n = 9;
      final pts = <Offset>[];
      for (var k = 0; k < n; k++) {
        final a = k / n * math.pi * 2;
        final j = 0.7 + _rng.nextDouble() * 0.5;
        pts.add(Offset(cx + math.cos(a) * rx * j, cy + math.sin(a) * ry * j));
      }
      final path = Path();
      for (var k = 0; k < n; k++) {
        final p0 = pts[k];
        final p1 = pts[(k + 1) % n];
        final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
        if (k == 0) {
          final prev = pts[n - 1];
          path.moveTo((prev.dx + p0.dx) / 2, (prev.dy + p0.dy) / 2);
        }
        path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
      }
      path.close();
      _continents.add(path);
    }
  }

  Path _orbit() {
    if (_orbitPath != null) return _orbitPath!;
    final p = Path();
    const dashes = 64;
    for (var i = 0; i < dashes; i++) {
      final a0 = i / dashes * math.pi * 2;
      final a1 = a0 + math.pi * 2 / dashes * 0.5;
      p.addArc(Rect.fromCircle(center: Offset.zero, radius: Sim.orbitRadius), a0, a1 - a0);
    }
    return _orbitPath = p;
  }

  // -------------------------------------------------------------- background

  Image? _bgImage;
  double _bgDpr = 1;

  /// Draws the space backdrop. The gradients and two star layers are baked
  /// into one image per screen size (one blit per frame instead of several
  /// full-screen gradient fills); only the twinkling layer is drawn live.
  void paintBackground(Canvas canvas, Size size, double time, [double dpr = 1]) {
    if (size != _bgSize || dpr != _bgDpr || _bgImage == null) {
      _bgSize = size;
      _bgDpr = dpr;
      _starLayers.clear();
      final r = math.Random(42);
      final area = size.width * size.height;
      for (var l = 0; l < 3; l++) {
        final count = (area / (9000 + l * 7000)).round().clamp(20, 400);
        _starLayers.add([
          for (var i = 0; i < count; i++) Offset(r.nextDouble(), r.nextDouble()),
        ]);
      }
      _bgImage?.dispose();
      final rec = PictureRecorder();
      final c = Canvas(rec);
      c.scale(dpr);
      _paintStaticBackground(c, size);
      final pic = rec.endRecording();
      _bgImage = pic.toImageSync((size.width * dpr).ceil(), (size.height * dpr).ceil());
      pic.dispose();
    }
    final img = _bgImage!;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Offset.zero & size,
      _bgPaint,
    );
    // Live layer: brightest stars, drifting and twinkling.
    final drift = time * 0.016;
    final pts = <Offset>[
      for (final s in _starLayers[2]) Offset(((s.dx + drift) % 1) * size.width, s.dy * size.height),
    ];
    final twinkle = 0.55 + 0.45 * math.sin(time * 2.2 + 4);
    _stroke
      ..color = Color.fromRGBO(220, 228, 255, 0.75 * twinkle)
      ..strokeWidth = 3.0;
    canvas.drawPoints(PointMode.points, pts, _stroke);
  }

  final _bgPaint = Paint()..filterQuality = FilterQuality.low;

  void _paintStaticBackground(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final p = Paint();
    p.shader = Gradient.radial(
      size.center(Offset.zero),
      size.longestSide * 0.75,
      const [Color(0xFF18204A), Color(0xFF0E1430), Color(0xFF080B1C)],
      const [0, 0.55, 1],
    );
    canvas.drawRect(rect, p);
    // Two soft nebula clouds.
    p.shader = Gradient.radial(
      Offset(size.width * 0.15, size.height * 0.22),
      size.shortestSide * 0.7,
      const [Color(0x2A6A3FC0), Color(0x006A3FC0)],
    );
    canvas.drawRect(rect, p);
    p.shader = Gradient.radial(
      Offset(size.width * 0.9, size.height * 0.8),
      size.shortestSide * 0.8,
      const [Color(0x222E8FC0), Color(0x002E8FC0)],
    );
    canvas.drawRect(rect, p);
    final sp = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (var l = 0; l < 2; l++) {
      sp
        ..color = Color.fromRGBO(220, 228, 255, 0.35 + l * 0.2)
        ..strokeWidth = 1.2 + l * 0.9;
      canvas.drawPoints(
        PointMode.points,
        [for (final s in _starLayers[l]) Offset(s.dx * size.width, s.dy * size.height)],
        sp,
      );
    }
  }

  // -------------------------------------------------------------- world

  /// Draws the world. The canvas must already be in world space (origin at
  /// the planet, 1 unit = 1 world unit).
  void paintWorld(Canvas canvas, Sim sim, Fx fx, Skins skins, double time, double muzzle) {
    _paintShocks(canvas, sim);
    _paintOrbit(canvas, sim);
    _paintPlanet(canvas, sim, fx, skins.planet, time);
    for (final e in sim.enemies) {
      if (e.type == EnemyType.comet && e.warn > 0) _paintCometWarning(canvas, sim, e, time);
    }
    _paintBullets(canvas, sim, skins.bullet);
    for (final e in sim.enemies) {
      if (!e.dead && e.warn <= 0) _paintEnemy(canvas, e, time);
    }
    _paintSatellites(canvas, sim, skins.satellite, muzzle);
    _paintFx(canvas, fx);
  }

  void _paintOrbit(Canvas canvas, Sim sim) {
    _stroke
      ..color = _orbitDash
      ..strokeWidth = 3.2;
    canvas.drawPath(_orbit(), _stroke);
  }

  void _paintPlanet(Canvas canvas, Sim sim, Fx fx, PlanetSkin skin, double time) {
    paintPlanetBody(canvas, skin, time, fx.planetFlash);
    _paintHpRing(canvas, sim, time);
  }

  /// The planet without its HP ring, centred on the origin. Also used for
  /// skin previews.
  void paintPlanetBody(Canvas canvas, PlanetSkin skin, double time, [double flash = 0]) {
    const r = Sim.planetRadius;
    // Atmosphere glow.
    _fill
      ..color = _opaque
      ..shader = Gradient.radial(
        Offset.zero,
        r * 1.55,
        [skin.glow.withValues(alpha: 0.38), skin.glow.withValues(alpha: 0)],
        const [0.62, 1],
      );
    canvas.drawCircle(Offset.zero, r * 1.55, _fill);
    // Ocean.
    _fill
      ..color = _opaque
      ..shader = Gradient.radial(
        const Offset(-r * 0.35, -r * 0.35),
        r * 1.5,
        [Color.lerp(skin.ocean, const Color(0xFFFFFFFF), 0.12)!, skin.ocean, skin.oceanDark],
        const [0, 0.55, 1],
      );
    canvas.drawCircle(Offset.zero, r, _fill);
    _fill.shader = null;

    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: r)));
    _paintSurface(canvas, skin, time);
    // Night-side shading.
    _fill
      ..color = _opaque
      ..shader = Gradient.radial(
        const Offset(-r * 0.45, -r * 0.5),
        r * 2.0,
        const [Color(0x00000000), Color(0x00000000), Color(0x8C050817)],
        const [0, 0.45, 1],
      );
    canvas.drawCircle(Offset.zero, r, _fill);
    _fill.shader = null;
    if (flash > 0) {
      _fill.color = Color.fromRGBO(255, 120, 120, flash * 0.55);
      canvas.drawCircle(Offset.zero, r, _fill);
    }
    canvas.restore();

    // Rim light.
    _stroke
      ..color = skin.glow.withValues(alpha: 0.55)
      ..strokeWidth = 2.5;
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: r - 1.5),
      math.pi * 0.95,
      math.pi * 0.85,
      false,
      _stroke,
    );
  }

  void _paintSurface(Canvas canvas, PlanetSkin skin, double time) {
    const r = Sim.planetRadius;
    final shift = (time * 0.035) % 2.0; // in unit-square widths
    switch (skin.style) {
      case PlanetStyle.continents:
        _fill.color = skin.land;
        for (final off in [shift - 2, shift]) {
          canvas.save();
          canvas.scale(r);
          canvas.translate(off, 0);
          for (final c in _continents) {
            canvas.drawPath(c, _fill);
            canvas.save();
            canvas.translate(2, 0);
            canvas.drawPath(c, _fill);
            canvas.restore();
          }
          canvas.restore();
        }
        // Polar caps.
        _fill.color = const Color(0xCCF4FBFF);
        canvas.drawOval(Rect.fromCenter(center: const Offset(0, -r * 0.98), width: r * 1.1, height: r * 0.3), _fill);
        canvas.drawOval(Rect.fromCenter(center: const Offset(0, r * 0.98), width: r * 0.9, height: r * 0.24), _fill);
      case PlanetStyle.bands:
        for (var i = -4; i <= 4; i++) {
          final y = i * r * 0.24;
          final path = Path()..moveTo(-r * 1.2, y);
          for (var x = -1.2; x <= 1.21; x += 0.1) {
            path.lineTo(x * r, y + math.sin(x * 4 + time * 0.6 + i) * r * 0.04);
          }
          _stroke
            ..color = (i.isEven ? skin.land : skin.oceanDark).withValues(alpha: 0.55)
            ..strokeWidth = r * 0.11;
          canvas.drawPath(path, _stroke);
        }
        _fill.color = skin.land.withValues(alpha: 0.6);
        final sx = ((time * 0.06) % 2.4 - 1.2) * r;
        canvas.drawOval(Rect.fromCenter(center: Offset(sx, r * 0.3), width: r * 0.42, height: r * 0.22), _fill);
      case PlanetStyle.craters:
        final craters = const [
          Offset(-0.4, -0.3),
          Offset(0.35, 0.2),
          Offset(-0.1, 0.5),
          Offset(0.55, -0.45),
          Offset(-0.65, 0.25),
          Offset(0.1, -0.65),
        ];
        final sizes = const [0.22, 0.17, 0.13, 0.11, 0.09, 0.1];
        for (final off in [-2.0, 0.0]) {
          for (var i = 0; i < craters.length; i++) {
            final c = Offset(((craters[i].dx + shift + off + 1) % 2 - 1) * r, craters[i].dy * r);
            _fill.color = skin.oceanDark.withValues(alpha: 0.7);
            canvas.drawCircle(c, sizes[i] * r, _fill);
            _fill.color = skin.land.withValues(alpha: 0.45);
            canvas.drawCircle(c + Offset(-sizes[i] * r * 0.25, -sizes[i] * r * 0.25), sizes[i] * r * 0.55, _fill);
          }
        }
      case PlanetStyle.cracks:
        final pulse = 0.65 + 0.35 * math.sin(time * 2.2);
        _stroke
          ..color = skin.land.withValues(alpha: pulse)
          ..strokeWidth = r * 0.05;
        final rr = math.Random(3);
        for (var i = 0; i < 7; i++) {
          final path = Path();
          var p = Offset(((rr.nextDouble() * 2 - 1) + shift) % 2 - 1, rr.nextDouble() * 1.6 - 0.8) * r;
          path.moveTo(p.dx, p.dy);
          for (var k = 0; k < 4; k++) {
            p += Offset(rr.nextDouble() * 0.5 - 0.25, rr.nextDouble() * 0.5 - 0.25) * r;
            path.lineTo(p.dx, p.dy);
          }
          canvas.drawPath(path, _stroke);
        }
    }
  }

  void _paintHpRing(Canvas canvas, Sim sim, double time) {
    const ringR = Sim.planetRadius + 17;
    final rect = Rect.fromCircle(center: Offset.zero, radius: ringR);
    _stroke
      ..color = const Color(0x22FFFFFF)
      ..strokeWidth = 9;
    canvas.drawCircle(Offset.zero, ringR, _stroke);
    final f = sim.hpFraction;
    final color = f > 0.5
        ? Color.lerp(const Color(0xFFFFD23F), const Color(0xFF7ED38A), (f - 0.5) * 2)!
        : Color.lerp(const Color(0xFFFF4D5E), const Color(0xFFFFD23F), f * 2)!;
    final pulse = f < 0.3 ? 0.6 + 0.4 * math.sin(time * 10) : 1.0;
    _stroke
      ..color = color.withValues(alpha: pulse)
      ..strokeWidth = 9;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * f, false, _stroke);

    final shock = sim.shockProgress;
    if (sim.config.shockInterval > 0) {
      _stroke
        ..color = _shieldColor.withValues(alpha: shock >= 0.98 ? 0.9 : 0.45)
        ..strokeWidth = 3.5;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: ringR + 11),
        -math.pi / 2,
        math.pi * 2 * shock,
        false,
        _stroke,
      );
    }
  }

  void _paintSatellites(Canvas canvas, Sim sim, ColorSkin skin, double muzzle) {
    var first = true;
    for (final a in sim.satelliteAngles) {
      if (first) _paintDirectionArrow(canvas, a, sim.dir, sim.boosting);
      first = false;
      final p = Sim.polar(Sim.orbitRadius, a);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(a);
      canvas.scale(1.3);
      paintSatellite(canvas, skin, muzzle);
      canvas.restore();
    }
  }

  /// One satellite at the origin, barrel pointing along +x.
  void paintSatellite(Canvas canvas, ColorSkin skin, [double muzzle = 0]) {
    {
      // Glow.
      _fill
        ..color = _opaque
        ..shader = Gradient.radial(Offset.zero, 46, [
          skin.color.withValues(alpha: 0.35),
          skin.color.withValues(alpha: 0),
        ]);
      canvas.drawCircle(Offset.zero, 46, _fill);
      _fill.shader = null;
      // Solar panels (along the tangent).
      for (final s in const [-1.0, 1.0]) {
        final rect = Rect.fromLTRB(-9, s > 0 ? 15 : -37, 9, s > 0 ? 37 : -15);
        _fill.color = skin.accent;
        canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2.5)), _fill);
        _stroke
          ..color = const Color(0x55FFFFFF)
          ..strokeWidth = 1.4;
        canvas.drawLine(Offset(0, rect.top + 2), Offset(0, rect.bottom - 2), _stroke);
        canvas.drawLine(Offset(-8, rect.center.dy), Offset(8, rect.center.dy), _stroke);
        _fill.color = const Color(0xFF9AA0C8);
        canvas.drawRect(Rect.fromLTRB(-2, s > 0 ? 10 : -15, 2, s > 0 ? 15 : -10), _fill);
      }
      // Barrel pointing outward.
      _fill.color = const Color(0xFFE8ECFF);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(8, -4.5, 30, 4.5), const Radius.circular(2)), _fill);
      // Body.
      _fill.color = skin.color;
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-14, -11, 14, 11), const Radius.circular(6)), _fill);
      _fill.color = const Color(0x40FFFFFF);
      canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(-11, -9, 6, -2), const Radius.circular(3)), _fill);
      _fill.color = const Color(0xFF1A2040);
      canvas.drawCircle(const Offset(-3, 3), 3.5, _fill);
      if (muzzle > 0) {
        _fill.color = Color.fromRGBO(255, 250, 220, muzzle.clamp(0, 1));
        canvas.drawCircle(const Offset(33, 0), 9 * muzzle + 3, _fill);
      }
    }
  }

  /// Three bullet streaks for the skin preview, centred on the origin.
  void paintBulletPreview(Canvas canvas, ColorSkin skin) {
    for (var i = -1; i <= 1; i++) {
      final y = i * 26.0;
      final x = i.abs() * -14.0;
      _stroke
        ..color = skin.accent.withValues(alpha: 0.35)
        ..strokeWidth = 15;
      canvas.drawLine(Offset(x - 30, y), Offset(x + 30, y), _stroke);
      _stroke
        ..color = skin.color
        ..strokeWidth = 6;
      canvas.drawLine(Offset(x - 24, y), Offset(x + 30, y), _stroke);
    }
  }

  void _paintDirectionArrow(Canvas canvas, double a, int dir, bool boosting) {
    const r = Sim.orbitRadius;
    final start = a + dir * 0.24;
    final sweep = dir * (boosting ? 0.62 : 0.42);
    _stroke
      ..color = _arrowYellow.withValues(alpha: 0.9)
      ..strokeWidth = boosting ? 7 : 5.5;
    canvas.drawArc(Rect.fromCircle(center: Offset.zero, radius: r), start, sweep, false, _stroke);
    final end = start + sweep;
    final tip = Sim.polar(r, end + dir * 0.09);
    final tangent = Offset(-math.sin(end), math.cos(end)) * dir.toDouble();
    final normal = Offset(math.cos(end), math.sin(end));
    final base = Sim.polar(r, end);
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo((base + normal * 13 - tangent * 4).dx, (base + normal * 13 - tangent * 4).dy)
      ..lineTo((base - normal * 13 - tangent * 4).dx, (base - normal * 13 - tangent * 4).dy)
      ..close();
    _fill.color = _arrowYellow;
    canvas.drawPath(head, _fill);
  }

  void _paintBullets(Canvas canvas, Sim sim, ColorSkin skin) {
    if (sim.bullets.isEmpty) return;
    _stroke
      ..color = skin.accent.withValues(alpha: 0.35)
      ..strokeWidth = 15;
    for (final b in sim.bullets) {
      final d = b.vel / Sim.bulletSpeed;
      canvas.drawLine(b.pos - d * 26, b.pos, _stroke);
    }
    _stroke
      ..color = skin.color
      ..strokeWidth = 6;
    for (final b in sim.bullets) {
      final d = b.vel / Sim.bulletSpeed;
      canvas.drawLine(b.pos - d * 22, b.pos, _stroke);
    }
  }

  /// An enemy drawn at its own position (used by the enemy guide).
  void paintEnemyPreview(Canvas canvas, Enemy e, double time) => _paintEnemy(canvas, e, time);

  void _paintEnemy(Canvas canvas, Enemy e, double time) {
    canvas.save();
    canvas.translate(e.pos.dx, e.pos.dy);
    switch (e.type) {
      case EnemyType.rock:
      case EnemyType.bigRock:
        _paintRock(canvas, e);
      case EnemyType.saucer:
        _paintSaucer(canvas, e, time, e.radius, _saucerRed);
      case EnemyType.comet:
        _paintComet(canvas, e, time);
      case EnemyType.drone:
        _paintDrone(canvas, e, time);
      case EnemyType.boss:
        _paintBoss(canvas, e, time);
    }
    if (e.flash > 0) {
      _fill.color = Color.fromRGBO(255, 255, 255, (e.flash / 0.07).clamp(0, 1) * 0.6);
      canvas.drawCircle(Offset.zero, e.radius * 0.95, _fill);
    }
    if (e.type != EnemyType.boss && e.maxHp > 1.5 && e.hp < e.maxHp) {
      final w = e.radius * 1.6;
      final y = e.radius + 12;
      _fill.color = const Color(0x66000000);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-w / 2, y, w, 6), const Radius.circular(3)), _fill);
      _fill.color = const Color(0xFFFF7A7A);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-w / 2, y, w * (e.hp / e.maxHp).clamp(0, 1), 6),
          const Radius.circular(3),
        ),
        _fill,
      );
    }
    canvas.restore();
  }

  void _paintRock(Canvas canvas, Enemy e) {
    final i = (e.seed * 16).floor() % 16;
    final big = e.type == EnemyType.bigRock;
    canvas.save();
    canvas.rotate(e.rotation);
    canvas.scale(e.radius);
    _fill.color = big ? _rockDark : _rockColor;
    canvas.drawPath(_rockShapes[i], _fill);
    _stroke
      ..color = big ? _rockColor : _rockLight
      ..strokeWidth = 0.08;
    canvas.drawPath(_rockShapes[i], _stroke);
    _fill.color = big ? const Color(0xFF4F433A) : _rockDark;
    final craters = _rockCraters[i];
    for (var k = 0; k < craters.length; k++) {
      canvas.drawCircle(craters[k], 0.12 + k * 0.04, _fill);
    }
    canvas.restore();
  }

  void _paintSaucer(Canvas canvas, Enemy e, double time, double r, Color body) {
    final tilt = math.sin(time * 3 + e.seed * 10) * 0.12;
    canvas.save();
    canvas.rotate(tilt);
    _fill.color = _saucerDome.withValues(alpha: 0.95);
    canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.28), width: r * 1.05, height: r * 0.95), _fill);
    _fill.color = const Color(0x88FFFFFF);
    canvas.drawOval(Rect.fromCenter(center: Offset(-r * 0.15, -r * 0.45), width: r * 0.32, height: r * 0.2), _fill);
    _fill.color = body;
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 2.6, height: r * 0.9), _fill);
    _fill.color = Color.lerp(body, const Color(0xFF000000), 0.3)!;
    canvas.drawOval(Rect.fromCenter(center: Offset(0, r * 0.15), width: r * 2.2, height: r * 0.45), _fill);
    for (var k = -1; k <= 1; k++) {
      final on = ((time * 4 + k + e.seed * 3).floor() % 3) == k + 1;
      _fill.color = on ? const Color(0xFFFFF27A) : const Color(0xFF8A6A2A);
      canvas.drawCircle(Offset(k * r * 0.7, r * 0.05), r * 0.11, _fill);
    }
    canvas.restore();
  }

  void _paintComet(Canvas canvas, Enemy e, double time) {
    final speed = e.vel.distance;
    final back = speed > 0 ? -e.vel / speed : const Offset(1, 0);
    final side = Offset(-back.dy, back.dx);
    final tailLen = e.radius * 9;
    final tail = Path()
      ..moveTo((side * e.radius).dx, (side * e.radius).dy)
      ..lineTo((back * tailLen).dx, (back * tailLen).dy)
      ..lineTo((-side * e.radius).dx, (-side * e.radius).dy)
      ..close();
    _fill
      ..color = _opaque
      ..shader = Gradient.linear(Offset.zero, back * tailLen, const [Color(0xCCFFB86B), Color(0x00FF5E3A)]);
    canvas.drawPath(tail, _fill);
    _fill
      ..color = _opaque
      ..shader = Gradient.radial(Offset.zero, e.radius * 2.2, const [Color(0xAAFFE6A8), Color(0x00FF8A3D)]);
    canvas.drawCircle(Offset.zero, e.radius * 2.2, _fill);
    _fill.shader = null;
    _fill.color = const Color(0xFFFFF6DE);
    canvas.drawCircle(Offset.zero, e.radius, _fill);
  }

  void _paintCometWarning(Canvas canvas, Sim sim, Enemy e, double time) {
    final pulse = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(time * 26));
    final dir = -e.pos / e.distance;
    final start = e.pos;
    final end = -dir * (Sim.planetRadius + 10); // near edge of the planet
    final len = (end - start).distance;
    _stroke
      ..color = _warnRed.withValues(alpha: 0.85 * pulse)
      ..strokeWidth = 5;
    const dash = 26.0, gap = 16.0;
    final offset = (time * 300) % (dash + gap);
    for (var d = -offset; d < len; d += dash + gap) {
      final a = start + dir * math.max(0, d);
      final b = start + dir * math.min(len, d + dash);
      if (d + dash > 0) canvas.drawLine(a, b, _stroke);
    }
    // Warning badge clamped inside the screen.
    final bx = e.pos.dx.clamp(-sim.halfW + 46, sim.halfW - 46);
    final by = e.pos.dy.clamp(-sim.halfH + 150, sim.halfH - 60);
    final c = Offset(bx, by);
    final tri = Path()
      ..moveTo(c.dx, c.dy - 30)
      ..lineTo(c.dx + 28, c.dy + 20)
      ..lineTo(c.dx - 28, c.dy + 20)
      ..close();
    _fill.color = _warnRed.withValues(alpha: pulse);
    canvas.drawPath(tri, _fill);
    _fill.color = const Color(0xFFFFFFFF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: c + const Offset(0, -4), width: 6, height: 20),
        const Radius.circular(3),
      ),
      _fill,
    );
    canvas.drawCircle(c + const Offset(0, 12), 3.5, _fill);
  }

  void _paintDrone(Canvas canvas, Enemy e, double time) {
    final r = e.radius;
    // Shield arc (the visible tell: shoot it from the other side).
    _stroke
      ..color = _shieldColor.withValues(alpha: 0.25)
      ..strokeWidth = 16;
    final rect = Rect.fromCircle(center: Offset.zero, radius: r + 10);
    canvas.drawArc(rect, e.shieldAngle - droneShieldHalfArc, droneShieldHalfArc * 2, false, _stroke);
    _stroke
      ..color = _shieldColor
      ..strokeWidth = 5;
    canvas.drawArc(rect, e.shieldAngle - droneShieldHalfArc, droneShieldHalfArc * 2, false, _stroke);
    // Body: a spinning octagon with fins.
    canvas.save();
    canvas.rotate(time * 1.4 + e.seed * 6);
    final body = Path();
    for (var k = 0; k < 8; k++) {
      final a = k / 8 * math.pi * 2;
      final rr = k.isEven ? r : r * 0.72;
      k == 0 ? body.moveTo(math.cos(a) * rr, math.sin(a) * rr) : body.lineTo(math.cos(a) * rr, math.sin(a) * rr);
    }
    body.close();
    _fill.color = _droneBody;
    canvas.drawPath(body, _fill);
    _stroke
      ..color = const Color(0xFF8A90B8)
      ..strokeWidth = 2.5;
    canvas.drawPath(body, _stroke);
    canvas.restore();
    final glow = 0.7 + 0.3 * math.sin(time * 6 + e.seed * 9);
    _fill.color = _droneCore.withValues(alpha: glow);
    canvas.drawCircle(Offset.zero, r * 0.38, _fill);
    _fill.color = const Color(0xFFFFFFFF);
    canvas.drawCircle(Offset(math.cos(e.shieldAngle), math.sin(e.shieldAngle)) * r * 0.15, r * 0.13, _fill);
  }

  void _paintBoss(Canvas canvas, Enemy e, double time) {
    final r = e.radius;
    _fill
      ..color = _opaque
      ..shader = Gradient.radial(Offset.zero, r * 2.2, const [Color(0x55FF5E9A), Color(0x00FF5E9A)]);
    canvas.drawCircle(Offset.zero, r * 2.2, _fill);
    _fill.shader = null;
    // Dome.
    _fill.color = const Color(0xFFFFB3D9);
    canvas.drawOval(Rect.fromCenter(center: Offset(0, -r * 0.3), width: r * 1.1, height: r * 0.9), _fill);
    _fill.color = const Color(0x99FFFFFF);
    canvas.drawOval(Rect.fromCenter(center: Offset(-r * 0.18, -r * 0.48), width: r * 0.34, height: r * 0.2), _fill);
    // Hull.
    _fill.color = _bossBody;
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 3.0, height: r * 1.0), _fill);
    _fill.color = _bossDark;
    canvas.drawOval(Rect.fromCenter(center: Offset(0, r * 0.18), width: r * 2.5, height: r * 0.5), _fill);
    _stroke
      ..color = const Color(0xFFFF7AB6)
      ..strokeWidth = 3;
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: r * 3.0, height: r * 1.0), _stroke);
    // Rotating lights around the rim.
    for (var k = 0; k < 10; k++) {
      final a = k / 10 * math.pi * 2 + time * 1.5;
      final p = Offset(math.cos(a) * r * 1.3, math.sin(a) * r * 0.36);
      if (math.sin(a) < -0.2) continue; // back side hidden
      final on = (k + (time * 6).floor()) % 3 == 0;
      _fill.color = on ? const Color(0xFFFFF27A) : const Color(0xFFFF7AB6);
      canvas.drawCircle(p, r * 0.08, _fill);
    }
    // HP bar.
    final w = r * 2.4;
    final f = (e.hp / e.maxHp).clamp(0.0, 1.0);
    _fill.color = const Color(0x88000000);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-w / 2, -r * 1.25, w, 10), const Radius.circular(5)), _fill);
    _fill.color = const Color(0xFFFF5E9A);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(-w / 2, -r * 1.25, w * f, 10), const Radius.circular(5)),
      _fill,
    );
  }

  void _paintShocks(Canvas canvas, Sim sim) {
    for (final s in sim.shocks) {
      final t = ((s.radius - Sim.planetRadius) / (s.maxRadius - Sim.planetRadius)).clamp(0.0, 1.0);
      _stroke
        ..color = _shieldColor.withValues(alpha: (1 - t) * 0.35)
        ..strokeWidth = 40 * (1 - t) + 6;
      canvas.drawCircle(Offset.zero, s.radius, _stroke);
      _stroke
        ..color = Color.fromRGBO(230, 255, 255, (1 - t) * 0.9)
        ..strokeWidth = 5;
      canvas.drawCircle(Offset.zero, s.radius, _stroke);
    }
  }

  void _paintFx(Canvas canvas, Fx fx) {
    for (final r in fx.rings) {
      final t = r.t;
      _stroke
        ..color = r.color.withValues(alpha: r.color.a * (1 - t))
        ..strokeWidth = r.width * (1 - t * 0.5);
      canvas.drawCircle(r.pos, r.from + (r.to - r.from) * Curves.easeOut(t), _stroke);
    }
    for (final p in fx.particles) {
      final a = p.t;
      if (p.spark) {
        _stroke
          ..color = p.color.withValues(alpha: p.color.a * a)
          ..strokeWidth = p.size * 0.6;
        canvas.drawLine(p.pos, p.pos - p.vel * 0.035, _stroke);
      } else {
        _fill.color = p.color.withValues(alpha: p.color.a * a);
        canvas.drawCircle(p.pos, p.size * (0.4 + 0.6 * a), _fill);
      }
    }
    for (final t in fx.texts) {
      final alpha = t.t < 0.35 ? t.t / 0.35 : 1.0;
      final para = _paragraph(t.text, t.size, t.color, ((alpha * 8).round() / 8));
      canvas.drawParagraph(para, t.pos - Offset(para.maxIntrinsicWidth / 2, t.size * 0.6));
    }
  }

  Paragraph _paragraph(String text, double size, Color color, double alpha) {
    final key = '$text|$size|${color.toARGB32()}|$alpha';
    final hit = _textCache[key];
    if (hit != null) return hit;
    if (_textCache.length > 300) _textCache.clear();
    final b = ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.center, fontSize: size, fontWeight: FontWeight.w800, fontFamily: 'Schibsted Grotesk'))
      ..pushStyle(
        TextStyle(
          fontFamily: 'Schibsted Grotesk',
          color: color.withValues(alpha: alpha),
          fontSize: size,
          fontWeight: FontWeight.w800,
          shadows: [Shadow(color: Color.fromRGBO(0, 0, 0, 0.6 * alpha), blurRadius: 4, offset: const Offset(0, 2))],
        ),
      )
      ..addText(text);
    final p = b.build()..layout(const ParagraphConstraints(width: 400));
    // Re-layout to the text's own width so centring is exact.
    p.layout(ParagraphConstraints(width: p.maxIntrinsicWidth + 2));
    return _textCache[key] = p;
  }
}

/// Minimal easing (dart:ui has no Curves).
class Curves {
  static double easeOut(double t) => 1 - (1 - t) * (1 - t);
}
