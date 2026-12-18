import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/audio.dart';
import '../core/services.dart';
import '../game/orbit_game.dart';
import 'hud.dart';
import 'name_entry.dart';
import 'shop_screen.dart';
import 'theme.dart';
import 'ui_zoom.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

enum _Overlay { none, paused, results, nameEntry }

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late OrbitGame _game;
  _Overlay _overlay = _Overlay.none;
  int _banked = 0;

  /// Stats already saved for this run; see [_record].
  bool _recorded = false;
  int _recordedKills = 0;
  bool _scoreSaved = false;

  /// What the player chose on the results screen, run after name entry.
  VoidCallback? _afterName;
  bool _reviving = false;
  bool _newBest = false;
  Timer? _resultsTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _newGame();
  }

  void _newGame() {
    _game = OrbitGame(
      config: services.save.data.runConfig,
      skins: currentSkins(),
      onOverrun: _onOverrun,
    );
    _banked = 0;
    _recorded = false;
    _recordedKills = 0;
    _scoreSaved = false;
    _afterName = null;
    _newBest = false;
  }

  @override
  void dispose() {
    _resultsTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _bank();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive || state == AppLifecycleState.hidden) {
      _bank();
      if (_overlay == _Overlay.none && !_game.sim.isOver) _pause();
    }
  }

  /// Moves coins earned so far this run into the save, so nothing is lost if
  /// the app is closed mid-run.
  void _bank() {
    final delta = _game.sim.runCoins - _banked;
    if (delta > 0) {
      _banked += delta;
      services.save.addCoins(delta);
    }
  }

  /// Saves this run's stats. Called at every overrun, so a run is safe even if
  /// the app closes on the results screen; after a revive only the difference
  /// is added.
  void _record() {
    final sim = _game.sim;
    if (sim.wave == 0) return;
    services.save.recordRun(
      wave: sim.wave,
      score: sim.runCoins,
      kills: sim.kills - _recordedKills,
      continued: _recorded,
    );
    _recorded = true;
    _recordedKills = sim.kills;
  }

  void _saveScore(String name) {
    if (_scoreSaved) return;
    _scoreSaved = true;
    services.save.addScore(name: name, score: _game.sim.score, wave: _game.sim.wave);
  }

  bool get _madeTop10 => !_scoreSaved && services.save.data.scores.rankFor(_game.sim.score) != null;

  /// Leaving the results screen ends the run for good (no more revive), so
  /// this is when a top 10 score asks for letters.
  void _leaveResults(VoidCallback next) {
    if (!_madeTop10) return next();
    setState(() {
      _afterName = next;
      _overlay = _Overlay.nameEntry;
    });
  }

  void _onNameEntered(String name) {
    final next = _afterName;
    if (next == null) return; // a second tap on DONE
    _afterName = null;
    _saveScore(name);
    next();
  }

  /// Ends a run from the pause menu: no prompt, the last letters are used.
  void _abandonRun() {
    if (_game.sim.isOver) return;
    _record();
    _saveScore(services.save.data.lastName);
  }

  void _onOverrun() {
    _bank();
    _resultsTimer?.cancel();
    _resultsTimer = Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      _newBest = _game.sim.wave > services.save.data.bestWave;
      _record();
      if (!services.save.data.seenTutorial) services.save.update((d) => d.seenTutorial = true);
      setState(() => _overlay = _Overlay.results);
    });
  }

  void _pause() {
    if (_game.sim.isOver) return; // the results screen is on its way
    _game.gamePaused = true;
    _game.sim.pressUp();
    services.audio.pauseAll(true);
    setState(() => _overlay = _Overlay.paused);
  }

  void _resume() {
    _game.gamePaused = false;
    services.audio.pauseAll(false);
    setState(() => _overlay = _Overlay.none);
  }

  void _restart() {
    _bank();
    _abandonRun();
    services.audio.pauseAll(false);
    setState(() {
      _overlay = _Overlay.none;
      _newGame();
    });
  }

  void _quit() {
    _bank();
    _abandonRun();
    services.audio.pauseAll(false);
    Navigator.of(context).pop();
  }

  Future<void> _revive() async {
    if (_reviving) return;
    setState(() => _reviving = true);
    final ok = await services.ads.showRewarded('emergency_shield');
    if (!mounted) return;
    setState(() => _reviving = false);
    if (!ok || _overlay != _Overlay.results) return; // the player moved on
    _game.revive();
    setState(() => _overlay = _Overlay.none);
  }

  void _openShop() {
    Navigator.of(context).pushReplacement(fadeRoute(const ShopScreen(fromRun: true)));
  }

  @override
  Widget build(BuildContext context) {
    // Centred on the whole screen even with a one-sided inset (folded Duo).
    return SymmetricInsets(child: PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_overlay == _Overlay.none) {
          _pause();
        } else if (_overlay == _Overlay.paused) {
          _resume();
        }
      },
      child: Scaffold(
        backgroundColor: Palette.bgDeep,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _game.pressDown(),
              onPointerUp: (_) => _game.pressUp(),
              onPointerCancel: (_) => _game.pressUp(),
              child: GameWidget(key: ObjectKey(_game), game: _game),
            ),
            if (_overlay == _Overlay.none || _overlay == _Overlay.paused) Hud(game: _game, onPause: _pause),
            if (_overlay == _Overlay.paused)
              _PauseOverlay(onResume: _resume, onRestart: _restart, onQuit: _quit),
            if (_overlay == _Overlay.results)
              _ResultsOverlay(
                wave: _game.sim.wave,
                score: _game.sim.score,
                top10: _madeTop10,
                kills: _game.sim.kills,
                coins: _game.sim.runCoins,
                perfectWaves: _game.sim.perfectWaves,
                newBest: _newBest,
                canRevive: !_game.sim.reviveUsed,
                reviving: _reviving,
                onRevive: _revive,
                onAgain: () => _leaveResults(_restart),
                onShop: () => _leaveResults(_openShop),
                onMenu: () => _leaveResults(_quit),
              ),
            if (_overlay == _Overlay.nameEntry)
              _Dim(
                child: NameEntry(
                  initial: services.save.data.lastName,
                  score: _game.sim.score,
                  rank: services.save.data.scores.rankFor(_game.sim.score) ?? 0,
                  onDone: _onNameEntered,
                ),
              ),
          ],
        ),
      ),
    ));
  }
}

class _Dim extends StatelessWidget {
  const _Dim({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      builder: (_, t, c) => Opacity(opacity: t, child: c),
      child: Container(
        color: const Color(0xB3060915),
        child: SafeArea(
          child: FoldSafe(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatefulWidget {
  const _PauseOverlay({required this.onResume, required this.onRestart, required this.onQuit});
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onQuit;

  @override
  State<_PauseOverlay> createState() => _PauseOverlayState();
}

class _PauseOverlayState extends State<_PauseOverlay> {
  @override
  Widget build(BuildContext context) {
    final d = services.save.data;
    return _Dim(
      child: Panel(
        padding: const EdgeInsets.all(26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('PAUSED', textAlign: TextAlign.center, style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 4)),
            const SizedBox(height: 22),
            GameButton(label: 'RESUME', icon: Icons.play_arrow_rounded, onTap: widget.onResume, big: true),
            const SizedBox(height: 14),
            GameButton(label: 'RESTART', icon: Icons.refresh_rounded, onTap: widget.onRestart, color: Palette.teal),
            const SizedBox(height: 14),
            GameButton(label: 'MENU', icon: Icons.home_rounded, onTap: widget.onQuit, color: Palette.panelHi, textColor: Palette.text),
            const SizedBox(height: 18),
            _toggle('Sound effects', d.sfx, (v) {
              services.save.update((s) => s.sfx = v);
              services.audio.sfxOn = v;
            }),
            _toggle('Music', d.music, (v) {
              services.save.update((s) => s.music = v);
              services.audio.setMusic(v);
              services.audio.pauseAll(true);
            }),
            _toggle('Vibration', d.haptics, (v) => services.save.update((s) => s.haptics = v)),
          ],
        ),
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return Row(
      children: [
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
}

class _ResultsOverlay extends StatelessWidget {
  const _ResultsOverlay({
    required this.wave,
    required this.score,
    required this.top10,
    required this.kills,
    required this.coins,
    required this.perfectWaves,
    required this.newBest,
    required this.canRevive,
    required this.reviving,
    required this.onRevive,
    required this.onAgain,
    required this.onShop,
    required this.onMenu,
  });

  final int wave;
  final int score;
  final bool top10;
  final int kills;
  final int coins;
  final int perfectWaves;
  final bool newBest;
  final bool canRevive;
  final bool reviving;
  final VoidCallback onRevive;
  final VoidCallback onAgain;
  final VoidCallback onShop;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final d = services.save.data;
    final affordable = _affordableUpgrades();
    return _Dim(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('OVERRUN',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w900,
                letterSpacing: 6,
                color: Palette.red,
                shadows: [Shadow(color: Color(0x99FF4D5E), blurRadius: 24)],
              )),
          if (newBest)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('NEW BEST WAVE!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Palette.yellow, letterSpacing: 2)),
            ),
          if (top10)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('TOP 10 SCORE!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Palette.teal, letterSpacing: 2)),
            ),
          const SizedBox(height: 18),
          Panel(
            child: Column(
              children: [
                _stat('Score', formatCoins(score)),
                _stat('Wave reached', '$wave', sub: 'Best ${d.bestWave}'),
                _stat('Enemies destroyed', '$kills'),
                _stat('Perfect waves', '$perfectWaves'),
                const Divider(color: Palette.stroke, height: 22),
                Row(
                  children: [
                    const Expanded(child: Text('Coins earned', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                    _CountUp(value: coins),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (canRevive) ...[
            GameButton(
              label: reviving ? 'DEPLOYING SHIELD…' : 'EMERGENCY SHIELD',
              icon: Icons.shield_rounded,
              color: Palette.teal,
              onTap: reviving ? null : onRevive,
              big: true,
            ),
            const Padding(
              padding: EdgeInsets.only(top: 6, bottom: 12),
              child: Text('Revive with full HP (once per run)',
                  textAlign: TextAlign.center, style: TextStyle(color: Palette.textDim, fontSize: 13)),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: GameButton(
                  label: affordable > 0 ? 'UPGRADE ($affordable)' : 'UPGRADE',
                  icon: Icons.upgrade_rounded,
                  onTap: onShop,
                  color: affordable > 0 ? Palette.yellow : Palette.panelHi,
                  textColor: affordable > 0 ? const Color(0xFF1A1630) : Palette.text,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GameButton(label: 'AGAIN', icon: Icons.replay_rounded, onTap: onAgain, color: Palette.green),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              clickSound();
              onMenu();
            },
            child: const Text('Main menu', style: TextStyle(color: Palette.textDim, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  int _affordableUpgrades() => countAffordableUpgrades(services.save.data);

  Widget _stat(String label, String value, {String? sub}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 16, color: Palette.textDim))),
          if (sub != null) Text('$sub   ', style: const TextStyle(fontSize: 13, color: Palette.textDim)),
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _CountUp extends StatelessWidget {
  const _CountUp({required this.value});
  final int value;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: Duration(milliseconds: (600 + value).clamp(600, 1600)),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => CoinLabel(v.round(), size: 24),
    );
  }
}
