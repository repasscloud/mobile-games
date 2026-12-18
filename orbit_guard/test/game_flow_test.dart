import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/ads.dart';
import 'package:orbit_guard/core/audio.dart';
import 'package:orbit_guard/core/high_scores.dart';
import 'package:orbit_guard/core/save_data.dart';
import 'package:orbit_guard/core/services.dart';
import 'package:orbit_guard/game/orbit_game.dart';
import 'package:orbit_guard/game/sim/sim.dart';
import 'package:orbit_guard/ui/game_screen.dart';
import 'package:orbit_guard/ui/settings_screen.dart';
import 'package:orbit_guard/ui/theme.dart';

OrbitGame gameOf(WidgetTester t) => t.widget<GameWidget<OrbitGame>>(find.byType(GameWidget<OrbitGame>)).game!;

Future<void> startGame(WidgetTester t, [SaveData? data]) async {
  Services.instance =
      Services(save: SaveService.memory(data ?? SaveData()), audio: AudioService(), ads: StubAdService());
  await t.pumpWidget(MaterialApp(theme: buildTheme(), home: const GameScreen()));
  await t.pump(const Duration(milliseconds: 100));
}

/// Ends the run as if the planet had just been destroyed.
Future<void> overrun(WidgetTester t, {required int kills}) async {
  final sim = gameOf(t).sim
    ..wave = 3
    ..kills = kills
    ..hp = 0
    ..phase = RunPhase.overrun;
  sim.events.add(const SimEvent(SimEventType.overrun));
  await t.pump(const Duration(milliseconds: 50));
  await t.pump(const Duration(milliseconds: 1500));
  await t.pump(const Duration(milliseconds: 400));
}

Future<void> tapText(WidgetTester t, String text) async {
  await t.ensureVisible(find.text(text));
  await t.pump();
  await t.tap(find.text(text));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400)); // overlays fade in
}

void main() {
  testWidgets('a revived run counts once, with its final kills', (t) async {
    await startGame(t);
    await overrun(t, kills: 10);
    expect(services.save.data.runs, 1);
    expect(services.save.data.totalKills, 10);

    await tapText(t, 'EMERGENCY SHIELD');
    await t.pump(const Duration(seconds: 1));
    expect(gameOf(t).sim.isOver, isFalse);
    await overrun(t, kills: 25);
    expect(services.save.data.runs, 1);
    expect(services.save.data.totalKills, 25);
  });

  testWidgets('a top 10 score asks for letters once the run is over', (t) async {
    await startGame(t, SaveData(lastName: 'AZ9'));
    gameOf(t).sim.score = 420;
    await overrun(t, kills: 5);
    expect(find.text('TOP 10 SCORE!'), findsOneWidget);
    expect(services.save.data.scores.entries, isEmpty, reason: 'a revive is still possible');

    await tapText(t, 'AGAIN');
    await t.tap(find.bySemanticsLabel('Letter 1, next'));
    await t.tap(find.bySemanticsLabel('Letter 2, next'));
    await t.tap(find.bySemanticsLabel('Letter 3, next')); // wraps round
    await t.pump();
    await tapText(t, 'DONE');
    final e = services.save.data.scores.entries.single;
    expect((e.name, e.score, e.wave), ('B0A', 420, 3));
    expect(services.save.data.lastName, 'B0A');
    expect(gameOf(t).sim.score, 0, reason: 'AGAIN went ahead with a new run');
    expect(find.text('DONE'), findsNothing);
  });

  testWidgets('a score that misses the board skips the letters', (t) async {
    final d = SaveData();
    for (var i = 0; i < 10; i++) {
      d.scores.add(ScoreEntry(name: 'TOP', score: 1000, wave: 9, date: DateTime(2026)));
    }
    await startGame(t, d);
    gameOf(t).sim.score = 1000;
    await overrun(t, kills: 5);
    expect(find.text('TOP 10 SCORE!'), findsNothing);
    await tapText(t, 'AGAIN');
    expect(find.text('DONE'), findsNothing);
    expect(gameOf(t).sim.score, 0, reason: 'a new run started straight away');
    expect(d.scores.entries.length, 10);
  });

  testWidgets('a run quit from pause uses the last letters', (t) async {
    await startGame(t, SaveData(lastName: 'DJW'));
    gameOf(t).sim
      ..wave = 2
      ..score = 50;
    await t.tap(find.bySemanticsLabel('Pause'));
    await t.pump(const Duration(milliseconds: 400));
    await tapText(t, 'RESTART');
    expect(services.save.data.scores.entries.single.name, 'DJW');
    expect(services.save.data.runs, 1);
  });

  testWidgets('settings: the code box cleans input and rejects a wrong code', (t) async {
    Services.instance = Services(save: SaveService.memory(), audio: AudioService(), ads: StubAdService());
    await t.pumpWidget(MaterialApp(theme: buildTheme(), home: const SettingsScreen()));
    await tapText(t, 'ENTER CODE');
    await t.enterText(find.byType(TextField), 'z1zzzz');
    await t.pump();
    expect(find.text('ZZZZ'), findsOneWidget, reason: 'letters only, capitals, four at most');
    await tapText(t, 'Use code');
    expect(find.text('Not a valid code'), findsOneWidget);
  });
}
