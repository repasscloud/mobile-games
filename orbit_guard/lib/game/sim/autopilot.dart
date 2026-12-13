import 'enemy.dart';
import 'sim.dart';

/// A simple bot: reverse toward the closest active threat. Drives the menu
/// demo and the headless balance runs. [skill] 0..1 adds reaction delay.
class Autopilot {
  Autopilot({this.skill = 1});

  final double skill;
  double _timer = 0;

  void update(Sim sim, double dt) {
    if (sim.isOver) return;
    _timer -= dt;
    if (sim.holding && _timer < 0.25) sim.pressUp();
    if (_timer > 0) return;
    Enemy? target;
    var best = double.infinity;
    for (final e in sim.enemies) {
      if (!e.active) continue;
      // Prefer what will arrive first: distance over speed.
      final eta = (e.distance - Sim.planetRadius) / (e.speed + 1);
      final score = e.type == EnemyType.boss ? eta + 6 : eta;
      if (score < best) {
        best = score;
        target = e;
      }
    }
    if (target == null) return;
    final diff = angleDiff(target.angle, sim.theta);
    if (diff.abs() > 0.3 && diff.sign != sim.dir) {
      sim.pressDown();
      _timer = 0.35 + (1 - skill) * 0.5;
    }
  }
}
