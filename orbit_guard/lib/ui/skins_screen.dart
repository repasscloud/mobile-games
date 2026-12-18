import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/audio.dart';
import '../core/services.dart';
import '../core/skins.dart';
import '../game/render/painter.dart';
import 'theme.dart';

class SkinsScreen extends StatefulWidget {
  const SkinsScreen({super.key});

  @override
  State<SkinsScreen> createState() => _SkinsScreenState();
}

class _SkinsScreenState extends State<SkinsScreen> with SingleTickerProviderStateMixin {
  final _painter = WorldPainter();
  final _time = ValueNotifier<double>(0);
  late final Ticker _ticker;
  SkinKind _tab = SkinKind.planet;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) => _time.value = e.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  void _select(SkinKind kind, String id, int cost) {
    final owned = services.save.owns(kind, id);
    if (services.save.buyOrEquip(kind, id, cost)) {
      services.audio.play(owned ? Sfx.click : Sfx.buy);
      services.haptic(owned ? HapticKind.tick : HapticKind.medium);
    } else {
      services.audio.play(Sfx.denied);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: services.save,
      builder: (context, _) {
        final d = services.save.data;
        final items = switch (_tab) {
          SkinKind.planet => [for (final s in planetSkins) (s.id, s.name, s.cost)],
          SkinKind.satellite => [for (final s in satelliteSkins) (s.id, s.name, s.cost)],
          SkinKind.bullet => [for (final s in bulletSkins) (s.id, s.name, s.cost)],
        };
        return SpaceScaffold(
          title: 'SKINS',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: Palette.panel, borderRadius: BorderRadius.circular(30)),
            child: CoinLabel(d.coins),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    for (final k in SkinKind.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _TabChip(
                            label: switch (k) {
                              SkinKind.planet => 'Planet',
                              SkinKind.satellite => 'Satellite',
                              SkinKind.bullet => 'Shots',
                            },
                            selected: _tab == k,
                            onTap: () {
                              clickSound();
                              setState(() => _tab = k);
                            },
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(builder: (context, c) {
                  final cols = (c.maxWidth / 190).floor().clamp(2, 5);
                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.78,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, i) {
                      final (id, name, cost) = items[i];
                      final owned = services.save.owns(_tab, id);
                      final equipped = services.save.isEquipped(_tab, id);
                      return _SkinCard(
                        name: name,
                        cost: cost,
                        owned: owned,
                        codeOnly: isCodeOnly(_tab, id),
                        equipped: equipped,
                        affordable: d.coins >= cost,
                        onTap: () => _select(_tab, id, cost),
                        preview: SizedBox.expand(
                          child: CustomPaint(painter: _PreviewPainter(_painter, _tab, id, _time)),
                        ),
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? Palette.yellow : Palette.panel,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selected ? Palette.yellow : Palette.stroke, width: 2),
        ),
        child: Text(label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: selected ? const Color(0xFF1A1630) : Palette.text,
            )),
      ),
    );
  }
}

class _SkinCard extends StatelessWidget {
  const _SkinCard({
    required this.name,
    required this.cost,
    required this.owned,
    required this.codeOnly,
    required this.equipped,
    required this.affordable,
    required this.onTap,
    required this.preview,
  });

  final String name;
  final int cost;
  final bool owned;
  final bool codeOnly;
  final bool equipped;
  final bool affordable;
  final VoidCallback onTap;
  final Widget preview;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Palette.panel,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: equipped ? Palette.yellow : Palette.stroke, width: equipped ? 3 : 2),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Expanded(child: preview),
            Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 6),
            SizedBox(
              height: 32,
              child: equipped
                  ? const Center(child: Text('EQUIPPED', style: TextStyle(color: Palette.yellow, fontWeight: FontWeight.w900, letterSpacing: 1.5)))
                  : owned
                      ? const Center(child: Text('Tap to equip', style: TextStyle(color: Palette.textDim, fontWeight: FontWeight.w600)))
                      : codeOnly
                      ? const Center(child: Text('Needs a code', style: TextStyle(color: Palette.textDim, fontWeight: FontWeight.w600)))
                      : Container(
                          decoration: BoxDecoration(
                            color: affordable ? Palette.yellow : Palette.panelHi,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CoinIcon(size: 16),
                              const SizedBox(width: 6),
                              Text(formatCoins(cost),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: affordable ? const Color(0xFF1A1630) : Palette.textDim)),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewPainter extends CustomPainter {
  _PreviewPainter(this.painter, this.kind, this.id, this.time) : super(repaint: time);
  final WorldPainter painter;
  final SkinKind kind;
  final String id;
  final ValueNotifier<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    final s = size.shortestSide;
    switch (kind) {
      case SkinKind.planet:
        canvas.scale(s / 300);
        painter.paintPlanetBody(canvas, planetSkin(id), time.value);
      case SkinKind.satellite:
        canvas.scale(s / 110);
        canvas.rotate(-0.5);
        painter.paintSatellite(canvas, satelliteSkin(id));
      case SkinKind.bullet:
        canvas.scale(s / 110);
        canvas.rotate(-0.4);
        painter.paintBulletPreview(canvas, bulletSkin(id));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PreviewPainter old) => old.id != id || old.kind != kind;
}
