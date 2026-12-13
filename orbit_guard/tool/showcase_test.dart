// Renders a staged scene with every enemy type to a PNG for visual review.
//
//   flutter test tool/showcase_test.dart   -> build/showcase.png
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/skins.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/game/render/fx.dart';
import 'package:orbit_guard/game/render/painter.dart';
import 'package:orbit_guard/game/sim/enemy.dart';
import 'package:orbit_guard/game/sim/sim.dart';

Enemy e(EnemyType t, double r, double a, {double hp = 1}) {
  final st = enemyStats[t]!;
  final pos = Sim.polar(r, a);
  return Enemy(type: t, pos: pos, vel: -pos / pos.distance * st.speed, hp: st.hp * hp, radius: st.radius, speed: st.speed, seed: (a * 7) % 1);
}

void main() {
  test('showcase', () async {
    const w = 1080.0, h = 1920.0;
    final sim = Sim(config: RunConfig.fromLevels({UpgradeId.satellites: 2, UpgradeId.shockwave: 3}), seed: 2)
      ..setViewport(500, 500 * h / w);
    sim.theta = -0.4;
    sim.hp = sim.config.planetMaxHp * 0.62;
    final drone = e(EnemyType.drone, 380, 2.4, hp: 1)..shieldAngle = 2.4 + math.pi * 0.85;
    final boss = e(EnemyType.boss, 560, -1.9)..hp = 30;
    final comet = e(EnemyType.comet, 900, 0.9)..warn = 0;
    final warning = e(EnemyType.comet, 1000, 2.0)..warn = 0.5;
    sim.enemies.addAll([
      e(EnemyType.rock, 420, 0.2),
      e(EnemyType.bigRock, 520, 3.4, hp: 0.6),
      e(EnemyType.saucer, 430, 1.4),
      comet,
      warning,
      drone,
      boss,
    ]);
    sim.enemies.first.flash = 0.05;
    sim.shocks.add(Shockwave(0, 300, 1200));
    for (var i = 0; i < 6; i++) {
      sim.bullets.add(Bullet(Sim.polar(260.0 + i * 60, -0.4), Sim.polar(Sim.bulletSpeed, -0.4), 0));
    }
    final fx = Fx()
      ..burst(Sim.polar(470, -0.9), const Color(0xFFA8937F), count: 14)
      ..ring(Sim.polar(470, -0.9), const Color(0xFFFFFFFF), from: 10, to: 60);
    final painter = WorldPainter();
    final rec = PictureRecorder();
    final canvas = Canvas(rec);
    painter.paintBackground(canvas, const Size(w, h), 3);
    canvas.translate(w / 2, h / 2);
    canvas.scale(w / Sim.worldShortSide);
    painter.paintWorld(
      canvas,
      sim,
      fx,
      Skins(planet: planetSkins[0], satellite: satelliteSkins[0], bullet: bulletSkins[0]),
      3,
      0.8,
    );
    final image = await rec.endRecording().toImage(w.toInt(), h.toInt());
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    Directory('build').createSync(recursive: true);
    File('build/showcase.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}
