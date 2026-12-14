# Simple Mobile Game Ideas: the "Shoot · Die · Repeat" style

Six original concepts for small, one-thumb mobile games built on the same loop as *Shoot Die Repeat*: a character auto-fires at a swarm that keeps getting stronger until it overruns them. Then they spend coins on upgrades and go again.

![Core loop](images/00-core-loop.png)

## Why this genre works (and why it's cheap to build)

| Ingredient | What it means | Why it's cheap |
|---|---|---|
| **One input or none** | Shooting is automatic. The player only steers, taps or drags. | No complex controls, no virtual joysticks |
| **Pressure only goes up** | Spawn rate, enemy HP and speed scale with time. You *will* lose. | Difficulty is just a few curves, with no level design |
| **Short runs (30–120 s)** | Death is the end of a run and the start of the next | No save-mid-run, no checkpoints |
| **Coins → permanent upgrades** | Damage, fire rate, coin multiplier, starting speed | One shop screen and a handful of numbers |
| **One screen, primitive art** | Circles, rectangles, stick figures | Ships with placeholder art, and the art can be polished later |

**The coin multiplier is the hook.** Coins per kill × multiplier is the number that grows fastest, so every run feels more rewarding than the last even when the player dies sooner. Every idea below keeps it.

## The six ideas

| # | Idea | Input | One-line hook | Build effort* | Risk |
|---|---|---|---|---|---|
| 1 | [Last Lantern](01-last-lantern.md) | Drag (aim) | Your weapon is a light beam, and your timer is the oil it burns | ★★☆ | Beam collision needs tuning |
| 2 | [Downshaft](02-downshaft.md) | Swipe / tilt | Fall forever, shooting down at what climbs up | ★★☆ | Scrolling and spawn pooling |
| 3 | [Orbit Guard](03-orbit-guard.md) | Single tap | A satellite circles your planet, and one tap reverses it | ★☆☆ | Can feel shallow without enemy variety |
| 4 | [Rail Retreat](04-rail-retreat.md) | Tap lane | A minecart rolls backwards with a gunner on it, in 3 lanes | ★☆☆ | Closest to the reference, so it needs its own flavour |
| 5 | [Wall Merge](05-wall-merge.md) | Drag (merge) | Defend a wall by merging turrets, a "merge" game under pressure | ★★☆ | Balancing merge tiers |
| 6 | [Kite Knight](06-kite-knight.md) | Tap / hold | The sword swings itself, and the jump timing is the skill | ★★★ | Needs good game-feel (juice) |

\* ★☆☆ ≈ a weekend prototype · ★★☆ ≈ 1 week · ★★★ ≈ 2+ weeks (one developer, placeholder art)

## Recommendation

1. **Prototype Orbit Guard first.** It has the smallest scope: one sprite rotating around a point, radial spawns, and a single tap. It proves out the full run → die → upgrade loop and the shop in a weekend. That shared code (spawner, upgrade shop, coins and multiplier, save data) becomes the template for the rest.
2. **Then build Downshaft or Last Lantern.** They reuse the template but have a stronger identity and are more marketable.
3. Treat **Rail Retreat** as the "safe" commercial variant if you want something close to the proven reference.

## Suggested tech stack

- **Godot 4** (free; exports to iOS, Android and web; good 2D physics), or
- **Phaser 3 + Capacitor** (JavaScript or TypeScript; play in a browser immediately, then wrap for the app stores).
- Save data: local storage / `user://` JSON (coins, upgrade levels, best score).
- Monetisation common to all: a rewarded ad to **revive once** or **double the coins at the end of a run**, cosmetic skins, and a one-off "remove ads" purchase.

## Shared systems (build once, reuse in all six)

```
Spawner          – spawn table per wave and time-based difficulty curves (rate, HP, speed)
AutoWeapon       – fire rate, damage, projectile count, pierce
Economy          – coins per kill × multiplier; end-of-run payout screen
UpgradeShop      – list of {name, level, cost curve, effect}
Save             – JSON blob: coins, upgrade levels, best run, unlocked skins
RunState         – start → playing → overrun → results → shop → start
```

## Files

- `README.md`: this overview
- `01-…06-*.md`: one design doc per idea
- `images/`: mockups (`.svg` source and `.png` render)
- `tools/make_svgs.py`: script that regenerates the mockups (`python3 tools/make_svgs.py images`)
