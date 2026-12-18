import 'skins.dart';
import 'save_data.dart';
import 'upgrades.dart';

/// Capture mode for store screenshots and trailer footage. Everything here is
/// compile-time: a normal build (no --dart-define) has [enabled] false and the
/// game behaves exactly as shipped.
///
///   flutter build apk --release \
///     --dart-define=OG_SHOWCASE=true    # in-memory preset save, never written
///     --dart-define=OG_AUTOPLAY=true    # the bot plays real runs
///     --dart-define=OG_LEVEL=6          # every upgrade at this level (capped)
///     --dart-define=OG_WAVE=4           # first wave of each run
///     --dart-define=OG_COINS=18450
///     --dart-define=OG_SKINS=ember      # equipped planet skin
///     --dart-define=OG_SCREEN=game      # open game/shop/skins/settings/scores
class Showcase {
  static const enabled = bool.fromEnvironment('OG_SHOWCASE');
  static const autoplay = enabled && bool.fromEnvironment('OG_AUTOPLAY');
  static const level = int.fromEnvironment('OG_LEVEL', defaultValue: 0);
  static const startWave = enabled
      ? int.fromEnvironment('OG_WAVE', defaultValue: 1)
      : 1;
  static const coins = int.fromEnvironment('OG_COINS', defaultValue: 0);
  static const planet = String.fromEnvironment('OG_SKINS');
  static const bestWave = int.fromEnvironment('OG_BEST', defaultValue: 0);

  /// Opens this screen once after the intro: game, shop, skins, settings or scores.
  static const startScreen = enabled ? String.fromEnvironment('OG_SCREEN') : '';

  /// The save the capture build runs with: kept in memory only, so a capture
  /// session never touches a real player's progress.
  static SaveData presetSave() {
    final levels = {
      for (final u in UpgradeId.values)
        u: level.clamp(0, upgradeDef(u).maxLevel),
    };
    final p = planet.isEmpty ? planetSkins.first.id : planet;
    // Own the defaults plus the shown planet, so the skins screen still shows prices.
    final owned = <String>{
      'planet:terra',
      'satellite:teal',
      'bullet:white',
      'planet:$p',
    };
    return SaveData(
      coins: coins,
      levels: levels,
      bestWave: bestWave,
      owned: owned,
      planet: p,
      seenTutorial: true,
    );
  }
}
