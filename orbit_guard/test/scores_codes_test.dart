import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/codes.dart';
import 'package:orbit_guard/core/high_scores.dart';
import 'package:orbit_guard/core/save_data.dart';
import 'package:orbit_guard/core/skins.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/game/sim/enemy.dart';
import 'package:orbit_guard/game/sim/sim.dart';

ScoreEntry entry(String name, int score) => ScoreEntry(name: name, score: score, wave: 4, date: DateTime(2026, 12, 17));

SaveData roundTrip(SaveData d) => SaveData.fromJson(jsonDecode(jsonEncode(d.toJson())) as Map<String, dynamic>);

void main() {
  group('top 10', () {
    test('ranks high to low, with ties behind the earlier score', () {
      final b = HighScores()
        ..add(entry('AAA', 100))
        ..add(entry('BBB', 300))
        ..add(entry('CCC', 100));
      expect(b.entries.map((e) => e.name), ['BBB', 'AAA', 'CCC']);
    });

    test('keeps ten rows and drops the lowest', () {
      final b = HighScores();
      for (var i = 1; i <= 10; i++) {
        b.add(entry('AAA', i * 10));
      }
      expect(b.rankFor(10), isNull, reason: 'ties with last place miss');
      expect(b.rankFor(0), isNull);
      expect(b.add(entry('NEW', 55)), isTrue);
      expect(b.entries.length, 10);
      expect(b.entries.last.score, 20);
    });

    test('saves and loads, skipping damaged rows', () {
      final d = SaveData(lastName: 'DJW');
      d.scores
        ..add(entry('ONE', 5))
        ..add(entry('TWO', 5));
      final back = roundTrip(d);
      expect(back.scores.entries.map((e) => e.name), ['ONE', 'TWO']);
      expect(back.scores.entries.first.date, DateTime(2026, 12, 17));
      expect(back.lastName, 'DJW');

      final bad = SaveData.fromJson({
        'scores': [1, {'name': 'toolong', 'score': 5}, entry('OKK', 9).toJson()],
        'lastName': '!!',
      });
      expect(bad.scores.entries.single.name, 'OKK');
      expect(bad.lastName, 'AAA');
    });

    test('a 1.0.0 save loads with an empty board', () {
      final d = SaveData.fromJson({'v': 1, 'coins': 70, 'bestWave': 8});
      expect((d.coins, d.bestWave), (70, 8));
      expect(d.scores.entries, isEmpty);
      expect(d.usedCodes, isEmpty);
    });

    test('score ignores the coin upgrade but keeps the perfect bonus', () {
      final plain = Sim(config: RunConfig.fromLevels(const {}), seed: 1)..wave = 5;
      final rich = Sim(config: RunConfig.fromLevels(const {UpgradeId.coinMult: 8}), seed: 1)..wave = 5;
      for (final type in EnemyType.values) {
        expect(rich.scoreValue(type), plain.scoreValue(type));
        expect(plain.scoreValue(type), plain.coinValue(type));
      }
      final before = plain.scoreValue(EnemyType.boss);
      plain.perfectBonus = 2;
      expect(plain.scoreValue(EnemyType.boss), greaterThan(before));
    });
  });

  group('codes', () {
    // Made-up words: the real codes are never written down in the repo.
    final rewards = <String, CodeReward>{
      hashCodeWord('QQQA'): const CoinReward(250),
      hashCodeWord('QQQB'): const SkinReward(SkinKind.planet, 'aurora'),
    };

    test('each works once, in either case, and is saved as used', () {
      final s = SaveService.memory();
      expect(s.redeemCode('qqqa', rewards: rewards), isA<CodeAccepted>());
      expect(s.data.coins, 250);
      expect(s.redeemCode('QQQA', rewards: rewards), isA<CodeAlreadyUsed>());
      expect(s.redeemCode('QQQZ', rewards: rewards), isA<CodeInvalid>());
      expect(s.data.coins, 250);
      final reloaded = SaveService.memory(roundTrip(s.data));
      expect(reloaded.redeemCode('QQQA', rewards: rewards), isA<CodeAlreadyUsed>());
    });

    test('reset clears progress but not used codes or their skins', () {
      final s = SaveService.memory(SaveData(coins: 600, lastName: 'DJW'));
      s.buyOrEquip(SkinKind.planet, 'ember', 600);
      s.redeemCode('QQQA', rewards: rewards);
      s.redeemCode('QQQB', rewards: rewards);
      s.addScore(name: 'DJW', score: 10, wave: 1);
      s.reset();
      expect(s.data.coins, 0);
      expect(s.data.scores.entries, isEmpty);
      expect(s.owns(SkinKind.planet, 'ember'), isFalse);
      expect(s.owns(SkinKind.planet, 'aurora'), isTrue);
      expect(s.redeemCode('QQQA', rewards: rewards), isA<CodeAlreadyUsed>());
    });

    test('code-only skins cannot be bought', () {
      final s = SaveService.memory(SaveData(coins: 99999));
      expect(s.buyOrEquip(SkinKind.planet, 'aurora', 0), isFalse);
      expect(s.buyOrEquip(SkinKind.satellite, 'phantom', 0), isFalse);
      s.redeemCode('QQQB', rewards: rewards);
      expect(s.buyOrEquip(SkinKind.planet, 'aurora', 0), isTrue);
    });

    test('the shipped table is ten codes: 6,250 coins and two real skins', () {
      expect(codeRewards.length, 10);
      expect(codeRewards.keys.every(RegExp(r'^[0-9a-f]{64}$').hasMatch), isTrue);
      expect(codeRewards.values.whereType<CoinReward>().fold<int>(0, (a, r) => a + r.coins), 6250);
      final skins = codeRewards.values.whereType<SkinReward>().toList();
      expect(skins.length, 2);
      expect(skins.every((r) => isCodeOnly(r.kind, r.id)), isTrue);
    });
  });
}
