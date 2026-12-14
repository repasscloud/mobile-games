import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/ads.dart';
import 'package:orbit_guard/core/audio.dart';
import 'package:orbit_guard/core/save_data.dart';
import 'package:orbit_guard/core/services.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/game/orbit_game.dart';
import 'package:orbit_guard/ui/game_screen.dart';
import 'package:orbit_guard/ui/hud.dart';
import 'package:orbit_guard/ui/menu_screen.dart';
import 'package:orbit_guard/ui/shop_screen.dart';
import 'package:orbit_guard/ui/theme.dart';
import 'package:orbit_guard/ui/ui_zoom.dart';

void setUpServices(SaveData data) {
  // Audio is never initialised in tests, so play() is a no-op.
  Services.instance = Services(save: SaveService.memory(data), audio: AudioService(), ads: StubAdService());
}

Widget wrap(Widget child) => MaterialApp(theme: buildTheme(), home: child);

void main() {
  testWidgets('menu shows title, coins and actions', (tester) async {
    setUpServices(SaveData(coins: 1234, bestWave: 6));
    await tester.pumpWidget(wrap(const MenuScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('ORBIT'), findsOneWidget);
    expect(find.text('1,234'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('Best wave 6'), findsOneWidget);
  });

  testWidgets('shop buys an upgrade and updates the balance', (tester) async {
    setUpServices(SaveData(coins: 1000));
    await tester.pumpWidget(wrap(const ShopScreen()));
    await tester.pump();
    final cost = upgradeDef(UpgradeId.fireRate).costAt(0)!;
    await tester.tap(find.text(formatCoins(cost)).first);
    await tester.pump(const Duration(milliseconds: 600));
    expect(services.save.data.level(UpgradeId.fireRate), 1);
    expect(services.save.data.coins, 1000 - cost);
    expect(find.text(formatCoins(1000 - cost)), findsOneWidget);
  });

  testWidgets('game screen starts, pauses and resumes', (tester) async {
    setUpServices(SaveData());
    await tester.pumpWidget(wrap(const GameScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Get ready'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PAUSED'), findsOneWidget);
    await tester.tap(find.text('RESUME'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('PAUSED'), findsNothing);
  });

  testWidgets('boss banner does not replay when the boss bar disappears', (tester) async {
    setUpServices(SaveData());
    final game = OrbitGame(config: RunConfig.fromLevels(const {}), skins: currentSkins());
    await tester.pumpWidget(wrap(Scaffold(body: Hud(game: game, onPause: () {}))));
    void setBoss(bool active) => game.hud.set(
        coins: 0, multiplier: 1, wave: 5, hp: 1, energy: 1, bossActive: active, bossHp: active ? 1 : 0);
    game.hud.showBanner('BOSS WAVE', 'Wave 5');
    setBoss(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3)); // banner has faded out
    setBoss(false); // boss destroyed
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final opacity = tester.widget<Opacity>(
        find.ancestor(of: find.text('BOSS WAVE'), matching: find.byType(Opacity)).first);
    expect(opacity.opacity, 0);
  });

  testWidgets('boss bar fill has height and tracks boss HP', (tester) async {
    setUpServices(SaveData());
    final game = OrbitGame(config: RunConfig.fromLevels(const {}), skins: currentSkins());
    await tester.pumpWidget(wrap(Scaffold(body: Hud(game: game, onPause: () {}))));
    game.hud.set(coins: 0, multiplier: 1, wave: 5, hp: 1, energy: 1, bossActive: true, bossHp: 0.5);
    await tester.pump();
    final fill = tester.getSize(find.descendant(
        of: find.byType(FractionallySizedBox), matching: find.byType(Container)).first);
    final track = tester.getSize(find.ancestor(
        of: find.byType(FractionallySizedBox), matching: find.byType(Container)).first);
    expect(fill.height, track.height);
    expect(fill.width, closeTo(track.width / 2, 0.5));
  });

  test('HUD model stores energy and boss HP', () {
    final hud = HudModel();
    hud.set(coins: 1, multiplier: 1, wave: 1, hp: 1, energy: 0.4, bossActive: true, bossHp: 0.25);
    expect(hud.energy, closeTo(0.4, 0.02));
    expect(hud.bossHp, 0.25);
  });

  test('side insets are made symmetric so content stays centred', () {
    // Folded iPhone Duo: an 84pt inset on the right edge only.
    expect(SymmetricInsets.even(const EdgeInsets.fromLTRB(0, 0, 84, 34)), const EdgeInsets.fromLTRB(84, 0, 84, 34));
    expect(SymmetricInsets.even(const EdgeInsets.fromLTRB(59, 0, 0, 21)), const EdgeInsets.fromLTRB(59, 0, 59, 21));
    expect(SymmetricInsets.even(const EdgeInsets.fromLTRB(0, 47, 0, 34)), const EdgeInsets.fromLTRB(0, 47, 0, 34));
  });

  test('UI zoom leaves phones alone and enlarges big screens', () {
    expect(UiZoom.factorFor(const Size(411, 731)), 1.0); // phone
    expect(UiZoom.factorFor(const Size(800, 1280)), closeTo(1.11, 0.01)); // 10" Android tablet
    expect(UiZoom.factorFor(const Size(1032, 1376)), closeTo(1.43, 0.01)); // 13" iPad
    expect(UiZoom.factorFor(const Size(1366, 1024)), closeTo(1.42, 0.01)); // landscape uses the short side
  });

  testWidgets('UI zoom scales MediaQuery size to match', (tester) async {
    Size? seen;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(size: Size(1440, 1440)),
      child: UiZoom(child: Builder(builder: (context) {
        seen = MediaQuery.sizeOf(context);
        return const SizedBox();
      })),
    ));
    expect(seen!.width, closeTo(1440 / 1.45, 0.01));
  });
}
