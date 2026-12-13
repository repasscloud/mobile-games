/// Permanent upgrades bought in the shop between runs.
///
/// Each upgrade is a plain data entry: a level cap, a cost curve and a short
/// effect description. [RunConfig.fromLevels] turns levels into the numbers a
/// run uses, so balance lives in one place.
library;

import 'dart:math' as math;

enum UpgradeId {
  fireRate,
  damage,
  pierce,
  orbitSpeed,
  planetHp,
  regen,
  coinMult,
  satellites,
  shockwave,
  boost,
}

class UpgradeDef {
  const UpgradeDef({
    required this.id,
    required this.name,
    required this.blurb,
    required this.maxLevel,
    required this.baseCost,
    required this.growth,
    required this.icon,
  });

  final UpgradeId id;
  final String name;
  final String blurb;
  final int maxLevel;
  final int baseCost;
  final double growth;

  /// Name of the icon painter used in the shop (see ui/icons.dart).
  final String icon;

  /// Cost to go from [level] to [level] + 1, or null when maxed.
  int? costAt(int level) {
    if (level >= maxLevel) return null;
    final raw = baseCost * math.pow(growth, level);
    return roundNice(raw.toDouble());
  }
}

/// Rounds a cost to a "shop-looking" number: 2 significant digits.
int roundNice(double v) {
  if (v < 100) return (v / 5).round() * 5;
  final mag = math.pow(10, (math.log(v) / math.ln10).floor() - 1).toDouble();
  return ((v / mag).round() * mag).round();
}

const upgradeDefs = <UpgradeDef>[
  UpgradeDef(
    id: UpgradeId.fireRate,
    name: 'Fire rate',
    blurb: 'Shots per second',
    maxLevel: 12,
    baseCost: 40,
    growth: 1.62,
    icon: 'rate',
  ),
  UpgradeDef(
    id: UpgradeId.damage,
    name: 'Damage',
    blurb: 'Damage per shot',
    maxLevel: 12,
    baseCost: 50,
    growth: 1.68,
    icon: 'damage',
  ),
  UpgradeDef(
    id: UpgradeId.orbitSpeed,
    name: 'Orbit speed',
    blurb: 'Reach threats sooner',
    maxLevel: 8,
    baseCost: 40,
    growth: 1.75,
    icon: 'orbit',
  ),
  UpgradeDef(
    id: UpgradeId.planetHp,
    name: 'Planet HP',
    blurb: 'Bigger HP ring',
    maxLevel: 10,
    baseCost: 45,
    growth: 1.62,
    icon: 'hp',
  ),
  UpgradeDef(
    id: UpgradeId.coinMult,
    name: 'Coin multiplier',
    blurb: '+0.5x coins per kill',
    maxLevel: 8,
    baseCost: 100,
    growth: 1.85,
    icon: 'coin',
  ),
  UpgradeDef(
    id: UpgradeId.pierce,
    name: 'Pierce',
    blurb: 'Shots pass through enemies',
    maxLevel: 4,
    baseCost: 200,
    growth: 2.4,
    icon: 'pierce',
  ),
  UpgradeDef(
    id: UpgradeId.regen,
    name: 'Regeneration',
    blurb: 'Planet heals over time',
    maxLevel: 6,
    baseCost: 150,
    growth: 2.0,
    icon: 'regen',
  ),
  UpgradeDef(
    id: UpgradeId.satellites,
    name: 'Extra satellite',
    blurb: 'Another evenly spaced gun',
    maxLevel: 2,
    baseCost: 1000,
    growth: 5.0,
    icon: 'satellite',
  ),
  UpgradeDef(
    id: UpgradeId.shockwave,
    name: 'Shockwave',
    blurb: 'Automatic planet blast',
    maxLevel: 5,
    baseCost: 450,
    growth: 2.1,
    icon: 'shock',
  ),
  UpgradeDef(
    id: UpgradeId.boost,
    name: 'Orbit boost',
    blurb: 'Hold to speed up the orbit',
    maxLevel: 5,
    baseCost: 250,
    growth: 2.0,
    icon: 'boost',
  ),
];

UpgradeDef upgradeDef(UpgradeId id) => upgradeDefs.firstWhere((d) => d.id == id);

/// The numbers one run plays with, derived from upgrade levels.
class RunConfig {
  const RunConfig({
    required this.satellites,
    required this.fireRate,
    required this.damage,
    required this.pierce,
    required this.orbitSpeed,
    required this.planetMaxHp,
    required this.regen,
    required this.coinMult,
    required this.shockInterval,
    required this.boostUnlocked,
    required this.boostRecharge,
  });

  final int satellites;

  /// Shots per second, per satellite.
  final double fireRate;
  final double damage;
  final int pierce;

  /// Radians per second.
  final double orbitSpeed;
  final double planetMaxHp;

  /// HP per second.
  final double regen;

  /// Base coin multiplier from upgrades (perfect waves add on top).
  final double coinMult;

  /// Seconds between automatic shockwaves; 0 means none.
  final double shockInterval;
  final bool boostUnlocked;

  /// Energy regained per second (energy is 0..1).
  final double boostRecharge;

  static const base = RunConfig(
    satellites: 1,
    fireRate: 3.0,
    damage: 1.0,
    pierce: 0,
    orbitSpeed: 1.7,
    planetMaxHp: 10,
    regen: 0,
    coinMult: 1.0,
    shockInterval: 0,
    boostUnlocked: false,
    boostRecharge: 0,
  );

  factory RunConfig.fromLevels(Map<UpgradeId, int> lv) {
    int l(UpgradeId id) => lv[id] ?? 0;
    final shock = l(UpgradeId.shockwave);
    final boost = l(UpgradeId.boost);
    return RunConfig(
      satellites: 1 + l(UpgradeId.satellites),
      fireRate: 3.0 + 0.45 * l(UpgradeId.fireRate),
      damage: 1.0 + 0.5 * l(UpgradeId.damage),
      pierce: l(UpgradeId.pierce),
      orbitSpeed: 1.7 + 0.2 * l(UpgradeId.orbitSpeed),
      planetMaxHp: 10.0 + 3 * l(UpgradeId.planetHp),
      regen: 0.12 * l(UpgradeId.regen),
      coinMult: 1.0 + 0.5 * l(UpgradeId.coinMult),
      shockInterval: shock == 0 ? 0 : 20.0 - 2.0 * (shock - 1),
      boostUnlocked: boost > 0,
      boostRecharge: boost == 0 ? 0 : 0.12 + 0.05 * (boost - 1),
    );
  }

  /// Short "current → next" effect text for the shop card.
  static String effectText(UpgradeId id, int level) {
    final a = RunConfig.fromLevels({id: level});
    final b = RunConfig.fromLevels({id: level + 1});
    final maxed = level >= upgradeDef(id).maxLevel;
    String f(num v, [int digits = 1]) => v.toStringAsFixed(digits).replaceAll(RegExp(r'\.0$'), '');
    String pair(String x, String y) => maxed ? x : '$x → $y';
    switch (id) {
      case UpgradeId.fireRate:
        return pair('${f(a.fireRate, 2)}/s', '${f(b.fireRate, 2)}/s');
      case UpgradeId.damage:
        return pair(f(a.damage), f(b.damage));
      case UpgradeId.pierce:
        return pair('${a.pierce}', '${b.pierce}');
      case UpgradeId.orbitSpeed:
        return pair(f(a.orbitSpeed, 2), f(b.orbitSpeed, 2));
      case UpgradeId.planetHp:
        return pair(f(a.planetMaxHp), f(b.planetMaxHp));
      case UpgradeId.regen:
        return pair('${f(a.regen, 2)}/s', '${f(b.regen, 2)}/s');
      case UpgradeId.coinMult:
        return pair('x${f(a.coinMult)}', 'x${f(b.coinMult)}');
      case UpgradeId.satellites:
        return pair('${a.satellites}', '${b.satellites}');
      case UpgradeId.shockwave:
        if (level == 0) return 'Unlock: every ${f(b.shockInterval)}s';
        return pair('${f(a.shockInterval)}s', '${f(b.shockInterval)}s');
      case UpgradeId.boost:
        if (level == 0) return 'Unlock hold-to-boost';
        return pair('${f(a.boostRecharge * 100, 0)}%/s', '${f(b.boostRecharge * 100, 0)}%/s');
    }
  }
}
