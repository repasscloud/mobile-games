# Orbit Guard

A one-tap planet defence arcade game for phones, tablets and foldables, built with Flutter and Flame.
Design doc: [`../ideas/03-orbit-guard.md`](../ideas/03-orbit-guard.md).

A satellite orbits your planet and fires outward on its own. Tap anywhere to reverse the orbit. Enemies converge from every
side; get to the next threat first. Coins × multiplier pay for permanent upgrades between runs.

<p>
  <img src="docs/screenshots/01-menu.png" width="200">
  <img src="docs/screenshots/02-gameplay.png" width="200">
  <img src="docs/screenshots/05-upgrades.png" width="200">
  <img src="docs/screenshots/09-all-enemies.png" width="200">
</p>

## Run it

```sh
cd orbit_guard
frk devices                          # list phones, emulators and simulators
frk run <device>                     # hot-reload development run
frk build --deploy <device>          # release-mode build, debug-signed, install and launch
flutter test                         # unit and widget tests
```

`frk build` raises the build number in `pubspec.yaml` on every build. Add `--no-bump` while iterating.

## Releasing

frk is set up: `release.yaml`, `CHANGELOG.md`, and the opt-in signing snippet in `android/app/build.gradle.kts`.
The only missing piece is the upload key, which you create yourself:

```sh
frk keys init android     # once: creates ~/.android-keys/orbit-guard/ and its private settings file
frk doctor                # every line should be ✓
frk release v1.0.0 android --dry-run
```

## Project layout

```
lib/
  main.dart, app.dart     start-up, orientation policy, lifecycle
  core/                   shared systems for every game in this repo:
    upgrades.dart         upgrade table, cost curves, RunConfig (all balance numbers)
    save_data.dart        JSON save (coins, levels, bests, skins, settings)
    audio.dart            flutter_soloud SFX and music
    ads.dart              AdService interface + StubAdService (rewarded "Emergency shield")
    showcase.dart         compile-time capture mode for store screenshots and trailer footage
    links.dart            privacy policy, terms and support URLs
    skins.dart, services.dart
  game/
    sim/                  pure-Dart simulation (no Flutter): sim, enemies, waves, autopilot
    render/               Canvas vector renderer and visual effects
    orbit_game.dart       Flame game: runs the sim, turns events into FX, sound and haptics
  ui/                     intro, menu, HUD, pause/results, shop, skins, settings, how to play
tool/
  gen_sfx.dart            synthesises every sound effect and the music loop -> assets/audio/
  gen_icon.dart           draws the app icon and splash images -> assets/icon/, assets/brand/
  balance_test.dart       headless 40-run progression report (flutter test tool/balance_test.dart)
  showcase_test.dart      renders every enemy type to build/showcase.png for visual review
  store_assets.py         store, social, YouTube and website images -> store/images/
  make_videos.py          trailer + two Shorts with voice-over -> store/video/
  check_store_text.py     checks listing text against store length limits
store/
  listing.md              store listing text and Play Console / App Store Connect answers
  release-notes.md        "What's new" text for each release
  social-posts.md         launch post copy for X, Instagram and LinkedIn
  leaderboard-notes.md    design notes for the future global high-score board
  images/                 generated images (see images/README.md for upload slots)
  raw/                    the real screenshots the images are made from
  video/                  video scripts, captions, YouTube metadata (MP4s are git-ignored)
```

All art is drawn in code. All sound is synthesised by `tool/gen_sfx.dart`. Regenerate with:

```sh
dart run tool/gen_sfx.dart
dart run tool/gen_icon.dart && dart run flutter_launcher_icons && dart run flutter_native_splash:create
```

## Tuning

| What | Where |
|---|---|
| Upgrade costs, caps, effects | `lib/core/upgrades.dart` (`upgradeDefs`, `RunConfig.fromLevels`) |
| Enemy HP, speed, damage, coins | `lib/game/sim/enemy.dart` (`enemyStats`) |
| Wave size, spawn rate, HP and speed curves, enemy mix | `lib/game/sim/wave_table.dart` |
| Perfect-wave bonus cap, per-wave coin bonus | `lib/game/sim/sim.dart` (`maxPerfectBonus`, `coinValue`) |

After changing numbers, run `flutter test tool/balance_test.dart` to see the effect on a 40-run progression.
Build with `--dart-define=OG_PERF=true` to log frames per second to the console.

## Store material

Legal pages are shared by every RePass Cloud game:
https://repasscloud.com/legal/games-privacy/ and https://repasscloud.com/legal/games-terms/
(source in the `repasscloud.github.io` repo).

```sh
python3 tool/check_store_text.py     # listing text limits
python3 tool/store_assets.py         # all images, size-checked
python3 tool/make_videos.py          # needs store/video/footage/{early,late,ipad}.mp4, see store/video/scripts.md
```

Capture mode (`lib/core/showcase.dart`) is compiled out unless `--dart-define=OG_SHOWCASE=true`
is passed. It runs an in-memory upgraded save, with the autopilot playing real runs.

## Credits

- Typeface: [Schibsted Grotesk](assets/fonts/OFL.txt) (SIL Open Font License), the RePass Cloud brand font.
- RePass Cloud logo: from the RePass Cloud brand assets.
- Everything else (art, sound, music, icon) is generated by the code in this folder.
