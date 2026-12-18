import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/audio.dart';
import '../core/links.dart';
import '../core/services.dart';
import '../game/render/painter.dart';
import '../game/sim/enemy.dart';
import 'code_dialog.dart';
import 'theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset progress?', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text('This deletes your coins, upgrades, bought skins, best wave and top 10. Used codes stay used, and skins from codes are kept. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset', style: TextStyle(color: Palette.red, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok == true) {
      services.save.reset();
      services.audio.play(Sfx.overrun);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = services.save.data;
    return SpaceScaffold(
      title: 'SETTINGS',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Column(
                  children: [
                    _toggle(Icons.volume_up_rounded, 'Sound effects', d.sfx, (v) {
                      services.save.update((s) => s.sfx = v);
                      services.audio.sfxOn = v;
                    }),
                    _toggle(Icons.music_note_rounded, 'Music', d.music, (v) {
                      services.save.update((s) => s.music = v);
                      services.audio.setMusic(v);
                    }),
                    _toggle(Icons.vibration_rounded, 'Vibration', d.haptics, (v) {
                      services.save.update((s) => s.haptics = v);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GameButton(
                label: 'HOW TO PLAY',
                icon: Icons.help_outline_rounded,
                color: Palette.teal,
                onTap: () => Navigator.of(context).push(fadeRoute(const HowToPlayScreen())),
              ),
              const SizedBox(height: 16),
              GameButton(
                label: 'ENTER CODE',
                icon: Icons.password_rounded,
                color: Palette.purple,
                onTap: () => showDialog<void>(context: context, builder: (_) => const CodeDialog()),
              ),
              const SizedBox(height: 16),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Stats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    _stat('Best wave', '${d.bestWave}'),
                    _stat('Best run (coins)', formatCoins(d.bestScore)),
                    _stat('Runs played', '${d.runs}'),
                    _stat('Enemies destroyed', formatCoins(d.totalKills)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GameButton(
                label: 'RESET PROGRESS',
                icon: Icons.delete_forever_rounded,
                color: Palette.panelHi,
                textColor: Palette.red,
                onTap: _confirmReset,
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  _link('Privacy policy', Links.privacy),
                  _link('Terms of use', Links.terms),
                  _link('Support', Links.support),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Orbit Guard 1.1.0 · © RePass Cloud Pty Ltd\nArt and sound made in code.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Palette.textDim, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggle(IconData icon, String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Icon(icon, color: Palette.textDim),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
        Switch(
          value: value,
          onChanged: (v) {
            onChanged(v);
            services.audio.play(Sfx.click);
            setState(() {});
          },
        ),
      ],
    );
  }

  Widget _link(String label, String url) => TextButton(
        onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        child: Text(label, style: const TextStyle(color: Palette.teal, fontWeight: FontWeight.w700)),
      );

  Widget _stat(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label, style: const TextStyle(color: Palette.textDim, fontSize: 15))),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ],
        ),
      );
}

/// Controls and an illustrated enemy guide.
class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({super.key});

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends State<HowToPlayScreen> with SingleTickerProviderStateMixin {
  final _painter = WorldPainter();
  final _time = ValueNotifier<double>(0);
  late final _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6);

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  static const _guide = <(EnemyType, String, String)>[
    (EnemyType.rock, 'Rock', 'Slow and straight. One good shot.'),
    (EnemyType.bigRock, 'Big rock', 'Tough. Splits into two rocks when destroyed.'),
    (EnemyType.saucer, 'Saucer', 'Spirals in. Lead it with your orbit.'),
    (EnemyType.comet, 'Comet', 'Very fast. A red line warns you 1 second ahead.'),
    (EnemyType.drone, 'Shield drone', 'Its shield turns to face your satellite. Orbit past it and hit it from behind.'),
    (EnemyType.boss, 'Mothership', 'Every 5th wave. Circles the planet dropping saucers.'),
  ];

  @override
  Widget build(BuildContext context) {
    return SpaceScaffold(
      title: 'HOW TO PLAY',
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Controls', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                    SizedBox(height: 10),
                    _Bullet(icon: Icons.touch_app_rounded, text: 'Tap anywhere to reverse the satellite\'s orbit.'),
                    _Bullet(icon: Icons.gps_fixed_rounded, text: 'Your satellite fires outward automatically. Get to the next threat first.'),
                    _Bullet(icon: Icons.bolt_rounded, text: 'With Orbit boost, hold to speed up. It uses energy.'),
                    _Bullet(icon: Icons.star_rounded, text: 'A perfect wave (no planet damage) adds +1x to your coin multiplier.'),
                    _Bullet(icon: Icons.upgrade_rounded, text: 'Coins are kept after every run. Spend them on upgrades.'),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final (type, name, text) in _guide)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Panel(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 84,
                          height: 72,
                          child: CustomPaint(painter: _EnemyPreview(_painter, type, _time)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(text, style: const TextStyle(color: Palette.textDim, fontSize: 14, height: 1.3)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Palette.yellow, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15, height: 1.35))),
          ],
        ),
      );
}

class _EnemyPreview extends CustomPainter {
  _EnemyPreview(this.painter, this.type, this.time) : super(repaint: time);
  final WorldPainter painter;
  final EnemyType type;
  final ValueNotifier<double> time;
  late final Enemy _e = () {
    final st = enemyStats[type]!;
    final e = Enemy(type: type, pos: Offset.zero, vel: const Offset(-1, 0.4), hp: st.hp, radius: st.radius, speed: 1, seed: 0.3);
    e.shieldAngle = math.pi * 0.9;
    return e;
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final st = enemyStats[type]!;
    final extent = type == EnemyType.boss ? st.radius * 3.4 : (type == EnemyType.comet ? st.radius * 8 : st.radius * 3);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / extent);
    if (type == EnemyType.comet) canvas.translate(-st.radius * 2.5, 0);
    _e.rotation = time.value * 0.6;
    if (type == EnemyType.drone) _e.shieldAngle = math.pi * 0.9 + math.sin(time.value) * 0.6;
    painter.paintEnemyPreview(canvas, _e, time.value);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EnemyPreview old) => false;
}
