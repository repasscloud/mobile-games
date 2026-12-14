# 02 · Downshaft

![Downshaft mockup](images/02-downshaft.png)

## Elevator pitch
A character falls endlessly down a deep well with a gun pointing **down** that fires automatically. Creatures climb up the shaft toward them. You steer left and right, and dive deeper and faster until something gets through.

## Controls
- **Swipe / drag horizontally** (or tilt the phone) to move left and right.
- The gun fires straight down on its own.

## Core loop
1. The camera falls at a constant speed that keeps increasing. Depth (metres) is the score.
2. Enemies rise from the bottom. Shoot them before they touch you.
3. Coins fall with you. Steer through them to collect them.
4. Optional **ledges**: landing on one is a "stomp" that clears nearby enemies and adds to the combo.
5. 3 hits = overrun. Coins × multiplier → shop.

## Enemies
| Enemy | Behaviour |
|---|---|
| Blob | Rises straight up |
| Bat | Rises in a sine wave |
| Spiker | Can't be shot from above, so you have to dodge it |
| Clinger | Crawls up the walls, then leaps sideways |
| Gas bubble | When shot it explodes and damages enemies near it (a chain reaction) |

## Weapons and upgrades
- Weapons (found mid-run or picked as the starting loadout): **Pistol**, **Spread** (3 shots), **Laser** (pierces), **Bombs** (slow, splash).
- Permanent upgrades: fire rate, damage, max HP, magnet radius (pulls coins in), coin multiplier, and a "parachute" that slows the fall for the first 10 s.

## Economy
Coins per metre fallen plus coins per kill, all × the multiplier. Every 100 m without taking a hit adds +0.25x to the multiplier for the rest of the run.

## Difficulty curve
Fall speed and spawn density both scale with depth. A visual biome changes every 250 m (stone → crystal → lava) with a new enemy mix, which is cheap variety: just tint the walls.

## MVP scope (≈ 1 week)
- Fixed camera. The walls and enemies scroll **up**, so the player stays at a fixed Y. That makes it trivial.
- Wall tiles are pooled; enemies spawn below the screen.
- 3 enemies, 2 weapons, a coin magnet.

## What makes it different
The reference shoots *horizontally while retreating*. Downshaft turns that vertical, which suits a portrait phone held in one hand, and the falling gives a natural sense of speed and progress (the depth counter).

## Monetisation hooks
Rewarded ad: "Grab the rope" (revive at the current depth). Cosmetic character skins and gun trails.
