// Renders App Store creative assets (product page header, search results and
// the universal asset) from the real game: the simulation runs with the
// autopilot and the game's own painter draws each moment at full resolution.
//
// Run from orbit_guard/:
//   flutter test tool/render_key_art.dart                          # candidates
//   flutter test --dart-define=KEY_ART_AT=30 tool/render_key_art.dart
//   cp build/key_art/<format>-30.png store/raw/key-art/<format>.png
//   python3 tool/store_assets.py      # sizes, strips alpha, writes the files
//
// Writes build/key_art/<format>-<t>.png for every candidate moment, plus a
// small preview sheet per format, to choose from.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/skins.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/game/orbit_game.dart';
import 'package:orbit_guard/game/render/painter.dart';

class Format {
  const Format(this.name, this.w, this.h, this.safe, this.scale);
  final String name;
  final int w, h;

  /// Apple's art safe area (x, y, width, height); the planet and orbit go
  /// in its centre.
  final ui.Rect safe;

  /// Physical pixels per world unit.
  final double scale;
}

// Safe areas from Apple's creative assets specifications.
const formats = [
  Format('header', 3840, 1646, ui.Rect.fromLTWH(1097, 493, 1646, 661), 1.3),
  Format('search', 3840, 2560, ui.Rect.fromLTWH(836, 765, 2168, 1030), 2.1),
  Format('universal', 5244, 2950, ui.Rect.fromLTWH(1921, 660, 1402, 962), 2.0),
];

// Background (stars, nebula) drawn at this many pixels per logical pixel, so
// star sizes match what a high-density screen shows.
const bgDpr = 3.0;

// Seconds of play at which to render candidates, or only the one given with
// --dart-define=KEY_ART_AT=30 (the moment store_assets.py uses).
const _at = int.fromEnvironment('KEY_ART_AT');
final candidates = _at > 0 ? [_at.toDouble()] : [for (var t = 6.0; t <= 60; t += 3) t];

Future<void> loadFonts() async {
  final loader = FontLoader('Schibsted Grotesk');
  for (final w in [400, 600, 700, 800]) {
    final bytes = File('assets/fonts/SchibstedGrotesk-$w.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> render(OrbitGame game, WorldPainter painter, Format f, String path) async {
  final rec = ui.PictureRecorder();
  final canvas = ui.Canvas(rec);
  canvas.save();
  canvas.scale(bgDpr);
  painter.paintBackground(canvas, ui.Size(f.w / bgDpr, f.h / bgDpr), game.time, bgDpr);
  canvas.restore();
  canvas.save();
  canvas.translate(f.safe.center.dx, f.safe.center.dy);
  canvas.scale(f.scale);
  painter.paintWorld(canvas, game.sim, game.fx, game.skins, game.time, 0);
  canvas.restore();
  final img = await rec.endRecording().toImage(f.w, f.h);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
  img.dispose();
}

void main() {
  testWidgets('render key art', (tester) async {
    await tester.runAsync(() async {
      await loadFonts();
      final out = Directory('build/key_art')..createSync(recursive: true);
      final levels = {for (final u in UpgradeId.values) u: math.min(5, upgradeDef(u).maxLevel)};
      final game = OrbitGame(
        config: RunConfig.fromLevels(levels),
        skins: Skins(planet: planetSkin('terra'), satellite: satelliteSkin('teal'), bullet: bulletSkin('white')),
        demo: true,
        seed: 3,
      );
      // Enemies spawn just outside this area (world units), so it covers the
      // widest view of all formats and nothing pops in on screen.
      game.sim.setViewport(1400, 920);
      game.sim.wave = 9; // wave 10 is a mothership
      // One painter per format: each caches its background by size.
      final painters = {for (final f in formats) f.name: WorldPainter()};
      var t = 0.0;
      for (final at in candidates) {
        while (t < at) {
          game.update(1 / 60);
          t += 1 / 60;
        }
        for (final f in formats) {
          await render(game, painters[f.name]!, f, '${out.path}/${f.name}-${at.toStringAsFixed(0).padLeft(2, '0')}.png');
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 20)));
}
