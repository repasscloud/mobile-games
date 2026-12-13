import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/ads.dart';
import 'package:orbit_guard/core/audio.dart';
import 'package:orbit_guard/core/save_data.dart';
import 'package:orbit_guard/core/services.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/ui/game_screen.dart';
import 'package:orbit_guard/ui/menu_screen.dart';
import 'package:orbit_guard/ui/shop_screen.dart';
import 'package:orbit_guard/ui/theme.dart';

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
}
