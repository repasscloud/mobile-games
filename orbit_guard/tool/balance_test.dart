// Headless progression simulation: the autopilot plays run after run and
// spends coins between runs. Prints how far each run gets, to tune pacing.
//
//   flutter test tool/balance_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:orbit_guard/core/save_data.dart';
import 'package:orbit_guard/core/upgrades.dart';
import 'package:orbit_guard/game/sim/autopilot.dart';
import 'package:orbit_guard/game/sim/sim.dart';

/// Rough "what a player buys first" priority.
const priority = [
  UpgradeId.fireRate, UpgradeId.damage, UpgradeId.planetHp, UpgradeId.orbitSpeed,
  UpgradeId.coinMult, UpgradeId.satellites, UpgradeId.pierce, UpgradeId.regen,
  UpgradeId.shockwave, UpgradeId.boost,
];

void main() {
  test('progression report', () {
    for (final skill in [1.0, 0.4]) {
      final save = SaveService.memory();
      var totalTime = 0.0;
      // ignore: avoid_print
      print('\n=== autopilot skill $skill ===');
      // ignore: avoid_print
      print('run | wave | secs | coins | bank | levels');
      for (var run = 1; run <= 40; run++) {
        final sim = Sim(config: save.data.runConfig, seed: run * 7 + (skill * 100).round())..setViewport(500, 1000);
        final bot = Autopilot(skill: skill);
        const dt = 1 / 60;
        while (!sim.isOver && sim.time < 1500) {
          bot.update(sim, dt);
          sim.update(dt);
          sim.events.clear();
        }
        totalTime += sim.time;
        save.data.coins += sim.runCoins;
        // Spend: keep buying the cheapest affordable upgrade, biased by priority.
        var bought = true;
        while (bought) {
          bought = false;
          UpgradeId? pick;
          var best = double.infinity;
          for (var i = 0; i < priority.length; i++) {
            final id = priority[i];
            final c = upgradeDef(id).costAt(save.data.level(id));
            if (c == null || c > save.data.coins) continue;
            final score = c * (1 + i * 0.08);
            if (score < best) {
              best = score;
              pick = id;
            }
          }
          if (pick != null) bought = save.buyUpgrade(pick);
        }
        final lv = priority.map((id) => save.data.level(id)).join(',');
        if (run <= 10 || run % 5 == 0) {
          // ignore: avoid_print
          print('${run.toString().padLeft(3)} | ${sim.wave.toString().padLeft(4)} | ${sim.time.round().toString().padLeft(4)} | ${sim.runCoins.toString().padLeft(5)} | ${save.data.coins.toString().padLeft(5)} | $lv');
        }
      }
      // ignore: avoid_print
      print('total play time: ${(totalTime / 60).toStringAsFixed(1)} min');
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
