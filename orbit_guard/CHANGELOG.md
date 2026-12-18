# Changelog

All notable changes to Orbit Guard are documented here.

## [Unreleased]

## [1.1.0] - 2026-12-18

### Added
- Arcade top 10, opened from the new trophy button on the main menu. Each row shows rank, three letters, score, wave and date, and is kept on the device. On a tie, the earlier score ranks higher.
- When a run makes the top 10, the player picks three letters (A–Z, 0–9) with up and down arrows, starting from the letters used last. A run ended from the pause menu is saved under the last letters used.
- A score on the results screen, with a "Top 10 score!" badge. It counts kills like coins but leaves out the Coin multiplier upgrade; the perfect-wave bonus still counts.
- One-use four-letter codes, entered under Settings → Enter code. They give coins or unlock two skins that can't be bought: the Aurora planet and the Phantom satellite, shown in Skins as "Needs a code".

### Changed
- Reset progress now also clears the top 10. Used codes stay used and skins they unlocked are kept, and the reset warning says so.

### Fixed
- A run continued with Emergency Shield is counted once in Runs played and Enemies destroyed, not twice.

## [1.0.0] - 2026-12-14

### Added
- One-tap orbit reversal, auto-firing satellites (up to 3) and hold-to-boost.
- Five enemy types (rock, big rock, saucer, comet with warning line, shield drone) and a mothership boss every 5th wave.
- Coins × multiplier economy with perfect-wave bonus, ten permanent upgrades, and planet, satellite and shot skins.
- Emergency Shield: a free revive once per run, with full planet HP.
- RePass Cloud splash and intro, Schibsted Grotesk typeface, generated app icon.
- Vector art and synthesised sound effects and music, all generated in code.
- Phone, tablet and foldable layouts, including live fold and unfold resizing, and a scaled-up interface on large tablets.
- Settings links to the RePass Cloud games privacy policy, terms of use and support.
- iPhone Duo layouts: on the folded outer screen the menu and gameplay stay centred on the whole screen despite the one-sided camera inset, the settings cog and pause button sit in the camera strip below the camera, and the Upgrades and Skins menu buttons stack when narrow. Upgrade cards use as many columns as fit, so names never truncate on the unfolded inner screen, and long page titles shrink to fit instead of wrapping.
