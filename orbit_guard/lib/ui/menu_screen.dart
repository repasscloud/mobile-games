import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/services.dart';
import '../core/showcase.dart';
import '../core/upgrades.dart';
import '../game/orbit_game.dart';
import 'game_screen.dart';
import 'scores_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'skins_screen.dart';
import 'theme.dart';
import 'ui_zoom.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  late OrbitGame _demo = _makeDemo();
  static bool _showcaseOpened = false;

  @override
  void initState() {
    super.initState();
    // Capture mode only: jump straight to a screen (no taps on iOS simulators).
    if (Showcase.startScreen.isNotEmpty && !_showcaseOpened) {
      _showcaseOpened = true;
      final page = switch (Showcase.startScreen) {
        'game' => const GameScreen(),
        'shop' => const ShopScreen(),
        'skins' => const SkinsScreen(),
        'settings' => const SettingsScreen(),
        'scores' => const ScoresScreen(),
        _ => null,
      };
      if (page != null) WidgetsBinding.instance.addPostFrameCallback((_) => _go(page));
    }
  }

  OrbitGame _makeDemo() => OrbitGame(
        config: RunConfig.fromLevels(const {UpgradeId.fireRate: 4, UpgradeId.satellites: 1, UpgradeId.planetHp: 4}),
        skins: currentSkins(),
        demo: true,
      );

  Future<void> _go(Widget page) async {
    await Navigator.of(context).push(fadeRoute(page));
    // Pick up skin changes.
    if (mounted) setState(() => _demo = _makeDemo());
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final landscape = size.width > size.height * 1.15;
    // Real insets (outside SymmetricInsets): with a camera on one side only
    // (folded iPhone Duo) the settings cog sits in that strip, below the
    // camera, within easy reach instead of up in the top bar.
    final raw = MediaQuery.paddingOf(context);
    final camRight = raw.right - raw.left > 24;
    final camLeft = raw.left - raw.right > 24;
    _cogInStrip = camRight || camLeft;
    final cam = camRight ? raw.right : raw.left;
    // Centred on the whole screen even with a one-sided inset (folded Duo).
    return SymmetricInsets(child: Scaffold(
      backgroundColor: Palette.bgDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(child: GameWidget(key: ObjectKey(_demo), game: _demo)),
          // Dim so the menu reads clearly.
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xCC080B1C), Color(0x55080B1C), Color(0x33080B1C), Color(0xDD080B1C)],
                  stops: [0, 0.3, 0.6, 1],
                ),
              ),
            ),
          ),
          SafeArea(
            child: FoldSafe(
              child: ListenableBuilder(
                listenable: services.save,
                builder: (context, _) => landscape ? _landscape(context) : _portrait(context),
              ),
            ),
          ),
          if (_cogInStrip)
            Positioned(
              top: raw.top + cam + 8,
              right: camRight ? (cam - 48) / 2 : null,
              left: camLeft ? (cam - 48) / 2 : null,
              child: _cog(),
            ),
        ],
      ),
    ));
  }

  bool _cogInStrip = false;

  Widget _cog() => RoundIconButton(icon: Icons.settings_rounded, tooltip: 'Settings', onTap: () => _go(const SettingsScreen()));

  Widget _topBar() {
    final d = services.save.data;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: const Color(0xCC0E1226), borderRadius: BorderRadius.circular(30)),
            child: CoinLabel(d.coins),
          ),
          const Spacer(),
          RoundIconButton(
            icon: Icons.emoji_events_rounded,
            tooltip: 'Top 10',
            onTap: () => _go(const ScoresScreen()),
          ),
          if (!_cogInStrip) ...[const SizedBox(width: 10), _cog()],
        ],
      ),
    );
  }

  Widget _title() {
    final d = services.save.data;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FittedBox(
          child: Text('ORBIT\nGUARD',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w900,
                letterSpacing: 8,
                height: 0.95,
                color: Palette.text,
                shadows: [
                  Shadow(color: Color(0xFF3B7DDD), blurRadius: 28),
                  Shadow(color: Color(0xFF1A1630), offset: Offset(0, 5)),
                ],
              )),
        ),
        const SizedBox(height: 10),
        Text(
          d.bestWave > 0 ? 'Best wave ${d.bestWave}' : 'Protect the planet. One tap.',
          style: const TextStyle(color: Palette.textDim, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 1),
        ),
      ],
    );
  }

  Widget _buttons() {
    final affordable = countAffordableUpgrades(services.save.data);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameButton(label: 'PLAY', icon: Icons.play_arrow_rounded, big: true, onTap: () => _go(const GameScreen())),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final upgrades = GameButton(
              label: affordable > 0 ? 'UPGRADES ($affordable)' : 'UPGRADES',
              color: Palette.teal,
              onTap: () => _go(const ShopScreen()),
            );
            final skins = GameButton(
              label: 'SKINS',
              color: Palette.purple,
              onTap: () => _go(const SkinsScreen()),
            );
            // Too narrow for both side by side (folded iPhone Duo): stack them.
            if (c.maxWidth < 300) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [upgrades, const SizedBox(height: 12), skins],
              );
            }
            return Row(
              children: [
                Expanded(child: upgrades),
                const SizedBox(width: 12),
                Expanded(child: skins),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _portrait(BuildContext context) {
    return Column(
      children: [
        _topBar(),
        const SizedBox(height: 24),
        _title(),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: _buttons(),
        ),
      ],
    );
  }

  Widget _landscape(BuildContext context) {
    return Column(
      children: [
        _topBar(),
        Expanded(
          child: Row(
            children: [
              Expanded(child: Center(child: _title())),
              const Expanded(child: SizedBox()),
              Expanded(child: Center(child: Padding(padding: const EdgeInsets.all(24), child: _buttons()))),
            ],
          ),
        ),
      ],
    );
  }
}
