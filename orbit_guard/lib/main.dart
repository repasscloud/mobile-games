import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/ads.dart';
import 'core/audio.dart';
import 'core/save_data.dart';
import 'core/services.dart';
import 'core/showcase.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  applyOrientationPolicy();

  final save = Showcase.enabled ? SaveService.memory(Showcase.presetSave()) : await SaveService.load();
  final audio = AudioService()
    ..sfxOn = save.data.sfx
    ..musicOn = save.data.music;
  Services.instance = Services(save: save, audio: audio, ads: StubAdService());

  runApp(const OrbitGuardApp());

  // Audio loads after the first frame so start-up stays fast.
  await audio.init();
  audio.startMusic();
}

/// Phones play in portrait. Tablets and unfolded foldables (shortest side
/// 600+ logical pixels) may rotate freely. Re-applied whenever the window
/// changes size, e.g. when a foldable is opened or closed.
void applyOrientationPolicy() {
  final views = WidgetsBinding.instance.platformDispatcher.views;
  if (views.isEmpty) return;
  final v = views.first;
  final size = v.physicalSize / v.devicePixelRatio;
  if (size.isEmpty) return;
  final large = size.shortestSide >= 600;
  SystemChrome.setPreferredOrientations(
    large ? const [] : const [DeviceOrientation.portraitUp],
  );
}
