import 'package:flutter/material.dart';

import '../core/services.dart';
import '../game/orbit_game.dart';
import 'theme.dart';

/// In-game heads-up display: coins, multiplier, wave, pause, banners, hints.
class Hud extends StatelessWidget {
  const Hud({super.key, required this.game, required this.onPause});

  final OrbitGame game;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final hud = game.hud;
    final wide = MediaQuery.sizeOf(context).shortestSide >= 600;
    final scale = wide ? 1.25 : 1.0;
    return SafeArea(
      child: FoldSafe(
        child: ListenableBuilder(
          listenable: hud,
          builder: (context, _) {
            final banked = services.save.data.coins;
            return Stack(
              children: [
                // Top bar.
                Positioned(
                  left: 12,
                  right: 12,
                  top: 8,
                  child: Row(
                    children: [
                      IgnorePointer(
                        child: _Pill(
                          scale: scale,
                          child: CoinLabel(banked + hud.coins, size: 19 * scale),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IgnorePointer(
                        child: _MultiplierPill(value: hud.multiplier, scale: scale),
                      ),
                      const Spacer(),
                      IgnorePointer(
                        child: Text(
                          hud.wave == 0 ? 'Get ready' : 'Wave ${hud.wave}',
                          style: TextStyle(fontSize: 20 * scale, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 12),
                      RoundIconButton(icon: Icons.pause_rounded, tooltip: 'Pause', onTap: onPause, size: 46 * scale),
                    ],
                  ),
                ),
                if (hud.bossActive)
                  Positioned(
                    key: const ValueKey('bossBar'),
                    left: 0,
                    right: 0,
                    top: 66 * scale,
                    child: IgnorePointer(child: Center(child: _BossBar(fraction: hud.bossHp, scale: scale))),
                  ),
                // Wave / perfect banners.
                _bannerPositioned(context, hud, scale),
                // Bottom: boost energy.
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 18,
                  child: IgnorePointer(
                    child: hud.boostUnlocked ? _EnergyBar(value: hud.energy, scale: scale) : const SizedBox.shrink(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Portrait: above the orbit. Wide screens: in the free space on the left,
/// so the banner never covers the planet.
// Keyed so the banner keeps its state when the boss bar above it in the
// Stack comes and goes (otherwise the last banner replays when a boss dies).
const _bannerKey = ValueKey('banner');

Widget _bannerPositioned(BuildContext context, HudModel hud, double scale) {
  final size = MediaQuery.sizeOf(context);
  final banner = IgnorePointer(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: _Banner(key: ValueKey(hud.bannerId), text: hud.banner, sub: hud.subBanner, scale: scale),
    ),
  );
  if (size.width > size.height * 1.2) {
    final side = (size.width - size.height * 0.62) / 2;
    return Positioned(key: _bannerKey, left: 8, width: side - 16, top: size.height * 0.38, child: banner);
  }
  return Positioned(key: _bannerKey, left: 8, right: 8, top: size.height * 0.17, child: banner);
}

class _Pill extends StatelessWidget {
  const _Pill({required this.child, required this.scale});
  final Widget child;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: 14 * scale, vertical: 8 * scale),
        decoration: BoxDecoration(
          color: const Color(0xCC0E1226),
          borderRadius: BorderRadius.circular(30),
        ),
        child: child,
      );
}

class _MultiplierPill extends StatelessWidget {
  const _MultiplierPill({required this.value, required this.scale});
  final double value;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final text = 'x${value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '')}';
    return TweenAnimationBuilder<double>(
      key: ValueKey(text),
      tween: Tween(begin: 1.35, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16 * scale, vertical: 7 * scale),
        decoration: BoxDecoration(
          color: Palette.yellow,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Palette.yellow.withValues(alpha: 0.4), blurRadius: 12)],
        ),
        child: Text(text,
            style: TextStyle(color: const Color(0xFF1A1630), fontSize: 18 * scale, fontWeight: FontWeight.w900)),
      ),
    );
  }
}

class _BossBar extends StatelessWidget {
  const _BossBar({required this.fraction, required this.scale});
  final double fraction;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('MOTHERSHIP',
            style: TextStyle(fontSize: 13 * scale, fontWeight: FontWeight.w900, letterSpacing: 3, color: const Color(0xFFFF7AB6))),
        const SizedBox(height: 4),
        Container(
          width: 220 * scale,
          height: 12 * scale,
          decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(8)),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: fraction,
            heightFactor: 1,
            child: Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFF5E9A), Color(0xFFFF9BC6)]),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Banner extends StatefulWidget {
  const _Banner({super.key, required this.text, required this.sub, required this.scale});
  final String text;
  final String sub;
  final double scale;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))
    ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.text.isEmpty) return const SizedBox.shrink();
    final perfect = widget.text == 'PERFECT!';
    final boss = widget.text == 'BOSS WAVE';
    final color = perfect ? Palette.yellow : (boss ? const Color(0xFFFF7AB6) : Palette.text);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final inT = (t / 0.15).clamp(0.0, 1.0);
        final outT = ((t - 0.75) / 0.25).clamp(0.0, 1.0);
        final opacity = (inT * (1 - outT)).clamp(0.0, 1.0);
        final s = 0.6 + 0.4 * Curves.easeOutBack.transform(inT);
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: s,
            child: Column(
              children: [
                Text(
                  widget.text,
                  style: TextStyle(
                    fontSize: 46 * widget.scale,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 5,
                    color: color,
                    shadows: [Shadow(color: color.withValues(alpha: 0.6), blurRadius: 22)],
                  ),
                ),
                if (widget.sub.isNotEmpty)
                  Text(widget.sub,
                      style: TextStyle(fontSize: 16 * widget.scale, color: Palette.textDim, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EnergyBar extends StatelessWidget {
  const _EnergyBar({required this.value, required this.scale});
  final double value;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.bolt_rounded, color: Palette.teal, size: 22 * scale),
        const SizedBox(width: 6),
        Container(
          width: 160 * scale,
          height: 10 * scale,
          decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(6)),
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(color: Palette.teal, borderRadius: BorderRadius.circular(6)),
            ),
          ),
        ),
      ],
    );
  }
}
