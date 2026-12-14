import 'package:flutter/material.dart';

import '../core/audio.dart';
import '../core/save_data.dart';
import '../core/services.dart';
import '../core/upgrades.dart';
import 'game_screen.dart';
import 'theme.dart';

int countAffordableUpgrades(SaveData d) {
  var n = 0;
  for (final def in upgradeDefs) {
    final c = def.costAt(d.level(def.id));
    if (c != null && c <= d.coins) n++;
  }
  return n;
}

const _icons = <UpgradeId, IconData>{
  UpgradeId.fireRate: Icons.speed_rounded,
  UpgradeId.damage: Icons.local_fire_department_rounded,
  UpgradeId.pierce: Icons.arrow_forward_rounded,
  UpgradeId.orbitSpeed: Icons.autorenew_rounded,
  UpgradeId.planetHp: Icons.favorite_rounded,
  UpgradeId.regen: Icons.healing_rounded,
  UpgradeId.coinMult: Icons.monetization_on_rounded,
  UpgradeId.satellites: Icons.satellite_alt_rounded,
  UpgradeId.shockwave: Icons.blur_circular_rounded,
  UpgradeId.boost: Icons.bolt_rounded,
};

const _iconColors = <UpgradeId, Color>{
  UpgradeId.fireRate: Color(0xFF7DF9FF),
  UpgradeId.damage: Color(0xFFFF8A5B),
  UpgradeId.pierce: Color(0xFFE8ECFF),
  UpgradeId.orbitSpeed: Color(0xFFFFD23F),
  UpgradeId.planetHp: Color(0xFFFF6F8A),
  UpgradeId.regen: Color(0xFF7ED38A),
  UpgradeId.coinMult: Color(0xFFFFD23F),
  UpgradeId.satellites: Color(0xFF4FD1C5),
  UpgradeId.shockwave: Color(0xFF6FF3FF),
  UpgradeId.boost: Color(0xFFB57CFF),
};

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, this.fromRun = false});

  /// Opened from the results screen: show a "Launch" button.
  final bool fromRun;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  UpgradeId? _justBought;

  void _buy(UpgradeDef def) {
    if (services.save.buyUpgrade(def.id)) {
      services.audio.play(Sfx.buy);
      services.haptic(HapticKind.medium);
      setState(() => _justBought = def.id);
    } else {
      services.audio.play(Sfx.denied);
      services.haptic(HapticKind.light);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: services.save,
      builder: (context, _) {
        final d = services.save.data;
        return SpaceScaffold(
          title: 'UPGRADES',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(30)),
            child: CoinLabel(d.coins),
          ),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  // As many columns as fit at 400pt each (icon, the longest
                  // name and the price button), so names never truncate,
                  // e.g. on an unfolded iPhone Duo (about 669pt wide).
                  final cols = ((c.maxWidth - 32 + 12) ~/ (400 + 12)).clamp(1, 3);
                  // Grow cards with the system text size so nothing overflows.
                  final extent = 60 + MediaQuery.textScalerOf(context).scale(56);
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: extent,
                    ),
                    itemCount: upgradeDefs.length,
                    itemBuilder: (context, i) {
                      final def = upgradeDefs[i];
                      return _UpgradeCard(
                        def: def,
                        level: d.level(def.id),
                        coins: d.coins,
                        flash: _justBought == def.id,
                        onBuy: () => _buy(def),
                      );
                    },
                  );
                }),
              ),
              if (widget.fromRun)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: GameButton(
                      label: 'LAUNCH',
                      icon: Icons.rocket_launch_rounded,
                      big: true,
                      width: double.infinity,
                      color: Palette.green,
                      onTap: () => Navigator.of(context).pushReplacement(fadeRoute(const GameScreen())),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _UpgradeCard extends StatelessWidget {
  const _UpgradeCard({
    required this.def,
    required this.level,
    required this.coins,
    required this.flash,
    required this.onBuy,
  });

  final UpgradeDef def;
  final int level;
  final int coins;
  final bool flash;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final cost = def.costAt(level);
    final maxed = cost == null;
    final canBuy = !maxed && coins >= cost;
    final color = _iconColors[def.id]!;
    return TweenAnimationBuilder<double>(
      key: ValueKey('$level'),
      tween: Tween(begin: flash ? 1 : 0, end: 0),
      duration: const Duration(milliseconds: 500),
      builder: (_, glow, child) => Container(
        decoration: BoxDecoration(
          color: Palette.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Color.lerp(canBuy ? Palette.stroke : Palette.panelHi, Palette.yellow, glow)!, width: 2),
          boxShadow: glow > 0 ? [BoxShadow(color: Palette.yellow.withValues(alpha: 0.4 * glow), blurRadius: 20)] : null,
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(_icons[def.id], color: color, size: 32),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(def.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(RunConfig.effectText(def.id, level),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, color: Palette.textDim, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  _Pips(level: level, max: def.maxLevel, color: color),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 108,
              child: maxed
                  ? const Center(
                      child: Text('MAX', style: TextStyle(fontWeight: FontWeight.w900, color: Palette.green, fontSize: 18, letterSpacing: 2)))
                  : _BuyButton(cost: cost, enabled: canBuy, onTap: onBuy),
            ),
          ],
        ),
      ),
    );
  }
}

class _BuyButton extends StatelessWidget {
  const _BuyButton({required this.cost, required this.enabled, required this.onTap});
  final int cost;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Buy for $cost coins',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: enabled ? Palette.yellow : Palette.panelHi,
            borderRadius: BorderRadius.circular(24),
            boxShadow: enabled ? const [BoxShadow(color: Color(0xFF8C7116), offset: Offset(0, 4))] : null,
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CoinIcon(size: 18),
              const SizedBox(width: 6),
              Text(
                formatCoins(cost),
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: enabled ? const Color(0xFF1A1630) : Palette.textDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pips extends StatelessWidget {
  const _Pips({required this.level, required this.max, required this.color});
  final int level;
  final int max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < max; i++)
          Flexible(
            child: Container(
              height: 6,
              constraints: const BoxConstraints(maxWidth: 22),
              margin: const EdgeInsets.only(right: 3),
              decoration: BoxDecoration(
                color: i < level ? color : const Color(0x33FFFFFF),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
      ],
    );
  }
}
