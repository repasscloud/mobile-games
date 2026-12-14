import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/save_data.dart';
import 'package:orbit_guard/core/skins.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/core/showcase.dart';

void main() {
  group('upgrades', () {
    test('costs rise with level and stop at max', () {
      for (final def in upgradeDefs) {
        var last = 0;
        for (var l = 0; l < def.maxLevel; l++) {
          final c = def.costAt(l)!;
          expect(c, greaterThan(last), reason: '${def.id} level $l');
          last = c;
        }
        expect(def.costAt(def.maxLevel), isNull);
      }
    });

    test('roundNice gives shop-looking numbers', () {
      expect(roundNice(43), 45);
      expect(roundNice(1234), 1200);
      expect(roundNice(98765), 99000);
    });

    test('RunConfig follows levels', () {
      final base = RunConfig.fromLevels({});
      expect(base.satellites, 1);
      expect(base.shockInterval, 0);
      expect(base.boostUnlocked, isFalse);
      final c = RunConfig.fromLevels({
        UpgradeId.satellites: 2,
        UpgradeId.shockwave: 1,
        UpgradeId.boost: 1,
        UpgradeId.coinMult: 3,
      });
      expect(c.satellites, 3);
      expect(c.shockInterval, 20);
      expect(c.boostUnlocked, isTrue);
      expect(c.coinMult, 2.5);
    });

    test('effect text exists for every level', () {
      for (final def in upgradeDefs) {
        for (var l = 0; l <= def.maxLevel; l++) {
          expect(RunConfig.effectText(def.id, l), isNotEmpty);
        }
      }
    });
  });

  group('save', () {
    test('round-trips through JSON', () {
      final d = SaveData(coins: 1234, bestWave: 9, planet: 'ember', sfx: false)
        ..levels[UpgradeId.damage] = 3
        ..owned.add('planet:ember');
      final back = SaveData.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);
      expect(back.coins, 1234);
      expect(back.bestWave, 9);
      expect(back.level(UpgradeId.damage), 3);
      expect(back.planet, 'ember');
      expect(back.sfx, isFalse);
      expect(back.owned, contains('planet:ember'));
    });

    test('bad or missing fields fall back safely', () {
      final d = SaveData.fromJson({
        'coins': 'lots',
        'levels': {'damage': 999, 'nonsense': 2},
      });
      expect(d.coins, 0);
      expect(d.level(UpgradeId.damage), upgradeDef(UpgradeId.damage).maxLevel);
      expect(d.owned, contains('planet:terra'));
    });

    test('buying an upgrade spends coins and refuses when broke', () {
      final s = SaveService.memory(SaveData(coins: 100));
      final cost = upgradeDef(UpgradeId.fireRate).costAt(0)!;
      expect(s.buyUpgrade(UpgradeId.fireRate), isTrue);
      expect(s.data.coins, 100 - cost);
      expect(s.data.level(UpgradeId.fireRate), 1);
      s.data.coins = 0;
      expect(s.buyUpgrade(UpgradeId.fireRate), isFalse);
    });

    test('skins: buy, own, equip', () {
      final s = SaveService.memory(SaveData(coins: 1000));
      expect(s.owns(SkinKind.planet, 'ember'), isFalse);
      expect(s.buyOrEquip(SkinKind.planet, 'ember', 600), isTrue);
      expect(s.data.coins, 400);
      expect(s.isEquipped(SkinKind.planet, 'ember'), isTrue);
      expect(s.buyOrEquip(SkinKind.planet, 'terra', 0), isTrue);
      expect(s.buyOrEquip(SkinKind.planet, 'ember', 600), isTrue);
      expect(s.data.coins, 400, reason: 'owned skins are free to re-equip');
      expect(s.buyOrEquip(SkinKind.planet, 'magma', 5000), isFalse);
    });

    test('recordRun keeps bests', () {
      final s = SaveService.memory();
      s.recordRun(wave: 7, score: 300, kills: 40);
      s.recordRun(wave: 3, score: 100, kills: 10);
      expect(s.data.bestWave, 7);
      expect(s.data.bestScore, 300);
      expect(s.data.runs, 2);
      expect(s.data.totalKills, 50);
    });
  });

  test('capture mode is off in a normal build', () {
    expect(Showcase.enabled, isFalse);
    expect(Showcase.autoplay, isFalse);
    expect(Showcase.startWave, 1);
    expect(Showcase.startScreen, isEmpty);
  });

  test('capture preset caps levels and equips the chosen planet', () {
    final d = Showcase.presetSave();
    for (final u in UpgradeId.values) {
      expect(d.levels[u], lessThanOrEqualTo(upgradeDef(u).maxLevel));
    }
    expect(d.owned.contains('planet:${d.planet}'), isTrue);
  });
}
